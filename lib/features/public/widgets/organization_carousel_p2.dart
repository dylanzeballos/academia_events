part of 'organization_carousel.dart';

class _OrganizationCarouselState extends ConsumerState<OrganizationCarousel> {
  static const _virtualPageCount = 1000;
  static const _initialPage = _virtualPageCount ~/ 2;

  late PageController _pageController;
  int _currentPage = _initialPage;
  int _orgsCount = 0;
  Timer? _autoPlayTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _initialPage,
      viewportFraction: 0.68,
    );
    _autoPlayTimer = Timer.periodic(widget.autoPlayInterval, (_) => _advance());
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _advance() {
    if (!mounted || !_pageController.hasClients) return;
    if (_orgsCount <= 1) return;
    final next = _currentPage + 1 >= _virtualPageCount
        ? _initialPage
        : _currentPage + 1;
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final orgsAsync = ref.watch(organizationsWithEventsProvider);
    final filter = ref.watch(eventFiltersProvider);
    final weekEventsAsync = ref.watch(weekEventsProvider);
    final matchingEvents = weekEventsAsync.value ?? const [];
    final query = ref
        .watch(organizationCarouselSearchProvider)
        .trim()
        .toLowerCase();

    return orgsAsync.when(
      loading: () => SizedBox(
        height: widget.height,
        child: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (allOrgs) {
        final showExpandedCarousel =
            widget.expandedHeight != null ||
            (weekEventsAsync.hasValue && matchingEvents.isEmpty);
        final carouselHeight =
            showExpandedCarousel && widget.expandedHeight != null
            ? widget.expandedHeight!
            : showExpandedCarousel
            ? (MediaQuery.sizeOf(context).height * 0.5)
                  .clamp(widget.height * 1.5, 360.0)
                  .toDouble()
            : widget.height;

        final matchingOrganizationIds = matchingEvents
            .map((event) => event.organizationId)
            .toSet();

        final requiresMatchingEvent =
            filter.categoryIds.isNotEmpty ||
            filter.priceMin != null ||
            filter.priceMax != null ||
            filter.dateFrom != null ||
            filter.dateTo != null ||
            filter.cityId != null;

        final searchedOrgs = query.isEmpty
            ? List<OrganizationWithEventCount>.from(allOrgs)
            : allOrgs
                  .where(
                    (organization) =>
                        organization.name.toLowerCase().contains(query) ||
                        organization.danceGenres.any(
                          (genre) => genre.toLowerCase().contains(query),
                        ),
                  )
                  .toList();

        final visibleOrgs = searchedOrgs.where((organization) {
          // El carrusel del calendario es el beneficio de membresía.
          if (!organization.hasMembership) return false;
          if (filter.organizationId != null &&
              organization.id != filter.organizationId) {
            return false;
          }
          if (filter.departmentId != null &&
              organization.departmentId != filter.departmentId &&
              !matchingOrganizationIds.contains(organization.id)) {
            return false;
          }
          if (filter.provinceId != null &&
              organization.provinceId != filter.provinceId) {
            return false;
          }
          if (filter.municipalityId != null &&
              organization.municipalityId != filter.municipalityId) {
            return false;
          }
          if (filter.danceCategoryIds.isNotEmpty &&
              !organization.danceCategoryIds.any(
                filter.danceCategoryIds.contains,
              )) {
            return false;
          }
          final searchQuery = filter.searchQuery.trim().toLowerCase();
          if (searchQuery.isNotEmpty &&
              !organization.name.toLowerCase().contains(searchQuery) &&
              !organization.danceGenres.any(
                (genre) => genre.toLowerCase().contains(searchQuery),
              )) {
            return false;
          }
          if (requiresMatchingEvent &&
              !matchingOrganizationIds.contains(organization.id)) {
            return false;
          }
          return true;
        }).toList();

        if (visibleOrgs.isEmpty) return const SizedBox.shrink();
        _orgsCount = visibleOrgs.length;

        return SizedBox(
          height: carouselHeight,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Row(
                  children: [
                    const Icon(Icons.circle, size: 9, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      'ACADEMIAS & SEDES',
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '${visibleOrgs.length} activas',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: visibleOrgs.length == 1
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Center(
                          child: FractionallySizedBox(
                            widthFactor: 0.72,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 380),
                              child: _OrgLogoItem(
                                organization: visibleOrgs.first,
                                isActive: true,
                                compact: widget.compact,
                                expanded: showExpandedCarousel,
                                cardHeight: carouselHeight - 32,
                                onTap: () => context.push(
                                  '${AppRoutes.organizationPublicDetailBase}/${visibleOrgs.first.id}',
                                  extra: visibleOrgs.first.name,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : PageView.builder(
                        controller: _pageController,
                        itemCount: _virtualPageCount,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        physics: const ClampingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final orgIndex = index % visibleOrgs.length;
                          final org = visibleOrgs[orgIndex];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 380,
                                ),
                                child: _OrgLogoItem(
                                  organization: org,
                                  isActive:
                                      orgIndex ==
                                      _currentPage % visibleOrgs.length,
                                  compact: widget.compact,
                                  expanded: showExpandedCarousel,
                                  cardHeight: carouselHeight - 32,
                                  onTap: () => context.push(
                                    '${AppRoutes.organizationPublicDetailBase}/${org.id}',
                                    extra: org.name,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
