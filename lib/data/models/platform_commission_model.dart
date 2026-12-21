// lib/data/models/platform_commission_model.dart

/// Factura de la comisión que una academia le debe a Beat Dance por el
/// período semanal (ventas confirmadas: pases/mensuales/VIP y entradas).
class PlatformCommissionInvoice {
  const PlatformCommissionInvoice({
    required this.id,
    required this.organizationId,
    required this.organizationName,
    required this.periodStart,
    required this.periodEnd,
    required this.currency,
    required this.baseAmount,
    required this.baseClasses,
    required this.baseEventSales,
    required this.commissionPercent,
    required this.amount,
    required this.status,
    required this.dueAt,
    this.paidAt,
  });

  final String id;
  final String organizationId;
  final String organizationName;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final String currency;
  final double baseAmount;

  /// Ventas de clases: pases de sesiones, pase mensual y Pase VIP.
  final double baseClasses;

  /// Entradas de eventos confirmadas en el período.
  final double baseEventSales;

  final double commissionPercent;
  final double amount;

  /// `true` si la base coincide con pases + entradas.
  bool get hasConsistentBreakdown =>
      (baseClasses + baseEventSales - baseAmount).abs() < 0.005;

  /// `pending` | `overdue` | `paid` | `void`
  final String status;
  final DateTime? dueAt;
  final DateTime? paidAt;

  bool get isOverdue => status == 'overdue';
  bool get isPending => status == 'pending';
  bool get isPayable => status == 'pending' || status == 'overdue';

  String get statusLabel => switch (status) {
    'paid' => 'Pagada',
    'overdue' => 'Vencida',
    'void' => 'Anulada',
    _ => 'Pendiente',
  };

  factory PlatformCommissionInvoice.fromJson(Map<String, dynamic> json) {
    double money(Object? value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    return PlatformCommissionInvoice(
      id: json['id']?.toString() ?? '',
      organizationId: json['organization_id']?.toString() ?? '',
      organizationName: json['organization_name']?.toString() ?? 'Academia',
      periodStart: DateTime.tryParse(json['period_start']?.toString() ?? ''),
      periodEnd: DateTime.tryParse(json['period_end']?.toString() ?? ''),
      currency: json['currency']?.toString() ?? 'BOB',
      baseAmount: money(json['base_amount']),
      baseClasses: money(json['base_classes']),
      baseEventSales: money(json['base_event_sales']),
      commissionPercent: money(json['commission_percent']),
      amount: money(json['amount']),
      status: json['status']?.toString() ?? 'pending',
      dueAt: DateTime.tryParse(json['due_at']?.toString() ?? '')?.toLocal(),
      paidAt: DateTime.tryParse(json['paid_at']?.toString() ?? '')?.toLocal(),
    );
  }
}

/// Resumen de comisiones para el panel admin o para una academia.
class PlatformCommissionSummary {
  const PlatformCommissionSummary({
    required this.dueCount,
    required this.pendingCount,
    required this.overdueCount,
    required this.totalDue,
    required this.currency,
    required this.commissionPercent,
    required this.invoices,
    this.brandingMode = 'powered_by_pagosya',
  });

  final int dueCount;
  final int pendingCount;
  final int overdueCount;
  final double totalDue;
  final String currency;
  final double commissionPercent;
  final List<PlatformCommissionInvoice> invoices;
  final String brandingMode;

  bool get isEmpty => invoices.isEmpty;
  bool get hasDebt => dueCount > 0;

  factory PlatformCommissionSummary.fromJson(Map<String, dynamic> json) {
    double money(Object? value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    int integer(Object? value) {
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    final rawInvoices = json['invoices'];
    final invoices = rawInvoices is List
        ? rawInvoices
              .whereType<Map>()
              .map(
                (e) => PlatformCommissionInvoice.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : const <PlatformCommissionInvoice>[];

    return PlatformCommissionSummary(
      dueCount: integer(json['due_count']),
      pendingCount: integer(json['pending_count']),
      overdueCount: integer(json['overdue_count']),
      totalDue: money(json['total_due']),
      currency: json['currency']?.toString() ?? 'BOB',
      commissionPercent: money(json['commission_percent']),
      brandingMode: json['branding_mode']?.toString() ?? 'powered_by_pagosya',
      invoices: invoices,
    );
  }
}
