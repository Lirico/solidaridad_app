import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/auth_repository.dart';
import '../../data/merchant_store.dart';
import '../../data/session_store.dart';
import '../../domain/access_token.dart';
import '../../domain/auth_model.dart';
import '../../../sales/data/product_catalog_store.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;
  final MerchantStore _merchantStore;
  final ProductCatalogStore? _productCatalogStore;
  final SessionStore _sessionStore;
  final Duration _merchantRefreshInterval;
  final Duration _merchantRetryDelay;
  final int _merchantRefreshAttempts;
  final Future<void> Function(Duration) _retryWait;
  final Timer Function(Duration, void Function()) _schedule;
  final void Function(String) _log;
  final DateTime Function() _now;
  PersistedSession? _session;
  Future<void> _sessionWrites = Future<void>.value();
  int _sessionGeneration = 0;
  int _merchantRefreshGeneration = 0;
  String? _activeMerchantToken;
  Timer? _merchantRefreshTimer;

  AuthCubit({
    required this._authRepository,
    MerchantStore? merchantStore,
    this._productCatalogStore,
    SessionStore? sessionStore,
    this._merchantRefreshInterval = const Duration(minutes: 15),
    this._merchantRetryDelay = const Duration(seconds: 1),
    int merchantRefreshAttempts = 3,
    Future<void> Function(Duration)? retryWait,
    Timer Function(Duration, void Function())? schedule,
    void Function(String)? log,
    DateTime Function()? now,
  }) : _merchantStore = merchantStore ?? MerchantStore(),
       _sessionStore = sessionStore ?? MemorySessionStore(),
       _merchantRefreshAttempts = merchantRefreshAttempts < 1
           ? 1
           : merchantRefreshAttempts,
       _retryWait = retryWait ?? Future<void>.delayed,
       _schedule =
           schedule ?? ((duration, callback) => Timer(duration, callback)),
       _log = log ?? debugPrint,
       _now = now ?? DateTime.now,
       super(const AuthInitial()) {
    _authRepository.terminalStore?.addListener(_terminalChanged);
  }

  Merchant? get merchant => _merchantStore.current;
  String get installationId => _authRepository.installationId;

  void _terminalChanged() {
    final needsLogin =
        _session != null || state is AuthSuccess || state is AuthLoading;
    unawaited(_dropMemoryAndStorage());
    emit(AuthTerminalChanged(requiresLogin: needsLogin));
  }

  /// Recupera una sesión vigente asociada a la instalación actual.
  Future<void> restore() async {
    final generation = _sessionGeneration;
    PersistedSession? saved;
    try {
      saved = await _sessionStore.read();
    } catch (error) {
      _log('No se pudo leer la sesión guardada ($error).');
    }
    if (!_isCurrentSession(generation)) return;
    if (saved == null ||
        accessTokenStatus(
              saved.user.token,
              now: _now(),
              installationId: installationId,
            ) !=
            AccessTokenStatus.valid) {
      await _forget(const AuthInitial());
      return;
    }

    if (_session?.user.token != saved.user.token) _sessionGeneration++;
    final restoreGeneration = _sessionGeneration;
    await _persist(saved);
    if (!_isCurrentSession(restoreGeneration)) return;
    emit(_successFrom(saved));
    _startMerchantRefresh(saved.user);
    _startProductCatalog(saved.user);
  }

  Future<void> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    final cleared = _dropMemoryAndStorage();
    final generation = _sessionGeneration;
    emit(const AuthLoading());
    await cleared;
    if (!_isCurrentSession(generation)) return;

    final response = await _authRepository.login(
      usernameOrEmail: usernameOrEmail,
      password: password,
    );
    if (!_isCurrentSession(generation)) return;

    if (response.isSuccess && response.user != null) {
      final session = PersistedSession(
        user: response.user!,
        mustChangePassword: response.mustChangePassword,
        merchant: response.merchant,
      );
      await _persist(session);
      if (!_isCurrentSession(generation)) return;
      emit(_successFrom(session, message: response.message));
      _startMerchantRefresh(response.user!);
      _startProductCatalog(response.user!);
    } else {
      emit(AuthError(message: response.message));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleared = _dropMemoryAndStorage();
    final generation = _sessionGeneration;
    emit(const AuthLoading());
    await cleared;
    if (!_isCurrentSession(generation)) return;

    final response = await _authRepository.register(
      name: name,
      email: email,
      password: password,
    );
    if (!_isCurrentSession(generation)) return;

    if (response.isSuccess && response.user != null) {
      emit(AuthSuccess(user: response.user!, message: response.message));
      _startProductCatalog(response.user!);
    } else {
      emit(AuthError(message: response.message));
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final sessionGeneration = _sessionGeneration;
    final previous = state is AuthSuccess ? state as AuthSuccess : null;
    final baseline =
        _session ??
        (previous?.user == null
            ? null
            : PersistedSession(
                user: previous!.user!,
                mustChangePassword: previous.mustChangePassword,
                merchant: previous.merchant ?? _merchantStore.current,
              ));
    emit(const AuthLoading(loadingMessage: 'Cambiando contraseña...'));

    final response = await _authRepository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      token: baseline?.user.token ?? previous?.user?.token ?? '',
    );
    if (!_isCurrentSession(sessionGeneration)) return;

    if (response.sessionExpired) {
      await _forget(AuthSessionExpired(message: response.message));
      return;
    }

    if (response.isSuccess) {
      final current = _session ?? baseline;
      final replacement = response.user?.token;
      final updated = current?.copyWith(
        user: replacement == null || replacement.isEmpty
            ? current.user
            : User(
                name: current.user.name,
                email: current.user.email,
                token: replacement,
              ),
        mustChangePassword: false,
      );
      if (updated != null) {
        await _persist(updated);
        if (!_isCurrentSession(sessionGeneration)) return;
        emit(_successFrom(updated, message: response.message));
      } else {
        emit(
          AuthSuccess(
            user: previous?.user,
            message: response.message,
            merchant: _merchantStore.current,
          ),
        );
      }
    } else {
      emit(AuthError(message: response.message));
    }
  }

  void _startMerchantRefresh(User user) {
    final generation = ++_merchantRefreshGeneration;
    _activeMerchantToken = user.token;
    _scheduleNextMerchantRefresh(user.token, generation);
  }

  void _startProductCatalog(User user) {
    final store = _productCatalogStore;
    if (store == null) return;
    unawaited(
      store.start(
        token: user.token,
        onSessionExpired: () async {
          if (isClosed || !_isActiveSessionToken(user.token)) {
            return;
          }
          await _forget(
            const AuthSessionExpired(
              message: 'Su sesión ha expirado. Vuelva a iniciar sesión.',
            ),
          );
        },
      ),
    );
  }

  bool _isActiveSessionToken(String token) {
    if (_session?.user.token == token) return true;
    final current = state;
    return current is AuthSuccess && current.user?.token == token;
  }

  void _scheduleNextMerchantRefresh(String token, int generation) {
    if (!_isCurrentMerchantSession(token, generation)) return;
    _merchantRefreshTimer?.cancel();
    _merchantRefreshTimer = _schedule(_merchantRefreshInterval, () {
      _merchantRefreshTimer = null;
      unawaited(_refreshAndScheduleNext(token, generation));
    });
  }

  Future<void> _refreshAndScheduleNext(String token, int generation) async {
    try {
      await _refreshMerchantSilently(token, generation);
    } catch (error) {
      if (_isCurrentMerchantSession(token, generation)) {
        _log(
          'Falló el ciclo de refresco del comercio ($error). '
          'Se conserva el valor local hasta la próxima ventana.',
        );
      }
    } finally {
      _scheduleNextMerchantRefresh(token, generation);
    }
  }

  Future<void> _refreshMerchantSilently(String token, int generation) async {
    MerchantLookup? lastLookup;
    var attempts = 0;

    while (attempts < _merchantRefreshAttempts &&
        _isCurrentMerchantSession(token, generation)) {
      attempts++;
      lastLookup = await _authRepository.fetchCurrentMerchant(token: token);
      if (!_isCurrentMerchantSession(token, generation)) return;

      final refreshed = lastLookup.merchant;
      if (refreshed != null) {
        final current = _session;
        final updated = current?.copyWith(merchant: refreshed);
        if (updated != null) {
          await _persist(updated);
        } else {
          _merchantStore.replace(refreshed);
        }
        if (!_isCurrentMerchantSession(token, generation) || isClosed) return;
        final visible = state;
        if (visible is AuthSuccess) {
          emit(
            AuthSuccess(
              user: visible.user,
              message: visible.message,
              mustChangePassword: visible.mustChangePassword,
              merchant: refreshed,
            ),
          );
        }
        return;
      }

      if (!lastLookup.unavailable || attempts == _merchantRefreshAttempts) {
        break;
      }
      await _retryWait(_merchantRetryDelay * attempts);
    }

    if (!_isCurrentMerchantSession(token, generation)) return;
    if (lastLookup?.sessionExpired == true) {
      _log('No se pudo refrescar el comercio: sesión no autorizada.');
      await _forget(
        const AuthSessionExpired(
          message: 'Su sesión ha expirado. Vuelva a iniciar sesión.',
        ),
      );
      return;
    }
    final reason = lastLookup?.unavailable == true
        ? 'servicio no disponible tras $attempts intento(s)'
        : 'la cuenta no informó un comercio';
    _log(
      'No se pudo refrescar el comercio: $reason. '
      'Se conserva el valor local hasta la próxima ventana.',
    );
  }

  bool _isCurrentMerchantSession(String token, int generation) {
    final current = state;
    return !isClosed &&
        generation == _merchantRefreshGeneration &&
        _activeMerchantToken == token &&
        (current is! AuthSuccess || current.user?.token == token);
  }

  void _stopMerchantRefresh({required bool clearMerchant}) {
    _merchantRefreshGeneration++;
    _activeMerchantToken = null;
    _merchantRefreshTimer?.cancel();
    _merchantRefreshTimer = null;
    if (clearMerchant) _merchantStore.clear();
  }

  bool _isCurrentSession(int generation) =>
      !isClosed && generation == _sessionGeneration;

  Future<void> _persist(PersistedSession session) {
    _session = session;
    _merchantStore.replace(session.merchant);
    return _writeSession(() => _sessionStore.save(session), 'guardar');
  }

  Future<void> _writeSession(Future<void> Function() write, String action) {
    // Un guardado pendiente del token anterior debe terminar antes de borrarlo.
    _sessionWrites = _sessionWrites.then((_) async {
      try {
        await write();
      } catch (error) {
        _log('No se pudo $action la sesión ($error).');
      }
    });
    return _sessionWrites;
  }

  Future<void> _dropMemoryAndStorage() {
    _sessionGeneration++;
    _session = null;
    _productCatalogStore?.stop(clear: true);
    _stopMerchantRefresh(clearMerchant: true);
    return _writeSession(_sessionStore.clear, 'borrar');
  }

  Future<void> _forget(AuthState next) async {
    final cleared = _dropMemoryAndStorage();
    final generation = _sessionGeneration;
    await cleared;
    if (_isCurrentSession(generation)) emit(next);
  }

  AuthSuccess _successFrom(PersistedSession session, {String? message}) {
    return AuthSuccess(
      user: session.user,
      message: message,
      mustChangePassword: session.mustChangePassword,
      merchant: session.merchant,
    );
  }

  Future<void> logout() async {
    final token = _session?.user.token;
    await _authRepository.logout(token: token);
    await _forget(const AuthInitial());
  }

  /// Limpia un error de formulario. Si la sesión sigue guardada, la vuelve a
  /// mostrar; si no, deja la app sin sesión.
  void resetState() {
    final session = _session;
    if (session == null) {
      _productCatalogStore?.stop(clear: true);
      _stopMerchantRefresh(clearMerchant: true);
      emit(const AuthInitial());
      return;
    }
    _merchantStore.replace(session.merchant);
    emit(_successFrom(session));
    _startProductCatalog(session.user);
  }

  @override
  Future<void> close() {
    _authRepository.terminalStore?.removeListener(_terminalChanged);
    _productCatalogStore?.stop(clear: true);
    _stopMerchantRefresh(clearMerchant: true);
    return super.close();
  }
}
