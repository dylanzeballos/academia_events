// lib/features/organization/views/organization_payments_view.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/value_formatters.dart';
import '../../../data/models/platform_commission_model.dart';
import '../../../data/services/pagosya_service.dart';
import '../../../providers/commission_provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_responsive_body.dart';
import '../../../shared/widgets/app_section_card.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../tickets/views/pagosya_checkout_screen.dart';
import '../widgets/pagosya_bank_status_card.dart';
import '../widgets/pagosya_onboarding_card.dart';
import '../widgets/pagosya_payments_actions.dart';

part 'organization_payments_view_p1.dart';
part 'organization_payments_view_p2.dart';
