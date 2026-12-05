import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/batch_close_repository.dart';
import '../../domain/batch_close_model.dart';
import 'batch_close_state.dart';

/// Arma y cierra el lote administrativo actual.
class BatchCloseCubit extends Cubit<BatchCloseState> {
  /// Etiqueta del lote activo: el corte real queda identificado por la API.
  static const String currentBatchNumber = 'ACTUAL';

  final BatchCloseRepository repository;
  int _resetGeneration = 0;

  BatchCloseCubit({required this.repository})
    : super(const BatchCloseInitial());

  /// Carga las ventas del lote actual y arma el resumen.
  Future<void> loadCurrentBatch({required String token}) async {
    final generation = _resetGeneration;
    emit(const BatchCloseLoading());

    final BatchCloseLoadResult result = await repository.loadOperations(
      token: token,
    );
    if (isClosed || generation != _resetGeneration) return;

    if (result.sessionExpired) {
      emit(const BatchCloseSessionExpired());
      return;
    }

    if (result.connectionError) {
      emit(
        BatchCloseFailed(
          message:
              result.errorMessage ?? 'No se pudo obtener el resumen del lote.',
          connectionError: true,
        ),
      );
      return;
    }

    try {
      emit(
        BatchCloseLoaded(
          summary: BatchSummary.fromOperations(
            operations: result.operations,
            products: result.products,
            batchNumber: currentBatchNumber,
            isPartial: result.isPartial,
          ),
        ),
      );
    } on StateError {
      emit(
        const BatchCloseFailed(
          message:
              'El catálogo de productos no coincide con las operaciones del lote.',
        ),
      );
    }
  }

  /// Cierra el lote actual. La misma clave se conserva para reintentar una
  /// respuesta ambigua sin crear otro corte.
  Future<void> closeCurrentBatch({
    required String token,
    required String idempotencyKey,
  }) async {
    final BatchCloseState current = state;
    final BatchSummary? summary = switch (current) {
      BatchCloseLoaded(:final summary) => summary,
      BatchCloseCloseFailed(:final summary) => summary,
      _ => null,
    };
    if (summary == null) return;

    final closing = BatchCloseClosing(summary: summary);
    emit(closing);
    final BatchCloseSubmitResult result = await repository.closeCurrentBatch(
      token: token,
      idempotencyKey: idempotencyKey,
    );
    if (isClosed || !identical(state, closing)) return;
    if (result.sessionExpired) {
      emit(const BatchCloseSessionExpired());
      return;
    }
    if (result.connectionError || result.rejected) {
      emit(
        BatchCloseCloseFailed(
          summary: summary,
          message: result.errorMessage ?? 'No se pudo cerrar el lote.',
        ),
      );
      return;
    }
    final int? batchCloseId = result.batchCloseId;
    final DateTime? closedAt = result.closedAt;
    if (batchCloseId == null || closedAt == null) {
      emit(
        BatchCloseCloseFailed(
          summary: summary,
          message: 'La respuesta del cierre no incluyó su fecha y hora.',
        ),
      );
      return;
    }
    emit(
      BatchCloseClosed(
        batchCloseId: batchCloseId,
        closedAt: closedAt,
        operations: result.operations,
        products: summary.catalog,
      ),
    );
  }

  void reset() {
    _resetGeneration++;
    emit(const BatchCloseInitial());
  }
}
