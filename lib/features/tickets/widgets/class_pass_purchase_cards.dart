part of 'class_pass_purchase_sheet.dart';

class _SessionChoice extends StatelessWidget {
  const _SessionChoice({
    required this.session,
    required this.checked,
    required this.money,
    required this.onChanged,
  });

  final PurchasableSession session;
  final bool checked;
  final String Function(num, String) money;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEE d MMM', 'es').format(session.sessionDate);
    final start = DateFormat('HH:mm').format(session.startAt);
    final end = DateFormat('HH:mm').format(session.endAt);

    return CheckboxListTile(
      value: checked,
      onChanged: onChanged == null ? null : (_) => onChanged!(),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppColors.primary,
      title: Text(
        '$date · $start-$end',
        style: TextStyle(color: context.textOnBg, fontSize: 14),
      ),
      subtitle: Text(
        session.alreadyPurchased
            ? 'Ya comprada'
            : session.isFull
            ? 'Sesión llena'
            : session.slotsLeft == null
            ? 'Cupos disponibles'
            : '${session.slotsLeft} cupos disponibles',
        style: TextStyle(
          color: session.alreadyPurchased
              ? AppColors.success
              : session.isFull
              ? AppColors.error
              : context.textMuted,
          fontSize: 12,
        ),
      ),
      secondary: Text(
        money(session.pricePerSession, session.currency),
        style: TextStyle(
          color: context.textOnBg,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _MonthlyCard extends StatelessWidget {
  const _MonthlyCard({
    required this.offer,
    required this.loading,
    required this.reason,
    required this.money,
    required this.onRetry,
  });

  final Map<String, dynamic>? offer;
  final bool loading;
  final String? reason;
  final String Function(num, String) money;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final data = offer;
    if (data == null) {
      return Column(
        children: [
          Text(
            reason?.trim().isNotEmpty == true
                ? reason!
                : 'Esta clase no ofrece pase mensual.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      );
    }

    final price = (data['price'] as num?) ?? 0;
    final sessions = (data['session_count'] as num?)?.toInt() ?? 0;
    final currency = (data['currency'] as String?) ?? 'BOB';
    final start = data['period_start'] != null
        ? DateTime.tryParse(data['period_start'] as String)?.toLocal()
        : null;
    final end = data['period_end'] != null
        ? DateTime.tryParse(data['period_end'] as String)?.toLocal()
        : null;

    return _OfferCard(
      icon: Icons.calendar_month,
      title: 'Pase mensual de la clase',
      subtitle: 'Acceso a todas las sesiones de esta clase durante el período.',
      rows: [
        if (start != null && end != null)
          'Vigencia: ${DateFormat('d MMM yyyy', 'es').format(start)} '
              'al ${DateFormat('d MMM yyyy', 'es').format(end)}',
        '$sessions sesiones programadas en el período',
        'Precio mensual: ${money(price, currency)}',
      ],
    );
  }
}

class _VipCard extends ConsumerWidget {
  const _VipCard({required this.organizationId, required this.money});

  final String? organizationId;
  final String Function(num, String) money;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (organizationId == null) {
      return Text(
        'No se pudo identificar la academia.',
        style: TextStyle(color: context.textMuted, fontSize: 13),
      );
    }
    final planAsync = ref.watch(vipPlanProvider(organizationId!));
    return planAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (_, _) => Text(
        'No se pudo cargar el Pase VIP.',
        style: TextStyle(color: context.textMuted, fontSize: 13),
      ),
      data: (plan) {
        if (plan == null) {
          return Text(
            'Esta academia todavía no ofrece Pase VIP.',
            style: TextStyle(color: context.textMuted, fontSize: 13),
          );
        }
        return _VipOffer(plan: plan, money: money);
      },
    );
  }
}

class _VipOffer extends StatelessWidget {
  const _VipOffer({required this.plan, required this.money});

  final VipPlanModel plan;
  final String Function(num, String) money;

  @override
  Widget build(BuildContext context) {
    final names = plan.classes.map((c) => c.title).take(6).join(', ');
    return _OfferCard(
      icon: Icons.stars_rounded,
      title: plan.name,
      subtitle:
          plan.description ??
          (plan.includesAllClasses
              ? 'Acceso a todas las clases publicadas de la academia.'
              : 'Acceso a las clases de los ritmos seleccionados.'),
      rows: [
        '${plan.sessionsCount} sesiones incluidas',
        if (names.isNotEmpty) names,
        'Precio único: ${money(plan.price, plan.currency)}',
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.rows,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<String> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: context.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      row,
                      style: TextStyle(color: context.textMuted, fontSize: 12),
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
