# Arquitetura e Decisões Técnicas (ADRs)

## 1. Visão Geral das Camadas (MVVM)

```mermaid
flowchart TB
  subgraph Presentation["Camada de Apresentação (Views & ViewModels)"]
    V["Views (DashboardPage, StatementPage, TransactionDetailPage)"]
    VM["ViewModels (ChangeNotifier + Estados Imutáveis)"]
  end

  subgraph Domain["Camada de Domínio (Pura / Sem Dependência de Framework)"]
    UC["UseCases (GetDashboardSummary, GetStatementPage, GetTransactionDetail, ToggleBalanceVisibility)"]
    CALC["FinancialCalculator (Saldo, Filtros, Agrupamento Local, Evolução)"]
    ENT["Entidades (Money em centavos, Transaction, FinancialSnapshot, TransactionFilter)"]
    REPO_IF["Contratos (FinancialRepository, PreferencesRepository)"]
  end

  subgraph Data["Camada de Dados"]
    REPO["FinancialRepositoryImpl (Fonte Única de Verdade, Deduplicação, TTL, Fallback)"]
    MAP["CoinGeckoTransactionMapper + CoinMarketDto (Parsing Defensivo)"]
    REM["RemoteDataSource (Dio + HttpsGuardInterceptor + RetryInterceptor 429)"]
    LOC["LocalDataSource (FlutterSecureStorage + SharedPreferences)"]
  end

  V -->|"observa estado / envia ações"| VM
  VM --> UC
  UC --> REPO_IF
  UC --> CALC
  REPO -.->|"implementa"| REPO_IF
  REPO --> MAP
  REPO --> REM
  REPO --> LOC
  REPO --> CALC
```

## 2. Fluxo de Dados e Consistência (Fonte Única de Verdade)

```mermaid
sequenceDiagram
  participant UI as Dashboard / Extrato / Detalhes
  participant Repo as FinancialRepositoryImpl
  participant Net as NetworkInfo + CoinGecko API
  participant Cache as FlutterSecureStorage

  UI->>Repo: getSnapshot(forceRefresh)
  alt Cache em memória válido (<= 5 min) e !forceRefresh
    Repo-->>UI: Success(snapshot em memória)
  else Requisição em andamento (_inFlightFetch)
    Repo-->>UI: Reutiliza Future em voo (deduplicação)
  else Busca remota
    Repo->>Net: isConnected?
    alt Online
      Net-->>Repo: GET /coins/markets (Retry 429 + Backoff)
      Repo->>Cache: Grava payload criptografado
      Repo-->>Repo: Atualiza _currentSnapshot & emite Stream
      Repo-->>UI: Success(snapshot atualizado)
    else Offline ou Erro (429 / 5xx / Timeout)
      Repo->>Cache: readCachedMarkets()
      alt Cache disponível
        Repo-->>UI: Success(snapshot.copyWith(isFromCache: true, staleReason: failure))
      else Sem cache
        Repo-->>UI: Error(Failure tipado)
      end
    end
  end
```

Todos os valores financeiros exibidos no **Dashboard** (saldo disponível, totais de entradas/saídas, gráfico de evolução), **Extrato** (lista paginada e filtrada) e **Detalhes** são derivados do mesmo `FinancialSnapshot` mantido em `FinancialRepositoryImpl` e propagado via `watchSnapshot()`.

---

## 3. Architecture Decision Records (ADRs)

### ADR-001 — Arquitetura MVVM com Inversão de Dependência por Construtor
- **Decisão**: Separar `presentation` (Views + ViewModels), `domain` (entidades, `FinancialCalculator`, casos de uso, interfaces de repositório) e `data` (datasources remoto/local, DTOs, mappers, implementações de repositório), com composição centralizada em `AppDependencies`.
- **Alternativas descartadas**: Service locator global mutável (`GetIt` com singletons implícitos) ou lógica de negócio direto em `StatefulWidget`.
- **Trade-offs**: Mais arquivos de contrato e mapeamento, porém 100% testável com fakes/mocks determinísticos sem inicialização global.

### ADR-002 — Gerenciamento de Estado com `provider` + Estados Imutáveis (`ChangeNotifier`)
- **Decisão**: Utilizar `provider` com `ChangeNotifier` expondo classes de estado `@immutable` (`DashboardState`, `StatementState`, `TransactionDetailState`).
- **Alternativas descartadas**: `flutter_bloc` (maior boilerplate para 3 telas) e `riverpod` com geração de código (`build_runner`).
- **Trade-offs**: `Provider` + `ChangeNotifier` exige disciplina para não mutar estado in-place (mitigado com `@immutable` e `List.unmodifiable`), em troca de simplicidade, zero codegen e baixa curva de onboarding em equipe.

