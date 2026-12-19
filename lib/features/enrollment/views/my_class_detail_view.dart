// lib/features/enrollment/views/my_class_detail_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/attendance_model.dart';
import '../../../data/models/class_enrollment_model.dart';
import '../../../data/models/class_pass_model.dart';
import '../../../data/models/dance_class_session_model.dart';
import '../../../providers/checkin_provider.dart';
import '../../../providers/class_enrollment_provider.dart';
import '../../../providers/dance_class_provider.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../tickets/widgets/class_pass_purchase_sheet.dart';


part 'my_class_detail_view_p1.dart';
part 'my_class_detail_view_p2.dart';
part 'my_class_detail_view_p3.dart';
