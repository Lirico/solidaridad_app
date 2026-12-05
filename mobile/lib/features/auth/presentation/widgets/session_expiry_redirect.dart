import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_routes.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

/// Vuelve al login cuando el token vence o cambia la instalación activa.
class SessionExpiryRedirect extends StatelessWidget {
  const SessionExpiryRedirect({
    super.key,
    required this.navigatorKey,
    required this.child,
    this.onTerminalChanged,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  final VoidCallback? onTerminalChanged;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          current is AuthTerminalChanged ||
          (current is AuthSessionExpired && previous is! AuthSessionExpired),
      listener: (context, state) {
        final navigator = navigatorKey.currentState;
        if (navigator == null) return;
        if (state is AuthTerminalChanged) {
          onTerminalChanged?.call();
          if (!state.requiresLogin) return;
        }
        navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
        if (state is AuthTerminalChanged) {
          ScaffoldMessenger.maybeOf(
            navigator.context,
          )?.showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      child: child,
    );
  }
}
