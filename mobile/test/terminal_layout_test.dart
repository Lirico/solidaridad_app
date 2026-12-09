import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:solidaridad_app/core/theme/app_colors.dart';
import 'package:solidaridad_app/core/widgets/app_bottom_nav_bar.dart';
import 'package:solidaridad_app/core/widgets/app_header.dart';
import 'package:solidaridad_app/core/widgets/app_sheet_panel.dart';
import 'package:solidaridad_app/features/auth/data/auth_repository.dart';
import 'package:solidaridad_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:solidaridad_app/features/auth/presentation/screens/change_password_screen.dart';
import 'package:solidaridad_app/features/auth/presentation/screens/login_screen.dart';
import 'package:solidaridad_app/features/history/presentation/widgets/sale_detail_ticket.dart';
import 'package:solidaridad_app/features/sales/data/product_catalog_store.dart';
import 'package:solidaridad_app/features/sales/data/sales_repository.dart';
import 'package:solidaridad_app/features/sales/domain/receipt_defaults.dart';
import 'package:solidaridad_app/features/sales/domain/sale_model.dart';
import 'package:solidaridad_app/features/sales/presentation/cubit/sales_cubit.dart';
import 'package:solidaridad_app/features/sales/presentation/cubit/sales_state.dart';
import 'package:solidaridad_app/features/sales/presentation/screens/sale_processing_screen.dart';
import 'package:solidaridad_app/features/sales/presentation/widgets/sale_status_content.dart';
import 'package:solidaridad_app/features/sales/presentation/widgets/waiting_for_card_content.dart';

/// Cubit de test que permite fijar un estado sin pasar por la red.
class _FixedSalesCubit extends SalesCubit {
  _FixedSalesCubit() : super(salesRepository: SalesRepository());

  void force(SalesState state) => emit(state);
}

/// Catálogo de test con productos fijos, sin red ni timers.
class _StubCatalogStore extends ProductCatalogStore {
  _StubCatalogStore(this.products) : super(repository: SalesRepository());

  final List<ProductInfo> products;

  @override
  List<ProductInfo>? get current => products;
}

/// Monta el template real de las pantallas interactivas (AppBar compacto +
/// panel blanco a sangre completa + barra inferior) al tamaño del device usado
/// en QA (720x1440 px a densidad 2 → 360x720 dp).
Future<void> pumpAtTerminalSize(
  WidgetTester tester,
  Widget child, {
  ProductCatalogStore? catalogStore,
}) async {
  tester.view.physicalSize = const Size(720, 1440);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: ChangeNotifierProvider<ProductCatalogStore>.value(
        value:
            catalogStore ?? ProductCatalogStore(repository: SalesRepository()),
        child: child,
      ),
    ),
  );
  await tester.pump();
}

Widget _terminalScaffold({required String title, required Widget card}) {
  return Scaffold(
    backgroundColor: AppColors.primaryOrange,
    appBar: AppHeader(title: title),
    bottomNavigationBar: const AppBottomNavBar(),
    body: AppSheetPanel(
      child: Padding(padding: const EdgeInsets.all(24), child: card),
    ),
  );
}

OperationModel _operation() {
  return OperationModel(
    id: 'OP-001',
    productCode: 'GARRAFA_10',
    productLabel: 'Garrafa 10 kg',
    amount: 10.0,
    cardNumber: '**** **** **** 3456',
    result: PaymentResult.approved,
    date: DateTime(2026, 9, 2),
  );
}

