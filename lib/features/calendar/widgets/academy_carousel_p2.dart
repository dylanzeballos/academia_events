part of 'academy_carousel.dart';

/// Ficha rápida con la información pública de la academia.
void _showAcademyInfo(
  BuildContext context,
  OrganizationWithEventCount organization,
) {
  final logoUrl = organizationLogoUrl(organization.logoUrl);
  final rawBanner = organization.bannerUrl?.trim();
  final bannerUrl = rawBanner != null && rawBanner.isNotEmpty
      ? rawBanner
      : null;
  final description = organization.description?.trim();

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSizes.radiusLarge),
      ),
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (bannerUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                child: CachedNetworkImage(
                  imageUrl: bannerUrl,
                  height: 132,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.12),
                    border: Border.all(color: context.divider),
                  ),
                  child: ClipOval(
                    child: logoUrl == null
                        ? const Icon(
                            Icons.storefront_rounded,
                            size: 26,
                            color: AppColors.primary,
                          )
                        : CachedNetworkImage(
                            imageUrl: logoUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) => const Icon(
                              Icons.storefront_rounded,
                              size: 26,
                              color: AppColors.primary,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        organization.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        organization.eventCount == 1
                            ? '1 evento publicado'
                            : '${organization.eventCount} eventos publicados',
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (organization.danceGenres.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final genre in organization.danceGenres)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        genre,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Text(
              description?.isNotEmpty == true
                  ? description!
                  : 'Academia de baile con clases y eventos publicados.',
              style: TextStyle(
                color: context.textMuted,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                minimumSize: const Size(0, AppSizes.buttonHeight),
              ),
              onPressed: () {
                Navigator.of(sheetContext).pop();
                context.push(
                  '${AppRoutes.organizationPublicDetailBase}/${organization.id}',
                  extra: organization.name,
                );
              },
              child: const Text('Ver academia'),
            ),
          ],
        ),
      ),
    ),
  );
}
