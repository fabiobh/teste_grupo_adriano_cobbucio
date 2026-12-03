import 'package:flutter/foundation.dart';

import '../../core/error/failure.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/usecases/get_transaction_detail_usecase.dart';
import 'view_status.dart';

@immutable
class TransactionDetailState {
  const TransactionDetailState({
    this.status = ViewStatus.initial,
    this.transaction,
    this.failure,
  });

  final ViewStatus status;
  final Transaction? transaction;
  final Failure? failure;

  TransactionDetailState copyWith({
    ViewStatus? status,
    Transaction? Function()? transaction,
    Failure? Function()? failure,
  }) {
    return TransactionDetailState(
      status: status ?? this.status,
      transaction: transaction != null ? transaction() : this.transaction,
      failure: failure != null ? failure() : this.failure,
    );
  }
}

class TransactionDetailViewModel extends ChangeNotifier {
  TransactionDetailViewModel(this._getTransactionDetail);

  final GetTransactionDetailUseCase _getTransactionDetail;

  TransactionDetailState _state = const TransactionDetailState();
  TransactionDetailState get state => _state;
  bool _disposed = false;

  Future<void> load(String transactionId) async {
    if (_disposed) return;
    _state = const TransactionDetailState(status: ViewStatus.loading);
    notifyListeners();

    final result = await _getTransactionDetail(transactionId);
    if (_disposed) return;

    result.fold(
      onSuccess: (tx) {
        _state = TransactionDetailState(
          status: ViewStatus.loaded,
          transaction: tx,
        );
      },
      onError: (failure) {
        _state = TransactionDetailState(
          status: ViewStatus.error,
          failure: failure,
        );
      },
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
