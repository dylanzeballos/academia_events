part of 'class_pass_purchase_sheet.dart';

class _SessionsSelector extends ConsumerStatefulWidget {
  const _SessionsSelector({
    required this.enrollment,
    required this.selected,
    required this.money,
    required this.onToggle,
    this.onAvailability,
  });

  final ClassEnrollmentModel enrollment;
  final Set<String> selected;
  final String Function(num, String) money;
  final ValueChanged<String> onToggle;

  /// Avisa si la clase tiene o no sesiones comprables.
  final ValueChanged<bool>? onAvailability;

  @override
  ConsumerState<_SessionsSelector> createState() => _SessionsSelectorState();
}

class _SessionsSelectorState extends ConsumerState<_SessionsSelector> {
  /// Una clase recurrente puede tener 150+ sesiones al año: se piden de a
  /// bloques a la base y, además, se muestran de a 3 en pantalla.
  static const int _pageSize = 12;
  static const int _visibleStep = 3;

  final List<PurchasableSession> _sessions = [];
  int _visibleCount = _visibleStep;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

  /// Filtro por defecto: próximas 4 semanas (nadie compra a 10 meses).
  bool _onlyNextWeeks = true;

  @override
  void initState() {
    super.initState();
    _loadPage(reset: true);
  }

  Future<void> _loadPage({required bool reset}) async {
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
        _visibleCount = _visibleStep;
      } else {
        _loadingMore = true;
      }
    });

    try {
      final repo = ref.read(classPurchaseRepositoryProvider);
      final page = await repo.fetchPurchasableSessions(
        widget.enrollment.danceClassId,
        limit: _pageSize + 1,
        offset: reset ? 0 : _sessions.length,
        weeks: _onlyNextWeeks ? 4 : null,
      );
      if (!mounted) return;

      final hasMore = page.length > _pageSize;
      final slice = hasMore ? page.take(_pageSize).toList() : page;

      setState(() {
        if (reset) _sessions.clear();
        _sessions.addAll(slice);
        _hasMore = hasMore;
        _loading = false;
        _loadingMore = false;
      });
      widget.onAvailability?.call(_sessions.isNotEmpty || _hasMore);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = friendlyError(e);
      });
    }
  }

  void _setFilter(bool onlyNextWeeks) {
    if (_onlyNextWeeks == onlyNextWeeks) return;
    setState(() => _onlyNextWeeks = onlyNextWeeks);
    _loadPage(reset: true);
  }

  /// Cuántas se van a revelar en el próximo "Ver más" (3, o menos si quedan
  /// pocas descargadas).
  int get _nextReveal {
    final hidden = _sessions.length - _visibleCount;
    return hidden < _visibleStep ? hidden : _visibleStep;
  }

  /// Muestra 3 más. Si ya están descargadas, es instantáneo; si no, pide otra
  /// página a la base antes de revelar.
  Future<void> _showMore() async {
    if (_visibleCount < _sessions.length) {
      final next = _visibleCount + _visibleStep;
      setState(
        () => _visibleCount = next > _sessions.length ? _sessions.length : next,
      );
      return;
    }

    if (!_hasMore || _loadingMore) return;
    await _loadPage(reset: false);
    if (!mounted) return;
    final next = _visibleCount + _visibleStep;
    setState(
      () => _visibleCount = next > _sessions.length ? _sessions.length : next,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reintentar'),
            onPressed: () => _loadPage(reset: true),
          ),
        ],
      );
    }

    final total = _sessions
        .where((s) => widget.selected.contains(s.id))
        .fold<double>(0, (sum, s) => sum + s.pricePerSession);
    final currency = _sessions.isNotEmpty ? _sessions.first.currency : 'BOB';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Próximas 4 semanas')),
            ButtonSegment(value: false, label: Text('Todas')),
          ],
          selected: {_onlyNextWeeks},
          showSelectedIcon: false,
          onSelectionChanged: (value) => _setFilter(value.first),
        ),
        const SizedBox(height: 10),
        // Resumen arriba: queda visible aunque la lista sea larga.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.selected.isEmpty
                    ? 'Elige tus sesiones'
                    : '${widget.selected.length} sesión(es)',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (widget.selected.isNotEmpty)
                Text(
                  widget.money(total, currency),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_sessions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _onlyNextWeeks
                  ? 'No hay sesiones en las próximas 4 semanas. Prueba con "Todas".'
                  : 'No hay sesiones programadas para comprar.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textMuted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          )
        else ...[
          for (final session in _sessions.take(_visibleCount))
            _SessionChoice(
              session: session,
              checked: widget.selected.contains(session.id),
              money: widget.money,
              onChanged: session.isSelectable
                  ? () => widget.onToggle(session.id)
                  : null,
            ),
          const SizedBox(height: 4),
          if (_visibleCount < _sessions.length || _hasMore)
            OutlinedButton.icon(
              icon: _loadingMore
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more_rounded, size: 18),
              label: Text(
                _sessions.length > _visibleCount
                    ? 'Ver $_nextReveal más'
                    : 'Ver más sesiones',
              ),
              onPressed: _loadingMore ? null : _showMore,
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'No hay más sesiones disponibles.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.textMuted, fontSize: 11.5),
              ),
            ),
        ],
      ],
    );
  }
}
