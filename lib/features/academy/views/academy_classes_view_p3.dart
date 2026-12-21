part of 'academy_classes_view.dart';

/// Página completa con la configuración del Pase VIP de la academia.
class _VipPlanPage extends StatelessWidget {
  const _VipPlanPage({required this.organizationId});

  final String organizationId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Pase VIP',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () => showVipMonthlyReportSheet(
                context,
                organizationId: organizationId,
              ),
              icon: const Icon(Icons.summarize_outlined, size: 18),
              label: const Text(
                'Reportes',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: OrganizationVipPlanView(organizationId: organizationId),
      ),
    );
  }
}

/// Resumen del horario: cuántas clases están publicadas y cuántas en borrador.
/// Responde de un vistazo "¿esto lo ve el público?" sin abrir cada clase.
class _ScheduleLegend extends StatelessWidget {
  const _ScheduleLegend({required this.entries});

  final List<OrgScheduleEntry> entries;

  @override
  Widget build(BuildContext context) {
    final classIds = entries.map((e) => e.danceClass.id).toSet();
    final draftIds = entries
        .where((e) => !e.danceClass.isPublished)
        .map((e) => e.danceClass.id)
        .toSet();
    final publishedCount = classIds.length - draftIds.length;

    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: context.cardBg,
        border: Border(bottom: BorderSide(color: context.divider)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          children: [
            _LegendStat(
              icon: Icons.check_circle_rounded,
              color: AppColors.success,
              label: publishedCount == 1
                  ? '1 publicada'
                  : '$publishedCount publicadas',
            ),
            if (draftIds.isNotEmpty) ...[
              const SizedBox(width: 14),
              _LegendStat(
                icon: Icons.edit_note_rounded,
                color: AppColors.warning,
                label: draftIds.length == 1
                    ? '1 borrador'
                    : '${draftIds.length} borradores',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendStat extends StatelessWidget {
  const _LegendStat({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: context.textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
