part of 'class_detail_view.dart';

class _InfoTab extends ConsumerWidget {
  const _InfoTab({required this.danceClass, required this.canManage});

  final dynamic danceClass;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasDetails =
        danceClass.danceCategoryName != null ||
        danceClass.instructorName != null ||
        danceClass.capacity != null ||
        danceClass.startTime != null ||
        danceClass.endTime != null ||
        (danceClass.description != null && danceClass.description!.isNotEmpty);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ClassHeader(danceClass: danceClass),
          const SizedBox(height: 16),
          if (hasDetails)
            AppSectionCard(
              title: 'Detalle de la clase',
              icon: Icons.info_outline_rounded,
              children: [
                if (danceClass.danceCategoryName != null)
                  _InfoRow(
                    label: 'Ritmo',
                    value: danceClass.danceCategoryName!,
                  ),
                if (danceClass.instructorName != null)
                  _InfoRow(
                    label: 'Instructor',
                    value: danceClass.instructorName!,
                  ),
                if (danceClass.capacity != null)
                  _InfoRow(label: 'Cupos', value: '${danceClass.capacity}'),
                if (danceClass.startTime != null)
                  _InfoRow(
                    label: 'Inicio',
                    value:
                        '${danceClass.startTime!.day}/${danceClass.startTime!.month}/${danceClass.startTime!.year}',
                  ),
                if (danceClass.endTime != null)
                  _InfoRow(
                    label: 'Fin',
                    value:
                        '${danceClass.endTime!.day}/${danceClass.endTime!.month}/${danceClass.endTime!.year}',
                  ),
                if (danceClass.description != null &&
                    danceClass.description!.isNotEmpty)
                  _InfoRow(
                    label: 'Descripción',
                    value: danceClass.description!,
                  ),
              ],
            ),
          const SizedBox(height: 12),
          AppSectionCard(
            title: 'Precios',
            icon: Icons.payments_outlined,
            trailing: canManage
                ? TextButton(
                    onPressed: () => _editPrices(context, ref, danceClass),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Editar', style: TextStyle(fontSize: 12)),
                  )
                : null,
            children: [
              _InfoRow(
                label: 'Precio por sesión',
                value: '${danceClass.price} ${danceClass.currency}',
              ),
              if (danceClass.priceMonthly > 0)
                _InfoRow(
                  label: 'Pase mensual',
                  value: '${danceClass.priceMonthly} ${danceClass.currency}',
                )
              else
                _InfoRow(label: 'Pase mensual', value: 'No se ofrece'),
            ],
          ),
          if (canManage) ...[
            const SizedBox(height: 16),
            _PublicationCard(danceClass: danceClass),
          ],
        ],
      ),
    );
  }

  Future<void> _editPrices(
    BuildContext context,
    WidgetRef ref,
    dynamic danceClass,
  ) async {
    final result = await showDialog<({String session, String monthly})>(
      context: context,
      builder: (_) => _EditPricesDialog(
        initialSession: (danceClass.price as num?)?.toString() ?? '0',
        initialMonthly: (danceClass.priceMonthly as num?)?.toString() ?? '0',
      ),
    );

    if (result == null || !context.mounted) return;

    try {
      await ref.read(danceClassRepositoryProvider).updateClass(danceClass.id, {
        'price': double.tryParse(result.session.replaceAll(',', '.')) ?? 0,
        'price_monthly':
            double.tryParse(result.monthly.replaceAll(',', '.')) ?? 0,
      });
      ref.invalidate(selectedClassProvider);
      ref.invalidate(orgClassesProvider);
      if (context.mounted) {
        AppFeedback.success(context, 'Precios actualizados.');
      }
    } catch (e) {
      if (context.mounted) AppFeedback.error(context, friendlyError(e));
    }
  }
}

/// El diálogo es dueño de los controladores para liberarlos recién cuando el
/// subárbol termina su animación de salida. Liberarlos afuera, apenas resuelve
/// `showDialog`, hacía que el `TextField` vivo usara un controlador destruido
/// (assert `_dependents.isEmpty` del framework).
class _EditPricesDialog extends StatefulWidget {
  const _EditPricesDialog({
    required this.initialSession,
    required this.initialMonthly,
  });

  final String initialSession;
  final String initialMonthly;

  @override
  State<_EditPricesDialog> createState() => _EditPricesDialogState();
}

class _EditPricesDialogState extends State<_EditPricesDialog> {
  late final TextEditingController _sessionCtrl;
  late final TextEditingController _monthlyCtrl;

  @override
  void initState() {
    super.initState();
    _sessionCtrl = TextEditingController(text: widget.initialSession);
    _monthlyCtrl = TextEditingController(text: widget.initialMonthly);
  }

  @override
  void dispose() {
    _sessionCtrl.dispose();
    _monthlyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.cardBg,
      title: Text('Editar precios', style: TextStyle(color: context.textOnBg)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _sessionCtrl,
            keyboardType: TextInputType.number,
            style: TextStyle(color: context.textOnBg),
            decoration: InputDecoration(
              labelText: 'Precio por sesión (Bs)',
              labelStyle: TextStyle(color: context.textMuted),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _monthlyCtrl,
            keyboardType: TextInputType.number,
            style: TextStyle(color: context.textOnBg),
            decoration: InputDecoration(
              labelText: 'Precio mensual (Bs)',
              helperText: '0 = no ofrecer pase mensual',
              helperStyle: TextStyle(color: context.textMuted, fontSize: 11),
              labelStyle: TextStyle(color: context.textMuted),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
          ),
          onPressed: () => Navigator.pop(context, (
            session: _sessionCtrl.text.trim(),
            monthly: _monthlyCtrl.text.trim(),
          )),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: context.textOnBg, fontSize: 15)),
        ],
      ),
    );
  }
}
