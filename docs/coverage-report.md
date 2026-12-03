# Relatório de Cobertura de Testes

Gerado via `flutter test --coverage` (`coverage/lcov.info`) em **2026-12-02**.

## Resumo por Camada

| Camada | Linhas Cobertas (LH) | Linhas Totais (LF) | Cobertura (%) | Meta Mínima | Status |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `lib/domain/` | 363 | 391 | **92,84%** | 70% | Aprovado |
| `lib/presentation/viewmodels/` | 201 | 243 | **82,72%** | 70% | Aprovado |
| **Total do Projeto (`lib/`)** | **1561** | **1910** | **81,73%** | — | — |

## Pirâmide de Testes (52 casos automatizados)

- **Testes Unitários**:
  - `test/domain/entities/money_test.dart` (precisão em centavos, notação científica, arredondamento, rejeição de `NaN`/`Infinity`/overflow, basis points)
  - `test/domain/entities/domain_entities_test.dart` (igualdade de valor, `copyWith`, sanitização de busca, `DateRangeLocal`)
  - `test/domain/services/financial_calculator_test.dart` (saldo apenas com concluídas, virada de dia UTC -> local, filtros combinados, 10.000 transações, buckets de evolução)
  - `test/core/formatting/brl_formatter_test.dart` (formatação BRL sem `double`, fuso horário local, `Hoje`/`Ontem`, variação percentual)
  - `test/core/network/retry_interceptor_test.dart` (bloqueio HTTPS obrigatório, injeção de chave, retry HTTP 429 com backoff exponencial e `Retry-After`)
  - `test/data/mappers/coin_gecko_transaction_mapper_test.dart` (parsing defensivo e mapeamento determinístico)
  - `test/data/repositories/financial_repository_impl_test.dart` (deduplicação in-flight, fallback de cache offline/429, paginação consistente)
  - `test/presentation/viewmodels/dashboard_viewmodel_test.dart`
  - `test/presentation/viewmodels/statement_viewmodel_test.dart` (paginação, debounce de busca, preservação de scroll, erro)
  - `test/presentation/viewmodels/transaction_detail_viewmodel_test.dart`
  - `test/presentation/viewmodels/theme_viewmodel_test.dart`
- **Testes de Widget**:
  - `test/presentation/views/dashboard_page_test.dart` (carregamento, ocultar/exibir saldo, erro com retentativa, banner de cache desatualizado)
  - `test/presentation/views/statement_page_test.dart` (agrupamento por data, busca, estado vazio, estado de erro)
  - `test/presentation/views/transaction_detail_page_test.dart` (metadados completos, cópia do identificador para área de transferência, transação não encontrada)
- **Testes de Integração**:
  - `test/integration/app_flow_test.dart` (fluxo completo: Dashboard -> ocultar saldo -> trocar período -> Extrato -> busca -> Detalhes -> copiar ID -> voltar preservando filtro)
  - `integration_test/app_flow_test.dart` (smoke test E2E com `IntegrationTestWidgetsFlutterBinding`)
