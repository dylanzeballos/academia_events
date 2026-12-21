import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/pagosya_errors.dart';

/// Mensajes de feedback consistentes (SnackBar flotante con ícono y color).
abstract final class AppFeedback {
  static void success(BuildContext context, String message) =>
      _show(context, message, AppColors.success, Icons.check_circle_outline);

  static void error(BuildContext context, String message) =>
      _show(context, message, AppColors.error, Icons.error_outline);

  static void info(BuildContext context, String message) =>
      _show(context, message, AppColors.primary, Icons.info_outline);

  static void warning(BuildContext context, String message) =>
      _show(context, message, AppColors.warning, Icons.warning_amber_rounded);

  static void _show(
    BuildContext context,
    String message,
    Color color,
    IconData icon,
  ) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          backgroundColor: color,
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }
}

/// Traduce excepciones comunes a mensajes amigables en español.
String friendlyError(Object error) {
  final text = error.toString().replaceFirst('Exception: ', '');
  final lower = text.toLowerCase();

  // Si llega un código técnico de PagosYa, traducirlo a un mensaje legible.
  final pagosyaMessage = pagosyaErrorTranslationFromText(text);
  if (pagosyaMessage != null) return pagosyaMessage;

  if (lower.contains('membresía') ||
      lower.contains('membresia') ||
      lower.contains('pago de publicación')) {
    return text;
  }
  if (lower.contains('cuenta de cobros') ||
      lower.contains('cobros qr') ||
      lower.contains('banco del comercio') ||
      lower.contains('pasarela de pagos no está configurada')) {
    return text;
  }
  // Mensajes de negocio ya traducidos por el servicio de PagosYa.
  if (lower.contains('pasarela de pagos') ||
      lower.contains('comisión vencida') ||
      lower.contains('suscripción saas de la plataforma') ||
      lower.contains('ya existe en la pasarela') ||
      lower.contains('demasiadas solicitudes') ||
      lower.contains('límite de comercios afiliados') ||
      lower.contains('cupo disponible en este período') ||
      lower.contains('servicio de pago')) {
    return text;
  }
  if (lower.contains('no te pertenece')) {
    return 'Esta invitación pertenece a otra cuenta.';
  }
  if (lower.contains('ya no está pendiente') ||
      lower.contains('ya no esta pendiente')) {
    return 'Esta invitación ya fue respondida.';
  }
  if (lower.contains('invitación expiró') ||
      lower.contains('invitacion expiro')) {
    return 'La invitación venció.';
  }
  if (lower.contains('permission') ||
      lower.contains('row-level security') ||
      lower.contains('not authorized') ||
      lower.contains('42501') ||
      lower.contains('no tienes permiso') ||
      lower.contains('no tienes permiso')) {
    return 'No tienes permiso para realizar esta acción.';
  }
  if (lower.contains('network') ||
      lower.contains('socket') ||
      lower.contains('connection') ||
      lower.contains('timeout')) {
    return 'Revisa tu conexión e intenta de nuevo.';
  }
  if (lower.contains('duplicate') || lower.contains('already exists')) {
    return 'Ese registro ya existe.';
  }
  if (lower.contains('violates foreign key') || lower.contains('constraint')) {
    return 'No se puede completar porque hay datos relacionados.';
  }
  if (text.isEmpty) return 'Ocurrió un error inesperado. Intenta de nuevo.';
  return 'No se pudo completar la operación. Intenta de nuevo.';
}
