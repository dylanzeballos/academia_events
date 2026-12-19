// lib/features/tickets/widgets/class_pass_purchase_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../core/utils/value_formatters.dart';
import '../../../data/models/class_enrollment_model.dart';
import '../../../data/models/pagosya_checkout_model.dart';
import '../../../data/models/purchasable_session_model.dart';
import '../../../data/models/vip_plan_model.dart';
import '../../../data/services/pagosya_service.dart';
import '../../../data/services/ticket_service.dart';
import '../../../providers/checkin_provider.dart';
import '../../../providers/class_enrollment_provider.dart';
import '../../../providers/class_purchase_provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../tickets/views/pagosya_checkout_screen.dart';

part 'class_pass_purchase_state.dart';
part 'class_pass_purchase_helpers.dart';
part 'class_pass_purchase_sessions.dart';
part 'class_pass_purchase_cards.dart';

enum _PurchaseMode { sessions, monthly, vip }

class ClassPassPurchaseSheet extends ConsumerStatefulWidget {
  const ClassPassPurchaseSheet({super.key, required this.enrollment});

  final ClassEnrollmentModel enrollment;

  @override
  ConsumerState<ClassPassPurchaseSheet> createState() =>
      _ClassPassPurchaseSheetState();
}

/// Se muestra cuando la academia no ofrece ninguna forma de compra.
class _NoOfferMessage extends StatelessWidget {
  const _NoOfferMessage({this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceHeader,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: context.divider),
      ),
      child: Column(
        children: [
          Icon(Icons.block_rounded, size: 28, color: context.textMuted),
          const SizedBox(height: 8),
          Text(
            'Esta clase no tiene acceso disponible para comprar',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (reason != null && reason!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              reason!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
