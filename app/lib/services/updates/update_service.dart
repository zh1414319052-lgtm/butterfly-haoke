import 'dart:async';
import 'dart:convert';

import 'update_manifest.dart';

abstract interface class UpdateStore {
  String? read(String key);
  Future<void> write(String key, String value);
}

class UpdateCancellation {
  bool _cancelled = false;
  void Function()? onCancel;
  bool get isCancelled => _cancelled;
  void cancel() {
    _cancelled = true;
    onCancel?.call();
  }
}

enum UpdateCheckStatus {
  available,
  current,
  skipped,
  cancelled,
  invalid,
  unavailable,
  incompatible,
  unsupported,
}

class UpdateCheckResult {
  const UpdateCheckResult(
    this.status, {
    this.release,
    this.expiresAt,
    this.retryAfter,
  });
  final UpdateCheckStatus status;
  final UpdateRelease? release;
  final DateTime? expiresAt;
  final Duration? retryAfter;
}

class UpdateService {
  static const automaticInterval = Duration(minutes: 1);

  UpdateService({
    required this.identity,
    required this.verifier,
    required this.store,
    required this.fetch,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final UpdateIdentity identity;
  final UpdateManifestVerifier verifier;
  final UpdateStore store;
  final Future<List<int>> Function(UpdateCancellation) fetch;
  final DateTime Function() clock;

  Future<UpdateCheckResult>? _flight;
  UpdateCancellation? _cancellation;
  bool _automatic = false;
  Future<void> _writes = Future.value();

  Future<UpdateCheckResult> check({bool manual = false}) {
    if (_flight != null) {
      if (!manual) return _flight!;
      // Promote an active check so manual taps never inherit automatic
      // cancellation or suppression.
      _automatic = false;
      return _flight!.then(
        (result) =>
            result.status == UpdateCheckStatus.skipped ||
                result.status == UpdateCheckStatus.cancelled
            ? check(manual: true)
            : result,
      );
    }
    final token = UpdateCancellation();
    _cancellation = token;
    _automatic = !manual;
    final future = _check(manual, token);
    _flight = future;
    unawaited(
      future.then((_) {
        _flight = null;
        _cancellation = null;
      }),
    );
    return future;
  }

  void cancelAutomatic() {
    if (_automatic) _cancellation?.cancel();
  }

  Future<UpdateCheckResult> _check(
    bool manual,
    UpdateCancellation token,
  ) async {
    try {
      final now = clock();
      var state = _read();
      final lastCheck = state['lastCheckAt'] as int?;
      final elapsed = lastCheck == null
          ? null
          : now.millisecondsSinceEpoch - lastCheck;
      if (!manual &&
          elapsed != null &&
          elapsed >= 0 &&
          elapsed < automaticInterval.inMilliseconds) {
        return UpdateCheckResult(
          UpdateCheckStatus.skipped,
          retryAfter: automaticInterval - Duration(milliseconds: elapsed),
        );
      }
      await _update((state) {
        state.remove('lastAttempt');
        state['lastCheckAt'] = now.millisecondsSinceEpoch;
      });
      if (token.isCancelled) {
        return const UpdateCheckResult(UpdateCheckStatus.cancelled);
      }
      final bytes = await fetch(token);
      if (token.isCancelled) {
        return const UpdateCheckResult(UpdateCheckStatus.cancelled);
      }
      final manifest = await verifier.verify(
        bytes,
        identity: identity,
        now: clock(),
      );
      if (token.isCancelled) {
        return const UpdateCheckResult(UpdateCheckStatus.cancelled);
      }
      await _update((state) {
        final revision = state['revision'] as int? ?? -1;
        if (manifest.revision < revision ||
            (manifest.revision == revision &&
                state['digest'] != manifest.contentDigest)) {
          throw const UpdateValidationException();
        }
        state['revision'] = manifest.revision;
        state['digest'] = manifest.contentDigest;
      });
      if (token.isCancelled) {
        return const UpdateCheckResult(UpdateCheckStatus.cancelled);
      }
      final release = manifest.release;
      if (release == null || release.versionCode <= identity.versionCode) {
        return const UpdateCheckResult(UpdateCheckStatus.current);
      }
      if (!release.isCompatible(identity)) {
        return const UpdateCheckResult(UpdateCheckStatus.incompatible);
      }
      state = _read();
      if (!manual && _suppressed(state, release)) {
        return const UpdateCheckResult(UpdateCheckStatus.skipped);
      }
      return UpdateCheckResult(
        UpdateCheckStatus.available,
        release: release,
        expiresAt: manifest.expiresAt,
      );
    } on UpdateValidationException {
      return const UpdateCheckResult(UpdateCheckStatus.invalid);
    } catch (_) {
      return UpdateCheckResult(
        token.isCancelled
            ? UpdateCheckStatus.cancelled
            : UpdateCheckStatus.unavailable,
      );
    }
  }

  Future<void> ignore(UpdateRelease release) =>
      _update((state) => state['ignoredVersion'] = release.versionCode);

  Future<void> snooze(UpdateRelease release) => _update((state) {
    state['snoozedVersion'] = release.versionCode;
    state['snoozeUntil'] = clock()
        .add(const Duration(hours: 24))
        .millisecondsSinceEpoch;
  });

  bool _suppressed(Map<String, dynamic> state, UpdateRelease release) {
    final version = release.versionCode;
    if (state['ignoredVersion'] == version) return true;
    final snoozedVersion = state['snoozedVersion'];
    final until = state['snoozeUntil'] as int? ?? 0;
    if (snoozedVersion == null || snoozedVersion == version) {
      if (until > clock().millisecondsSinceEpoch) return true;
      // Only an explicit Later action re-arms this version after 24 hours.
      if (snoozedVersion == version && until > 0) return false;
    }
    return state['promptedVersion'] == version;
  }

  /// Persist prompt acknowledgement only at the actual modal presentation boundary.
  Future<bool> present(
    UpdateCheckResult result, {
    bool automatic = false,
    required bool Function() canPresent,
    required void Function() show,
  }) {
    final operation = _writes.then((_) async {
      final release = result.release;
      bool ready() =>
          canPresent() &&
          result.expiresAt != null &&
          result.expiresAt!.isAfter(clock());
      if (release == null || !ready()) return false;
      final state = _read();
      if (automatic && _suppressed(state, release)) return false;
      final previous = Map<String, dynamic>.from(state);
      state['promptedVersion'] = release.versionCode;
      state.remove('snoozedVersion');
      state.remove('snoozeUntil');
      await store.write(identity.storageKey, jsonEncode(state));
      if (!ready()) {
        await store.write(identity.storageKey, jsonEncode(previous));
        return false;
      }
      try {
        show();
      } catch (_) {
        await store.write(identity.storageKey, jsonEncode(previous));
        rethrow;
      }
      return true;
    });
    _writes = operation.then<void>((_) {}).catchError((Object _) {});
    return operation;
  }

  Map<String, dynamic> _read() {
    final value = store.read(identity.storageKey);
    if (value == null) return {};
    final result = Map<String, dynamic>.from(jsonDecode(value) as Map);
    for (final key in [
      'revision',
      'lastAttempt',
      'lastCheckAt',
      'promptedVersion',
      'ignoredVersion',
      'snoozedVersion',
      'snoozeUntil',
    ]) {
      if (result.containsKey(key) &&
          (result[key] is! int || (result[key] as int) < 0)) {
        throw const FormatException('Invalid update preferences');
      }
    }
    if (result.containsKey('revision') &&
        (result['digest'] is! String ||
            !RegExp(r'^[0-9a-f]{64}$').hasMatch(result['digest'] as String))) {
      throw const FormatException('Invalid update preferences');
    }
    return result;
  }

  Future<void> _update(void Function(Map<String, dynamic>) change) {
    final result = _writes.then((_) async {
      final state = _read();
      change(state);
      await store.write(identity.storageKey, jsonEncode(state));
    });
    _writes = result.catchError((Object _) {});
    return result;
  }
}
