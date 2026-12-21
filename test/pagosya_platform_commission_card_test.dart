import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:academia_events/core/theme/app_theme.dart';
import 'package:academia_events/features/admin/widgets/pagosya_admin_cards.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  group('PagosyaPlatformCommissionCard', () {
    testWidgets('muestra la tasa y la alerta de comisión vencida', (
      tester,
    ) async {
      var opened = false;
      await tester.pumpWidget(
        _wrap(
          PagosyaPlatformCommissionCard(
            busy: false,
            onOpen: () => opened = true,
            ratePercent: 1,
            brandingMode: 'powered_by_pagosya',
            overdueAmount: 0.6,
            blockReason: 'COMMISSION_PAYMENT_OVERDUE',
            checkoutAllowed: false,
          ),
        ),
      );

      expect(find.textContaining('1 % · Embedded'), findsOneWidget);
      expect(
        find.textContaining('Comisión de la pasarela vencida por Bs 0.60'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'La pasarela bloquea nuevos QR: comisión de la plataforma vencida',
        ),
        findsOneWidget,
      );
      // La UI nunca debe mostrar el código técnico ni la marca de la pasarela.
      expect(find.textContaining('COMMISSION_PAYMENT_OVERDUE'), findsNothing);
      expect(find.textContaining('PagosYa'), findsNothing);

      await tester.tap(find.text('Ver y pagar comisión'));
      await tester.pump();
      expect(opened, isTrue);
    });

    testWidgets('sin deuda no muestra alerta y usa la tasa White Label', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          PagosyaPlatformCommissionCard(
            busy: false,
            onOpen: () {},
            ratePercent: 2,
            brandingMode: 'white_label',
            overdueAmount: 0,
            checkoutAllowed: true,
          ),
        ),
      );

      expect(find.textContaining('2 % · White Label'), findsOneWidget);
      expect(find.textContaining('Comisión PagosYa vencida'), findsNothing);
      expect(find.text('Ver y pagar comisión'), findsOneWidget);
    });
  });
}
