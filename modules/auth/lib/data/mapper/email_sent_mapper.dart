import 'package:auth/data/dto/email_sent_response.dart';
import 'package:auth/domain/entities/email_sent.dart';

extension EmailSentMapper on EmailSentResponse {
  EmailSent toEntity() =>
      EmailSent(resendAfter: Duration(seconds: resendAfterSec));
}
