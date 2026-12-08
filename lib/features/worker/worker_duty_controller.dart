import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/services/device_location_service.dart';
import '../../core/storage/app_storage.dart';
import '../../services/portal_api.dart';
import '../auth/auth_controller.dart';

/// Coordinates worker duty availability, 20s heartbeats, and 10s live GPS telemetry.
class WorkerDutyController extends ChangeNotifier {
  WorkerDutyController({
    required PortalApi portalApi,
    required AppStorage storage,
    required DeviceLocationService locationService,
  })  : _portalApi = portalApi,
        _storage = storage,
        _locationService = locationService;

  final PortalApi _portalApi;
  final AppStorage _storage;
  final DeviceLocationService _locationService;

  bool _online = false;
  bool _toggling = false;
  String? _gpsStatus;
  DeviceLocationFix? _lastFix;
  Timer? _heartbeatTimer;
  Timer? _gpsTimer;

  bool get online => _online;
  bool get toggling => _toggling;
  String? get gpsStatus => _gpsStatus;
  DeviceLocationFix? get lastFix => _lastFix;

  Future<void> syncFromUser(AuthController auth) async {
    final user = auth.currentUser;
    if (user == null || user.role != 'worker') {
      stopTimers();
      if (_online) {
        _online = false;
        notifyListeners();
      }
      return;
    }

    final desiredOnline = user.workerOnline;
    if (desiredOnline && !_online) {
      _online = true;
      await _storage.setWorkerDutyOnline(true);
      _startTimers();
      notifyListeners();
    } else if (!desiredOnline && _online) {
      _online = false;
      stopTimers();
      await _storage.setWorkerDutyOnline(false);
      notifyListeners();
    }
  }

  Future<void> toggleDuty(AuthController auth, bool nextOnline) async {
    if (_toggling) return;
    _toggling = true;
    notifyListeners();

    try {
      final updatedUser = await _portalApi.setWorkerAvailability(online: nextOnline);
      await auth.setCurrentUser(updatedUser);
      _online = updatedUser.workerOnline;
      await _storage.setWorkerDutyOnline(_online);
      if (_online) {
        _startTimers();
        unawaited(_pushLocationNow());
      } else {
        stopTimers();
        _gpsStatus = 'Duty offline · GPS sharing paused';
      }
    } finally {
      _toggling = false;
      notifyListeners();
    }
  }

  Future<void> refreshGpsNow() async {
    await _pushLocationNow();
    notifyListeners();
  }

  void _startTimers() {
    stopTimers();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      unawaited(_sendHeartbeatSafely());
    });
    _gpsTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      unawaited(_pushLocationNow());
    });
  }

  Future<void> _sendHeartbeatSafely() async {
    if (!_online) return;
    try {
      await _portalApi.sendWorkerHeartbeat();
    } catch (_) {
      // Keep duty alive across transient network glitches; next tick retries.
    }
  }

  Future<void> _pushLocationNow() async {
    if (!_online) return;
    try {
      final fix = await _locationService.getCurrentLocation();
      if (fix == null) {
        _gpsStatus = 'GPS unavailable on this device · Heartbeat active';
        notifyListeners();
        return;
      }
      _lastFix = fix;
      await _portalApi.updateWorkerLocation(
        latitude: fix.latitude,
        longitude: fix.longitude,
        accuracy: fix.accuracy,
        heading: fix.heading,
        speed: fix.speed,
        sampledAt: DateTime.now().toUtc().toIso8601String(),
      );
      _gpsStatus =
          'Live GPS active (±${fix.accuracy.round()}m) · ${fix.latitude.toStringAsFixed(4)}, ${fix.longitude.toStringAsFixed(4)}';
      notifyListeners();
    } catch (e) {
      _gpsStatus = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  void stopTimers() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _gpsTimer?.cancel();
    _gpsTimer = null;
  }

  @override
  void dispose() {
    stopTimers();
    super.dispose();
  }
}
