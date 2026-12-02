import '../../core/error/failure.dart';
import '../../core/result/result.dart';
import '../entities/transaction.dart';
import '../repositories/financial_repository.dart';

class GetTransactionDetailUseCase {
  const GetTransactionDetailUseCase(this._repository);

  final FinancialRepository _repository;

  Future<Result<Transaction>> call(String transactionId) {
    final trimmed = transactionId.trim();
    if (trimmed.isEmpty) {
      return Future.value(
        const Error(
          ValidationFailure(message: 'Identificador da transação inválido.'),
        ),
      );
    }
    return _repository.getTransactionById(trimmed);
  }
}
