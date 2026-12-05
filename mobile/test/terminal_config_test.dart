import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solidaridad_app/core/config/terminal_config.dart';
import 'package:solidaridad_app/core/config/terminal_store.dart';
import 'package:solidaridad_app/core/constants/app_routes.dart';
import 'package:solidaridad_app/features/auth/data/auth_repository.dart';
import 'package:solidaridad_app/features/auth/data/session_store.dart';
import 'package:solidaridad_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:solidaridad_app/features/auth/presentation/cubit/auth_state.dart';
import 'package:solidaridad_app/features/auth/presentation/widgets/session_expiry_redirect.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const vhq = MethodChannel('com.example.solidaridad_app/vhq');

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  tearDown(() => messenger.setMockMethodCallHandler(vhq, null));

  Future<TerminalStore> initialize({
    bool releaseMode = true,
    String fromDefine = '',
  }) async {
    final store = TerminalStore(
      releaseMode: releaseMode,
      fromDefine: fromDefine,
    );
    addTearDown(store.dispose);
    await store.initialize();
    return store;
  }

  test('prioriza VHQ y conserva los ceros iniciales', () async {
    messenger.setMockMethodCallHandler(vhq, (_) async => ' 05000042 ');

    final store = await initialize(fromDefine: 'TERM01A');
    expect(store.installationId, '05000042');
  });

  test('si VHQ no está disponible usa el ID explícito', () async {
    messenger.setMockMethodCallHandler(vhq, (_) async {
      throw PlatformException(code: 'UNAVAILABLE');
    });

    final store = await initialize(fromDefine: 'TERM01A');
    expect(store.installationId, 'TERM01A');
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
  });

  test(
    'un parámetro vacío habilita el terminal demo solo en laboratorio',
    () async {
      messenger.setMockMethodCallHandler(vhq, (_) async => ' ');

      final lab = await initialize(releaseMode: false);
      final release = await initialize();
      expect(lab.installationId, TerminalConfig.labInstallationId);
      expect(release.error, TerminalConfig.missingIdMessage);

      messenger.setMockMethodCallHandler(vhq, (_) async => '05000042');
      await release.refresh();
      expect(release.installationId, '05000042');
      expect(release.error, isNull);
    },
  );

  test(
    'un ID VHQ demasiado largo se rechaza incluso si hay alternativa',
    () async {
      messenger.setMockMethodCallHandler(vhq, (_) async => '050000421');

      final store = await initialize(releaseMode: false, fromDefine: 'TERM01A');
      expect(store.error, TerminalConfig.invalidIdMessage);
    },
  );

  test('conserva el último ID válido al fallar VHQ y tras reiniciar', () async {
    var vhqId = '05000042';
    messenger.setMockMethodCallHandler(vhq, (_) async => vhqId);
    final store = await initialize();

    vhqId = '05000043';
    await store.refresh();
    expect(store.installationId, '05000043');
    vhqId = 'ID-DEMASIADO-LARGO';
    await store.refresh();
    expect(store.installationId, '05000043');

    messenger.setMockMethodCallHandler(vhq, (_) async {
      throw PlatformException(code: 'UNAVAILABLE');
    });
    final restarted = await initialize(fromDefine: 'TERM01A');
    expect(restarted.installationId, '05000043');
  });

  testWidgets('consulta cada 15 minutos y al volver al primer plano', (
    tester,
  ) async {
    final lifecycle = tester.binding;
    lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var vhqId = '05000042';
    var reads = 0;
    messenger.setMockMethodCallHandler(vhq, (_) async {
      reads++;
      return vhqId;
    });
    final store = TerminalStore();
    try {
      await store.initialize();
      store.startMonitoring();
      await tester.pump(const Duration(minutes: 14, seconds: 59));
      expect(reads, 1);
      vhqId = '05000043';
      await tester.pump(const Duration(seconds: 1));
      expect(store.installationId, '05000043');

      vhqId = '05000044';
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(store.installationId, '05000044');
      expect(reads, 3);
    } finally {
      store.dispose();
    }
  });

  test(
    'un login pendiente con el ID anterior no restaura esa sesión',
    () async {
      var vhqId = '05000042';
      messenger.setMockMethodCallHandler(vhq, (_) async => vhqId);
      final store = await initialize();
      final pendingLogin = Completer<http.Response>();
      final firstRequest = Completer<void>();
      final postedIds = <Object?>[];
      final client = MockClient((request) async {
        postedIds.add(jsonDecode(request.body)['installation_id']);
        if (postedIds.length == 1) {
          firstRequest.complete();
          return pendingLogin.future;
        }
        return http.Response('{"token":"new-token"}', 200);
      });
      final sessionStore = MemorySessionStore();
      final auth = AuthCubit(
        authRepository: AuthRepository(
          terminalStore: store,
          httpClient: client,
        ),
        sessionStore: sessionStore,
      );
      addTearDown(auth.close);

      final login = auth.login(usernameOrEmail: 'ana', password: 'clave');
      await firstRequest.future;
      vhqId = '05000043';
      await store.refresh();
      pendingLogin.complete(http.Response('{"token":"old-token"}', 200));
      await login;

      expect(auth.state, isA<AuthTerminalChanged>());
      expect(await sessionStore.read(), isNull);
      await auth.login(usernameOrEmail: 'ana', password: 'clave');
      expect(postedIds, ['05000042', '05000043']);
      expect((await sessionStore.read())?.user.token, 'new-token');
    },
  );

  testWidgets('un cambio de ID activo borra la sesión y vuelve al login', (
    tester,
  ) async {
    var vhqId = '05000042';
    messenger.setMockMethodCallHandler(vhq, (_) async => vhqId);
    final store = await initialize();
    final sessions = MemorySessionStore();
    final auth = AuthCubit(
      authRepository: AuthRepository(
        terminalStore: store,
        httpClient: MockClient(
          (_) async => http.Response('{"token":"tok"}', 200),
        ),
      ),
      sessionStore: sessions,
    );
    final navigatorKey = GlobalKey<NavigatorState>();
    try {
      await auth.login(usernameOrEmail: 'ana', password: 'clave');
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            builder: (context, child) => SessionExpiryRedirect(
              navigatorKey: navigatorKey,
              child: child!,
            ),
            home: const Scaffold(body: Text('VENTA')),
            routes: {
              AppRoutes.login: (_) => const Scaffold(body: Text('LOGIN')),
            },
          ),
        ),
      );

      vhqId = '05000043';
      await store.refresh();
      await tester.pumpAndSettle();

      expect(find.text('VENTA'), findsNothing);
      expect(find.text('LOGIN'), findsOneWidget);
      expect(
        find.text('Cambió el ID de terminal. Volvé a iniciar sesión.'),
        findsOneWidget,
      );
      expect(await sessions.read(), isNull);
    } finally {
      await auth.close();
    }
  });
}
