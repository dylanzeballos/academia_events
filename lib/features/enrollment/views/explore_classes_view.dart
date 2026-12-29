// lib/features/enrollment/views/explore_classes_view.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/screen_orientation.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/organization_with_classes.dart';
import '../../../providers/class_enrollment_provider.dart';
import '../../../providers/class_purchase_provider.dart';
import '../../../data/services/pagosya_service.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/schedule/weekly_schedule_grid.dart';
import '../../tickets/views/pagosya_checkout_screen.dart';

part 'explore_classes_view_p1.dart';
part 'explore_classes_view_p2.dart';
