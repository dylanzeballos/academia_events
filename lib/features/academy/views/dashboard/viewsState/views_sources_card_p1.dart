part of 'views_sources_card.dart';

class ViewsSourcesCard extends StatefulWidget {
  const ViewsSourcesCard({super.key, required this.sources});
  final List<Map<String, dynamic>> sources;

  @override
  State<ViewsSourcesCard> createState() => _ViewsSourcesCardState();
}

class _ViewsSourcesCardState extends State<ViewsSourcesCard> {
  int? _selected;

  static const _palette = [
    AppColors.primary,
    Color(0xFF14B8A6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
  ];

  ({String name, String desc, IconData icon}) _info(String raw) {
    switch (raw.toLowerCase()) {
      case 'qr':
        return (
          name: 'Código QR',
          desc: 'Escanearon tu QR',
          icon: Icons.qr_code_2_rounded,
        );
      case 'web':
        return (
          name: 'Sitio web',
          desc: 'Entraron desde el navegador',
          icon: Icons.language_rounded,
        );
      case 'app':
        return (
          name: 'App',
          desc: 'Te encontraron dentro de la app',
          icon: Icons.smartphone_rounded,
        );
      default:
        final n = raw.isEmpty
            ? 'Otro'
            : raw[0].toUpperCase() + raw.substring(1);
        return (name: n, desc: 'Otro origen', icon: Icons.touch_app_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sources = widget.sources;
    final values = sources
        .map((s) => (s['count'] as num?)?.toDouble() ?? 0)
        .toList();
    final colors = [
      for (var i = 0; i < sources.length; i++) _palette[i % _palette.length],
    ];
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return const SizedBox.shrink();

    final topInfo = _info(sources.first['source']?.toString() ?? '');
    final topPct = (values.first / total * 100).round();

    // Si los datos se refrescan y la lista se acorta, el índice guardado puede
    // quedar fuera de rango: se descarta en lugar de lanzar RangeError.
    final requested = _selected;
    final sel = requested != null && requested < values.length
        ? requested
        : null;
    final centerValue = sel == null ? total.toInt() : values[sel].toInt();
    final centerLabel = sel == null
        ? 'visitas'
        : _info(sources[sel]['source']?.toString() ?? '').name;

    return StatsSectionCard(
      title: 'Origen de las visitas',
      subtitle: 'Toca un origen para resaltarlo',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.first.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(topInfo.icon, color: colors.first, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sources.length == 1
                        ? 'Todas las visitas llegaron por ${topInfo.name}'
                        : 'La mayoría llega por ${topInfo.name} ($topPct%)',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: SizedBox(
              width: 150,
              height: 150,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (_, t, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(150, 150),
                      painter: _DonutPainter(
                        values: values,
                        colors: colors,
                        trackColor: context.divider,
                        progress: t,
                        selected: sel,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(centerValue * t).round()}',
                          style: TextStyle(
                            color: context.textOnBg,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          centerLabel,
                          style: TextStyle(
                            color: sel == null
                                ? context.textMuted
                                : colors[sel],
                            fontSize: 11.5,
                            fontWeight: sel == null
                                ? FontWeight.w500
                                : FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < sources.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == sources.length - 1 ? 0 : 10,
              ),
              child: _SourceRow(
                info: _info(sources[i]['source']?.toString() ?? ''),
                color: colors[i],
                count: values[i].toInt(),
                percent: values[i] / total,
                selected: sel == i,
                dimmed: sel != null && sel != i,
                onTap: () => setState(() => _selected = sel == i ? null : i),
              ),
            ),
        ],
      ),
    );
  }
}
