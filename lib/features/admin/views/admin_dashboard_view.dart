import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:academia_events/core/theme/app_colors.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/theme_transition.dart';
import '../../../core/utils/display_labels.dart';
import '../../../core/utils/public_urls.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../core/utils/value_formatters.dart';
import '../../../data/services/admin_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/commission_provider.dart';
import '../../../providers/events_provider.dart';
import '../../../providers/public_events_provider.dart';
import '../../../shared/widgets/app_confirm_dialog.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_section_card.dart';
import '../widgets/event_category_dialog.dart';
import 'pagosya_admin_view.dart';

part 'admin_dashboard_ui_sections.dart';
part 'admin_dashboard_navigation.dart';
part 'admin_dashboard_record_card.dart';
part 'admin_dashboard_category_actions.dart';
part 'admin_dashboard_entity_actions.dart';
part 'admin_dashboard_record_formatting.dart';
part 'admin_dashboard_section_meta.dart';
part 'admin_dashboard_config.dart';
part 'admin_dashboard_summary.dart';
part 'admin_dashboard_widgets.dart';

class AdminDashboardView extends ConsumerStatefulWidget {
  const AdminDashboardView({super.key, this.initialSection});

  /// `pagosya` abre el panel de PagosYa (desde la notificación semanal).
  final String? initialSection;

  @override
  ConsumerState<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends ConsumerState<AdminDashboardView> {
  static const _pageSize = 25;

  final _service = const AdminService();
  final _scrollController = ScrollController();
  late AdminSection _section;
  late Future<AdminSectionPage> _pageFuture;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection == 'pagosya'
        ? AdminSection.pagosya
        : AdminSection.dashboard;
    _pageFuture = _fetchPage(_section, 0);
  }

  Future<AdminSectionPage> _fetchPage(AdminSection section, int page) {
    if (section == AdminSection.pagosya) {
      return Future.value(AdminSectionPage.empty);
    }
    return _service.fetch(section, limit: _pageSize, offset: page * _pageSize);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _select(AdminSection section) {
    setState(() {
      _section = section;
      _page = 0;
      _pageFuture = _fetchPage(section, 0);
    });
    if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    });
  }

  void _changePage(int page) {
    setState(() {
      _page = page;
      _pageFuture = _fetchPage(_section, page);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _refresh() async {
    if (_section == AdminSection.pagosya) {
      // Con bloque: `setState` no admite un callback que devuelva un Future.
      setState(() {
        _pageFuture = Future.value(AdminSectionPage.empty);
      });
      return;
    }
    setState(() {
      _pageFuture = _fetchPage(_section, _page);
    });
    try {
      await _pageFuture;
    } catch (error) {
      // El FutureBuilder muestra el error; solo lo registramos para depurar.
      debugPrint('[ADMIN ${_section.name}] refresh: $error');
    }
  }

  Future<void> _signOut() async {
    final ok = await showAppConfirm(
      context,
      title: 'Cerrar sesión',
      message: '¿Quieres salir del panel de administración?',
      confirmLabel: 'Cerrar sesión',
      isDangerous: true,
      icon: Icons.logout_rounded,
    );
    if (!ok) return;
    await ref.read(authControllerProvider.notifier).signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1000;
    final dueCommissions =
        ref.watch(adminPlatformCommissionsProvider).value?.dueCount ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administración'),
        actions: [
          const ThemeToggleButton(),
          if (_section != AdminSection.pagosya)
            IconButton(
              tooltip: 'Actualizar datos',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      drawer: wide
          ? null
          : Drawer(child: SafeArea(child: _navigation(dueCommissions))),
      body: Row(
        children: [
          if (wide)
            Container(
              width: 272,
              decoration: BoxDecoration(
                color: context.surfaceHeader,
                border: Border(right: BorderSide(color: context.divider)),
              ),
              child: SafeArea(child: _navigation(dueCommissions)),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeader(),
                Expanded(
                  child: _section == AdminSection.pagosya
                      ? const PagosyaAdminView()
                      : FutureBuilder<AdminSectionPage>(
                          future: _pageFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const _AdminListSkeleton();
                            }
                            if (snapshot.hasError) {
                              return AppErrorState(
                                message: friendlyError(snapshot.error ?? ''),
                                onRetry: _refresh,
                              );
                            }
                            final data =
                                snapshot.data ?? AdminSectionPage.empty;
                            if (_section == AdminSection.dashboard) {
                              return _DashboardSummary(
                                rows: data.items,
                                totalEvents: data.total,
                                pendingEvents:
                                    data.counts['pending_approval'] ??
                                    data.items
                                        .where(
                                          (row) =>
                                              row['moderation_status'] ==
                                              'pending_approval',
                                        )
                                        .length,
                                approvedEvents:
                                    data.counts['approved'] ??
                                    data.items
                                        .where(
                                          (row) =>
                                              row['moderation_status'] ==
                                              'approved',
                                        )
                                        .length,
                                dueCommissions: dueCommissions,
                                onOpen: _select,
                                onRefresh: _refresh,
                              );
                            }
                            if (data.total == 0) {
                              return RefreshIndicator(
                                color: AppColors.primary,
                                onRefresh: _refresh,
                                child: ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.only(top: 48),
                                  children: [
                                    AppEmptyState(
                                      icon: _iconFor(_section),
                                      title:
                                          'No hay ${_section.label.toLowerCase()} para mostrar.',
                                      message: 'Cuando existan registros aparecerán aquí.',
                                    ),
                                  ],
                                ),
                              );
                            }
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                final horizontal = constraints.maxWidth > 1080
                                    ? (constraints.maxWidth - 1000) / 2
                                    : 24.0;
                                final totalPages = data.total <= _pageSize
                                    ? 1
                                    : (data.total + _pageSize - 1) ~/ _pageSize;
                                var pageNumber = data.offset ~/ _pageSize;
                                if (pageNumber >= totalPages) {
                                  pageNumber = totalPages - 1;
                                }
                                final pageRows = data.items;
                                final start = pageRows.isEmpty
                                    ? 0
                                    : data.offset + 1;
                                final end = data.offset + pageRows.length;
                                final showFooter = totalPages > 1;

                                return RefreshIndicator(
                                  color: AppColors.primary,
                                  onRefresh: _refresh,
                                  child: ListView.separated(
                                    controller: _scrollController,
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: EdgeInsets.fromLTRB(
                                      horizontal,
                                      8,
                                      horizontal,
                                      32,
                                    ),
                                    itemCount:
                                        pageRows.length + (showFooter ? 1 : 0),
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, index) {
                                      if (index == pageRows.length) {
                                        return _paginationFooter(
                                          page: pageNumber,
                                          totalPages: totalPages,
                                          start: start,
                                          end: end,
                                          total: data.total,
                                        );
                                      }
                                      return _recordCard(pageRows[index]);
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
