part of 'organization_membership_view.dart';

class _PlanOfferCard extends StatelessWidget {
  const _PlanOfferCard({
    required this.plan,
    required this.busy,
    required this.label,
    required this.onBuy,
  });

  final Map<String, dynamic> plan;
  final bool busy;
  final String label;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final name = plan['name']?.toString() ?? 'Plan';
    final description = plan['description']?.toString();
    final price = plan['price'];
    final currency = plan['currency']?.toString() ?? 'BOB';
    final interval = DisplayLabels.interval(plan['interval']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: context.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${currency == 'BOB' ? 'Bs' : currency} $price',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            interval,
            style: TextStyle(color: context.textMuted, fontSize: 12),
          ),
          if (description != null && description.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                color: context.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : const Icon(Icons.qr_code_2, size: 18),
              label: Text(label),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
              ),
              onPressed: busy ? null : onBuy,
            ),
          ),
        ],
      ),
    );
  }
}
