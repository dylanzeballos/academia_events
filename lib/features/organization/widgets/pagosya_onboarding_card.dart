import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_section_card.dart';

/// Activación de cobros QR (una sola vez por academia).
class PagosyaOnboardingCard extends StatelessWidget {
  const PagosyaOnboardingCard({
    super.key,
    required this.busy,
    required this.onActivate,
  });

  final bool busy;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: 'Activa los cobros QR',
      icon: Icons.qr_code_2,
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: busy ? null : onActivate,
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.add_card),
          label: Text(busy ? 'Activando...' : 'Activar cobros QR'),
        ),
      ],
    );
  }
}
