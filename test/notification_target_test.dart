import 'package:flutter_test/flutter_test.dart';

import 'package:academia_events/core/constants/app_constants.dart';
import 'package:academia_events/core/utils/notification_target.dart';
import 'package:academia_events/data/models/notification_model.dart';

NotificationModel _notification({
  String type = 'system',
  Map<String, dynamic>? data,
}) {
  return NotificationModel(
    id: 'n1',
    userId: 'u1',
    type: type,
    title: 'Título',
    message: 'Mensaje',
    data: data,
    createdAt: DateTime(2026, 12, 21),
  );
}

void main() {
  group('notificationTargetRoute', () {
    test('abre invitaciones', () {
      expect(
        notificationTargetRoute(_notification(type: 'organization_invitation')),
        AppRoutes.myInvitations,
      );
      expect(
        notificationTargetRoute(
          _notification(data: {'route': 'my_invitations'}),
        ),
        AppRoutes.myInvitations,
      );
      expect(
        notificationTargetRoute(
          _notification(data: {'invitation_id': 'inv-1'}),
        ),
        AppRoutes.myInvitations,
      );
    });

    test('abre la pestaña Cobros de la academia para la comisión', () {
      const orgId = 'f999b965-f758-4d83-990e-ea56e6aa3df6';
      const expected = '${AppRoutes.organizationsDetail}/$orgId?tab=cobros';

      expect(
        notificationTargetRoute(
          _notification(
            type: 'platform_commission_due',
            data: {'organization_id': orgId},
          ),
        ),
        expected,
      );
      expect(
        notificationTargetRoute(
          _notification(
            data: {'screen': 'organization_payments', 'organization_id': orgId},
          ),
        ),
        expected,
      );
    });

    test('abre la pestaña Membresía de la academia para vencimientos', () {
      const orgId = 'f999b965-f758-4d83-990e-ea56e6aa3df6';
      const expected = '${AppRoutes.organizationsDetail}/$orgId?tab=membresia';

      expect(
        notificationTargetRoute(
          _notification(
            type: 'subscription_expired',
            data: {'organization_id': orgId},
          ),
        ),
        expected,
      );
      expect(
        notificationTargetRoute(
          _notification(
            type: 'subscription_expiring_1d',
            data: {'organization_id': orgId},
          ),
        ),
        expected,
      );
      expect(
        notificationTargetRoute(
          _notification(
            data: {
              'screen': 'organization_membership',
              'organization_id': orgId,
            },
          ),
        ),
        expected,
      );
    });

    test('sin academia no navega a una ruta inválida', () {
      expect(
        notificationTargetRoute(_notification(type: 'platform_commission_due')),
        isNull,
      );
    });

    test('abre el panel PagosYa para el resumen admin', () {
      expect(
        notificationTargetRoute(
          _notification(type: 'platform_commission_summary'),
        ),
        '${AppRoutes.platformAdmin}?section=pagosya',
      );
      expect(
        notificationTargetRoute(_notification(data: {'screen': 'pagosya'})),
        '${AppRoutes.platformAdmin}?section=pagosya',
      );
    });

    test('otros avisos no tienen ruta específica', () {
      expect(
        notificationTargetRoute(_notification(type: 'class_reminder_1h')),
        isNull,
      );
    });
  });
}
