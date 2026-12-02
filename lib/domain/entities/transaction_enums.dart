/// Transaction direction in the financial statement.
enum TransactionType {
  credit,
  debit;

  String get label => switch (this) {
    TransactionType.credit => 'Entrada',
    TransactionType.debit => 'Saída',
  };
}

/// Lifecycle status of a financial transaction.
enum TransactionStatus {
  completed,
  pending,
  failed,
  reversed;

  String get label => switch (this) {
    TransactionStatus.completed => 'Concluída',
    TransactionStatus.pending => 'Pendente',
    TransactionStatus.failed => 'Falha',
    TransactionStatus.reversed => 'Estornada',
  };
}
