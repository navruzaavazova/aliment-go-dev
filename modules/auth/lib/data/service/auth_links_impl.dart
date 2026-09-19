import 'package:auth/domain/entities/auth_config.dart';
import 'package:auth/domain/services/auth_links.dart';
import 'package:common_base/services.dart';

/// Политика конфиденциальности — внешним приложением через `AppUrlLauncher`.
class AuthLinksImpl implements AuthLinks {
  const AuthLinksImpl({required this._launcher, required this._config});

  final AppUrlLauncher _launcher;
  final AuthConfig _config;

  @override
  Future<void> openPrivacyPolicy() => _launcher.open(_config.privacyPolicyUrl);
}
