part of 'admin_dashboard_view.dart';

class _DashboardSummary extends StatelessWidget {
  const _DashboardSummary({
    required this.rows,
    required this.totalEvents,
    required this.pendingEvents,
    required this.approvedEvents,
    required this.dueCommissions,
    required this.onOpen,
    required this.onRefresh,
  });

  final List<Map<String, dynamic>> rows;
  final int totalEvents;
  final int pendingEvents;
  final int approvedEvents;
  final int dueCommissions;
  final ValueChanged<AdminSection> onOpen;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final pending = pendingEvents;
    final approved = approvedEvents;

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth > 1080
            ? (constraints.maxWidth - 1000) / 2
            : 24.0;
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 32),
            children: [
              AppInfoCard(
                icon: pending == 0
                    ? Icons.check_circle_outline
                    : Icons.hourglass_top_outlined,
                color: pending == 0 ? AppColors.success : AppColors.warning,
                title: pending == 0
                    ? 'Sin eventos pendientes'
                    : '$pending ${pending == 1 ? 'evento pendiente' : 'eventos pendientes'} de revisión',
                message: pending == 0
                    ? 'Los eventos aprobados ya están visibles para el público.'
                    : 'Revisa los eventos enviados por las academias y aprobalos o rechazalos.',
              ),
              if (pending != 0) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: () => onOpen(AdminSection.events),
                    icon: const Icon(Icons.rule_outlined, size: 18),
                    label: const Text('Revisar eventos'),
                  ),
                ),
              ],
              if (dueCommissions > 0) ...[
                const SizedBox(height: 12),
                AppInfoCard(
                  icon: Icons.percent_rounded,
                  color: AppColors.warning,
                  title: dueCommissions == 1
                      ? '1 academia debe comisión'
                      : '$dueCommissions academias deben comisión',
                  message:
                      'Revisa las facturas de la comisión de Beat Dance y genera '
                      'el QR de pago en el panel de PagosYa.',
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: () => onOpen(AdminSection.pagosya),
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('Ver comisiones'),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Accesos rápidos',
                style: TextStyle(
                  color: context.textOnBg,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                  border: Border.all(color: context.divider),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < _shortcuts.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: context.divider),
                      ListTile(
                        leading: Icon(
                          _shortcuts[i].icon,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        title: Text(
                          _shortcuts[i].section.label,
                          style: TextStyle(
                            color: context.textOnBg,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          _shortcuts[i].description,
                          style: TextStyle(
                            color: context.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: context.textMuted,
                          size: 20,
                        ),
                        onTap: () => onOpen(_shortcuts[i].section),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Revisión reciente',
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (rows.isNotEmpty)
                    Text(
                      '$approved ${approved == 1 ? 'aprobado' : 'aprobados'} de $totalEvents',
                      style: TextStyle(color: context.textMuted, fontSize: 12),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSizes.paddingMedium),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    border: Border.all(color: context.divider),
                  ),
                  child: Text(
                    'Todavía no hay eventos para revisar. Cuando una academia envíe uno, aparecerá acá.',
                    style: TextStyle(
                      color: context.textMuted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    border: Border.all(color: context.divider),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < rows.take(8).length; i++) ...[
                        if (i > 0) Divider(height: 1, color: context.divider),
                        ListTile(
                          leading: const Icon(
                            Icons.event_note_outlined,
                            size: 22,
                          ),
                          title: Text(
                            rows[i]['title']?.toString() ?? 'Evento',
                            style: TextStyle(
                              color: context.textOnBg,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            DisplayLabels.status(
                              rows[i]['moderation_status'],
                              fallback: 'Sin moderación',
                            ),
                            style: TextStyle(
                              color: context.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: context.textMuted,
                            size: 20,
                          ),
                          onTap: () => onOpen(AdminSection.events),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
