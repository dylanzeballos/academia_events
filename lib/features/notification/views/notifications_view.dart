import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import 'package:academia_events/core/constants/app_constants.dart';
import 'package:academia_events/core/theme/app_colors.dart';
import 'package:academia_events/core/utils/notification_target.dart';
import 'package:academia_events/core/utils/theme_extensions.dart';

import '../../../providers/notification_provider.dart';
import '../../../data/models/notification_model.dart';
import '../../../shared/widgets/app_confirm_dialog.dart';
import '../../../shared/widgets/app_feedback.dart';

part 'notifications_view_p1.dart';
part 'notifications_view_p2.dart';
