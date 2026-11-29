import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/event_order_model.dart';
import '../data/models/event_ticket_group.dart';
import '../data/models/event_ticket_model.dart';
import '../data/models/ticket_type_model.dart';
import '../data/repositories/ticket_repository.dart';

final ticketRepositoryProvider = Provider<ITicketRepository>((ref) {
  return const TicketRepository();
});

final eventTicketTypesProvider = FutureProvider.autoDispose
    .family<List<TicketTypeModel>, String>((ref, eventId) async {
      final repo = ref.watch(ticketRepositoryProvider);
      return repo.fetchTicketTypes(eventId);
    });

/// Creá la orden de compra. El pago se completa en PagosYa y se confirma
/// únicamente por el webhook/reconciliador del backend.
final purchaseTicketsProvider = FutureProvider.autoDispose
    .family<
      EventOrderModel,
      ({String ticketTypeId, int quantity, List<String>? attendeeNames})
    >((ref, args) async {
      final repo = ref.watch(ticketRepositoryProvider);

      return repo.createEventOrder(
        ticketTypeId: args.ticketTypeId,
        quantity: args.quantity,
        attendeeNames: args.attendeeNames,
      );
    });

/// Tickets sin agrupar (lista plana de tickets individuales)
final userEventTicketsProvider =
    FutureProvider.autoDispose<List<EventTicketModel>>((ref) async {
      final repo = ref.watch(ticketRepositoryProvider);
      return repo.fetchUserEventTickets();
    });

final userGroupedTicketsProvider =
    FutureProvider.autoDispose<List<EventGroupWithOrders>>((ref) async {
      final repo = ref.watch(ticketRepositoryProvider);
      final rawList = await repo.fetchRawUserEventTickets();

      final Map<String, EventGroupWithOrders> eventMap = {};
      final Map<String, Map<String, OrderPurchaseItem>> orderMapByEvent = {};

      for (final row in rawList) {
        final type = _asMap(row['ticket_types']);
        final event = type == null ? null : _asMap(type['events']);
        final eventId = event?['id']?.toString();
        final ticketId = row['id']?.toString();
        final ticketNumber = row['ticket_number']?.toString();
        if (event == null || eventId == null || ticketId == null) {
          debugPrint('[TICKETS] Fila sin evento o ticket válido: ${row['id']}');
          continue;
        }

        // Si order_id viene nulo, agrupamos por el minuto exacto de creación del lote
        final rawCreatedAt = row['created_at']?.toString() ?? '';
        final minuteBatch = rawCreatedAt.length >= 16
            ? rawCreatedAt.substring(0, 16)
            : rawCreatedAt;
        final orderKey = (row['order_id']?.toString()) ?? 'batch_$minuteBatch';

        final qrToken = (row['qr_data']?.toString()) ?? ticketNumber ?? '';

        // Captura el nombre del asistente desde la respuesta de la base de datos
        final attendeeName = row['attendee_name']?.toString();

        final ticketItem = SingleTicketItem(
          ticketId: ticketId,
          ticketNumber: ticketNumber ?? '',
          qrToken: qrToken,
          attendeeName: attendeeName, // <-- Se pasa al item individual
        );

        // 1. Inicializar contenedor del Evento
        if (!eventMap.containsKey(eventId)) {
          eventMap[eventId] = EventGroupWithOrders(
            eventId: eventId,
            eventTitle: event['title']?.toString() ?? 'Evento',
            coverImageUrl: event['cover_image_url']?.toString(),
            eventStartAt: event['start_at'] != null
                ? DateTime.tryParse(event['start_at'].toString())?.toLocal()
                : null,
            orders: [],
          );
          orderMapByEvent[eventId] = {};
        }

        // 2. Inicializar la Orden dentro del Evento o agregar el ticket al lote
        final eventOrders = orderMapByEvent[eventId]!;
        if (!eventOrders.containsKey(orderKey)) {
          eventOrders[orderKey] = OrderPurchaseItem(
            orderId: orderKey,
            orderNumber: (ticketNumber ?? '').split('-').first,
            purchaseDate:
                DateTime.tryParse(rawCreatedAt)?.toLocal() ?? DateTime.now(),
            ticketTypeName: type?['name']?.toString() ?? 'Entrada general',
            tickets: [ticketItem],
          );
        } else {
          eventOrders[orderKey]!.tickets.add(ticketItem);
        }
      }

      // Asignar las órdenes ordenadas cronológicamente a cada evento
      for (final eventId in eventMap.keys) {
        final ordersList = orderMapByEvent[eventId]!.values.toList();
        ordersList.sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
        eventMap[eventId]!.orders.addAll(ordersList);
      }

      return eventMap.values.toList();
    });

/// Convierte un valor dinámico de PostgREST a un mapa, o `null` si no lo es.
Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}
