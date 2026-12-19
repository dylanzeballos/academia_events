part of 'profile_view.dart';

class _ModeSheet extends StatelessWidget {
  const _ModeSheet({required this.current});

  final AppLayoutMode current;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cambiar modo',
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Elige cómo quieres usar la app. Puedes cambiarlo cuando quieras.',
              style: TextStyle(
                color: context.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            _ModeOption(
              mode: AppLayoutMode.student,
              icon: Icons.person_outline_rounded,
              title: 'Estudiante',
              description:
                  'Explora clases, compra tu pase y aparecerá en tu horario.',
              selected: current == AppLayoutMode.student,
            ),
            const SizedBox(height: 10),
            _ModeOption(
              mode: AppLayoutMode.academy,
              icon: Icons.storefront_outlined,
              title: 'Academia',
              description: 'Gestiona tus clases, eventos, miembros y cobros.',
              selected: current == AppLayoutMode.academy,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.mode,
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
  });

  final AppLayoutMode mode;
  final IconData icon;
  final String title;
  final String description;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : context.divider;

    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.08)
          : context.cardBg,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        onTap: () => Navigator.pop(context, mode),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            border: Border.all(color: color, width: selected ? 1.4 : 1),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Formulario de edición en modal.
