part of 'organization_detail_view.dart';

class _InfoTab extends ConsumerStatefulWidget {
  const _InfoTab({
    required this.organization,
    required this.isAdmin,
    required this.isOwner,
  });

  final dynamic organization;
  final bool isAdmin;
  final bool isOwner;

  @override
  ConsumerState<_InfoTab> createState() => _InfoTabState();
}

class _InfoTabState extends ConsumerState<_InfoTab> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _legalNameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _websiteCtrl;
  late String _phoneNumber;
  bool _editing = false;
  Uint8List? _logoBytes;
  String? _logoExtension;
  Uint8List? _coverBytes;
  String? _coverExtension;
  LatLng? _selectedLatLng;
  final List<XFile> _pendingGalleryImages = [];
  final Set<String> _selectedDanceIds = {};

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.organization.name);
    _legalNameCtrl = TextEditingController(text: widget.organization.legalName);
    _descCtrl = TextEditingController(text: widget.organization.description);
    _emailCtrl = TextEditingController(text: widget.organization.email);
    _phoneNumber = widget.organization.phoneNumber ?? '';
    _websiteCtrl = TextEditingController(text: widget.organization.websiteUrl);
    if (widget.organization.latitude != null &&
        widget.organization.longitude != null) {
      _selectedLatLng = LatLng(
        widget.organization.latitude!,
        widget.organization.longitude!,
      );
    }
    _loadDanceCategories();
  }

  Future<void> _loadDanceCategories() async {
    try {
      final ids = await ref
          .read(organizationRepositoryProvider)
          .fetchOrganizationDanceCategoryIds(widget.organization.id);
      if (!mounted) return;
      setState(
        () => _selectedDanceIds
          ..clear()
          ..addAll(ids),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _legalNameCtrl.dispose();
    _descCtrl.dispose();
    _emailCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final phone = _phoneNumber.trim();
    final savedPhone = widget.organization.phoneNumber?.trim() ?? '';
    final phoneError = phone == savedPhone ? null : AppValidators.phone(phone);
    if (phoneError != null) {
      AppFeedback.error(context, phoneError);
      return;
    }

    final orgId = widget.organization.id;
    final repo = ref.read(organizationRepositoryProvider);
    try {
      await _persistOrganizationChanges(
        repo: repo,
        orgId: orgId,
        data: {
          'name': _nameCtrl.text.trim(),
          'legal_name': _legalNameCtrl.text.trim().isEmpty
              ? null
              : _legalNameCtrl.text.trim(),
          'description': _descCtrl.text.trim().isEmpty
              ? null
              : _descCtrl.text.trim(),
          'email': _emailCtrl.text.trim().isEmpty
              ? null
              : _emailCtrl.text.trim(),
          'phone_number': phone.isEmpty ? null : phone,
          'website_url': _websiteCtrl.text.trim().isEmpty
              ? null
              : _websiteCtrl.text.trim(),
          'department_id': ref.read(selectedDepartmentIdProvider),
          'province_id': ref.read(selectedProvinceIdProvider),
          'municipality_id': ref.read(selectedMunicipalityIdProvider),
          'address': null,
          'latitude': _selectedLatLng?.latitude,
          'longitude': _selectedLatLng?.longitude,
        },
        logoBytes: _logoBytes,
        logoExtension: _logoExtension,
        coverBytes: _coverBytes,
        coverExtension: _coverExtension,
        pendingGalleryImages: List<XFile>.from(_pendingGalleryImages),
        danceCategoryIds: _selectedDanceIds.toList(),
      );

      ref.invalidate(selectedOrganizationProvider);
      ref.invalidate(myOrganizationsProvider);
      ref.invalidate(organizationImagesProvider(orgId));
      ref.invalidate(organizationDanceCategoryIdsProvider(orgId));
      ref.invalidate(organizationsWithEventsProvider);
      setState(() {
        _editing = false;
        _logoBytes = null;
        _logoExtension = null;
        _coverBytes = null;
        _coverExtension = null;
        _pendingGalleryImages.clear();
      });
      if (mounted) {
        AppFeedback.success(context, 'Cambios guardados.');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.error(context, friendlyError(e));
      }
    }
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (image == null) return;

    final bytes = await File(image.path).readAsBytes();
    final ext = image.path.split('.').last;

    setState(() {
      _logoBytes = bytes;
      _logoExtension = ext;
    });
  }

  Future<void> _pickCover() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1200,
      imageQuality: 80,
    );
    if (image == null) return;

    setState(() {
      _coverBytes = null;
      _coverExtension = image.path.split('.').last;
    });
    _coverBytes = await File(image.path).readAsBytes();
    if (mounted) setState(() {});
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerMap(
          initialLatLng: _selectedLatLng ?? const LatLng(-17.3935, -66.1570),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _selectedLatLng = picked);
  }

  Future<void> _addGalleryImages() async {
    final images = await ImagePicker().pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1200,
      imageQuality: 80,
    );
    if (images.isEmpty) return;

    setState(() => _pendingGalleryImages.addAll(images));
  }

  Future<void> _deleteOrganization() async {
    final org = widget.organization;
    final ok = await showAppConfirm(
      context,
      title: 'Eliminar academia',
      message:
          '¿Eliminar definitivamente "${org.name}"? La academia dejará de '
          'estar visible y no podrá operar. Solo se permite si no tiene '
          'estudiantes inscritos, eventos vigentes con entradas ni pagos '
          'pendientes.',
      confirmLabel: 'Eliminar',
      isDangerous: true,
      icon: Icons.delete_outline,
    );
    if (ok != true || !mounted) return;

    try {
      await ref.read(organizationRepositoryProvider).deleteOrganization(org.id);
      ref.read(selectedOrganizationIdProvider.notifier).clear();
      ref.invalidate(myOrganizationsProvider);
      ref.invalidate(organizationsWithEventsProvider);
      if (!mounted) return;
      AppFeedback.success(context, 'Academia eliminada.');
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        context.go(AppRoutes.organizations);
      }
    } catch (e) {
      if (!mounted) return;
      final message = e is OrganizationException ? e.message : friendlyError(e);
      AppFeedback.error(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final org = widget.organization;
    final resolvedLogo = ref
        .watch(orgLogoUrlProvider(org.logoUrl))
        .whenOrNull(data: (url) => url);
    final resolvedCover = ref
        .watch(orgLogoUrlProvider(org.coverImageUrl))
        .whenOrNull(data: (url) => url);
    final galleryAsync = ref.watch(organizationImagesProvider(org.id));
    final danceCategoriesAsync = ref.watch(danceCategoriesProvider);
    final danceCategories = danceCategoriesAsync.value;
    final selectedStyleNames = danceCategories == null
        ? ''
        : danceCategories
              .where((c) => _selectedDanceIds.contains(c.id))
              .map((c) => c.name)
              .join(', ');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OrganizationMediaHeader(
            coverBytes: _coverBytes,
            resolvedCover: resolvedCover,
            logoBytes: _logoBytes,
            resolvedLogo: resolvedLogo,
            editing: _editing,
            onPickCover: _editing ? _pickCover : null,
            onPickLogo: _editing ? _pickLogo : null,
          ),
          _OrganizationGallerySection(
            galleryAsync: galleryAsync,
            pendingImages: _pendingGalleryImages,
            isAdmin: widget.isAdmin,
            editing: _editing,
            onAdd: _addGalleryImages,
            onDelete: (image) =>
                _deleteOrganizationGalleryImage(context, ref, org, image),
            onRemovePending: (index) =>
                setState(() => _pendingGalleryImages.removeAt(index)),
          ),
          const SizedBox(height: 24),
          OrganizationShareSection(organization: org),
          const SizedBox(height: 24),
          if (_editing)
            _OrganizationEditForm(
              organization: org,
              nameCtrl: _nameCtrl,
              legalNameCtrl: _legalNameCtrl,
              descCtrl: _descCtrl,
              emailCtrl: _emailCtrl,
              websiteCtrl: _websiteCtrl,
              onPhoneChanged: (value) => _phoneNumber = value,
              selectedLatLng: _selectedLatLng,
              onPickLocation: _pickLocation,
              danceCategoriesAsync: danceCategoriesAsync,
              selectedDanceIds: _selectedDanceIds,
              onDanceSelected: (id, selected) => setState(() {
                if (selected) {
                  _selectedDanceIds.add(id);
                } else {
                  _selectedDanceIds.remove(id);
                }
              }),
              onSave: _save,
              onCancel: () => setState(() {
                _editing = false;
                _pendingGalleryImages.clear();
              }),
            )
          else
            _OrganizationReadOnlyInfo(
              organization: org,
              hasLocation:
                  (org.locationName?.isNotEmpty ?? false) ||
                  (org.latitude != null && org.longitude != null),
              hasStyles: selectedStyleNames.isNotEmpty,
              selectedStyleNames: selectedStyleNames,
              isAdmin: widget.isAdmin,
              canDelete: widget.isOwner,
              onEdit: () => setState(() => _editing = true),
              onDelete: _deleteOrganization,
            ),
          if (widget.isAdmin) ...[
            const SizedBox(height: 24),
            VipMonthlyReportCard(organizationId: org.id),
          ],
        ],
      ),
    );
  }
}
