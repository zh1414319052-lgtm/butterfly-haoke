import 'dart:async';

import 'package:butterfly/services/updates/haoke_updates.dart';
import 'package:butterfly/services/updates/update_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import 'haoke_update_dialog.dart';

class HaokeUpdateGate extends StatefulWidget {
  const HaokeUpdateGate({
    super.key,
    required this.child,
    required this.enabled,
    this.loadService,
    this.hasOverlay,
    this.showUpdate,
  });

  final Widget child;
  final bool enabled;
  final Future<UpdateService?> Function()? loadService;
  final bool Function()? hasOverlay;
  final Future<void> Function(BuildContext, UpdateService, UpdateCheckResult)?
      showUpdate;

  @override
  State<HaokeUpdateGate> createState() => _HaokeUpdateGateState();
}

class _HaokeUpdateGateState extends State<HaokeUpdateGate>
    with WidgetsBindingObserver {
  ModalRoute<dynamic>? _route;
  UpdateService? _service;
  bool _busy = false;
  bool _queued = false;
  bool _presenting = false;
  bool _foreground = true;
  bool _checkAgain = false;
  Timer? _retry;
  int _retries = 0;

  bool get _ready =>
      mounted &&
      widget.enabled &&
      _foreground &&
      !_presenting &&
      _route?.isCurrent == true &&
      _route?.offstage == false &&
      (_route?.animation?.status == null ||
          _route!.animation!.status == AnimationStatus.completed) &&
      (_route?.secondaryAnimation?.status == null ||
          _route!.secondaryAnimation!.status == AnimationStatus.dismissed) &&
      !(widget.hasOverlay?.call() ?? false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_route != route) {
      _detach();
      _route = route;
      _route?.animation?.addStatusListener(_animationChanged);
      _route?.secondaryAnimation?.addStatusListener(_animationChanged);
    }
    _changed();
  }

  @override
  void didUpdateWidget(HaokeUpdateGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.enabled && widget.enabled) _retries = 0;
    _changed();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_foreground && state == AppLifecycleState.resumed) _retries = 0;
    _foreground = state == AppLifecycleState.resumed;
    _changed();
  }

  void _animationChanged(AnimationStatus _) => _changed();

  void _changed() {
    if (!_ready) {
      _retry?.cancel();
      _retry = null;
      _service?.cancelAutomatic();
      return;
    }
    if (_busy) {
      _checkAgain = true;
      return;
    }
    if (_queued || _retry != null) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.scheduleTask(() {
        _queued = false;
        if (_ready) unawaited(_check());
      }, Priority.idle);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _check() async {
    if (!_ready || _busy) return;
    _busy = true;
    Duration? retryAfter;
    try {
      _service ??=
          await (widget.loadService ?? HaokeUpdates.instance.service)();
      if (!_ready) return;
      if (_service == null) {
        retryAfter = UpdateService.automaticInterval;
        return;
      }
      final result = await _service!.check();
      if (!_ready) return;
      retryAfter = result.retryAfter;
      if (result.status == UpdateCheckStatus.unavailable ||
          result.status == UpdateCheckStatus.invalid) {
        retryAfter = UpdateService.automaticInterval;
      }
      if (result.status != UpdateCheckStatus.available) return;
      _presenting = true;
      if (!mounted) return;
      if (widget.showUpdate != null) {
        await widget.showUpdate!(context, _service!, result);
      } else {
        await showHaokeUpdateDialog(
          context,
          _service!,
          result,
          automatic: true,
        );
      }
    } catch (_) {
      retryAfter = UpdateService.automaticInterval;
    } finally {
      _presenting = false;
      _busy = false;
      if (_ready && retryAfter != null && _retries < 2) {
        final delay =
            _retries == 0 || retryAfter > const Duration(minutes: 5)
            ? retryAfter
            : const Duration(minutes: 5);
        _retries++;
        _checkAgain = false;
        _retry = Timer(delay, () {
          _retry = null;
          _changed();
        });
      } else if (_checkAgain) {
        _checkAgain = false;
        _changed();
      }
    }
  }

  void _detach() {
    _route?.animation?.removeStatusListener(_animationChanged);
    _route?.secondaryAnimation?.removeStatusListener(_animationChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detach();
    _retry?.cancel();
    _service?.cancelAutomatic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
