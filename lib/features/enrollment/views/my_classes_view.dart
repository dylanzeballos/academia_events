// lib/features/enrollment/views/my_classes_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/screen_orientation.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/class_access.dart';
import '../../../data/models/vip_plan_model.dart';
import '../../../providers/checkin_provider.dart';
import '../../../providers/class_enrollment_provider.dart';
import '../../../providers/class_purchase_provider.dart';
import '../../../shared/widgets/app_confirm_dialog.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/schedule/schedule_grid_body.dart';
import '../../../shared/widgets/schedule/student_class_schedule_view.dart';
import '../../tickets/widgets/class_pass_purchase_sheet.dart';
import '../widgets/class_access_sheet.dart';
import 'explore_classes_view.dart';

part 'my_classes_view_p1.dart';
part 'my_classes_view_p2.dart';