void main() {
  testWidgets(
    'cabecera + tarjeta inferior: título y logo entran en 360 de ancho',
    (tester) async {
      await pumpAtTerminalSize(
        tester,
        Scaffold(
          appBar: AppHeader(title: 'Historial de Ventas'),
          body: const SizedBox.expand(),
        ),
      );

      expect(find.byType(AppHeader), findsOneWidget);
      expect(find.text('Historial de Ventas'), findsOneWidget);
    },
  );

  testWidgets('Procesando Transacción no desborda en 360x720', (tester) async {
    final salesCubit = _FixedSalesCubit()
      ..force(
        const SalesProcessing(
          productCode: 'GARRAFA_10',
          productLabel: 'Garrafa 10 kg',
          amount: 1500.0,
          cardNumber: '1234 5678 9012 3456',
          cvv: '123',
          expirationDate: '1229',
          history: [],
        ),
      );

    await pumpAtTerminalSize(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<SalesCubit>.value(value: salesCubit),
          BlocProvider<AuthCubit>.value(
            value: AuthCubit(authRepository: AuthRepository()),
          ),
        ],
        child: const SaleProcessingScreen(),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Procesando Transacción...'), findsOneWidget);
    expect(find.text('Dejar de esperar'), findsNothing);
    expect(find.byIcon(Icons.person_outline), findsNothing);
    final popScope = find.byWidgetPredicate(
      (widget) => widget is PopScope<void>,
    );
    expect(popScope, findsOneWidget);
    expect(tester.widget<PopScope<void>>(popScope).canPop, isFalse);
  });

  testWidgets('Procesando Transacción muestra 1 unidad en singular', (
    tester,
  ) async {
    final salesCubit = _FixedSalesCubit()
      ..force(
        const SalesProcessing(
          productCode: 'GARRAFA_10',
          productLabel: 'Garrafa 10 kg',
          amount: 1.0,
          cardNumber: '1234 5678 9012 3456',
          cvv: '123',
          expirationDate: '1229',
          history: [],
        ),
      );

    await pumpAtTerminalSize(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<SalesCubit>.value(value: salesCubit),
          BlocProvider<AuthCubit>.value(
            value: AuthCubit(authRepository: AuthRepository()),
          ),
        ],
        child: const SaleProcessingScreen(),
      ),
      catalogStore: _StubCatalogStore([
        const ProductInfo(
          code: 'GARRAFA_10',
          label: 'Garrafa 10 kg',
          unit: ProductUnit(singular: 'unidad', plural: 'unidades'),
        ),
      ]),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('1 unidad'), findsOneWidget);
  });

  testWidgets('Procesando Transacción muestra plural cuando es más de una unidad', (
    tester,
  ) async {
    final salesCubit = _FixedSalesCubit()
      ..force(
        const SalesProcessing(
          productCode: 'GARRAFA_10',
          productLabel: 'Garrafa 10 kg',
          amount: 2.0,
          cardNumber: '1234 5678 9012 3456',
          cvv: '123',
          expirationDate: '1229',
          history: [],
        ),
      );

    await pumpAtTerminalSize(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<SalesCubit>.value(value: salesCubit),
          BlocProvider<AuthCubit>.value(
            value: AuthCubit(authRepository: AuthRepository()),
          ),
        ],
        child: const SaleProcessingScreen(),
      ),
      catalogStore: _StubCatalogStore([
        const ProductInfo(
          code: 'GARRAFA_10',
          label: 'Garrafa 10 kg',
          unit: ProductUnit(singular: 'unidad', plural: 'unidades'),
        ),
      ]),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('2 unidades'), findsOneWidget);
  });

  testWidgets('Procesando Transacción muestra la cantidad exacta del granel', (
    tester,
  ) async {
    final salesCubit = _FixedSalesCubit()
      ..force(
        const SalesProcessing(
          productCode: 'GRANEL',
          productLabel: 'Gas natural por red',
          amount: 1.5,
          cardNumber: '1234 5678 9012 3456',
          cvv: '123',
          expirationDate: '1229',
          history: [],
        ),
      );

    await pumpAtTerminalSize(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<SalesCubit>.value(value: salesCubit),
          BlocProvider<AuthCubit>.value(
            value: AuthCubit(authRepository: AuthRepository()),
          ),
        ],
        child: const SaleProcessingScreen(),
      ),
      catalogStore: _StubCatalogStore([
        const ProductInfo(
          code: 'GRANEL',
          label: 'Gas natural por red',
          unit: ProductUnit(singular: 'm³', plural: 'm³'),
        ),
      ]),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('1,5 m³'), findsOneWidget);
  });

  testWidgets('el mensaje pendiente entra e indica consultar el historial', (
    tester,
  ) async {
    await pumpAtTerminalSize(
      tester,
      _terminalScaffold(
        title: 'Resultado de la Descarga',
        card: SaleStatusContent(
          result: PaymentResult.pending,
          statusColor: Colors.orange,
          statusIcon: Icons.hourglass_top,
          statusTitle: 'Transacción en Proceso',
          statusSubtitle: SalesCubit.unconfirmedSaleMessage,
          operation: OperationModel(
            id: 'OP-001',
            productCode: 'GARRAFA_10',
            productLabel: 'Garrafa 10 kg',
            amount: 10,
            cardNumber: '**** **** **** 3456',
            result: PaymentResult.pending,
            date: DateTime(2026, 11, 10),
          ),
          finalizeLabel: 'NUEVA VENTA',
          onFinalize: () {},
        ),
      ),
    );

    expect(
      find.textContaining('consultar su resultado en el historial'),
      findsOneWidget,
    );
    expect(find.text('NUEVA VENTA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Resultado de la Descarga no desborda en 360x720', (
    tester,
  ) async {
    await pumpAtTerminalSize(
      tester,
      _terminalScaffold(
        title: 'Resultado de la Descarga',
        card: SaleStatusContent(
          result: PaymentResult.approved,
          statusColor: const Color(0xFF2ECC71),
          statusIcon: Icons.check_circle_outline,
          statusTitle: '¡Transacción Aprobada!',
          statusSubtitle: 'La descarga fue autorizada correctamente.',
          operation: _operation(),
          onFinalize: () {},
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('FINALIZAR'), findsOneWidget);
  });

  testWidgets('Resultado de la Anulación no desborda en 360x720', (
    tester,
  ) async {
    await pumpAtTerminalSize(
      tester,
      _terminalScaffold(
        title: 'Resultado de la Anulación',
        card: SaleStatusContent(
          result: PaymentResult.voided,
          statusColor: Colors.grey,
          statusIcon: Icons.undo,
          statusTitle: '¡Anulación Aprobada!',
          statusSubtitle: 'Anulación aprobada',
          onFinalize: () {},
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('FINALIZAR'), findsOneWidget);
  });

  testWidgets('AppHeader define una cabecera de 64dp', (tester) async {
    const header = AppHeader(title: 'Nueva Operación');
    expect(header.preferredSize.height, 64);
  });

  testWidgets('Actualizar Contraseña: cabecera 64dp y sin solape en 360x720', (
    tester,
  ) async {
    await pumpAtTerminalSize(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(
            value: AuthCubit(authRepository: AuthRepository()),
          ),
        ],
        child: const ChangePasswordScreen(),
      ),
    );

    final header = tester.widget<AppHeader>(find.byType(AppHeader));
    expect(header.preferredSize.height, 64);
    expect(tester.takeException(), isNull);
    expect(find.text('CONFIRMAR CAMBIO'), findsOneWidget);
  });

  testWidgets('Esperando tarjeta no desborda la fila Cambiar en 360x720', (
    tester,
  ) async {
    await pumpAtTerminalSize(
      tester,
      Scaffold(
        backgroundColor: AppColors.primaryOrange,
        appBar: const AppHeader(title: 'Nueva Operación'),
        bottomNavigationBar: const AppBottomNavBar(),
        body: AppSheetPanel(
          child: WaitingForCardContent(onChangePaymentMode: () {}),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Cambiar'), findsOneWidget);
    expect(find.text('Acercar, insertar o deslizar'), findsOneWidget);
  });

  testWidgets(
    'Detalle de comprobante no desborda un mensaje largo en 360x720',
    (tester) async {
      await pumpAtTerminalSize(
        tester,
        Scaffold(
          backgroundColor: AppColors.primaryOrange,
          appBar: const AppHeader(title: 'Detalle de Comprobante'),
          bottomNavigationBar: const AppBottomNavBar(),
          body: AppSheetPanel(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                child: SaleDetailTicket(
                  defaults: const ReceiptDefaults(
                    terminalId: '05000042',
                    issuerName: 'Solidaridad',
                    establishmentName: 'COMERCIO REAL',
                    establishmentAddress: 'Alem 100, Tolhuin',
                    establishmentCuit: '30-71234567-8',
                    establishmentCode: '014114',
                    couponNumber: '00000042',
                    batchNumber: '',
                    authorizationCode: 'A99881',
                    currency: 'ARS',
                    installments: '1',
                    installmentPlan: 'Contado',
                    originalChargeNumber: '00000000',
                  ),
                  operation: OperationModel(
                    id: 'OP-260716-00000007',
                    productCode: 'GARRAFA_10',
                    productLabel: 'Garrafa 10 kg',
                    amount: 10,
                    cardNumber: '**** **** **** 3456',
                    result: PaymentResult.declined,
                    date: DateTime(2026, 9, 2),
                    userMessage:
                        'No fue posible confirmar el resultado. Verifique la '
                        'operación con casa central ante un posible cobro '
                        'duplicado.',
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.textContaining('casa central'), findsOneWidget);
    },
  );

  testWidgets('Login: logo SOLIDARIDAD agrandado no desborda en 360x720', (
    tester,
  ) async {
    await pumpAtTerminalSize(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(
            value: AuthCubit(authRepository: AuthRepository()),
          ),
        ],
        child: const LoginScreen(),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Ingresar a su Cuenta'), findsOneWidget);
  });
}
