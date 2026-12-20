import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Provides a human-readable device name sent on `POST /api/v1/auth/login`.
abstract class DeviceInfoService {
  Future<String> getDeviceName();
}

class PlatformDeviceInfoService implements DeviceInfoService {
  PlatformDeviceInfoService({DeviceInfoPlugin? plugin})
      : _plugin = plugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _plugin;
  static const String _fallbackName = 'flutter-mobile';
  static const int _maxLength = 100;

  @override
  Future<String> getDeviceName() async {
    try {
      if (kIsWeb) {
        final info = await _plugin.webBrowserInfo;
        return _normalize('Web ${info.browserName.name}');
      }

      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await _plugin.androidInfo;
          final brand = info.brand.trim();
          final model = info.model.trim();
          final combined = model.toLowerCase().startsWith(brand.toLowerCase())
              ? model
              : '$brand $model'.trim();
          return _normalize(combined);
        case TargetPlatform.iOS:
          final info = await _plugin.iosInfo;
          final name = info.utsname.machine.trim().isNotEmpty
              ? info.utsname.machine.trim()
              : info.name.trim();
          return _normalize(name);
        case TargetPlatform.windows:
          final info = await _plugin.windowsInfo;
          return _normalize('Windows ${info.computerName}');
        case TargetPlatform.macOS:
          final info = await _plugin.macOsInfo;
          return _normalize('macOS ${info.model}');
        case TargetPlatform.linux:
          final info = await _plugin.linuxInfo;
          return _normalize('Linux ${info.prettyName}');
        case TargetPlatform.fuchsia:
          return _fallbackName;
      }
    } catch (_) {
      return _fallbackName;
    }
  }

  String _normalize(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return _fallbackName;
    }
    if (trimmed.length > _maxLength) {
      return trimmed.substring(0, _maxLength);
    }
    return trimmed;
  }
}
