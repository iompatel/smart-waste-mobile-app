import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// GPS fix sample returned by the native Android location channel.
class DeviceLocationFix {
  const DeviceLocationFix({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.heading,
    this.speed,
    this.sampledAt,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final double? heading;
  final double? speed;
  final String? sampledAt;
}

/// Bridges Android GPS permissions/location fixes and Downloads saving without heavy plugins.
class DeviceLocationService {
  static const _locationChannel = MethodChannel('com.smartwaste/location');
  static const _filesChannel = MethodChannel('com.smartwaste/files');

  Future<DeviceLocationFix?> getCurrentLocation() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    final raw = await _locationChannel.invokeMapMethod<String, dynamic>('getCurrentLocation');
    if (raw == null) return null;
    final lat = (raw['latitude'] as num?)?.toDouble();
    final lng = (raw['longitude'] as num?)?.toDouble();
    final acc = (raw['accuracy'] as num?)?.toDouble();
    if (lat == null || lng == null || acc == null) return null;
    return DeviceLocationFix(
      latitude: lat,
      longitude: lng,
      accuracy: acc,
      heading: (raw['heading'] as num?)?.toDouble(),
      speed: (raw['speed'] as num?)?.toDouble(),
      sampledAt: raw['sampledAt'] as String?,
    );
  }

  Future<String> saveDownload({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('Direct Downloads saving is supported on Android builds.');
    }
    final path = await _filesChannel.invokeMethod<String>('saveDownload', {
      'filename': filename,
      'mimeType': mimeType,
      'bytes': bytes,
    });
    return path ?? 'Downloads/$filename';
  }
}
