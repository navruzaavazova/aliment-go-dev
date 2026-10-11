import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/presentation/region_picker/bloc/region_picker_bloc.dart';
import 'package:intake/presentation/region_picker/region_picker_view.dart';
import 'package:intake/router/region_picker_router.dart';

/// Выбор региона S4.4 — единственное место экрана, где трогают DI. Роут
/// поверх анкеты, скоуп анкеты под ним жив.
class RegionPickerScreen extends StatelessWidget {
  const RegionPickerScreen({
    required this.router,
    this.currentCode,
    this.module = const IntakeDiModule(),
    super.key,
  });

  final RegionPickerRouter router;

  /// Регион в поле S4.4; `null` — не выбран.
  final String? currentCode;

  final IntakeDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<IntakeDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<RegionPickerBloc>(
      create: (_) => module.get<RegionPickerBloc>(),
      child: RegionPickerView(router: router, currentCode: currentCode),
    ),
  );
}
