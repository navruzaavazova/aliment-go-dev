import 'package:common_base/utils.dart';
import 'package:equatable/equatable.dart';

/// Адреса окружений. Значения задаёт приложение (`lib/config/`),
/// модуль их не знает.
class ServerPresets extends Equatable {
  const ServerPresets({required this.dev, required this.prod});

  final String dev;
  final String prod;

  String baseUrlFor(Flavor flavor) => switch (flavor) {
    Flavor.dev => dev,
    Flavor.prod => prod,
  };

  @override
  List<Object?> get props => [dev, prod];
}
