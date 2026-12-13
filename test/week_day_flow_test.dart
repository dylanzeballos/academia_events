import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'package:academia_events/data/models/event_model.dart';
import 'package:academia_events/data/repositories/events_repository.dart';
import 'package:academia_events/features/calendar/week_calendar_view.dart';
import 'package:academia_events/providers/events_provider.dart';
import 'package:academia_events/providers/public_events_provider.dart';

class _FakeEventsRepo implements IEventsRepository {
  _FakeEventsRepo(this.events, {List<EventModel>? timelineEvents})
    : timelineEvents = timelineEvents ?? events;

  final List<EventModel> events;
  final List<EventModel> timelineEvents;

  @override
  Future<List<EventModel>> fetchWeekEvents(DateTime weekReference) async =>
      events;

  @override
  Future<List<EventModel>> fetchTimelineEvents() async => timelineEvents;

  @override
  Future<List<EventModel>> fetchOrganizationEvents(
    String organizationId,
  ) async => events;

  @override
  Future<EventModel> createEvent(Map<String, dynamic> data) =>
      throw UnimplementedError();

  @override
  Future<String> createFullEvent({
    required Map<String, dynamic> eventData,
    required Map<String, dynamic> locationData,
    List<Map<String, dynamic>>? ticketTypesData,
    Uint8List? bannerBytes,
    Uint8List? qrBytes,
    Uint8List? rulesPdfBytes,
    String? venueId,
  }) => throw UnimplementedError();

  @override
  Future<void> updateEvent(String id, Map<String, dynamic> data) =>
      throw UnimplementedError();

  @override
  Future<void> deleteEvent(String id) => throw UnimplementedError();

  @override
  Future<void> setEventSuspension(String id, bool suspended) =>
      throw UnimplementedError();

  @override
  Future<List<EventModel>> fetchAllEvents() async => events;

  @override
  Future<EventModel> fetchEventById(String id) => throw UnimplementedError();
}

EventModel _event({
  required String id,
  required String title,
  required DateTime start,
  required DateTime end,
}) => EventModel(
  id: id,
  title: title,
  organizationId: 'org-1',
  organizationName: 'Org',
  startTime: start,
  endTime: end,
  status: 'published',
);

void main() {
  setUpAll(() {
    Intl.defaultLocale = 'es';
    return initializeDateFormatting('es');
  });

  testWidgets('la lista global separa y ordena próximos y concluidos', (
    tester,
  ) async {
    final now = DateTime.now();
    final timelineEvents = [
      _event(
        id: 'upcoming-later',
        title: 'Próximo posterior',
        start: now.add(const Duration(days: 3)),
        end: now.add(const Duration(days: 3, hours: 2)),
      ),
      _event(
        id: 'completed-older',
        title: 'Concluido anterior',
        start: now.subtract(const Duration(days: 6)),
        end: now.subtract(const Duration(days: 5)),
      ),
      _event(
        id: 'upcoming-soon',
        title: 'Próximo cercano',
        start: now.add(const Duration(days: 1)),
        end: now.add(const Duration(days: 1, hours: 2)),
      ),
      _event(
        id: 'completed-recent',
        title: 'Concluido reciente',
        start: now.subtract(const Duration(days: 2)),
        end: now.subtract(const Duration(days: 1)),
      ),
    ];
    final container = ProviderContainer(
      overrides: [
        eventsRepositoryProvider.overrideWithValue(
          _FakeEventsRepo(const [], timelineEvents: timelineEvents),
        ),
        organizationsWithEventsProvider.overrideWith((ref) async => []),
        publicDanceCategoriesProvider.overrideWith((ref) async => []),
        publicDepartmentsProvider.overrideWith((ref) async => []),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: WeekCalendarView()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ver como lista'));
    await tester.pumpAndSettle();

    expect(find.text('Próximos eventos'), findsOneWidget);
    expect(find.text('Hoy'), findsNothing);
    expect(find.text('Próximo cercano'), findsOneWidget);
    expect(find.text('Próximo posterior'), findsOneWidget);
    expect(find.text('Concluido reciente'), findsNothing);

    final orderedUpcoming = await container.read(timelineEventsProvider.future);
    expect(orderedUpcoming.map((event) => event.id), [
      'completed-older',
      'completed-recent',
      'upcoming-soon',
      'upcoming-later',
    ]);

    await tester.tap(find.text('Eventos concluidos (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Concluido reciente'), findsOneWidget);
    expect(find.text('Concluido anterior'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Concluido reciente')).dy,
      lessThan(tester.getTopLeft(find.text('Concluido anterior')).dy),
    );
  });

  testWidgets('las semanas anteriores muestran sus eventos como concluidos', (
    tester,
  ) async {
    final start = DateTime.now().subtract(const Duration(days: 14));
    final event = _event(
      id: 'completed-week',
      title: 'Evento de una semana pasada',
      start: DateTime(start.year, start.month, start.day, 19),
      end: DateTime(start.year, start.month, start.day, 20),
    );
    final container = ProviderContainer(
      overrides: [
        eventsRepositoryProvider.overrideWithValue(_FakeEventsRepo([event])),
        organizationsWithEventsProvider.overrideWith((ref) async => []),
        publicDanceCategoriesProvider.overrideWith((ref) async => []),
        publicDepartmentsProvider.overrideWith((ref) async => []),
      ],
    );
    addTearDown(container.dispose);
    container.read(selectedWeekProvider.notifier).setWeek(start);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: WeekCalendarView()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(event.title), findsOneWidget);
    expect(find.text('Concluido'), findsOneWidget);
  });
}
