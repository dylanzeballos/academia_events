// lib/features/organization/views/organization_members_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/organization_member_model.dart';
import '../../../data/repositories/organization_repository.dart';
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';


part 'organization_members_view_p1.dart';
part 'organization_members_view_p2.dart';
