import '../../core/result/result.dart';
import '../entities/paginated_transactions.dart';
import '../entities/transaction_filter.dart';
import '../repositories/financial_repository.dart';

class GetStatementPageUseCase {
  const GetStatementPageUseCase(this._repository);

  final FinancialRepository _repository;

  Future<Result<PaginatedTransactions>> call({
    required TransactionFilter filter,
    required int page,
    int pageSize = 15,
    bool forceRefresh = false,
  }) {
    return _repository.getStatementPage(
      filter: filter,
      page: page,
      pageSize: pageSize,
      forceRefresh: forceRefresh,
    );
  }
}
