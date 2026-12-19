part of 'events_repository.dart';

abstract interface class IEventsRepository {
  Future<List<EventModel>> fetchWeekEvents(DateTime weekReference);
  Future<List<EventModel>> fetchTimelineEvents();
  Future<List<EventModel>> fetchOrganizationEvents(String organizationId);
  Future<EventModel> createEvent(Map<String, dynamic> data);
  Future<String> createFullEvent({
    required Map<String, dynamic> eventData,
    required Map<String, dynamic> locationData,
    List<Map<String, dynamic>>? ticketTypesData,
    Uint8List? bannerBytes,
    Uint8List? qrBytes,
    Uint8List? rulesPdfBytes,
    String? venueId,
  });
  Future<void> updateEvent(String id, Map<String, dynamic> data);
  Future<void> deleteEvent(String id);
  Future<void> setEventSuspension(String id, bool suspended);

  Future<List<EventModel>> fetchAllEvents();
  Future<EventModel> fetchEventById(String id);
}

class EventsRepository implements IEventsRepository {
  const EventsRepository({this.service = const EventsService()});

  final EventsService service;

  @override
  Future<List<EventModel>> fetchWeekEvents(DateTime weekReference) async {
    final start = DateTime(
      weekReference.year,
      weekReference.month,
      weekReference.day,
    );
    final end = start.add(const Duration(days: 7));

    final rows = await service.fetchWeekEvents(
      start.toUtc().toIso8601String(),
      end.toUtc().toIso8601String(),
    );

    final events = rows.map((row) => EventModel.fromJson(row)).toList();
    return _assignColors(events);
  }

  @override
  Future<List<EventModel>> fetchTimelineEvents() async {
    final rows = await service.fetchTimelineEvents();
    final events = rows.map((row) => EventModel.fromJson(row)).toList();
    return _assignColors(events);
  }

  @override
  Future<List<EventModel>> fetchOrganizationEvents(
    String organizationId,
  ) async {
    final rows = await service.fetchOrganizationEvents(organizationId);
    return rows.map((row) => EventModel.fromJson(row)).toList();
  }

  @override
  Future<EventModel> createEvent(Map<String, dynamic> data) async {
    final row = await service.insertEvent(data);
    return EventModel.fromJson(row);
  }

  @override
  Future<List<EventModel>> fetchAllEvents() async {
    final rows = await service.fetchAllEvents();
    final events = rows.map((row) => EventModel.fromJson(row)).toList();
    return _assignColors(events);
  }

  @override
  Future<EventModel> fetchEventById(String id) async {
    final row = await service.fetchEventById(id);
    return EventModel.fromJson(row);
  }

  @override
  Future<String> createFullEvent({
    required Map<String, dynamic> eventData,
    required Map<String, dynamic> locationData,
    List<Map<String, dynamic>>? ticketTypesData,
    Uint8List? bannerBytes,
    Uint8List? qrBytes,
    Uint8List? rulesPdfBytes,
    String? venueId,
  }) async {
    final payload = Map<String, dynamic>.from(eventData);

    final eventRow = await service.insertEvent(payload);
    final eventId = eventRow['id'] as String;

    // El banner se sube después de crear el evento para que el path incluya el
    // id (`<eventId>/banner`). Así la policy de Storage puede validar que el
    // usuario pertenece a la academia dueña del evento.
    if (bannerBytes != null) {
      try {
        final imageUrl = await service.uploadImage(
          'event-banners',
          '$eventId/banner',
          bannerBytes,
        );
        await service.updateEvent(eventId, {'cover_image_url': imageUrl});
      } catch (e) {
        // El evento ya existe; se puede reintentar la portada desde el detalle.
        debugPrint(
          '[EVENTS] No se pudo subir el banner del evento $eventId: $e',
        );
      }
    }

    if (rulesPdfBytes != null) {
      final pdfUrl = await service.uploadRulesPdf(eventId, rulesPdfBytes);
      await service.updateEvent(eventId, {'rules_pdf_url': pdfUrl});
    }

    if ((locationData['location_name'] as String?)?.isNotEmpty == true ||
        (locationData['address_line_1'] as String?)?.isNotEmpty == true ||
        locationData['department_id'] != null) {
      await service.insertLocation({'event_id': eventId, ...locationData});
    }

    if (qrBytes != null) {
      final qrUrl = await service.uploadImage(
        'event-qrs',
        '$eventId/qr',
        qrBytes,
      );
      await service.insertEventImage(eventId, qrUrl);
    }

    if (venueId != null && venueId.isNotEmpty) {
      final defaultPrice =
          (ticketTypesData?.firstOrNull?['price'] as num?)?.toDouble() ?? 50.0;
      await service.cloneVenueSeats(
        eventId: eventId,
        venueId: venueId,
        defaultPrice: defaultPrice,
      );
    }

    if (ticketTypesData != null && ticketTypesData.isNotEmpty) {
      final ticketsWithEventId = ticketTypesData
          .map((t) => {...t, 'event_id': eventId})
          .toList();
      await service.insertTicketTypes(ticketsWithEventId);
    }

    return eventId;
  }

  @override
  Future<void> updateEvent(String id, Map<String, dynamic> data) async {
    await service.updateEvent(id, data);
  }

  @override
  Future<void> deleteEvent(String id) async {
    await service.deleteEvent(id);
  }

  @override
  Future<void> setEventSuspension(String id, bool suspended) async {
    await service.setEventSuspension(id, suspended);
  }

  List<EventModel> _assignColors(List<EventModel> events) {
    final result = <EventModel>[];
    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      final usedColors = result
          .where((e) => e.overlapsWith(event))
          .map((e) => e.colorIndex)
          .toSet();

      var colorIndex = 0;
      while (usedColors.contains(colorIndex)) {
        colorIndex++;
      }
      result.add(event.copyWith(colorIndex: colorIndex));
    }
    return result;
  }
}

// ─── REPOSITORY DE CLASES ──────────────────────────────────────────

abstract interface class IClassesRepository {
  Future<List<ClassModel>> fetchOrganizationClasses(String organizationId);
  Future<ClassModel> createClass(Map<String, dynamic> data);
  Future<void> updateClass(String id, Map<String, dynamic> data);
  Future<void> deleteClass(String id);
  Future<List<EventModel>> fetchWeekClasses(DateTime weekReference);
}
