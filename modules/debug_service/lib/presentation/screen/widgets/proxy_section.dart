import 'package:common_base/bloc.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_colors.dart';
import 'package:debug_service/presentation/screen/widgets/debug_section.dart';
import 'package:flutter/material.dart';

/// Прокси для Charles: адрес, переключатель и ссылка на сертификат.
class ProxySection extends StatelessWidget {
  const ProxySection({required this.state, super.key});

  final DebugState state;

  @override
  Widget build(BuildContext context) {
    final draft = state.draft;

    return DebugSection(
      title: 'ПРОКСИ',
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Весь трафик через прокси',
                style: TextStyle(color: DebugColors.text, fontSize: 14),
              ),
            ),
            Switch(
              value: draft.isProxyEnabled,
              activeThumbColor: DebugColors.accent,
              onChanged: (isEnabled) => context.read<DebugBloc>().add(
                ProxyToggledEvent(isEnabled: isEnabled),
              ),
            ),
          ],
        ),
        DebugTextField(
          initialValue: draft.proxyAddress,
          hintText: '127.0.0.1:8888',
          enabled: draft.isProxyEnabled,
          errorText: state.hasProxyAddressError ? 'Нужен host:port' : null,
          onChanged: (address) =>
              context.read<DebugBloc>().add(ProxyAddressChangedEvent(address)),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () =>
                context.read<DebugBloc>().add(const CharlesCertPressedEvent()),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Сертификат Charles →',
              style: TextStyle(color: DebugColors.accent, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }
}
