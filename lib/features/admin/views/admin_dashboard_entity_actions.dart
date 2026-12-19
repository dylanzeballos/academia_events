part of 'admin_dashboard_view.dart';

extension _AdminDashboardEntityActions on _AdminDashboardViewState {
  Widget _organizationActions(Map<String, dynamic> row) {
    final id = row['id']?.toString() ?? '';
    final active = row['is_active'] == true;
    final name = row['name']?.toString() ?? 'esta academia';
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          onPressed: () => _setOrganizationActive(id, name, active),
          icon: Icon(
            active ? Icons.pause_circle_outline : Icons.play_circle_outline,
            size: 18,
          ),
          label: Text(active ? 'Suspender academia' : 'Activar academia'),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.error,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          onPressed: () => _deleteOrganization(id, name),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('Eliminar academia'),
        ),
      ],
    );
  }

  Future<void> _deleteOrganization(String id, String name) async {
    final ok = await showAppConfirm(
      context,
      title: 'Eliminar academia',
      message:
          '¿Eliminar definitivamente "$name"? La academia dejará de estar '
          'visible y no podrá operar. Solo se permite si no tiene estudiantes '
          'inscritos, eventos vigentes con entradas ni pagos pendientes.',
      confirmLabel: 'Eliminar',
      isDangerous: true,
      icon: Icons.delete_outline,
    );
    if (!ok) return;
    try {
      await _service.deleteOrganization(id);
      await _refresh();
      ref.invalidate(organizationsWithEventsProvider);
      if (mounted) AppFeedback.success(context, 'Academia eliminada.');
    } catch (e) {
      if (mounted) {
        AppFeedback.error(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  Future<void> _setOrganizationActive(
    String id,
    String name,
    bool currentlyActive,
  ) async {
    final ok = await showAppConfirm(
      context,
      title: currentlyActive ? 'Suspender academia' : 'Activar academia',
      message: currentlyActive
          ? '¿Suspender "$name"? No podrá operar mientras esté suspendida.'
          : '¿Activar "$name" nuevamente?',
      confirmLabel: currentlyActive ? 'Suspender' : 'Activar',
      isDangerous: currentlyActive,
    );
    if (!ok) return;
    await _run(() => _service.setOrganizationActive(id, !currentlyActive));
    ref.invalidate(organizationsWithEventsProvider);
  }

  Widget _membershipActions(Map<String, dynamic> row) {
    final id = row['id'].toString();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _action(
          'Verificar y activar',
          Icons.verified,
          () => _verifyMembership(id, true),
        ),
        _action(
          'Rechazar',
          Icons.cancel_outlined,
          () => _verifyMembership(id, false),
        ),
      ],
    );
  }

  Future<void> _verifyMembership(String id, bool approve) async {
    final ok = await showAppConfirm(
      context,
      title: approve ? 'Activar membresía' : 'Rechazar membresía',
      message: approve
          ? '¿Confirmas que el pago fue verificado y activas la membresía?'
          : '¿Rechazar esta solicitud de membresía?',
      confirmLabel: approve ? 'Activar' : 'Rechazar',
      isDangerous: !approve,
      icon: approve ? Icons.verified_outlined : Icons.cancel_outlined,
    );
    if (!ok) return;
    await _run(() => _service.verifyMembership(id, approve));
    ref.invalidate(organizationsWithEventsProvider);
  }

  Widget _payoutStatusActions(Map<String, dynamic> row) {
    final id = row['id'].toString();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _action(
          'Marcar liquidada',
          Icons.check_circle_outline,
          () => _setPayoutStatus(id, 'paid'),
        ),
        _action(
          'Marcar fallida',
          Icons.error_outline,
          () => _setPayoutStatus(id, 'failed'),
        ),
      ],
    );
  }

  Future<void> _setPayoutStatus(String id, String status) async {
    final isPaid = status == 'paid';
    final ok = await showAppConfirm(
      context,
      title: isPaid
          ? 'Marcar liquidación como pagada'
          : 'Marcar liquidación como fallida',
      message: isPaid
          ? '¿Confirmas que la liquidación fue pagada?'
          : '¿Marcar esta liquidación como fallida?',
      confirmLabel: 'Confirmar',
      isDangerous: !isPaid,
    );
    if (!ok) return;
    await _run(() => _service.setPayoutStatus(id, status));
  }

  Widget _payoutButton(Map<String, dynamic> row) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: () => _registerPayout(row),
      icon: const Icon(Icons.payments_outlined, size: 18),
      label: const Text('Registrar liquidación'),
    ),
  );

  Widget _action(String label, IconData icon, VoidCallback onPressed) =>
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label),
      );

  Future<void> _registerPayout(Map<String, dynamic> organization) async {
    final name = organization['name']?.toString() ?? 'la academia';
    final amountText = await showAppPrompt(
      context,
      title: 'Registrar liquidación',
      message: 'Monto a liquidar a $name.',
      label: 'Monto en Bs',
      confirmLabel: 'Continuar',
    );
    if (amountText == null) return;
    if (!mounted) return;
    final amount = double.tryParse(amountText.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      AppFeedback.warning(context, 'Ingresa un monto válido.');
      return;
    }
    final reference = await showAppPrompt(
      context,
      title: 'Referencia de liquidación',
      message: 'Número de comprobante o referencia del pago (opcional).',
      label: 'Referencia',
      confirmLabel: 'Continuar',
    );
    if (reference == null || !mounted) return;
    final ok = await showAppConfirm(
      context,
      title: 'Confirmar liquidación',
      message: 'Se registrará una liquidación de Bs $amount a $name.',
      confirmLabel: 'Registrar',
      icon: Icons.payments_outlined,
    );
    if (!ok) return;
    await _run(
      () => _service.registerPayout(
        organizationId: organization['id'].toString(),
        amount: amount,
        reference: reference,
      ),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _refresh();
      if (mounted) AppFeedback.success(context, 'Cambios guardados.');
    } catch (error) {
      if (mounted) AppFeedback.error(context, friendlyError(error));
    }
  }
}
