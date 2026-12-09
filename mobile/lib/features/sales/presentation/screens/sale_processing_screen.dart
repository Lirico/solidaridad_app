import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/formatters/quantity_formatter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_sheet_panel.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../data/product_catalog_store.dart';
import '../../domain/sale_model.dart';
import '../cubit/sales_cubit.dart';
import '../cubit/sales_state.dart';

class SaleProcessingScreen extends StatefulWidget {
  const SaleProcessingScreen({super.key});

  @override
  State<SaleProcessingScreen> createState() => _SaleProcessingScreenState();
}

class _SaleProcessingScreenState extends State<SaleProcessingScreen> {
  bool _reviewHandoffStarted = false;
  bool _unconfirmedHandoffStarted = false;

  String _maskCardNumber(String cardNumber) {
    if (cardNumber.length < 4) return cardNumber;
    return '**** **** **** ${cardNumber.substring(cardNumber.length - 4)}';
  }

  /// Cantidad vendida con su unidad en singular/plural (ej: `1 unidad`,
  /// `5,5 m³`). Si el catálogo no está disponible, muestra solo la cantidad.
  String _quantityLabel(SalesState state) {
    ProductUnit? unit;
    final products = context.read<ProductCatalogStore>().current;
    if (products != null) {
      for (final product in products) {
        if (product.code == state.productCode) {
          unit = product.unit;
          break;
        }
      }
    }
    final String quantity = formatQuantityEsExact(state.amount);
    if (unit == null) return quantity;
    return '$quantity ${unit.labelFor(state.amount)}';
  }

  OperationModel _operationFromReview(SalesAwaitingAuthorization state) {
    final normalizedCard = state.cardNumber.replaceAll(' ', '');
    final hiddenCard = normalizedCard.length >= 4
        ? '•••• ${normalizedCard.substring(normalizedCard.length - 4)}'
        : '•••• ----';
    return OperationModel(
      id: state.operationNumber,
      productCode: state.productCode,
      productLabel: state.productLabel,
      amount: state.amount,
      cardNumber: hiddenCard,
      result: PaymentResult.underReview,
      authorizationStatus: SaleAuthorizationStatus.pending,
      pendingReason: PendingSaleReason.underReview,
      pollAfterSeconds: null,
      mayStartNewSale: state.mayStartNewSale,
      date: DateTime.now(),
      userMessage: state.message,
    );
  }

  @override
  Widget build(BuildContext context) {
    final salesState = context.watch<SalesCubit>().state;

    // Listen for completion and navigate away
    if (salesState is SalesCompleted) {
      // Use addPostFrameCallback to avoid building during build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final operation = OperationModel(
          id: salesState.operationNumber ?? 'OP-ERR',
          productCode: salesState.productCode,
          productLabel: salesState.productLabel,
          amount: salesState.amount,
          cardNumber: _maskCardNumber(salesState.cardNumber),
          result: salesState.result,
          date: DateTime.now(),
          userMessage: salesState.errorMessage,
          responseCode: salesState.responseCode,
          couponNumber: salesState.couponNumber,
          authorizationCode: salesState.authorizationCode,
        );
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.saleStatus,
          arguments: operation,
        );
      });
    }

    if (salesState is SalesAwaitingAuthorization &&
        salesState.pollingStopped &&
        salesState.pendingReason != PendingSaleReason.underReview &&
        !_unconfirmedHandoffStarted) {
      _unconfirmedHandoffStarted = true;
      final operation = OperationModel(
        id: salesState.operationNumber,
        productCode: salesState.productCode,
        productLabel: salesState.productLabel,
        amount: salesState.amount,
        cardNumber: _maskCardNumber(salesState.cardNumber),
        result: PaymentResult.pending,
        authorizationStatus: SaleAuthorizationStatus.pending,
        pendingReason: salesState.pendingReason,
        pollAfterSeconds: salesState.pollAfterSeconds,
        mayStartNewSale: salesState.mayStartNewSale,
        date: DateTime.now(),
        userMessage: salesState.message,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.saleStatus,
          arguments: operation,
        );
      });
    }

    if (salesState is SalesAwaitingAuthorization &&
        salesState.pendingReason == PendingSaleReason.underReview &&
        !_reviewHandoffStarted) {
      _reviewHandoffStarted = true;
      final operation = _operationFromReview(salesState);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.saleStatus,
          arguments: operation,
        );
      });
    }

    // Session expired (401): log out and return to login
    if (salesState is SalesSessionExpired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<AuthCubit>().logout();
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (route) => false,
        );
      });
    }

    final String productLabel = salesState.productLabel;
    final String cardNumber = salesState.cardNumber;

    return PopScope<void>(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.primaryOrange,
        appBar: const AppHeader(title: 'Procesando Transacción'),
        // Durante el procesamiento no se permite volver ni iniciar otra acción.
        bottomNavigationBar: const AppBottomNavBar(
          enabled: false,
          hideBack: true,
        ),
        body: AppSheetPanel(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 20, 32, 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Spinner animado grande
                const SizedBox(
                  width: 80,
                  height: 80,
                  child: CircularProgressIndicator(
                    strokeWidth: 5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primaryOrange,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Cantidad grande y visible (ej: 1 unidad / 5,5 m³)
                Text(
                  _quantityLabel(salesState),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryOrange,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  productLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20),

                // Datos de la tarjeta
                if (cardNumber.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.credit_card,
                        color: Colors.grey,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _maskCardNumber(cardNumber),
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                // Línea divisoria decorativa
                Container(height: 1, width: 60, color: Colors.grey.shade300),
                const SizedBox(height: 16),

                // Mensaje de advertencia
                const Text(
                  'Procesando Transacción...',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  salesState is SalesAwaitingAuthorization
                      ? salesState.message
                      : 'Estamos autorizando el pago.\n'
                            'Por favor, no cierre la aplicación.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
