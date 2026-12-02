import 'package:dio/dio.dart';
import 'package:extrato_financeiro/app/config/app_config.dart';
import 'package:extrato_financeiro/app/di/service_locator.dart';
import 'package:extrato_financeiro/core/network/network_info.dart';
import 'package:extrato_financeiro/core/result/result.dart';
import 'package:extrato_financeiro/data/datasources/local/secure_storage_datasource.dart';
import 'package:extrato_financeiro/data/datasources/remote/coin_gecko_remote_datasource.dart';
import 'package:extrato_financeiro/data/datasources/remote/mock_coin_gecko_datasource.dart';
import 'package:extrato_financeiro/data/dtos/coin_market_dto.dart';
import 'package:extrato_financeiro/data/mappers/coin_gecko_transaction_mapper.dart';
import 'package:extrato_financeiro/data/repositories/financial_repository_impl.dart';
import 'package:extrato_financeiro/domain/repositories/preferences_repository.dart';
import 'package:extrato_financeiro/domain/services/financial_calculator.dart';
import 'package:extrato_financeiro/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:extrato_financeiro/domain/usecases/get_statement_page_usecase.dart';
import 'package:extrato_financeiro/domain/usecases/get_transaction_detail_usecase.dart';
import 'package:extrato_financeiro/domain/usecases/toggle_balance_visibility_usecase.dart';
import 'package:extrato_financeiro/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:extrato_financeiro/presentation/viewmodels/statement_viewmodel.dart';
import 'package:extrato_financeiro/presentation/viewmodels/theme_viewmodel.dart';

class FakeRemoteDataSource implements CoinGeckoRemoteDataSource {
  FakeRemoteDataSource({this.customHandler, DateTime? anchorUtc})
    : _fallback = MockCoinGeckoDataSource(anchorUtc: anchorUtc);

  final Future<Result<List<CoinMarketDto>>> Function()? customHandler;
  final MockCoinGeckoDataSource _fallback;

  @override
  Future<Result<List<CoinMarketDto>>> fetchMarkets({CancelToken? cancelToken}) {
    if (customHandler != null) {
      return customHandler!();
    }
    return _fallback.fetchMarkets(cancelToken: cancelToken);
  }
}

class FakeSecureStorageDataSource implements SecureStorageDataSource {
  CachedMarketPayload? cached;

  @override
  Future<Result<CachedMarketPayload?>> readCachedMarkets() async =>
      Success(cached);

  @override
  Future<Result<void>> writeCachedMarkets(CachedMarketPayload payload) async {
    cached = payload;
    return const Success(null);
  }
}

class FakeNetworkInfo implements NetworkInfo {
  FakeNetworkInfo({this.connected = true});
  bool connected;

  @override
  Future<bool> get isConnected async => connected;
}

class FakePreferencesRepository implements PreferencesRepository {
  bool balanceHidden = false;
  String? themeModeName;

  @override
  Future<String?> getThemeModeName() async => themeModeName;

  @override
  Future<bool> isBalanceHidden() async => balanceHidden;

  @override
  Future<void> setBalanceHidden(bool hidden) async {
    balanceHidden = hidden;
  }

  @override
  Future<void> setThemeModeName(String modeName) async {
    themeModeName = modeName;
  }
}

AppDependencies buildTestDependencies({
  CoinGeckoRemoteDataSource? remoteDataSource,
  SecureStorageDataSource? localDataSource,
  NetworkInfo? networkInfo,
  PreferencesRepository? preferencesRepository,
  DateTime? nowUtc,
  Duration debounceDuration = const Duration(milliseconds: 10),
}) {
  final fixedNow = (nowUtc ?? DateTime.now().toUtc()).toUtc();
  final calculator = FinancialCalculator(nowUtc: () => fixedNow);
  final financialRepo = FinancialRepositoryImpl(
    remote: remoteDataSource ?? FakeRemoteDataSource(anchorUtc: fixedNow),
    local: localDataSource ?? FakeSecureStorageDataSource(),
    connectivity: networkInfo ?? FakeNetworkInfo(),
    transactionMapper: const CoinGeckoTransactionMapper(),
    financialCalculator: calculator,
    nowUtc: () => fixedNow,
  );
  final prefs = preferencesRepository ?? FakePreferencesRepository();
  final getDashboardSummary = GetDashboardSummaryUseCase(
    financialRepository: financialRepo,
    financialCalculator: calculator,
  );
  final getStatementPage = GetStatementPageUseCase(financialRepo);
  final getTransactionDetail = GetTransactionDetailUseCase(financialRepo);
  final toggleVisibility = ToggleBalanceVisibilityUseCase(prefs);

  return AppDependencies(
    config: const AppConfig(useMockData: true),
    financialRepository: financialRepo,
    preferencesRepository: prefs,
    calculator: calculator,
    getDashboardSummary: getDashboardSummary,
    getStatementPage: getStatementPage,
    getTransactionDetail: getTransactionDetail,
    toggleBalanceVisibility: toggleVisibility,
    themeViewModel: ThemeViewModel(prefs),
    dashboardViewModel: DashboardViewModel(
      summaryUseCase: getDashboardSummary,
      visibilityUseCase: toggleVisibility,
      repository: financialRepo,
    ),
    statementViewModel: StatementViewModel(
      statementUseCase: getStatementPage,
      financialCalculator: calculator,
      repository: financialRepo,
      debounceDuration: debounceDuration,
    ),
  );
}
