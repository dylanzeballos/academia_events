// lib/features/organization/views/organization_create_view.dart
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
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../providers/geographic_provider.dart';
import '../../../shared/widgets/geographic_location_picker.dart';
import '../../../shared/widgets/location_picker_map.dart';

class OrganizationCreateView extends ConsumerStatefulWidget {
  const OrganizationCreateView({super.key});

  @override
  ConsumerState<OrganizationCreateView> createState() =>
      _OrganizationCreateViewState();
}

class _OrganizationCreateViewState
    extends ConsumerState<OrganizationCreateView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _legalNameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  Uint8List? _logoBytes;
  String? _logoExtension;
  String? _logoPreviewPath;
  Uint8List? _coverBytes;
  String? _coverExtension;
  String? _coverPreviewPath;
  LatLng? _selectedLatLng;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _legalNameCtrl.dispose();
    _descCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _websiteCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final image = await _pickImage();
    if (image == null) return;

    final bytes = await File(image.path).readAsBytes();
    final ext = image.path.split('.').last;

    setState(() {
      _logoBytes = bytes;
      _logoExtension = ext;
      _logoPreviewPath = image.path;
    });
  }

  Future<void> _pickCover() async {
    final image = await _pickImage();
    if (image == null) return;

    final bytes = await File(image.path).readAsBytes();
    final ext = image.path.split('.').last;

    setState(() {
      _coverBytes = bytes;
      _coverExtension = ext;
      _coverPreviewPath = image.path;
    });
  }

  Future<XFile?> _pickImage() async {
    final picker = ImagePicker();
    return picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1200,
      imageQuality: 80,
    );
  }

  Future<void> _openMapPicker() async {
    final pickedLocation = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerMap(
          initialLatLng: _selectedLatLng ?? const LatLng(-17.3935, -66.1570),
        ),
      ),
    );
    if (pickedLocation != null && mounted) {
      setState(() => _selectedLatLng = pickedLocation);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(createOrgProvider.notifier)
        .create(
          name: _nameCtrl.text.trim(),
          legalName: _legalNameCtrl.text.trim().isEmpty
              ? null
              : _legalNameCtrl.text.trim(),
          description: _descCtrl.text.trim().isEmpty
              ? null
              : _descCtrl.text.trim(),
          email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
          phoneNumber: _phoneCtrl.text.trim().isEmpty
              ? null
              : _phoneCtrl.text.trim(),
          websiteUrl: _websiteCtrl.text.trim().isEmpty
              ? null
              : _websiteCtrl.text.trim(),
          address: _addressCtrl.text.trim().isEmpty
              ? null
              : _addressCtrl.text.trim(),
          latitude: _selectedLatLng?.latitude,
          longitude: _selectedLatLng?.longitude,
          logoBytes: _logoBytes,
          logoExtension: _logoExtension,
          coverBytes: _coverBytes,
          coverExtension: _coverExtension,
          departmentId: ref.read(selectedDepartmentIdProvider),
          provinceId: ref.read(selectedProvinceIdProvider),
          municipalityId: ref.read(selectedMunicipalityIdProvider),
        );

    if (success && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      context.go(AppRoutes.academyDashboard);
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Academia creada'),
          backgroundColor: context.cardBg,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createOrgProvider);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Nueva academia',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.error != null)
                AppBanner(
                  message: state.error!,
                  onDismiss: () =>
                      ref.read(createOrgProvider.notifier).clearError(),
                ),

              // Logo picker
              Center(
                child: GestureDetector(
                  onTap: _pickLogo,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.15,
                        ),
                        backgroundImage: _logoPreviewPath != null
                            ? FileImage(File(_logoPreviewPath!))
                            : null,
                        child: _logoPreviewPath == null
                            ? const Icon(
                                Icons.business_outlined,
                                size: 40,
                                color: AppColors.primary,
                              )
                            : null,
                      ),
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
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Tocá para agregar logo',
                  style: TextStyle(color: context.textMuted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 24),

              GestureDetector(
                onTap: _pickCover,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    border: Border.all(color: context.divider),
                    image: _coverPreviewPath != null
                        ? DecorationImage(
                            image: FileImage(File(_coverPreviewPath!)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _coverPreviewPath == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.panorama_outlined,
                              size: 42,
                              color: AppColors.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Agregar banner de la academia',
                              style: TextStyle(
                                color: context.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        )
                      : Align(
                          alignment: Alignment.bottomRight,
                          child: Container(
                            margin: const EdgeInsets.all(10),
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.edit,
                              size: 18,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _nameCtrl,
                style: TextStyle(color: context.textOnBg),
                validator: AppValidators.eventTitle,
                decoration: InputDecoration(
                  labelText: 'Nombre de la academia *',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.business_outlined),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _legalNameCtrl,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Nombre legal (opcional)',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.gavel_outlined),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Descripción (opcional)',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Ubicación',
                style: TextStyle(
                  color: context.textOnBg,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const GeographicLocationPicker(),
              const SizedBox(height: 16),

              TextFormField(
                controller: _addressCtrl,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Dirección (opcional)',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.home_outlined),
                ),
              ),
              const SizedBox(height: 16),

              OutlinedButton.icon(
                onPressed: _openMapPicker,
                icon: const Icon(Icons.map_outlined),
                label: Text(
                  _selectedLatLng == null
                      ? 'Seleccionar ubicación en el mapa'
                      : 'Cambiar ubicación en el mapa',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.textOnBg,
                  side: BorderSide(color: context.divider),
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                  ),
                ),
              ),
              if (_selectedLatLng != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Ubicación seleccionada: '
                  '${_selectedLatLng!.latitude.toStringAsFixed(5)}, '
                  '${_selectedLatLng!.longitude.toStringAsFixed(5)}',
                  style: TextStyle(color: context.textMuted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),

              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: context.textOnBg),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  return AppValidators.email(v);
                },
                decoration: InputDecoration(
                  labelText: 'Correo electrónico (opcional)',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                style: TextStyle(color: context.textOnBg),
                validator: AppValidators.phone,
                decoration: InputDecoration(
                  labelText: 'Teléfono con código de país (opcional)',
                  hintText: 'Ej. +591 71234567',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _websiteCtrl,
                keyboardType: TextInputType.url,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Website (opcional)',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.language_outlined),
                ),
              ),
              const SizedBox(height: 32),

              AppButton(
                label: 'Crear academia',
                isLoading: state.isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
