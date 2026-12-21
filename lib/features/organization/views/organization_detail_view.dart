// lib/features/organization/views/organization_detail_view.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/dance_category_model.dart';
import '../../../data/models/organization_image_model.dart';
import '../../../data/services/organization_service.dart';
import '../../../providers/organization_provider.dart';
import '../../../providers/geographic_provider.dart';
import '../../../providers/categories_provider.dart';
import '../../../providers/public_events_provider.dart'
    show organizationsWithEventsProvider;
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_confirm_dialog.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_phone_number_field.dart';
import '../../../shared/widgets/app_section_card.dart';
import '../../../shared/widgets/geographic_location_picker.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/location_picker_map.dart';
import '../widgets/organization_share_section.dart';
import 'organization_members_view.dart';
import 'organization_membership_view.dart';
import 'organization_payments_view.dart';

part 'organization_info_tab.dart';
part 'organization_info_media.dart';
part 'organization_info_gallery.dart';
part 'organization_info_form.dart';
part 'organization_info_summary.dart';
part 'organization_info_persistence.dart';
part 'organization_info_widgets.dart';

class OrganizationDetailView extends ConsumerStatefulWidget {
  const OrganizationDetailView({
    super.key,
    this.organizationId,
    this.initialTab = 0,
  });

  final String? organizationId;
  final int initialTab;

  @override
  ConsumerState<OrganizationDetailView> createState() =>
      _OrganizationDetailViewState();
}

class _OrganizationDetailViewState extends ConsumerState<OrganizationDetailView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
    final id = widget.organizationId;
    if (id != null && id.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(selectedOrganizationIdProvider.notifier).select(id);
      });
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orgId = ref.watch(selectedOrganizationIdProvider);
    if (orgId == null) {
      return Scaffold(
        backgroundColor: context.scaffoldBg,
        body: Center(
          child: Text(
            'Sin academia',
            style: TextStyle(color: context.textMuted),
          ),
        ),
      );
    }

    final orgAsync = ref.watch(selectedOrganizationProvider);
    final isAdmin = ref.watch(isOrgAdminProvider);
    final isOwner = ref.watch(myOrgRoleProvider)?.isOwner ?? false;

    return orgAsync.when(
      loading: () => const Scaffold(body: LoadingIndicator()),
      error: (e, _) => Scaffold(body: AppErrorState(message: friendlyError(e))),
      data: (org) {
        if (org == null) {
          return Scaffold(
            backgroundColor: context.scaffoldBg,
            body: Center(
              child: Text(
                'Academia no encontrada',
                style: TextStyle(color: context.textMuted),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          appBar: AppBar(
            backgroundColor: context.cardBg,
            elevation: 0,
            title: Text(
              org.name,
              style: TextStyle(
                color: context.textOnBg,
                fontWeight: FontWeight.bold,
              ),
            ),
            bottom: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppColors.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: AppColors.primary,
              unselectedLabelColor: context.textMuted,
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              tabs: const [
                Tab(icon: Icon(Icons.info_outline, size: 18), text: 'Info'),
                Tab(
                  icon: Icon(Icons.group_outlined, size: 18),
                  text: 'Miembros',
                ),
                Tab(
                  icon: Icon(Icons.card_membership_outlined, size: 18),
                  text: 'Membresía',
                ),
                Tab(icon: Icon(Icons.qr_code_2, size: 18), text: 'Cobros'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabCtrl,
            children: [
              _InfoTab(organization: org, isAdmin: isAdmin, isOwner: isOwner),
              const OrganizationMembersView(),
              OrganizationMembershipView(organizationId: org.id),
              OrganizationPaymentsView(organizationId: org.id),
            ],
          ),
        );
      },
    );
  }
}
