import 'package:flutter_test/flutter_test.dart';

import 'package:academia_events/data/models/platform_commission_model.dart';

void main() {
  group('PlatformCommissionInvoice', () {
    test('expone el desglose para justificar el cálculo', () {
      final invoice = PlatformCommissionInvoice.fromJson({
        'id': 'inv-1',
        'organization_id': 'org-dancec',
        'organization_name': 'dancec',
        'period_start': '2026-11-16',
        'period_end': '2026-11-22',
        'currency': 'BOB',
        'base_classes': '0.00',
        'base_event_sales': '100.00',
        'base_amount': '100.00',
        'commission_percent': '2.000',
        'amount': '2.00',
        'status': 'overdue',
        'due_at': '2026-11-23T12:00:00+00:00',
        'paid_at': null,
      });

      expect(invoice.baseClasses, 0);
      expect(invoice.baseEventSales, 100);
      expect(invoice.baseAmount, 100);
      expect(invoice.commissionPercent, 2);
      expect(invoice.amount, 2);
      expect(invoice.isOverdue, isTrue);
      expect(invoice.hasConsistentBreakdown, isTrue);
    });

    test('detecta una base que no coincide con pases + entradas', () {
      final invoice = PlatformCommissionInvoice.fromJson({
        'id': 'inv-2',
        'organization_id': 'org',
        'organization_name': 'Academia',
        'period_start': '2026-12-14',
        'period_end': '2026-12-20',
        'currency': 'BOB',
        'base_classes': '0.00',
        'base_event_sales': '450.00',
        'base_amount': '400.00',
        'commission_percent': '2',
        'amount': '8.00',
        'status': 'pending',
        'due_at': null,
      });

      expect(invoice.hasConsistentBreakdown, isFalse);
      expect(invoice.isPending, isTrue);
    });

    test('summary parsea el desglose de cada factura', () {
      final summary = PlatformCommissionSummary.fromJson({
        'due_count': 1,
        'pending_count': 1,
        'overdue_count': 0,
        'total_due': '9.00',
        'currency': 'BOB',
        'commission_percent': '2.000',
        'invoices': [
          {
            'id': 'inv-3',
            'organization_id': 'org-kintun',
            'organization_name': 'kintun',
            'period_start': '2026-12-14',
            'period_end': '2026-12-20',
            'currency': 'BOB',
            'base_classes': '0.00',
            'base_event_sales': '450.00',
            'base_amount': '450.00',
            'commission_percent': '2.000',
            'amount': '9.00',
            'status': 'pending',
            'due_at': '2026-12-21T12:00:00+00:00',
          },
        ],
      });

      expect(summary.commissionPercent, 2);
      expect(summary.invoices, hasLength(1));
      expect(summary.invoices.single.baseEventSales, 450);
      expect(summary.invoices.single.amount, 9);
    });
  });
}
