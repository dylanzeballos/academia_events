part of 'organization_membership_view.dart';

/// Aviso cuando la membresía está activa y todavía no se puede renovar.
class _RenewalNotice extends StatelessWidget {
  const _RenewalNotice({required this.endsAt, required this.from});

  final DateTime? endsAt;
  final DateTime? from;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_rounded,
            size: 20,
            color: AppColors.success,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tienes una membresía activa',
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (endsAt != null) 'Vence el ${_date(endsAt!)}.',
                    if (from != null)
                      'Podrás renovarla desde el ${_date(from!)}.',
                  ].join(' '),
                  style: TextStyle(
                    color: context.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _date(DateTime value) {
    final local = value.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year}';
  }
}

/// Pago pendiente: se retoma sin crear otra suscripción.
class _PendingPaymentCard extends StatelessWidget {
  const _PendingPaymentCard({required this.busy, required this.onContinue});

  final bool busy;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pending_actions_rounded,
                size: 20,
                color: AppColors.warning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tienes un pago pendiente',
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Termina el pago para activar la membresía. No hace falta comprar de '
            'nuevo.',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.qr_code_2, size: 18),
            label: const Text('Continuar pago'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
            ),
            onPressed: busy ? null : onContinue,
          ),
        ],
      ),
    );
  }
}

class _NoMembershipCard extends StatelessWidget {
  const _NoMembershipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: context.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20, color: context.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Todavía no hay una membresía',
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Compra un plan para mantener la academia activa y poder '
                  'publicar clases y eventos.',
                  style: TextStyle(
                    color: context.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MembershipStatusCard extends StatelessWidget {
  const _MembershipStatusCard({required this.membership});

  final Map<String, dynamic> membership;

  /// La fila puede seguir en `active` hasta que corre el job diario que la
  /// expira; si la vigencia ya pasó, para el usuario está vencida igual.
  String get _effectiveStatus {
    final status = membership['status']?.toString() ?? '';
    if (status != 'active') return status;
    final end = DateTime.tryParse(
      membership['current_period_end']?.toString() ?? '',
    )?.toLocal();
    if (end != null && !end.isAfter(DateTime.now())) return 'expired';
    return status;
  }

  Color get _color => switch (_effectiveStatus) {
    'active' => AppColors.success,
    'pending' => AppColors.warning,
    'cancelled' || 'expired' => AppColors.error,
    _ => AppColors.primary,
  };

  String get _statusLabel => _effectiveStatus == 'expired'
      ? 'Vencida'
      : DisplayLabels.status(membership['status']);

  String get _planName {
    final plan = membership['subscription_plans'];
    return plan is Map ? plan['name']?.toString() ?? 'Membresía' : 'Membresía';
  }

  String _formatPeriodDate(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return value?.toString().split('T').first ?? '—';
    final local = parsed.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  String? get _period {
    final start = membership['current_period_start'];
    final end = membership['current_period_end'];
    if (start == null && end == null) return null;
    return '${_formatPeriodDate(start)} al ${_formatPeriodDate(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _planName,
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (_period != null) ...[
            const SizedBox(height: 6),
            Text(
              'Vigencia: $_period',
              style: TextStyle(color: context.textMuted, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }
}
