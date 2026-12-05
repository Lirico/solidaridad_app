import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/formatters/amount_formatter.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_sheet_panel.dart';
import '../../../../core/widgets/load_error_notice.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../auth/presentation/widgets/user_menu_button.dart';
import '../../../sales/data/sales_repository.dart';
import '../../../sales/domain/sale_model.dart';
import '../../../sales/presentation/cubit/sales_cubit.dart';
import '../../../sales/presentation/cubit/sales_state.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  int _offset = 0;
  static const int _limit = 20;
  bool _loadingMore = false;
  String? _pageError;

  @override
  void initState() {
    super.initState();
    _loadInitialHistory();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _loadInitialHistory() {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthSuccess && authState.user != null) {
      context.read<SalesCubit>().loadHistory(
        token: authState.user!.token,
        limit: _limit,
        offset: 0,
      );
    }
  }

  void _onScroll() {
    if (_pageError != null || _loadingMore) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthSuccess || authState.user == null) return;
    if (_loadingMore) return;
    final token = authState.user!.token;

    setState(() {
      _loadingMore = true;
      _pageError = null;
    });
    final newOffset = _offset + _limit;
    try {
      final items = await context
          .read<SalesCubit>()
          .salesRepository
          .fetchHistory(token: token, limit: _limit, offset: newOffset);

      if (!mounted || context.read<AuthCubit>().state.user?.token != token) {
        return;
      }
      if (items.isNotEmpty) {
        setState(() => _offset = newOffset);
        context.read<SalesCubit>().appendHistory(items);
      }
    } on SessionExpiredException {
      if (!mounted || context.read<AuthCubit>().state.user?.token != token) {
        return;
      }
      context.read<AuthCubit>().logout();
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        (route) => false,
      );
    } on DataLoadException catch (error) {
      if (!mounted) return;
      setState(() => _pageError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _pageError = 'Ocurrió un error inesperado. Reintente.');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryOrange,
      appBar: const AppHeader(
        title: 'Historial de Ventas',
        actions: [UserMenuButton(), SizedBox(width: 8)],
      ),
      bottomNavigationBar: const AppBottomNavBar(),
      body: AppSheetPanel(
        child: BlocListener<SalesCubit, SalesState>(
          listener: (context, state) {
            if (state is SalesSessionExpired) {
              context.read<AuthCubit>().logout();
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (route) => false,
              );
            }
          },
          child: _buildBody(context),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return BlocBuilder<SalesCubit, SalesState>(
      builder: (context, state) {
        if (state is SalesLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is SalesHistoryLoadFailed) {
          return Center(
            child: LoadErrorNotice(
              message: state.message,
              onRetry: _loadInitialHistory,
            ),
          );
        }

        final history = state.history;

        if (history.isEmpty) {
          return const Center(
            child: Text(
              'No hay transacciones registradas.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        final showFooter = _loadingMore || _pageError != null;

        return ListView.builder(
          controller: _scrollController,
          itemCount: history.length + (showFooter ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == history.length) {
              if (_pageError != null) {
                return LoadErrorNotice(
                  message: _pageError!,
                  onRetry: _loadMore,
                );
              }
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final operation = history[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: Icon(
                  operation.result == PaymentResult.approved
                      ? Icons.check_circle
                      : operation.result == PaymentResult.voided
                      ? Icons.undo
                      : operation.result == PaymentResult.pending ||
                            operation.result == PaymentResult.underReview
                      ? Icons.hourglass_top
                      : operation.result == PaymentResult.connectionError
                      ? Icons.wifi_off
                      : Icons.error,
                  color: operation.result == PaymentResult.approved
                      ? Colors.green
                      : operation.result == PaymentResult.voided
                      ? Colors.grey
                      : operation.result == PaymentResult.pending ||
                            operation.result == PaymentResult.underReview
                      ? Colors.orange
                      : operation.result == PaymentResult.connectionError
                      ? Colors.orange
                      : Colors.red,
                  size: 32,
                ),
                title: Text(
                  '${operation.productLabel} — ${formatAmount(operation.amount)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                subtitle: Text('${operation.cardNumber} \n${operation.id}'),
                trailing: Text(
                  '${operation.date.hour.toString().padLeft(2, '0')}:${operation.date.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: Colors.grey),
                ),
                isThreeLine: true,
                onTap: () {
                  if (operation.isPending) {
                    final authState = context.read<AuthCubit>().state;
                    if (authState is AuthSuccess && authState.user != null) {
                      context.read<SalesCubit>().resumePendingSale(
                        token: authState.user!.token,
                        operation: operation,
                      );
                      Navigator.pushNamed(context, AppRoutes.saleProcessing);
                    }
                    return;
                  }
                  Navigator.pushNamed(
                    context,
                    AppRoutes.saleDetail,
                    arguments: operation,
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
