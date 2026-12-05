import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solidaridad_app/core/config/api_config.dart';
import 'package:solidaridad_app/core/config/terminal_store.dart';
import 'package:solidaridad_app/core/constants/app_routes.dart';
import 'package:solidaridad_app/core/widgets/splash_screen.dart';
import 'package:solidaridad_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:solidaridad_app/features/auth/presentation/screens/login_screen.dart';
import 'package:solidaridad_app/main.dart';

void main() {
  ApiConfigResolution releaseDecision(String fromDefine) {
    return ApiConfig.resolve(
      fromDefine: fromDefine,
      releaseMode: true,
      isWeb: false,
      isAndroid: true,
    );
  }

  testWidgets('release sin servidor muestra el error y no abre el login', (
    tester,
  ) async {
    await startApp(releaseDecision(''));
    await tester.pump();

    expect(find.text(ApiConfig.releaseMissingUrlError), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('INGRESAR'), findsNothing);
    expect(find.text('ejemplo@gas.com'), findsNothing);
  });

  testWidgets('release con HTTP muestra el error y no abre el login', (
    tester,
  ) async {
    await startApp(releaseDecision('http://api.example/v1'));
    await tester.pump();

    expect(find.text(ApiConfig.releaseHttpError), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('INGRESAR'), findsNothing);
    expect(find.text('ejemplo@gas.com'), findsNothing);
  });

  testWidgets(
    'release con HTTPS inválido muestra el error y no abre el login',
    (tester) async {
      await startApp(releaseDecision('https://'));
      await tester.pump();

      expect(find.text(ApiConfig.releaseInvalidUrlError), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.text('INGRESAR'), findsNothing);
    },
  );

  testWidgets('con URL HTTPS y terminal VHQ el arranque sigue al splash', (
    tester,
  ) async {
    const vhq = MethodChannel('com.example.solidaridad_app/vhq');
    FlutterSecureStorage.setMockInitialValues({});
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(vhq, (call) async {
      expect(call.method, 'getTerminalId');
      return '05000042';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(vhq, null));

    await startApp(releaseDecision('https://api.example/v1'));
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(
      tester
          .element(find.byType(SplashScreen))
          .read<AuthCubit>()
          .installationId,
      '05000042',
    );
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('INGRESAR'), findsNothing);
    expect(find.text(ApiConfig.releaseMissingUrlError), findsNothing);
    expect(find.text(ApiConfig.releaseHttpError), findsNothing);
    expect(find.text(ApiConfig.releaseInvalidUrlError), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('la app difiere el cambio de terminal durante un cobro', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    const vhq = MethodChannel('com.example.solidaridad_app/vhq');
    final messenger = tester.binding.defaultBinaryMessenger;
    var vhqId = '05000042';
    messenger.setMockMethodCallHandler(vhq, (_) async => vhqId);
    addTearDown(() => messenger.setMockMethodCallHandler(vhq, null));

    await startApp(releaseDecision('https://api.example/v1'));
    await tester.pump();
    final context = tester.element(find.byType(SplashScreen));
    final terminal = context.read<TerminalStore>();
    final navigator = Navigator.of(context);
    navigator.pushNamed(AppRoutes.saleProcessing);
    await tester.pump();

    vhqId = '05000043';
    await terminal.refresh();
    expect(terminal.installationId, '05000042');
    expect(
      await const FlutterSecureStorage().read(key: 'vhq_terminal_id'),
      '05000043',
    );
    navigator.pushNamed(AppRoutes.batchClose);
    await tester.pump();
    expect(terminal.installationId, '05000043');

    vhqId = '05000044';
    await terminal.refresh();
    expect(terminal.installationId, '05000043');
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    await tester.pump();
    expect(terminal.installationId, '05000044');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
