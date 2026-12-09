import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_sheet_panel.dart';
import '../../../../psdk/psdk_card_reader.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../auth/presentation/widgets/user_menu_button.dart';
import '../../../sales/domain/sale_model.dart';
import '../../../sales/presentation/cubit/sales_cubit.dart';
import '../../../sales/presentation/widgets/waiting_for_card_content.dart';

class VoidWaitingForCardScreen extends StatefulWidget {
  const VoidWaitingForCardScreen({super.key, this.reader});

  final PsdkCardReader? reader;

  @override
  State<VoidWaitingForCardScreen> createState() =>
      _VoidWaitingForCardScreenState();
}

class _VoidWaitingForCardScreenState extends State<VoidWaitingForCardScreen> {
  late final PsdkCardReader _reader;
  bool _reading = false;
  bool _disposed = false;
  bool _started = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _reader = widget.reader ?? PsdkCardReader();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startReading();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_reader.cancel());
    super.dispose();
  }

  Future<void> _startReading() async {
    if (_reading) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! OperationModel) {
      _showError('Error: datos de operación no disponibles');
      return;
    }

    setState(() {
      _reading = true;
      _errorMessage = null;
    });
    try {
      final result = await _reader.readCard();
      if (!mounted || _disposed) return;
      switch (result) {
        case CardReadSuccess(:final data):
          await _submitVoid(args, data.pan, data.expiryYyMm);
        case CardReadFailure(:final message):
          _showError(message);
      }
    } finally {
      if (mounted && !_disposed) setState(() => _reading = false);
    }
  }

  Future<void> _submitVoid(
    OperationModel operation,
    String cardNumber,
    String expiryYyMm,
  ) async {
    final authCubit = context.read<AuthCubit>();
    final authState = authCubit.state;
    final user = authState is AuthSuccess ? authState.user : null;
    if (user == null) return;

    final result = await context.read<SalesCubit>().voidSale(
      token: user.token,
      transactionNumber: operation.id,
      cardNumber: cardNumber,
      expirationDate: expiryYyMm.isEmpty ? null : expiryYyMm,
    );
    if (!mounted || authCubit.state.user?.token != user.token) return;
    if (result.sessionExpired) {
      authCubit.logout();
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
      return;
    }
    Navigator.pushReplacementNamed(
      context,
      AppRoutes.voidStatus,
      arguments: result,
    );
  }

  void _showError(String message) {
    if (!mounted || _disposed) return;
    setState(() => _errorMessage = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primaryOrange,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _onBackPressed() => Navigator.maybePop(context);

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! OperationModel) {
      return Scaffold(
        appBar: const AppHeader(
          title: 'Anular venta',
          actions: [UserMenuButton(), SizedBox(width: 8)],
        ),
        bottomNavigationBar: const AppBottomNavBar(),
        body: const Center(
          child: Text('Error: datos de operación no disponibles'),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.primaryOrange,
      appBar: AppHeader(
        title: 'Anular venta ${args.id}',
        actions: const [UserMenuButton(), SizedBox(width: 8)],
      ),
      bottomNavigationBar: AppBottomNavBar(onBack: _onBackPressed),
      body: AppSheetPanel(
        child: WaitingForCardContent(
          errorMessage: _errorMessage,
          captureInstruction:
              'Deslizá la tarjeta usada en la venta por la banda magnética.',
          infoMessage:
              'La anulación requiere leer la banda magnética de la tarjeta usada en la venta.',
          onRetry: _errorMessage != null ? _startReading : null,
          onCancelOperation: _onBackPressed,
        ),
      ),
    );
  }
}
