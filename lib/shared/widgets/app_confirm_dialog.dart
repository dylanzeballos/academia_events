import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

import '../../core/constants/app_constants.dart';

/// Diálogo de confirmación estándar de la app.
///
/// Devuelve `true` si el usuario confirma y `false` si cancela o cierra.
Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmar',
  String cancelLabel = 'Cancelar',
  bool isDangerous = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      icon: Icon(
        icon ??
            (isDangerous ? Icons.warning_amber_rounded : Icons.help_outline),
        color: isDangerous ? AppColors.error : AppColors.primary,
        size: 30,
      ),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: isDangerous
              ? FilledButton.styleFrom(backgroundColor: AppColors.error)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Diálogo de confirmación que además pide un texto (p. ej. un motivo).
///
/// Devuelve el texto introducido si se confirma, o `null` si se cancela.
/// Si [isRequired] es `true`, no permite confirmar con el campo vacío.
Future<String?> showAppPrompt(
  BuildContext context, {
  required String title,
  required String message,
  String label = 'Motivo',
  String hint = '',
  String initialValue = '',
  String confirmLabel = 'Confirmar',
  String cancelLabel = 'Cancelar',
  bool isDangerous = false,
  bool isRequired = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AppPromptDialog(
      title: title,
      message: message,
      label: label,
      hint: hint,
      initialValue: initialValue,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      isDangerous: isDangerous,
      isRequired: isRequired,
    ),
  );
}

/// El diálogo es dueño del controlador: se libera en `dispose()`, cuando el
/// subárbol ya terminó la animación de salida. Liberarlo afuera, apenas
/// resuelve `showDialog`, dejaba al `TextField` vivo usando un controlador
/// destruido y provocaba el assert `_dependents.isEmpty` del framework.
class _AppPromptDialog extends StatefulWidget {
  const _AppPromptDialog({
    required this.title,
    required this.message,
    required this.label,
    required this.hint,
    required this.initialValue,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.isDangerous,
    required this.isRequired,
  });

  final String title;
  final String message;
  final String label;
  final String hint;
  final String initialValue;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDangerous;
  final bool isRequired;

  @override
  State<_AppPromptDialog> createState() => _AppPromptDialogState();
}

class _AppPromptDialogState extends State<_AppPromptDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canConfirm =>
      !widget.isRequired || _controller.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLines: 3,
            minLines: 1,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: widget.hint.isEmpty ? null : widget.hint,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _canConfirm
              ? () => Navigator.pop(context, _controller.text.trim())
              : null,
          style: widget.isDangerous
              ? FilledButton.styleFrom(backgroundColor: AppColors.error)
              : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
