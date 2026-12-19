// lib/features/profile/profile_view.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/profile_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/layout_mode_provider.dart';
import '../../../providers/organization_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_phone_number_field.dart';
import '../../../shared/widgets/app_section_card.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/fullscreen_image_viewer.dart';
import '../organization/views/my_invitations_view.dart';

part 'profile_view_content.dart';
part 'profile_view_sheets.dart';
part 'profile_view_actions.dart';
part 'profile_header.dart';
part 'profile_theme_sheet.dart';
part 'profile_mode_sheet.dart';
part 'profile_edit_sheet.dart';

/// Perfil del usuario (pestaña).
///
/// Cabecera compacta + secciones agrupadas (Cuenta, Preferencias,
/// Academia, Sesión). La edición vive en un modal, así el perfil se lee
/// rápido y no parece un formulario permanente.
class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({super.key});

  @override
  ConsumerState<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<ProfileView> {
  Future<void> _pickAvatar(ProfileModel profile) async {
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
    final repo = ref.read(authRepositoryProvider);

    try {
      final path = await repo.uploadAvatar(bytes, extension: ext);
      await repo.updateProfile(
        firstName: profile.firstName,
        lastName: profile.lastName,
        phone: profile.phoneNumber ?? '',
        avatarPath: path,
      );
      ref.invalidate(currentProfileProvider);
      if (mounted) AppFeedback.success(context, 'Foto actualizada.');
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardBg,
        title: Text('Cerrar sesión', style: TextStyle(color: context.textOnBg)),
        content: Text(
          '¿Seguro que quieres cerrar sesión?',
          style: TextStyle(color: context.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancelar', style: TextStyle(color: context.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(authControllerProvider.notifier).signOut();
    }
  }

  void _onModeChanged(BuildContext context, WidgetRef ref, AppLayoutMode mode) {
    if (mode == ref.read(effectiveLayoutModeProvider)) return;

    final router = GoRouter.of(context);
    ref.read(layoutModeProvider.notifier).set(mode);
    router.go(
      mode == AppLayoutMode.academy
          ? AppRoutes.academyDashboard
          : AppRoutes.studentHome,
    );
  }

  Future<void> _openEditSheet(ProfileModel profile) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.cardBg,
      builder: (_) => _EditProfileSheet(profile: profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        title: Text(
          'Perfil',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: profileAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (e, _) => Center(child: AppBanner(message: friendlyError(e))),
          data: (profile) {
            if (profile == null) {
              return Center(
                child: Text(
                  'No se pudo cargar el perfil',
                  style: TextStyle(color: context.textMuted),
                ),
              );
            }
            return _buildContent(profile);
          },
        ),
      ),
    );
  }
}
