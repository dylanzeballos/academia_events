// lib/features/calendar/week_calendar_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/event_model.dart';
import '../../../data/models/public_event_data.dart';
import '../../../providers/events_provider.dart';
import '../../../providers/public_events_provider.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/schedule/schedule_view_toggle.dart';
import '../public/widgets/event_filters_bar.dart';
import '../public/widgets/event_search_bar.dart';
import 'widgets/academy_carousel.dart';
import 'widgets/event_preview_sheet.dart';
import 'widgets/week_column.dart';

part 'week_calendar_state.dart';
part 'week_calendar_agenda.dart';
part 'week_calendar_agenda_headers.dart';
part 'week_calendar_event_card.dart';
part 'week_calendar_event_info.dart';

enum _ScheduleView { agenda, week }

/// Horario semanal con una agenda tipo feed y una grilla semanal opcional.
class WeekCalendarView extends ConsumerStatefulWidget {
  const WeekCalendarView({super.key});

  @override
  ConsumerState<WeekCalendarView> createState() => _WeekCalendarViewState();
}
