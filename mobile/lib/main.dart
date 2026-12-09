import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import 'core/config/api_config.dart';
import 'core/config/terminal_store.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_routes.dart';
import 'features/sales/data/product_catalog_store.dart';
import 'features/sales/data/sales_repository.dart';
import 'features/sales/presentation/cubit/sales_cubit.dart';
import 'features/balance/data/balance_repository.dart';
import 'features/balance/presentation/cubit/balance_cubit.dart';
import 'features/batch_close/data/batch_close_repository.dart';
import 'features/batch_close/presentation/cubit/batch_close_cubit.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/secure_session_store.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/widgets/session_expiry_redirect.dart';

import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'features/auth/presentation/screens/change_password_screen.dart';
import 'features/sales/presentation/screens/sale_form_screen.dart';
import 'features/sales/presentation/screens/sale_processing_screen.dart';
import 'features/sales/presentation/screens/sale_status_screen.dart';
import 'features/sales/presentation/screens/sale_select_new_operation_screen.dart';
import 'features/sales/presentation/screens/sale_manual_card_screen.dart';
import 'features/sales/presentation/screens/sale_waiting_for_card_screen.dart';
import 'features/balance/presentation/screens/balance_capture_mode_screen.dart';
import 'features/balance/presentation/screens/balance_manual_card_screen.dart';
import 'features/balance/presentation/screens/balance_waiting_for_card_screen.dart';
import 'features/balance/presentation/screens/balance_review_screen.dart';
import 'features/balance/presentation/screens/balance_processing_screen.dart';
import 'features/balance/presentation/screens/balance_status_screen.dart';
import 'features/batch_close/presentation/screens/batch_close_screen.dart';
import 'features/history/presentation/screens/sales_history_screen.dart';
import 'features/history/presentation/screens/sale_detail_screen.dart';
import 'features/history/presentation/screens/void_card_screen.dart';
import 'features/history/presentation/screens/void_capture_mode_screen.dart';
import 'features/history/presentation/screens/void_waiting_for_card_screen.dart';
import 'features/history/presentation/screens/void_result_screen.dart';
import 'core/widgets/loading_screen.dart';
import 'core/widgets/splash_screen.dart';

Future<void> main() {
  WidgetsFlutterBinding.ensureInitialized();
  return startApp(ApiConfig.resolution);
}

Future<void> startApp(ApiConfigResolution config) async {
  final configError = config.error;
  if (configError != null) {
    runApp(MisconfiguredApp(message: configError));
    return;
  }

  final terminalStore = TerminalStore();
  await terminalStore.initialize();
  runApp(
    ChangeNotifierProvider(
      create: (_) => terminalStore..startMonitoring(),
      child: const _TerminalConfiguredApp(),
    ),
  );
}

class _TerminalConfiguredApp extends StatelessWidget {
  const _TerminalConfiguredApp();

  @override
  Widget build(BuildContext context) {
    final error = context.select((TerminalStore store) => store.error);
    if (error != null) return MisconfiguredApp(message: error);
    return _buildConfiguredApp(context.read<TerminalStore>());
  }
}

Widget _buildConfiguredApp(TerminalStore terminalStore) {
  final salesRepository = SalesRepository();
  final productCatalogStore = ProductCatalogStore(repository: salesRepository);
  final balanceRepository = BalanceRepository();
  final batchCloseRepository = BatchCloseRepository(
    productCatalogStore: productCatalogStore,
  );
  final authRepository = AuthRepository(terminalStore: terminalStore);

  return ChangeNotifierProvider<ProductCatalogStore>.value(
    value: productCatalogStore,
    child: MultiBlocProvider(
      providers: [
        BlocProvider<SalesCubit>(
          create: (context) => SalesCubit(salesRepository: salesRepository),
        ),
        BlocProvider<BalanceCubit>(
          create: (context) => BalanceCubit(repository: balanceRepository),
        ),
        BlocProvider<BatchCloseCubit>(
          create: (context) =>
              BatchCloseCubit(repository: batchCloseRepository),
        ),
        BlocProvider<AuthCubit>(
          create: (context) => AuthCubit(
            authRepository: authRepository,
            productCatalogStore: productCatalogStore,
            sessionStore: SecureSessionStore(),
          ),
        ),
      ],
      child: MyApp(terminalStore: terminalStore),
    ),
  );
}

class MisconfiguredApp extends StatelessWidget {
  const MisconfiguredApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GAS Terminal',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: appTheme.textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final _navigatorKey = GlobalKey<NavigatorState>();

enum _TerminalOperation { sale, balance, voidSale, batchClose }

class _TerminalUpdateObserver extends NavigatorObserver {
  _TerminalUpdateObserver(this._terminalStore);