### ADR-003 — Tipo Monetário `Money` em Centavos (`int`) e Datas UTC -> Local
- **Decisão**: Proibir `double` para valores monetários. `Money` armazena `int cents`, realiza parsing decimal/científico exato por manipulação de string com arredondamento *half-up*, e `BrlFormatter` formata em `pt_BR` dividindo `~/ 100` e `% 100` sem conversão para ponto flutuante. Datas são armazenadas em UTC (`occurredAtUtc`) e convertidas para o fuso local apenas no agrupamento de calendário e exibição.
- **Alternativas descartadas**: `double` (erro de representação binária como `0.1 + 0.2`) ou pacote `decimal` externo (desnecessário para aritmética de centavos).
- **Trade-offs**: Limite de 64 bits (`±90 trilhões` de reais, validado em `Money.maxSafeCents`), mais que suficiente para contas financeiras.

### ADR-004 — Mapeamento CoinGecko, Cache Seguro, Deduplicação e HTTP 429
- **Decisão**:
  - Buscar `/coins/markets?vs_currency=brl&per_page=60&page=1` em uma única chamada e mapear deterministicamente para transações financeiras em `CoinGeckoTransactionMapper`.
  - Deduplicar chamadas concorrentes via `_inFlightFetch` e cancelar requisições obsoletas via `CancelToken`.
  - Tratar HTTP `429` e `502`/`503`/`504` em `RetryInterceptor` respeitando `Retry-After` ou aplicando backoff exponencial (máx. 3 tentativas).
  - Persistir o último payload válido em `FlutterSecureStorage` (`EncryptedSharedPreferences` no Android) para fallback offline/erro com sinalização visual (`StaleDataBanner`).
- **Limitação conhecida**: A API pública do CoinGecko fornece cotações de mercado, não um ledger bancário real; por isso o mapeamento sintetiza movimentações determinísticas (documentadas no `README.md`) preservando cotações e variação 24h reais como metadados.

### ADR-005 — Modelagem Tipada de Erros (`Result<T>` + `Failure`)
- **Decisão**: Toda fronteira assíncrona de dados/domínio retorna `Result<T>` (`Success` ou `Error(Failure)`), com hierarquia `sealed class Failure` (`NetworkFailure`, `RateLimitFailure`, `ServerFailure`, `ParsingFailure`, `CacheFailure`, `SecurityFailure`, `ValidationFailure`, `NotFoundFailure`, `CancelledFailure`, `UnknownFailure`).
- **Benefício**: Nenhuma exceção crua alcança a UI; cada ViewModel traduz falhas para estados de interface claros (`ErrorStateView`, `StaleDataBanner`, estado offline).

### ADR-006 — Segurança Mobile
- **Decisões**:
  - Configuração via `--dart-define` (sem segredos hardcoded; `.env` ignorado pelo Git).
  - HTTPS obrigatório no `AndroidManifest.xml` (`usesCleartextTraffic="false"`, `allowBackup="false"`) e no `HttpsGuardInterceptor`.
  - `SafeLogger` desativado em `kReleaseMode` e com redação de chaves sensíveis em debug.
  - Parsing defensivo em `CoinMarketDto.tryFromJson` e sanitização de busca (`maxSearchLength = 100`, remoção de caracteres de controle).
  - Build de release com `--obfuscate --split-debug-info` e suporte a keystore de produção via `android/key.properties` ou variáveis de ambiente na CI (com fallback `debug` apenas para QA local).

---

## 4. Investigação de Performance, Consumo de API e Evolução para Produção

- **Como investigar lentidão/consumo excessivo**:
  1. Flutter DevTools (**Performance** / **Rebuild Tracker** / **Network**): verificar rebuilds desnecessários em listas, jank de `CustomPainter` e frequência de chamadas HTTP.
  2. Métricas de API: taxa de HTTP 429, latência p95/p99, taxa de *cache hit* vs *miss*.
  3. Correções: `ListView.builder` com itens pré-achatados (`StatementListItem`), `const` widgets, TTL de 5 minutos, paginação local a partir do snapshot único e debounce de 350 ms na busca.
- **Prioridades antes de produção**:
  1. Substituir o mapper CoinGecko por API transacional autenticada (OAuth2/OIDC + refresh token + cursor pagination no backend).
  2. Certificate pinning (`SecurityContext` / OkHttp) e biometria (`local_auth`) para revelar saldo.
  3. Observabilidade (Sentry/Crashlytics com PII scrubbing) e Feature Flags / Flavors (`dev`, `staging`, `prod`).
