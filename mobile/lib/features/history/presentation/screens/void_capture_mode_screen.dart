import 'package:flutter/material.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_sheet_panel.dart';
import '../../../auth/presentation/widgets/user_menu_button.dart';
import '../../../sales/domain/sale_model.dart';
import '../../../sales/presentation/widgets/payment_option_card.dart';

class VoidCaptureModeScreen extends StatelessWidget {
  const VoidCaptureModeScreen({super.key});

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
      appBar: const AppHeader(
        title: 'Anular venta',
        actions: [UserMenuButton(), SizedBox(width: 8)],
      ),
      bottomNavigationBar: const AppBottomNavBar(),
      body: AppSheetPanel(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Elegí cómo leer la tarjeta de la venta ${args.id}.',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              PaymentOptionCard(
                icon: Icons.credit_card,
                title: 'Lectura de banda',
                subtitle: 'Deslizá la tarjeta usada en la venta',
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.voidWaitingForCard,
                  arguments: args,
                ),
              ),
              const SizedBox(height: 12),
              PaymentOptionCard(
                icon: Icons.grid_view_rounded,
                title: 'Ingreso manual',
                subtitle: 'Ingresá los datos de la tarjeta',
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.voidCard,
                  arguments: args,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
