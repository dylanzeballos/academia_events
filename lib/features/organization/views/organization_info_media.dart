part of 'organization_detail_view.dart';

class _OrganizationMediaHeader extends StatelessWidget {
  const _OrganizationMediaHeader({
    required this.coverBytes,
    required this.resolvedCover,
    required this.logoBytes,
    required this.resolvedLogo,
    required this.editing,
    required this.onPickCover,
    required this.onPickLogo,
  });

  final Uint8List? coverBytes;
  final String? resolvedCover;
  final Uint8List? logoBytes;
  final String? resolvedLogo;
  final bool editing;
  final VoidCallback? onPickCover;
  final VoidCallback? onPickLogo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: onPickCover,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              border: Border.all(color: context.divider),
              image: coverBytes != null
                  ? DecorationImage(
                      image: MemoryImage(coverBytes!),
                      fit: BoxFit.cover,
                    )
                  : resolvedCover != null
                  ? DecorationImage(
                      image: NetworkImage(resolvedCover!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: (coverBytes == null && resolvedCover == null)
                ? const Center(
                    child: Icon(
                      Icons.panorama_outlined,
                      size: 44,
                      color: AppColors.primary,
                    ),
                  )
                : editing
                ? const Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.edit,
                          size: 17,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: onPickLogo,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  backgroundImage: logoBytes != null
                      ? MemoryImage(logoBytes!)
                      : resolvedLogo != null
                      ? NetworkImage(resolvedLogo!)
                      : null,
                  child: (logoBytes == null && resolvedLogo == null)
                      ? const Icon(
                          Icons.storefront_rounded,
                          size: 34,
                          color: AppColors.primary,
                        )
                      : null,
                ),
                if (editing)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      size: 16,
                      color: AppColors.onPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
