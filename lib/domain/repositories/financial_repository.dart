import '../../core/result/result.dart';
import '../entities/financial_snapshot.dart';
import '../entities/paginated_transactions.dart';
import '../entities/transaction.dart';
import '../entities/transaction_filter.dart';

/// Repository contract for financial data (Single Source of Truth).
abstract interface class FinancialRepository {
  Future<Result<FinancialSnapshot>> getSnapshot({bool forceRefresh = false});

  Future<Result<PaginatedTransactions>> getStatementPage({
    required TransactionFilter filter,
    required int page,
    int pageSize = 15,
    bool forceRefresh = false,
  });

  Future<Result<Transaction>> getTransactionById(String id);

  Stream<FinancialSnapshot> watchSnapshot();

  void cancelPendingRequests();
}
