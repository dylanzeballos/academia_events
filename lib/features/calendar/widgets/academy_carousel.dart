// lib/features/calendar/widgets/academy_carousel.dart
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/public_urls.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/public_event_data.dart';

/// Carrusel automático de academias del horario.
///
/// Muestra hasta 3 tarjetas por pantalla; con 2 quedan lado a lado y con una
/// sola queda centrada. Al tocar una academia se abre su ficha rápida.
class AcademyCarousel extends StatefulWidget {
  const AcademyCarousel({
    super.key,
    required this.organizations,
    this.height = 96,
    this.autoPlayInterval = const Duration(seconds: 4),
  });

  final List<OrganizationWithEventCount> organizations;
  final double height;
  final Duration autoPlayInterval;

  @override
  State<AcademyCarousel> createState() => _AcademyCarouselState();
}

class _AcademyCarouselState extends State<AcademyCarousel> {
  static const _visibleCards = 3;
  static const _virtualPageCount = 3000;
  static const _initialPage = _virtualPageCount ~/ 2;

  late final PageController _controller;
  int _page = _initialPage;
  Timer? _timer;

  int get _count => widget.organizations.length;

  @override
  void initState() {
    super.initState();
    _controller = PageController(
      initialPage: _initialPage,
      viewportFraction: 1 / _visibleCards,
    );
    _startAutoPlay();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    _timer?.cancel();
    // Con dos o una academia se muestran fijas; desde tres el carrusel rota.
    if (_count < _visibleCards) return;
    _timer = Timer.periodic(widget.autoPlayInterval, (_) => _advance());
  }

  void _advance() {
    if (!mounted || !_controller.hasClients || _count < _visibleCards) return;
    final next = _page + 1 >= _virtualPageCount ? _initialPage : _page + 1;
    _controller.animateToPage(
      next,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final orgs = widget.organizations;
    if (orgs.isEmpty) return const SizedBox.shrink();

    if (orgs.length == 1) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: SizedBox(
            width: 116,
            child: _AcademyCard(organization: orgs.first),
          ),
        ),
      );
    }

    if (orgs.length == 2) {
      return SizedBox(
        height: widget.height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(child: _AcademyCard(organization: orgs[0])),
              const SizedBox(width: 12),
              Expanded(child: _AcademyCard(organization: orgs[1])),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      child: PageView.builder(
        controller: _controller,
        itemCount: _virtualPageCount,
        physics: const ClampingScrollPhysics(),
        onPageChanged: (index) => _page = index,
        itemBuilder: (context, index) {
          final org = orgs[index % orgs.length];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _AcademyCard(organization: org),
          );
        },
      ),
    );
  }
}

class _AcademyCard extends StatelessWidget {
  const _AcademyCard({required this.organization});

  final OrganizationWithEventCount organization;

  @override
  Widget build(BuildContext context) {
    final logoUrl = organizationLogoUrl(organization.logoUrl);

    return Semantics(
      button: true,
      label: 'Ver información de ${organization.name}',
      child: Tooltip(
        message: organization.name,
        child: InkWell(
          onTap: () => _showAcademyInfo(context, organization),
          borderRadius: BorderRadius.circular(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.10),
                  border: Border.all(color: context.divider),
                ),
                child: ClipOval(
                  child: logoUrl == null
                      ? const Icon(
                          Icons.storefront_rounded,
                          size: 22,
                          color: AppColors.primary,
                        )
                      : CachedNetworkImage(
                          imageUrl: logoUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Center(
                            child: Text(
                              _initial(organization.name),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          errorWidget: (_, _, _) => Center(
                            child: Text(
                              _initial(organization.name),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                organization.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _initial(String name) =>
      name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
}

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
