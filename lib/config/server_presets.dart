import 'package:debug_service/debug_service.dart';

/// Адреса окружений. Единственное место, где они заданы: дебаг-модуль
/// получает их через DI, сам адресов не знает.
// TODO(AG-0004): заглушки на зарезервированном домене (RFC 2606) —
// бэкенда пока нет, заменить реальными адресами, когда он появится.
const ServerPresets appServerPresets = ServerPresets(
  dev: 'https://dev.api.alimentgo.example',
  prod: 'https://api.alimentgo.example',
);
