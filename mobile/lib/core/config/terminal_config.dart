import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class TerminalConfig {
  TerminalConfig._();

  static const labInstallationId = '05000001';
  static const missingIdMessage =
      'Falta configurar el ID de terminal. Verificá la configuración en VHQ.';
  static const invalidIdMessage =
      'El ID de terminal supera los 8 caracteres. Revisá la configuración.';

  static const _vhq = MethodChannel('com.example.solidaridad_app/vhq');

  static bool get supportsVhq =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool isValidInstallationId(String value) =>
      value.isNotEmpty && value.runes.length <= 8;

  static String fallbackInstallationId({
    bool releaseMode = kReleaseMode,
    String fromDefine = const String.fromEnvironment('INSTALLATION_ID'),
  }) {
    final configured = fromDefine.trim();
    if (configured.isEmpty) {
      if (!releaseMode) return labInstallationId;
      throw const FormatException(missingIdMessage);
    }
    if (!isValidInstallationId(configured)) {
      throw const FormatException(invalidIdMessage);
    }
    return configured;
  }

  static Future<String?> readVhqTerminalId() async {
    if (!supportsVhq) return null;

    try {
      final value = await _vhq
          .invokeMethod<String>('getTerminalId')
          .timeout(const Duration(seconds: 3));
      final terminalId = value?.trim();
      return terminalId == null || terminalId.isEmpty ? null : terminalId;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on TimeoutException {
      return null;
    }
  }
}
