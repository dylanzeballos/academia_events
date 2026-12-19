part of 'admin_dashboard_view.dart';

extension _AdminDashboardRecordFormatting on _AdminDashboardViewState {
  String _recordTitle(Map<String, dynamic> row) {
    return switch (_section) {
      AdminSection.users => _personName(row) ?? 'Usuario',
      AdminSection.organizations => _text(row['name']) ?? 'Academia',
      AdminSection.events => _text(row['title']) ?? 'Evento',
      AdminSection.categories => _text(row['name']) ?? 'Categoría',
      AdminSection.classes => _text(row['title']) ?? 'Clase',
      AdminSection.memberships =>
        _relatedName(row['organizations']) ??
            _relatedName(row['subscription_plans']) ??
            'Membresía',
      AdminSection.payments =>
        _money(row['amount'], row['currency']) ??
            DisplayLabels.paymentType(row['payment_type']),
      AdminSection.publicationPayments =>
        _money(row['amount'], row['currency']) ?? 'Pago de publicación',
      AdminSection.sales =>
        _text(row['order_number']) ?? _relatedName(row['events']) ?? 'Venta',
      AdminSection.payouts =>
        _money(row['amount'], row['currency']) ?? 'Liquidación',
      AdminSection.audit => DisplayLabels.action(row['action']),
      AdminSection.dashboard => _text(row['title']) ?? 'Evento',
      AdminSection.pagosya => 'PagosYa',
    };
  }

