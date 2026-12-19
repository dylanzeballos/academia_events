part of 'organization_carousel.dart';

class OrganizationCarouselSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;
}

final organizationCarouselSearchProvider =
    NotifierProvider<OrganizationCarouselSearchNotifier, String>(
      OrganizationCarouselSearchNotifier.new,
    );

class OrganizationCarouselSearchBar extends ConsumerStatefulWidget {
  const OrganizationCarouselSearchBar({super.key});

  @override
  ConsumerState<OrganizationCarouselSearchBar> createState() =>
      _OrganizationCarouselSearchBarState();
}

class _OrganizationCarouselSearchBarState
    extends ConsumerState<OrganizationCarouselSearchBar> {
  Timer? _debounce;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(organizationCarouselSearchProvider.notifier).setQuery(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(organizationCarouselSearchProvider);
    if (_controller.text != query) _controller.text = query;

    return TextField(
      controller: _controller,
      style: TextStyle(color: context.textOnBg, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Buscar academias...',
        hintStyle: TextStyle(color: context.textMuted, fontSize: 14),
        prefixIcon: Icon(Icons.search, color: context.textMuted),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                icon: Icon(Icons.clear, color: context.textMuted),
                onPressed: () {
                  _debounce?.cancel();
                  _controller.clear();
                  ref
                      .read(organizationCarouselSearchProvider.notifier)
                      .setQuery('');
                },
                tooltip: 'Limpiar búsqueda',
              )
            : null,
        filled: true,
        fillColor: context.cardBg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          borderSide: BorderSide(color: context.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          borderSide: BorderSide(color: context.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
    );
  }
}

class OrganizationCarousel extends ConsumerStatefulWidget {
  const OrganizationCarousel({
    super.key,
    this.height = 96,
    this.autoPlayInterval = const Duration(seconds: 4),
    this.compact = false,
    this.expandedHeight,
  });

  final double height;
  final Duration autoPlayInterval;
  final bool compact;
  final double? expandedHeight;

  @override
  ConsumerState<OrganizationCarousel> createState() =>
      _OrganizationCarouselState();
}
