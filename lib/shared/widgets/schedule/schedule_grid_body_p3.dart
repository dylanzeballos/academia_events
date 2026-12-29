part of 'schedule_grid_body.dart';

class _GapRow extends StatelessWidget {
  const _GapRow({this.highlight = false, this.timeAxis = false});

  final bool highlight;
  final bool timeAxis;

  @override
  Widget build(BuildContext context) {
    if (highlight) {
      final separatorColor = AppColors.primary.withValues(alpha: 0.55);
      return Container(
        height: 32,
        padding: EdgeInsets.symmetric(horizontal: timeAxis ? 6 : 12),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            AppColors.primary.withValues(
              alpha: context.isDarkMode ? 0.18 : 0.08,
            ),
            context.cardBg,
          ),
          border: Border.symmetric(
            horizontal: BorderSide(color: separatorColor, width: 1.2),
          ),
        ),
        child: timeAxis
            ? Center(
                child: Container(
                  width: 24,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: Divider(color: separatorColor, thickness: 1.5),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'SIN CLASES',
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(color: separatorColor, thickness: 1.5),
                  ),
                ],
              ),
      );
    }

    final separatorColor = AppColors.primary.withValues(alpha: 0.55);
    return Container(
      height: 24,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          AppColors.primary.withValues(alpha: context.isDarkMode ? 0.18 : 0.08),
          context.cardBg,
        ),
        border: Border.symmetric(
          horizontal: BorderSide(color: separatorColor, width: 1.2),
        ),
      ),
      child: Center(
        child: Icon(
          Icons.more_horiz_rounded,
          size: 14,
          color: AppColors.primary.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
