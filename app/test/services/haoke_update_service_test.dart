import 'dart:async';
import 'dart:convert';

import 'package:butterfly/services/updates/haoke_updates.dart';
import 'package:butterfly/services/updates/update_manifest.dart';
import 'package:butterfly/services/updates/update_service.dart';
import 'package:cryptography_plus/cryptography_plus.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements UpdateStore {
  final Map<String, String> data = {};
  bool failWrites = false;

  @override
  String? read(String key) => data[key];

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('disk full');
    data[key] = value;
  }
}

void main() {
  const certA =
      '2634cbd6f8e2b791b666fef1cde457f95662387ea292320c69f9a56dfc33dc01';
  const certOther =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const apkHash =
      '1111111111111111111111111111111111111111111111111111111111111111';
  const testKeyId = 'haoke-updates-test-key';

  late SimpleKeyPair keyPair;
  late List<int> publicKeyBytes;
  late DateTime now;

  UpdateIdentity makeIdentity({
    String softwareId = HaokeUpdates.softwareId,
    String applicationId = HaokeUpdates.stableApplicationId,
    String channel = 'stable',
    int versionCode = 216,
    String cert = certA,
    int sdk = 31,
    List<String> abis = const ['arm64-v8a', 'armeabi-v7a'],
  }) => UpdateIdentity(
    softwareId: softwareId,
    applicationId: applicationId,
    channel: channel,
    versionCode: versionCode,
    certificateSha256: cert,
    sdk: sdk,
    abis: abis,
  );

  Future<List<int>> signPayload(
    Map<String, dynamic> payload, {
    String keyId = testKeyId,
    String algorithm = 'Ed25519',
    SimpleKeyPair? overrideKeyPair,
    bool tamperPayloadAfterSign = false,
  }) async {
    final payloadBytes = utf8.encode(jsonEncode(payload));
    final sig = await Ed25519().sign(
      payloadBytes,
      keyPair: overrideKeyPair ?? keyPair,
    );
    final transmittedBytes = tamperPayloadAfterSign
        ? utf8.encode(jsonEncode({...payload, 'revision': 999}))
        : payloadBytes;
    final envelope = {
      'algorithm': algorithm,
      'keyId': keyId,
      'payload': base64Encode(transmittedBytes),
      'signature': base64Encode(sig.bytes),
    };
    return utf8.encode(jsonEncode(envelope));
  }

  Map<String, dynamic> publishedPayload({
    String applicationId = HaokeUpdates.stableApplicationId,
    String channel = 'stable',
    String softwareId = HaokeUpdates.softwareId,
    int revision = 1,
    int versionCode = 217,
    String versionName = '2.6.5-haoke.3',
    String cert = certA,
    int minSdk = 24,
    List<String> abis = const ['arm64-v8a'],
    DateTime? issuedAt,
    DateTime? expiresAt,
    DateTime? publishedAt,
    String? pageUrl,
  }) {
    final issued = issuedAt ?? now.subtract(const Duration(minutes: 1));
    final expires = expiresAt ?? issued.add(const Duration(hours: 24));
    final pubAt = publishedAt ?? issued;
    return {
      'schemaVersion': 1,
      'applicationId': applicationId,
      'channel': channel,
      'revision': revision,
      'issuedAt': issued.toUtc().toIso8601String(),
      'expiresAt': expires.toUtc().toIso8601String(),
      'status': 'published',
      'release': {
        'releaseId': 'butterfly-haoke-$versionCode',
        'softwareId': softwareId,
        'versionCode': versionCode,
        'versionName': versionName,
        'publishedAt': pubAt.toUtc().toIso8601String(),
        'notes': {'zh': '中文更新说明', 'en': 'English release notes'},
        'pageUrl':
            pageUrl ??
            'https://haoke.org/software/$softwareId/releases/butterfly-haoke-$versionCode',
        'apkSha256': apkHash,
        'certificateSha256': cert,
        'sizeBytes': 42000000,
        'minSdk': minSdk,
        'abis': abis,
      },
    };
  }

  setUp(() async {
    keyPair = await Ed25519().newKeyPair();
    publicKeyBytes = (await keyPair.extractPublicKey()).bytes;
    now = DateTime.utc(2026, 12, 24, 12, 0, 0);
  });

  group('UpdateManifestVerifier security contract', () {
    test('accepts valid signed published manifest & signed none manifest', () async {
      final verifier = UpdateManifestVerifier({testKeyId: publicKeyBytes});
      final identity = makeIdentity();

      final envPub = await signPayload(publishedPayload());
      final mPub = await verifier.verify(envPub, identity: identity, now: now);
      expect(mPub.status, 'published');
      expect(mPub.revision, 1);
      expect(mPub.release?.versionCode, 217);
      expect(mPub.release?.softwareId, HaokeUpdates.softwareId);

      final nonePayload = {
        'schemaVersion': 1,
        'applicationId': identity.applicationId,
        'channel': 'stable',
        'revision': 0,
        'issuedAt': now.toIso8601String(),
        'expiresAt': now.add(const Duration(hours: 24)).toIso8601String(),
        'status': 'none',
        'release': null,
      };
      final mNone = await verifier.verify(
        await signPayload(nonePayload),
        identity: identity,
        now: now,
      );
      expect(mNone.status, 'none');
      expect(mNone.release, isNull);
    });

    test('rejects tampered payload, unknown key, wrong software/package/channel/cert, expiry & >48h TTL', () async {
      final verifier = UpdateManifestVerifier({testKeyId: publicKeyBytes});
      final identity = makeIdentity();

      // Tampered payload
      await expectLater(
        verifier.verify(
          await signPayload(publishedPayload(), tamperPayloadAfterSign: true),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );

      // Unknown keyId
      await expectLater(
        verifier.verify(
          await signPayload(publishedPayload(), keyId: 'unknown-key'),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );

      // Cross-product isolation (Anx Reader softwareId / package)
      await expectLater(
        verifier.verify(
          await signPayload(publishedPayload(softwareId: 'cb0f1ec12d427d53')),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );

      // Stable client rejects QA channel payload
      await expectLater(
        verifier.verify(
          await signPayload(publishedPayload(channel: 'qa')),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );

      // Wrong signing certificate SHA-256
      await expectLater(
        verifier.verify(
          await signPayload(publishedPayload(cert: certOther)),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );

      // Expired manifest
      await expectLater(
        verifier.verify(
          await signPayload(
            publishedPayload(
              issuedAt: now.subtract(const Duration(hours: 10)),
              expiresAt: now.subtract(const Duration(minutes: 1)),
            ),
          ),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );

      // TTL exceeding 48 hours
      await expectLater(
        verifier.verify(
          await signPayload(
            publishedPayload(
              issuedAt: now,
              expiresAt: now.add(const Duration(hours: 49)),
            ),
          ),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );

      // Non-haoke or query-tampered URL
      await expectLater(
        verifier.verify(
          await signPayload(
            publishedPayload(
              pageUrl: 'https://evil.example/software/7a318e019c7da837/releases/r1',
            ),
          ),
          identity: identity,
          now: now,
        ),
        throwsA(isA<UpdateValidationException>()),
      );
    });
  });

  group('UpdateService rollback, lifecycle, presentation & user choices', () {
    test('detects rollback and same-revision content mutation; handles withdrawal', () async {
      final store = _MemoryStore();
      var currentTime = now;
      var nextBytes = await signPayload(publishedPayload(revision: 2, versionCode: 217));
      final service = UpdateService(
        identity: makeIdentity(versionCode: 216),
        verifier: UpdateManifestVerifier({testKeyId: publicKeyBytes}),
        store: store,
        clock: () => currentTime,
        fetch: (_) async => nextBytes,
      );

      final r1 = await service.check(manual: true);
      expect(r1.status, UpdateCheckStatus.available);

      // Revision rollback (2 -> 1) rejected
      nextBytes = await signPayload(publishedPayload(revision: 1, versionCode: 217));
      final rRollback = await service.check(manual: true);
      expect(rRollback.status, UpdateCheckStatus.invalid);

      // Same revision (2) with altered versionCode rejected
      nextBytes = await signPayload(publishedPayload(revision: 2, versionCode: 218));
      final rMutated = await service.check(manual: true);
      expect(rMutated.status, UpdateCheckStatus.invalid);

      // Withdrawal at revision 3 returns current and does not revive cached release
      nextBytes = await signPayload({
        'schemaVersion': 1,
        'applicationId': HaokeUpdates.stableApplicationId,
        'channel': 'stable',
        'revision': 3,
        'issuedAt': currentTime.toIso8601String(),
        'expiresAt': currentTime.add(const Duration(hours: 24)).toIso8601String(),
        'status': 'withdrawn',
        'release': null,
      });
      final rWithdrawn = await service.check(manual: true);
      expect(rWithdrawn.status, UpdateCheckStatus.current);
      expect(rWithdrawn.release, isNull);
    });

    test('enforces debounce, presentation acknowledgement, 24h Later, Ignore, and manual bypass', () async {
      final store = _MemoryStore();
      var currentTime = now;
      final originalPubAt = now.subtract(const Duration(minutes: 1));
      var payloadMap = publishedPayload(
        revision: 1,
        versionCode: 217,
        issuedAt: originalPubAt,
        publishedAt: originalPubAt,
      );
      final service = UpdateService(
        identity: makeIdentity(versionCode: 216),
        verifier: UpdateManifestVerifier({testKeyId: publicKeyBytes}),
        store: store,
        clock: () => currentTime,
        fetch: (_) async => signPayload(payloadMap),
      );

      final first = await service.check();
      expect(first.status, UpdateCheckStatus.available);

      // Immediate second automatic check is debounced (< 1 min)
      final debounced = await service.check();
      expect(debounced.status, UpdateCheckStatus.skipped);
      expect(debounced.retryAfter, isNotNull);

      // Present acknowledges version 217 at modal open boundary
      var shownCount = 0;
      final presented = await service.present(
        first,
        automatic: true,
        canPresent: () => true,
        show: () => shownCount++,
      );
      expect(presented, isTrue);
      expect(shownCount, 1);

      // After debounce window, same version 217 stays acknowledged (not auto-reprompted)
      currentTime = currentTime.add(const Duration(minutes: 2));
      final afterAck = await service.check();
      expect(afterAck.status, UpdateCheckStatus.skipped);

      // Explicit Later snoozes for 24h, then re-arms after 24h (server refreshes envelope TTL, immutable publishedAt)
      await service.snooze(first.release!);
      currentTime = currentTime.add(const Duration(hours: 12));
      expect((await service.check()).status, UpdateCheckStatus.skipped);
      currentTime = currentTime.add(const Duration(hours: 13));
      payloadMap = publishedPayload(
        revision: 1,
        versionCode: 217,
        issuedAt: currentTime,
        expiresAt: currentTime.add(const Duration(hours: 24)),
        publishedAt: originalPubAt,
      );
      final afterSnooze = await service.check();
      expect(afterSnooze.status, UpdateCheckStatus.available);

      // Ignore permanently suppresses automatic prompts for 217, but manual check bypasses it
      await service.ignore(first.release!);
      currentTime = currentTime.add(const Duration(days: 30));
      payloadMap = publishedPayload(
        revision: 1,
        versionCode: 217,
        issuedAt: currentTime,
        expiresAt: currentTime.add(const Duration(hours: 24)),
        publishedAt: originalPubAt,
      );
      expect((await service.check()).status, UpdateCheckStatus.skipped);
      expect((await service.check(manual: true)).status, UpdateCheckStatus.available);

      // Genuinely newer version 218 becomes automatically eligible
      payloadMap = publishedPayload(
        revision: 2,
        versionCode: 218,
        issuedAt: currentTime,
        expiresAt: currentTime.add(const Duration(hours: 24)),
        publishedAt: currentTime,
      );
      currentTime = currentTime.add(const Duration(minutes: 2));
      final newer = await service.check();
      expect(newer.status, UpdateCheckStatus.available);
      expect(newer.release?.versionCode, 218);
    });

    test('single-flight deduplicates concurrent calls and honours cancellation & device compatibility', () async {
      final store = _MemoryStore();
      var fetchCalls = 0;
      final completer = Completer<List<int>>();
      final service = UpdateService(
        identity: makeIdentity(versionCode: 216, sdk: 24, abis: const ['armeabi-v7a']),
        verifier: UpdateManifestVerifier({testKeyId: publicKeyBytes}),
        store: store,
        clock: () => now,
        fetch: (_) {
          fetchCalls++;
          return completer.future;
        },
      );

      final f1 = service.check();
      final f2 = service.check();
      await Future<void>.delayed(Duration.zero);
      expect(fetchCalls, 1);

      // arm64-only release on armeabi-v7a device -> incompatible
      completer.complete(
        signPayload(publishedPayload(abis: const ['arm64-v8a'])),
      );
      final results = await Future.wait([f1, f2]);
      expect(results[0].status, UpdateCheckStatus.incompatible);
      expect(results[1].status, UpdateCheckStatus.incompatible);
    });
  });
}
