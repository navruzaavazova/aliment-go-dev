import 'package:equatable/equatable.dart';

/// Аккаунт для профиля S11 (`GET /me`, D71). Только чтение; в `facts`
/// не попадает, в модель не уходит.
class Account extends Equatable {
  const Account({
    required this.email,
    required this.createdAt,
    required this.counts,
  });

  final String email;

  /// Дата регистрации — «Аккаунт с {D}».
  final DateTime createdAt;

  final AccountCounts counts;

  @override
  List<Object?> get props => [email, createdAt, counts];
}

/// Счётчики по всем делам аккаунта на дату запроса — считает сервер.
class AccountCounts extends Equatable {
  const AccountCounts({
    required this.casesActive,
    required this.casesTotal,
    required this.documents,
    required this.submissions,
  });

  /// Дела в работе — «· N дел» на S11.
  final int casesActive;

  /// Все дела, включая завершённые, — плашка шага 1 удаления.
  final int casesTotal;

  final int documents;
  final int submissions;

  @override
  List<Object?> get props => [casesActive, casesTotal, documents, submissions];
}
