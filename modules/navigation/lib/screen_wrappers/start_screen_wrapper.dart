import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

/// Временный враппер для проверки связки пинов auto_route (шаг 1 AG-0007).
@RoutePage()
class StartScreenWrapper extends StatelessWidget {
  const StartScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
