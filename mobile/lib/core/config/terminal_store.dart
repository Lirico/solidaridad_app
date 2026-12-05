import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'terminal_config.dart';

/// Configuración del dispositivo. Solo se guarda en disco un ID leído de VHQ.
class TerminalStore extends ChangeNotifier {
  TerminalStore({
    FlutterSecureStorage? storage,
    this._releaseMode = kReleaseMode,
    this._fromDefine = const String.fromEnvironment('INSTALLATION_ID'),
  }) : _storage = storage ?? const FlutterSecureStorage();

  static const _storageKey = 'vhq_terminal_id';
  static const _refreshInterval = Duration(minutes: 15);
  final FlutterSecureStorage _storage;
  final bool _releaseMode;
  final String _fromDefine;
  String? _latestVhqId;
  String? _persistedVhqId;
  String? _installationId;
  String? _error;
  Future<void>? _refreshInFlight;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  bool _deferUpdates = false;
  bool _disposed = false;

  String? get installationId => _installationId;
  String? get error => _error;

  Future<void> initialize() async {
    if (TerminalConfig.supportsVhq) {
      try {
        final value = (await _storage.read(key: _storageKey))?.trim();
        if (value != null && TerminalConfig.isValidInstallationId(value)) {
          _latestVhqId = _persistedVhqId = value;
        }
      } catch (_) {
        debugPrint('No se pudo leer el ID de VHQ guardado.');
      }
    }
    await refresh();
  }

  void startMonitoring() {
    if (!TerminalConfig.supportsVhq || _timer != null) return;
    _timer = Timer.periodic(_refreshInterval, (_) => unawaited(refresh()));
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
  }

  Future<void> refresh() {
    if (_disposed) return Future<void>.value();
    return _refreshInFlight ??= _readAndApply().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  /// Mantiene el ID activo hasta que el operador salga del flujo en curso.
  void deferUpdates(bool defer) {
    _deferUpdates = defer;
    final latest = _latestVhqId;
    if (!defer && latest != null) _publish(latest, null);
  }

  Future<void> _readAndApply() async {
    final value = await TerminalConfig.readVhqTerminalId();
    if (_disposed) return;

    final latest = value != null && TerminalConfig.isValidInstallationId(value)
        ? value
        : _latestVhqId;
    if (latest != null) {
      if (latest != _persistedVhqId) {
        try {
          await _storage.write(key: _storageKey, value: latest);
          _persistedVhqId = latest;
        } catch (_) {
          debugPrint('No se pudo guardar el ID de VHQ.');
        }
      }
      _latestVhqId = latest;
      if (!_deferUpdates) _publish(latest, null);
      return;
    }

    if (_installationId != null) return;
    try {
      if (value != null) {
        throw const FormatException(TerminalConfig.invalidIdMessage);
      }
      _publish(
        TerminalConfig.fallbackInstallationId(
          releaseMode: _releaseMode,
          fromDefine: _fromDefine,
        ),
        null,
      );
    } on FormatException catch (error) {
      _publish(null, error.message);
    }
  }

  void _publish(String? installationId, String? error) {
    if (_disposed || (_installationId == installationId && _error == error)) {
      return;
    }
    _installationId = installationId;
    _error = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }
}
