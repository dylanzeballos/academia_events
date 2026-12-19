// lib/features/admin/widgets/pagosya_commissions_card.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../core/utils/value_formatters.dart';
import '../../../data/models/platform_commission_model.dart';
import '../../../data/services/pagosya_service.dart';
import '../../../providers/commission_provider.dart';
import '../../../shared/widgets/app_confirm_dialog.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_section_card.dart';
import '../../tickets/views/pagosya_checkout_screen.dart';


part 'pagosya_commissions_card_p1.dart';
part 'pagosya_commissions_card_p2.dart';
part 'pagosya_commissions_card_p3.dart';
