// lib/features/events/views/event_attendance_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/event_attendance_model.dart';
import '../../../providers/attendance_provider.dart';
import '../../../shared/widgets/attendance_bar_chart.dart';
import '../../../shared/widgets/attendance_donut_chart.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../utils/event_attendance_exporter.dart';


part 'event_attendance_view_p1.dart';
part 'event_attendance_view_p2.dart';
