import 'package:profile/data/dto/account_response.dart';
import 'package:profile/domain/entities/account.dart';

extension AccountMapper on AccountResponse {
  Account toEntity() => Account(
    email: email,
    createdAt: createdAt,
    counts: AccountCounts(
      casesActive: counts.casesActive,
      casesTotal: counts.casesTotal,
      documents: counts.documents,
      submissions: counts.submissions,
    ),
  );
}
