part of 'my_classes_view.dart';

class _VipCounters extends StatelessWidget {
  const _VipCounters({required this.memberships});

  final List<VipMembershipModel> memberships;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < memberships.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _VipCounterCard(membership: memberships[i]),
        ],
      ],
    );
  }
}

class _VipCounterCard extends StatelessWidget {
  const _VipCounterCard({required this.membership});

  final VipMembershipModel membership;

  @override
  Widget build(BuildContext context) {
    final total = membership.sessionsTotal;
    final remaining = membership.sessionsRemaining;
    final used = membership.sessionsUsed;
    final progress = total > 0 ? (used / total).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                size: 18,
                color: AppColors.warning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pase VIP · ${membership.organizationName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$remaining / $total',
                style: TextStyle(
                  color: context.textOnBg,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: context.divider,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            total > 0
                ? 'Te quedan $remaining de $total sesiones de tu Pase VIP.'
                : 'Tu Pase VIP está activo, pero todavía no tiene sesiones configuradas.',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingSheet extends StatelessWidget {
  const _PendingSheet({required this.items});

  final List<PendingMyClass> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 20,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Clases fuera de tu horario',
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'Estas clases están anotadas pero sin acceso. Compra un pase '
                'para verlas en tu horario y poder asistir.',
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
            Divider(height: 1, color: context.divider),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: items.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  color: context.divider.withValues(alpha: 0.6),
                ),
                itemBuilder: (_, index) {
                  final item = items[index];
                  return _PendingRow(
                    item: item,
                    onBuy: item.canBuy
                        ? () =>
                              Navigator.of(context)
                                  .pop((action: _PendingAction.buy, item: item))
                        : null,
                    onRemove: () =>
                        Navigator.of(context)
                            .pop((action: _PendingAction.remove, item: item)),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _PendingRow extends StatelessWidget {
  const _PendingRow({
    required this.item,
    required this.onBuy,
    required this.onRemove,
  });

  final PendingMyClass item;
  final VoidCallback? onBuy;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                item.hasSessions
                    ? Icons.lock_outline_rounded
                    : Icons.event_busy,
                size: 18,
                color: item.hasSessions ? AppColors.warning : context.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.danceClass.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.reason,
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (onBuy != null)
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: onBuy,
                  child: const Text('Comprar pase'),
                ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onRemove,
                icon: const Icon(Icons.remove_circle_outline, size: 15),
                label: const Text('Quitar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PendingOnlyState extends StatelessWidget {
  const _PendingOnlyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          'Tu horario se arma con las clases que tienen un pase activo. '
          'Toca el aviso de arriba para ver las clases pendientes y comprar su pase.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.textMuted,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.school_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Todavía no tienes clases en tu horario',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                'Explora una academia, elige tu clase y compra un pase. '
                'Cuando el pago se confirme, la clase aparece en tu horario.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                minimumSize: const Size(0, AppSizes.buttonHeight),
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
              onPressed: onExplore,
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: const Text('Explorar clases'),
            ),
          ],
        ),
      ),
    );
  }
}