  static const _operationRoutes = {
    AppRoutes.saleManualCard: _TerminalOperation.sale,
    AppRoutes.saleWaitingForCard: _TerminalOperation.sale,
    AppRoutes.saleProcessing: _TerminalOperation.sale,
    AppRoutes.saleStatus: _TerminalOperation.sale,
    AppRoutes.balanceManualCard: _TerminalOperation.balance,
    AppRoutes.balanceWaitingForCard: _TerminalOperation.balance,
    AppRoutes.balanceReview: _TerminalOperation.balance,
    AppRoutes.balanceProcessing: _TerminalOperation.balance,
    AppRoutes.balanceStatus: _TerminalOperation.balance,
    AppRoutes.voidCard: _TerminalOperation.voidSale,
    AppRoutes.voidStatus: _TerminalOperation.voidSale,
    AppRoutes.batchClose: _TerminalOperation.batchClose,
  };

  final TerminalStore _terminalStore;
  _TerminalOperation? _operation;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    final name = topRoute.settings.name;
    if (name == null) return; // Un diálogo conserva el estado de su pantalla.
    final previous = _operation;
    final operation = _operationRoutes[name];
    _operation = operation;
    if (operation != null && (previous == null || previous == operation)) {
      _terminalStore.deferUpdates(true);
      return;
    }
    // El cambio puede redirigir al login. Esperamos a que el Navigator termine.
    scheduleMicrotask(() {
      if (_operation != operation) return;
      _terminalStore.deferUpdates(false);
      if (operation != null) _terminalStore.deferUpdates(true);
    });
  }
}

class MyApp extends StatelessWidget {
  MyApp({super.key, required TerminalStore terminalStore})
    : _terminalUpdateObserver = _TerminalUpdateObserver(terminalStore);

  final NavigatorObserver _terminalUpdateObserver;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      navigatorObservers: [_terminalUpdateObserver],
      title: 'GAS Terminal',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      builder: (context, child) {
        return SessionExpiryRedirect(
          navigatorKey: _navigatorKey,
          onTerminalChanged: () {
            context.read<SalesCubit>().resetSale();
            context.read<BalanceCubit>().reset();
            context.read<BatchCloseCubit>().reset();
          },
          child: child ?? const SizedBox.shrink(),
        );
      },
      initialRoute: AppRoutes.splash,
      routes: {
        AppRoutes.login: (context) => const LoginScreen(),
        AppRoutes.register: (context) => const RegisterScreen(),
        AppRoutes.changePassword: (context) => const ChangePasswordScreen(),
        AppRoutes.saleForm: (context) => const SaleFormScreen(),
        AppRoutes.saleProcessing: (context) => const SaleProcessingScreen(),
        AppRoutes.saleStatus: (context) => const SaleStatusScreen(),
        AppRoutes.saleSelectNewOperation: (context) =>
            const SelectNewOperationScreen(),
        AppRoutes.saleManualCard: (context) => const SaleManualCardScreen(),
        AppRoutes.saleWaitingForCard: (context) => const WaitingForCardScreen(),
        AppRoutes.balanceCaptureMode: (context) =>
            const BalanceCaptureModeScreen(),
        AppRoutes.balanceManualCard: (context) =>
            const BalanceManualCardScreen(),
        AppRoutes.balanceWaitingForCard: (context) =>
            const BalanceWaitingForCardScreen(),
        AppRoutes.balanceReview: (context) => const BalanceReviewScreen(),
        AppRoutes.balanceProcessing: (context) =>
            const BalanceProcessingScreen(),
        AppRoutes.balanceStatus: (context) => const BalanceStatusScreen(),
        AppRoutes.batchClose: (context) => const BatchCloseScreen(),
        AppRoutes.salesHistory: (context) => const SalesHistoryScreen(),
        AppRoutes.saleDetail: (context) => const SaleDetailScreen(),
        AppRoutes.voidCard: (context) => const VoidCardScreen(),
        AppRoutes.voidCaptureMode: (context) => const VoidCaptureModeScreen(),
        AppRoutes.voidWaitingForCard: (context) =>
            const VoidWaitingForCardScreen(),
        AppRoutes.voidStatus: (context) => const VoidResultScreen(),
        AppRoutes.splash: (context) => const SplashScreen(),
        AppRoutes.loading: (context) => const LoadingScreen(),
      },
    );
  }
}
