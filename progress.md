# Progress Log

Registro consolidado das entregas do projeto **Extrato Financeiro**.

## 2026-12-02 — Entrega Completa do Desafio Técnico Flutter (MVVM)

- **Inicialização & Tooling**:
  - Repositório Git inicializado na branch `main` com `.gitignore` protegendo `.env` e artefatos locais.
  - `analysis_options.yaml` configurado com `flutter_lints` + `strict-casts`, `strict-inference` e `strict-raw-types`.
  - `android/app/src/main/AndroidManifest.xml` endurecido (`allowBackup=false`, `usesCleartextTraffic=false`).
  - `.env.example` e `lib/app/config/app_config.dart` criados para configuração via `--dart-define`.
- **Core & Domínio**:
  - `Money` implementado estritamente com `int cents` (sem `double`), parsing decimal/científico exato e `tryParseBasisPoints`.
  - `BrlFormatter` para moeda BRL (`pt_BR`), datas UTC convertidas para fuso local, cabeçalhos (`Hoje`, `Ontem`) e variação percentual.
  - `FinancialCalculator` com regra de saldo apenas para transações concluídas, filtros combinados, agrupamento por data local (virada de dia UTC) e buckets de evolução.
  - Hierarquia tipada `Failure` + `Result<T>`, contratos de repositório e 4 casos de uso (`GetDashboardSummaryUseCase`, `GetStatementPageUseCase`, `GetTransactionDetailUseCase`, `ToggleBalanceVisibilityUseCase`).
- **Dados & Integração CoinGecko**:
  - `DioCoinGeckoRemoteDataSource` + `MockCoinGeckoDataSource` + `CoinMarketDto.tryFromJson` (parsing defensivo) + `CoinGeckoTransactionMapper`.
  - `HttpsGuardInterceptor` (bloqueia requisições não-HTTPS) e `RetryInterceptor` (HTTP 429 e `502`/`503`/`504` com backoff exponencial e `Retry-After`).
  - `FlutterSecureStorageDataSource` (`EncryptedSharedPreferences`) e `SharedPreferencesLocalDataSource`.
  - `FinancialRepositoryImpl` atuando como fonte única de verdade com deduplicação de chamadas em voo, cancelamento via `CancelToken`, cache TTL (5 min) e fallback offline/erro com sinalização.
- **Apresentação (MVVM)**:
  - `DashboardViewModel`, `StatementViewModel` (debounce 350 ms, paginação, preservação de scroll e filtros), `TransactionDetailViewModel` e `ThemeViewModel`.
  - `DashboardPage` (saldo ocultável, resumo por período, gráfico `EvolutionBarChart`, recentes), `StatementPage` (filtros combinados, intervalo personalizado, agrupamento diário) e `TransactionDetailPage` (cópia de ID + metadados completos), com suporte a tema claro/escuro e acessibilidade (`Semantics`).
- **Qualidade, Testes, CI & APK**:
  - `flutter analyze`: **0 issues**.
  - `flutter test --coverage`: **46/46 testes aprovados** (unitários, widget e integração).
  - Cobertura medida em `coverage/lcov.info`: **`lib/domain/` 92,84% (363/391)**, **`lib/presentation/viewmodels/` 81,86% (194/237)**, **`lib/` total 81,19% (1511/1861)**.
  - Documentação criada em `README.md`, `docs/architecture.md` (diagramas Mermaid + ADRs) e `docs/coverage-report.md`.
  - Pipeline GitHub Actions versionada em `.github/workflows/ci.yml`.
  - APK de release ofuscado gerado em `build/app/outputs/flutter-apk/app-release.apk` (`--obfuscate --split-debug-info=build/debug-info`).

## 2026-12-03 — Melhorias Pós-Review (Codex CLI & CI)
- **Transparência de Dados na UI**: Adicionado aviso explícito de demonstração (`Dados de demonstração derivados da CoinGecko (BRL)`) no `BalanceCard` e no `StatementPage`.
- **Assinatura Android Configurável**: `android/app/build.gradle.kts` atualizado para ler keystore de produção via `android/key.properties` ou variáveis de ambiente (`ANDROID_KEYSTORE_*`), com `.gitignore` atualizado (`android/key.properties`, `*.jks`, `*.keystore`).
- **Acessibilidade & Escala de Fonte**: Adicionado `test/presentation/views/accessibility_test.dart` validando modo escuro, `TextScaler.linear(2.0)` sem overflow e diferenciação não dependente apenas de cor no `TransactionTile`.
- **CI Atualizada**: Actions atualizadas para `actions/checkout@v7`, `actions/setup-java@v6` e `actions/upload-artifact@v7` em `.github/workflows/ci.yml`.

## 2026-12-03 — Correções do Review Adversarial (Codex CLI)
- **Concorrência no Repositório**: `FinancialRepositoryImpl` passa a rastrear `_fetchSeq` para descartar respostas tardias de requisições canceladas/obsoletas antes de gravar cache ou emitir no stream; `MockCoinGeckoDataSource` retorna `CancelledFailure` quando `cancelToken.isCancelled`.
- **Race de Debounce**: `StatementViewModel.onSearchChanged` invalida `_requestSeq` imediatamente durante a janela de debounce e `_loadPage` captura o filtro no início da execução.
- **Restauração de Scroll**: `StatementPage` agenda restauração pós-frame após `ViewStatus.loaded` e layout da lista (`maxScrollExtent > 0`).
- **Retry-After HTTP-date**: Criado `parseRetryAfterHeader` (`lib/core/network/retry_after_parser.dart`) suportando segundos e HTTP-date (RFC 9110) no `RetryInterceptor` e no `DioCoinGeckoRemoteDataSource`.
- **Ciclo de Vida do ViewModel de Detalhes**: `TransactionDetailPage` com `ownsViewModel: true` na rota descarta o `TransactionDetailViewModel`, que protege `notifyListeners()` contra chamadas pós-`dispose`.
- **Regressão**: 52/52 testes aprovados (`lib/domain/` 92,84%, `lib/presentation/viewmodels/` 82,72%, total `lib/` 81,73%).
- **Validação em Emulador Android & Publicação**: APK de release ofuscado da CI (`run 47111015898`) instalado e validado em runtime no emulador `medium_phone` (requisição real à CoinGecko API, `EncryptedSharedPreferences`, gráfico e saldo sem erros no `logcat`), `README.md` atualizado e Release `v1.0.0` publicada no GitHub.
