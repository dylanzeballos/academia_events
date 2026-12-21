// lib/features/academy/views/academy_classes_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/class_presentation.dart';
import '../../../core/utils/screen_orientation.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../providers/dance_class_provider.dart';
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/schedule/genre_filter_bar.dart';
import '../../../shared/widgets/schedule/schedule_grid_body.dart';
import '../../classes/views/class_create_view.dart';
import '../../organization/views/organization_vip_plan_view.dart';
import '../../organization/widgets/vip_monthly_report_sheet.dart';

part 'academy_classes_view_p1.dart';
part 'academy_classes_view_p2.dart';
part 'academy_classes_view_p3.dart';
