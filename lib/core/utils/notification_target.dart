// lib/core/utils/notification_target.dart
import '../constants/app_constants.dart';
import '../../data/models/notification_model.dart';

/// Devuelve la ruta a abrir al tocar una notificación, o `null` si el tipo no
/// tiene un destino específico (queda en el centro de avisos).
String? notificationTargetRouteFromData({
  required String? type,
  required Map<String, dynamic>? data,
}) {
  if (type == 'organization_invitation' ||
      data?['route'] == 'my_invitations' ||
      data?['invitation_id'] != null) {
    return AppRoutes.myInvitations;
  }

  final screen = data?['screen']?.toString();
  final organizationId = data?['organization_id']?.toString();

  if (screen == 'organization_membership' ||
      type == 'subscription_expired' ||
      (type?.startsWith('subscription_expiring_') ?? false)) {
    if (organizationId != null && organizationId.isNotEmpty) {
      return '${AppRoutes.organizationsDetail}/$organizationId?tab=membresia';
    }
    return null;
  }

  if (type == 'platform_commission_due' || screen == 'organization_payments') {
    if (organizationId != null && organizationId.isNotEmpty) {
      return '${AppRoutes.organizationsDetail}/$organizationId?tab=cobros';
    }
    return null;
  }

  if (type == 'platform_commission_summary' || screen == 'pagosya') {
    return '${AppRoutes.platformAdmin}?section=pagosya';
  }

  return null;
}

String? notificationTargetRoute(NotificationModel notification) =>
    notificationTargetRouteFromData(
      type: notification.type,
      data: notification.data,
    );