  String _recordDetail(Map<String, dynamic> row) {
    final values = <String?>[];

    switch (_section) {
      case AdminSection.users:
        final email = _text(row['email']);
        final phone = _text(row['phone_number']);
        final roles = row['roles'];
        final roleLabels = roles is List
            ? roles
                  .map((role) => DisplayLabels.role(role))
                  .where((label) => label.isNotEmpty)
                  .toSet()
                  .join(', ')
            : null;
        values.addAll([
          if (email != null) 'Correo: $email',
          if (phone != null) 'Tel: $phone',
          if (roleLabels != null && roleLabels.isNotEmpty) 'Rol: $roleLabels',
          _date(row['created_at']),
        ]);
      case AdminSection.organizations:
        final membership = row['membership'];
        String? plan;
        String? membershipEnd;
        if (membership is Map) {
          final planName = _text(membership['name']);
          final membershipStatus = _text(membership['status']);
          membershipEnd = _date(membership['period_end']);
          if (planName != null) {
            plan = membershipStatus == null
                ? planName
                : '$planName (${DisplayLabels.status(membershipStatus)})';
          }
        }
        final eventsCount = row['events_count'];
        final classesCount = row['classes_count'];
        final verified = row['is_verified'];
        values.addAll([
          if (_text(row['email']) != null) 'Correo: ${_text(row['email'])}',
          if (_text(row['phone_number']) != null)
            'Tel: ${_text(row['phone_number'])}',
          _text(row['location_name']),
          if (plan != null) 'Plan: $plan',
          if (eventsCount != null || classesCount != null)
            '${eventsCount ?? 0} eventos · ${classesCount ?? 0} clases',
          if (verified is bool)
            verified ? 'Academia verificada' : 'Sin verificar',
          if (membershipEnd != null) 'Membresía vence: $membershipEnd',
          _date(row['created_at']),
        ]);
      case AdminSection.events:
        final category =
            _text(row['category_name']) ??
            _relatedName(row['event_categories']);
        final publicationPaid = row['publication_paid'] == true;
        values.addAll([
          _relatedName(row['organizations']),
          if (category != null) 'Categoría: $category',
          if (row['start_at'] != null) 'Inicio: ${_date(row['start_at'])}',
          if (row['status'] != null)
            'Publicación: ${DisplayLabels.status(row['status'])}',
          'Pago de publicación: ${publicationPaid ? 'registrado' : 'pendiente'}',
          if (row['moderation_reason'] != null)
            'Motivo: ${row['moderation_reason']}',
          _date(row['created_at']),
        ]);
      case AdminSection.categories:
        final eventsCount = row['events_count'];
        values.addAll([
          if (eventsCount != null) 'Eventos: $eventsCount',
          _date(row['created_at']),
        ]);
      case AdminSection.classes:
        final category = _relatedName(row['dance_categories']);
        final price = _money(row['price'], row['currency']);
        final monthlyPrice = _money(row['price_monthly'], row['currency']);
        values.addAll([
          _relatedName(row['organizations']),
          if (category != null) 'Categoría: $category',
          if (row['start_at'] != null) 'Inicio: ${_date(row['start_at'])}',
          if (price != null) 'Sesión: $price',
          if (monthlyPrice != null) 'Mensual: $monthlyPrice',
          if (row['status'] != null)
            'Publicación: ${DisplayLabels.status(row['status'])}',
          _date(row['created_at']),
        ]);
      case AdminSection.memberships:
        final plan = row['subscription_plans'];
        String? planLabel;
        if (plan is Map) {
          final planName = _text(plan['name']);
          final interval = DisplayLabels.interval(
            row['billing_interval'] ?? plan['interval'],
          );
          final price = _money(plan['price'], plan['currency']);
          planLabel = [?planName, interval, ?price].join(' · ');
        }
        final paymentStatus = _text(row['payment_status']);
        final start = _date(row['current_period_start']);
        final end = _date(row['current_period_end']);
        values.addAll([
          if (planLabel != null && planLabel.isNotEmpty) 'Plan: $planLabel',
          if (paymentStatus != null)
            'Pago: ${DisplayLabels.status(paymentStatus)}',
          if (start != null && end != null)
            'Período: $start → $end'
          else if (start != null)
            'Desde: $start',
          _date(row['created_at']),
        ]);
      case AdminSection.payments:
        final plan = _relatedName(row['subscription_plans']);
        final orderNumber = _text(row['order_number']);
        values.addAll([
          _relatedName(row['organizations']),
          'Tipo: ${DisplayLabels.paymentType(row['payment_type'])}',
          if (plan != null) 'Plan: $plan',
          if (orderNumber != null) 'Orden: $orderNumber',
          if (row['provider'] != null)
            'Proveedor: ${DisplayLabels.provider(row['provider'])}',
          if (row['paid_at'] != null) 'Pagado: ${_date(row['paid_at'])}',
          if (row['created_at'] != null)
            'Registrado: ${_date(row['created_at'])}',
        ]);
      case AdminSection.publicationPayments:
        final payment = row['payments'];
        String? paymentLabel;
        if (payment is Map) {
          final status = _text(payment['status']);
          final provider = _text(payment['provider']);
          paymentLabel = [
            if (status != null) DisplayLabels.status(status),
            if (provider != null) DisplayLabels.provider(provider),
          ].join(' · ');
        }
        values.addAll([
          _relatedName(row['events']),
          if (paymentLabel != null && paymentLabel.isNotEmpty)
            'Pago: $paymentLabel',
          if (row['paid_at'] != null) 'Pagado: ${_date(row['paid_at'])}',
          if (row['created_at'] != null)
            'Registrado: ${_date(row['created_at'])}',
        ]);
      case AdminSection.sales:
        final subtotal = row['subtotal'];
        final fee = row['platform_fee'];
        String? organizer;
        if (subtotal is num && fee is num) {
          organizer = _money(subtotal - fee, row['currency']);
        }
        values.addAll([
          _relatedName(row['events']),
          if (_relatedName(row['profiles']) != null)
            'Comprador: ${_relatedName(row['profiles'])}',
          if (row['total_amount'] != null)
            'Total: ${_money(row['total_amount'], row['currency'])}',
          if (fee != null) 'Comisión: ${_money(fee, row['currency'])}',
          if (organizer != null) 'Organizador: $organizer',
          _date(row['created_at']),
        ]);
      case AdminSection.payouts:
        final metadata = row['metadata'];
        final reference = metadata is Map ? _text(metadata['reference']) : null;
        final start = _date(row['period_start']);
        final end = _date(row['period_end']);
        values.addAll([
          _relatedName(row['organizations']),
          if (start != null && end != null)
            'Período: $start → $end'
          else if (start != null)
            'Desde: $start',
          if (reference != null) 'Referencia: $reference',
          if (row['provider'] != null)
            'Proveedor: ${DisplayLabels.provider(row['provider'])}',
          if (row['processed_at'] != null)
            'Procesado: ${_date(row['processed_at'])}',
          if (row['created_at'] != null)
            'Registrado: ${_date(row['created_at'])}',
        ]);
      case AdminSection.audit:
        final person = _relatedName(row['profiles']);
        final entityType = _text(row['entity_type']);
        final entityId = _shortId(row['entity_id']);
        final newValues = row['new_values'];
        final changedFields = newValues is Map && newValues.isNotEmpty
            ? newValues.keys.take(3).join(', ')
            : null;
        values.addAll([
          ?person,
          if (entityType != null)
            'Entidad: $entityType${entityId == null ? '' : ' · $entityId'}',
          if (changedFields != null) 'Campos: $changedFields',
          _date(row['created_at']),
        ]);
      case AdminSection.dashboard:
        values.addAll([
          _relatedName(row['organizations']),
          _date(row['created_at']),
        ]);
      case AdminSection.pagosya:
        break;
    }

    return values
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .join(' · ');
  }

  String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  String? _personName(Map<dynamic, dynamic> row) {
    final first = _text(row['first_name']);
    final last = _text(row['last_name']);
    final name = [first, last].whereType<String>().join(' ').trim();
    if (name.isNotEmpty) return name;
    return _text(row['phone_number']);
  }

  String? _relatedName(Object? related) {
    if (related is! Map) return null;
    final direct = _text(related['name']) ?? _text(related['title']);
    if (direct != null) return direct;
    return _personName(related);
  }

  String? _money(Object? value, Object? currency) {
    final amount = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    if (amount == null) return null;
    final code = _text(currency) ?? 'BOB';
    return formatMoney(amount, code);
  }

  String? _date(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return text.split('T').first;
    return DateFormat('yyyy-MM-dd').format(parsed.toLocal());
  }

  String? _shortId(Object? value) {
    final text = _text(value);
    if (text == null) return null;
    return text.length <= 8 ? text : '${text.substring(0, 8)}…';
  }
}
