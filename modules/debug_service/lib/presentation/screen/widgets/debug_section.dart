import 'package:debug_service/presentation/screen/debug_colors.dart';
import 'package:flutter/material.dart';

/// Карточка-секция дебаг-экрана: заголовок и содержимое.
class DebugSection extends StatelessWidget {
  const DebugSection({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: DebugColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: DebugColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: DebugColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

/// Поле ввода в стиле дебаг-экрана. Значение хранит контроллер, созданный
/// один раз из состояния блока: переписывать текст на каждый эмит нельзя —
/// уедет курсор.
class DebugTextField extends StatefulWidget {
  const DebugTextField({
    required this.initialValue,
    required this.hintText,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
    super.key,
  });

  final String initialValue;
  final String hintText;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final String? errorText;

  @override
  State<DebugTextField> createState() => _DebugTextFieldState();
}

class _DebugTextFieldState extends State<DebugTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    enabled: widget.enabled,
    onChanged: widget.onChanged,
    autocorrect: false,
    style: const TextStyle(color: DebugColors.text, fontSize: 14),
    decoration: InputDecoration(
      isDense: true,
      hintText: widget.hintText,
      hintStyle: const TextStyle(color: DebugColors.textMuted, fontSize: 14),
      errorText: widget.errorText,
      errorStyle: const TextStyle(color: DebugColors.danger, fontSize: 12),
      enabledBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: DebugColors.border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: DebugColors.accent),
      ),
      disabledBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: DebugColors.border),
      ),
      errorBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: DebugColors.danger),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: DebugColors.danger),
      ),
    ),
  );
}
