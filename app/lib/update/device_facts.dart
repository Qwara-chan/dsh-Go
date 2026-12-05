import 'package:flutter/services.dart';

import '../state/app_info.dart';

/// What the phone says about itself for the update notice: the build, the
/// Android level, the CPU, and in lower case the maker, the model and the
/// maker's system with its version. Nothing that tells one phone from another.
class DeviceFacts {
  const DeviceFacts({
    this.app = '',
    this.build = 0,
    this.sdk = 0,
    this.abi = '',
    this.maker = '',
    this.model = '',
    this.rom = '',
  });

  /// Version name, `0.9.9`.
  final String app;

  /// Version code, `10301000`.
  final int build;
  final int sdk;

  /// `arm64-v8a`, `x86_64`.
  final String abi;

  /// `Build.MANUFACTURER` in lower case: `vivo`.
  final String maker;

  /// `Build.MODEL` in lower case: `v2405a`. Empty without the native side.
  final String model;

  /// The maker's system and its version: `originos 5.0`, `android` when it
  /// isn't one we know. Empty without the native side.
  final String rom;
}

/// `Build.MANUFACTURER` the way the native side cleans it: lower case, ASCII
/// letters, digits, spaces and `. _ -`, starting with a letter or digit, 32
/// at most, `unknown` when nothing is left.
String deviceMaker(String raw) {
  final kept = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ._-]'), '').replaceFirst(RegExp(r'^[^a-z0-9]+'), '');
  final cut = (kept.length > 32 ? kept.substring(0, 32) : kept).trim();
  return cut.isEmpty ? 'unknown' : cut;
}

/// The phone's facts through MethodChannel `dsh/usage`. Without the native
/// side (tests, other platforms) the version from [AppInfo] and nothing else.
class DeviceFactsChannel {
  const DeviceFactsChannel([this.channel = const MethodChannel('dsh/usage')]);

  final MethodChannel channel;

  Future<DeviceFacts> read() async {
    final fallback = AppInfo.version.split('+').first;
    try {
      final map = await channel.invokeMapMethod<String, Object?>('device') ?? const {};
      String text(String key) => map[key] is String ? map[key]! as String : '';
      int number(String key) => map[key] is num ? (map[key]! as num).toInt() : 0;
      final app = text('versionName');
      return DeviceFacts(
        app: app.isEmpty ? fallback : app,
        build: number('versionCode'),
        sdk: number('sdk'),
        abi: text('abi'),
        maker: deviceMaker(text('maker')),
        model: text('model').isEmpty ? '' : deviceMaker(text('model')),
        rom: text('rom').isEmpty ? '' : deviceMaker(text('rom')),
      );
    } on MissingPluginException {
      return DeviceFacts(app: fallback);
    } on PlatformException {
      return DeviceFacts(app: fallback);
    }
  }
}
