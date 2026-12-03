# Extrato Financeiro — Desafio Técnico Flutter (MVVM)

Aplicativo mobile em **Flutter** para consulta de saldo, acompanhamento de fluxo financeiro e exploração detalhada de transações, construído com arquitetura **MVVM**, precisão monetária em centavos (sem `double`), tratamento resiliente de rede/cache e cobertura de testes automatizados acima de 80%.

---

## Versão do Ambiente

- **Flutter**: `3.44.4` (channel `stable`)
- **Dart**: `3.12.2` (null safety)
- **Android**: `minSdk` padrão do template Flutter / `compileSdk` 36

---

## Funcionalidades Implementadas

- **Dashboard Financeiro**:
  - Saldo disponível calculado no domínio a partir de fonte única de verdade, com botão de ocultar/exibir persistido entre sessões (`SharedPreferences`).
  - Totais de entradas e saídas por período (`7 dias`, `30 dias`, `90 dias`, `Todos`) e gráfico de evolução (`CustomPainter`).
  - Lista de transações recentes com acesso rápido ao extrato completo e aos detalhes.
- **Extrato Financeiro**:
  - Lista paginada (`ListView.builder`) agrupada por data local (`Hoje`, `Ontem`, data por extenso em `pt_BR`).
  - Diferenciação visual de entradas e saídas com ícones direcionais, prefixo `+`/`-`, rótulo textual e cor acessível (sem depender apenas de cor).
  - Filtros combinados por **tipo**, **status** (`Concluída`, `Pendente`, `Falha`, `Estornada`), **período** (incluindo intervalo personalizado com `showDateRangePicker`) e **busca por descrição com debounce** (350 ms).
  - Preservação de filtros e posição de scroll ao navegar e voltar.
- **Detalhes da Transação**:
  - Navegação por rotas nomeadas (`/transaction-detail`).
  - Exibição de identificador (com botão **Copiar** + `SnackBar`), descrição, valor, data/hora local e UTC, tipo, status, categoria, contraparte, canal e metadados do ativo CoinGecko.
- **Resiliência de Dados & Segurança**:
  - Deduplicação de requisições simultâneas e cancelamento via `CancelToken`.
  - Tratamento de **HTTP 429** e erros transitórios (`502`/`503`/`504`) com retentativa, backoff exponencial e respeito a `Retry-After`.
  - Cache local criptografado (`FlutterSecureStorage` / `EncryptedSharedPreferences`) com fallback offline e banner de dados desatualizados (`StaleDataBanner`).
  - HTTPS obrigatório (`AndroidManifest.xml` + `HttpsGuardInterceptor`), logs redigidos/desativados em release e build ofuscado.

---

## Mapeamento da API CoinGecko para o Domínio Financeiro

O endpoint `GET /coins/markets?vs_currency=brl&order=market_cap_desc&per_page=60&page=1&sparkline=false&price_change_percentage=24h` retorna ativos de mercado em BRL. O `CoinGeckoTransactionMapper` converte cada entrada validada por `CoinMarketDto.tryFromJson` em uma `Transaction` determinística:

| Campo CoinGecko | Campo no Domínio (`Transaction`) | Regra de Mapeamento |
| :--- | :--- | :--- |
| `symbol`, `market_cap_rank` | `id` | `TXN-<SYMBOL>-<RANK>` determinístico. |
| `current_price` | `amount` (`Money` em centavos) e `metadata.referencePrice` | Parsing decimal exato sem `double` + escalonamento inteiro determinístico para valores de conta em BRL. |
| `price_change_percentage_24h`, `market_cap_rank` | `type` (`credit` / `debit`) | Variação `>= 0` (ou `rank % 3 == 0`) gera `credit` (*Resgate*); caso contrário `debit` (*Aplicação*). |
| `market_cap_rank` (índice) | `status` | Distribuição determinística entre `completed`, `pending`, `failed` e `reversed`. |
| `last_updated` | `occurredAtUtc` | Ancorado em UTC e distribuído nos últimos 55 dias para suportar filtros de período e agrupamento diário. |

---

## Pré-requisitos e Configuração

1. Instale o [Flutter SDK 3.44.4](https://docs.flutter.dev/get-started/install) e o Android SDK / JDK 17.
2. Copie `.env.example` para consulta das variáveis suportadas (o projeto utiliza `--dart-define` em tempo de compilação para não embutir segredos no código-fonte):
   - `API_BASE_URL` (padrão: `https://api.coingecko.com/api/v3`)
   - `COINGECKO_API_KEY` (opcional, chave demo/pro da CoinGecko)
   - `USE_MOCK_DATA` (`false` por padrão; `true` usa `MockCoinGeckoDataSource` localmente)
3. Instale as dependências:
   ```bash
   flutter pub get
   ```

---

## Execução, Testes e Build

### Executar o aplicativo
```bash
# Usando a API real do CoinGecko
flutter run

# Usando dados locais simulados (sem depender de rede/limite da API)
flutter run --dart-define=USE_MOCK_DATA=true
```

### Análise estática e formatação
```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
```

### Testes automatizados e cobertura
```bash
flutter test --coverage
```
Consulte o detalhamento de testes e cobertura (**92,84%** em `lib/domain/` e **82,72%** em `lib/presentation/viewmodels/`) em [docs/coverage-report.md](docs/coverage-report.md).

### Gerar APK de release ofuscado
```bash
flutter build apk --release --obfuscate --split-debug-info=build/debug-info
```
O APK gerado ficará em `build/app/outputs/flutter-apk/app-release.apk`.

Para avaliação rápida de QA, o APK compilado pela CI também está disponível para download direto em [GitHub Releases (`v1.0.0`)](https://github.com/fabiobh/teste_grupo_adriano_cobbucio/releases/tag/v1.0.0).

> **Assinatura de Release (Android):** o `android/app/build.gradle.kts` suporta keystore de produção via `android/key.properties` (ignorado pelo Git) ou variáveis de ambiente (`ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). Quando não informadas, faz fallback automático para a chave `debug` apenas para avaliação local/QA.

---

## Documentação Complementar

- [Arquitetura, Diagramas e ADRs](docs/architecture.md)
- [Relatório de Cobertura de Testes](docs/coverage-report.md)
- [Pipeline de CI (.github/workflows/ci.yml)](.github/workflows/ci.yml)
