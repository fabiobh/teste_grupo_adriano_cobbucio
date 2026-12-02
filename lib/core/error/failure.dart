import 'package:flutter/foundation.dart';

/// Typed failure hierarchy so raw exceptions never reach the UI layer.
@immutable
sealed class Failure {
  const Failure({required this.message, this.debugReason});

  final String message;
  final String? debugReason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Failure &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          debugReason == other.debugReason;

  @override
  int get hashCode => Object.hash(runtimeType, message, debugReason);

  @override
  String toString() => '$runtimeType(message: $message)';
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message =
        'Sem conexão com a internet. Verifique sua rede e tente novamente.',
    super.debugReason,
  });
}

final class RateLimitFailure extends Failure {
  const RateLimitFailure({
    super.message =
        'Limite de requisições da API atingido. Aguarde alguns instantes e tente novamente.',
    super.debugReason,
    this.retryAfter,
  });

  final Duration? retryAfter;

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is RateLimitFailure &&
      other.retryAfter == retryAfter;

  @override
  int get hashCode => Object.hash(super.hashCode, retryAfter);
}

final class ServerFailure extends Failure {
  const ServerFailure({
    super.message =
        'O servidor retornou um erro inesperado. Tente novamente em instantes.',
    super.debugReason,
    this.statusCode,
  });

  final int? statusCode;

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is ServerFailure &&
      other.statusCode == statusCode;

  @override
  int get hashCode => Object.hash(super.hashCode, statusCode);
}

final class ParsingFailure extends Failure {
  const ParsingFailure({
    super.message = 'Não foi possível processar os dados recebidos.',
    super.debugReason,
  });
}

final class CacheFailure extends Failure {
  const CacheFailure({
    super.message = 'Não foi possível acessar os dados salvos localmente.',
    super.debugReason,
  });
}

final class SecurityFailure extends Failure {
  const SecurityFailure({
    super.message =
        'Conexão bloqueada por política de segurança (HTTPS obrigatório).',
    super.debugReason,
  });
}

final class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.debugReason});
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure({
    super.message = 'Transação não encontrada.',
    super.debugReason,
  });
}

final class CancelledFailure extends Failure {
  const CancelledFailure({
    super.message = 'Operação cancelada.',
    super.debugReason,
  });
}

final class UnknownFailure extends Failure {
  const UnknownFailure({
    super.message = 'Ocorreu um erro inesperado. Tente novamente.',
    super.debugReason,
  });
}
