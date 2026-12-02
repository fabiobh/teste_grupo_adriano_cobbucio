import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/https_guard_interceptor.dart';
import '../../core/network/network_info.dart';
import '../../core/network/retry_interceptor.dart';
import '../../data/datasources/local/preferences_local_datasource.dart';
import '../../data/datasources/local/secure_storage_datasource.dart';
import '../../data/datasources/remote/coin_gecko_remote_datasource.dart';
import '../../data/datasources/remote/mock_coin_gecko_datasource.dart';
import '../../data/mappers/coin_gecko_transaction_mapper.dart';
import '../../data/repositories/financial_repository_impl.dart';
import '../../data/repositories/preferences_repository_impl.dart';
import '../../domain/repositories/financial_repository.dart';
import '../../domain/repositories/preferences_repository.dart';
import '../../domain/services/financial_calculator.dart';
import '../../domain/usecases/get_dashboard_summary_usecase.dart';
import '../../domain/usecases/get_statement_page_usecase.dart';
import '../../domain/usecases/get_transaction_detail_usecase.dart';
import '../../domain/usecases/toggle_balance_visibility_usecase.dart';
import '../../presentation/viewmodels/dashboard_viewmodel.dart';
import '../../presentation/viewmodels/statement_viewmodel.dart';
import '../../presentation/viewmodels/theme_viewmodel.dart';
import '../../presentation/viewmodels/transaction_detail_viewmodel.dart';
import '../config/app_config.dart';

/// Composition root providing all application dependencies via constructor injection.
class AppDependencies {
  AppDependencies({
    required this.config,
    required this.financialRepository,
    required this.preferencesRepository,
    required this.calculator,
    required this.getDashboardSummary,
    required this.getStatementPage,
    required this.getTransactionDetail,
    required this.toggleBalanceVisibility,
    required this.themeViewModel,
    required this.dashboardViewModel,
    required this.statementViewModel,
  });

  factory AppDependencies.create({AppConfig config = const AppConfig()}) {
    final calculator = FinancialCalculator();
    const mapper = CoinGeckoTransactionMapper();

    final CoinGeckoRemoteDataSource remoteDataSource;
    if (config.useMockData) {
      remoteDataSource = MockCoinGeckoDataSource();
    } else {
      final dio = Dio(
        BaseOptions(
          baseUrl: config.apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: const <String, Object?>{'Accept': 'application/json'},
        ),
      );
      dio.interceptors.addAll(<Interceptor>[
        HttpsGuardInterceptor(apiKey: config.coinGeckoApiKey),
        RetryInterceptor(dioClient: dio),
      ]);
      remoteDataSource = DioCoinGeckoRemoteDataSource(dio);
    }

    final localDataSource = FlutterSecureStorageDataSource();
    final networkInfo = ConnectivityNetworkInfo(Connectivity());
    final financialRepository = FinancialRepositoryImpl(
      remote: remoteDataSource,
      local: localDataSource,
      connectivity: networkInfo,
      transactionMapper: mapper,
      financialCalculator: calculator,
    );

    final prefsLocalDataSource = SharedPreferencesLocalDataSource(
      SharedPreferences.getInstance(),
    );
    final preferencesRepository = PreferencesRepositoryImpl(
      prefsLocalDataSource,
    );

    final getDashboardSummary = GetDashboardSummaryUseCase(
      financialRepository: financialRepository,
      financialCalculator: calculator,
    );
    final getStatementPage = GetStatementPageUseCase(financialRepository);
    final getTransactionDetail = GetTransactionDetailUseCase(
      financialRepository,
    );
    final toggleBalanceVisibility = ToggleBalanceVisibilityUseCase(
      preferencesRepository,
    );

    return AppDependencies(
      config: config,
      financialRepository: financialRepository,
      preferencesRepository: preferencesRepository,
      calculator: calculator,
      getDashboardSummary: getDashboardSummary,
      getStatementPage: getStatementPage,
      getTransactionDetail: getTransactionDetail,
      toggleBalanceVisibility: toggleBalanceVisibility,
      themeViewModel: ThemeViewModel(preferencesRepository),
      dashboardViewModel: DashboardViewModel(
        summaryUseCase: getDashboardSummary,
        visibilityUseCase: toggleBalanceVisibility,
        repository: financialRepository,
      ),
      statementViewModel: StatementViewModel(
        statementUseCase: getStatementPage,
        financialCalculator: calculator,
        repository: financialRepository,
      ),
    );
  }

  final AppConfig config;
  final FinancialRepository financialRepository;
  final PreferencesRepository preferencesRepository;
  final FinancialCalculator calculator;
  final GetDashboardSummaryUseCase getDashboardSummary;
  final GetStatementPageUseCase getStatementPage;
  final GetTransactionDetailUseCase getTransactionDetail;
  final ToggleBalanceVisibilityUseCase toggleBalanceVisibility;
  final ThemeViewModel themeViewModel;
  final DashboardViewModel dashboardViewModel;
  final StatementViewModel statementViewModel;

  TransactionDetailViewModel createTransactionDetailViewModel() {
    return TransactionDetailViewModel(getTransactionDetail);
  }
}
