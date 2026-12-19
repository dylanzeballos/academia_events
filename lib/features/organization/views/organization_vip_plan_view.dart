// lib/features/organization/views/organization_vip_plan_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/class_model.dart';
import '../../../providers/class_purchase_provider.dart';
import '../../../providers/dance_class_provider.dart';
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/loading_indicator.dart';

/// Configuración del Pase VIP de una academia.
class OrganizationVipPlanView extends ConsumerStatefulWidget {
  const OrganizationVipPlanView({super.key, required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<OrganizationVipPlanView> createState() =>
      _OrganizationVipPlanViewState();
}

class _OrganizationVipPlanViewState
    extends ConsumerState<OrganizationVipPlanView> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _sessionsCtrl = TextEditingController();
  bool _includeAll = true;
  bool _active = true;
  final Set<String> _classIds = {};
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _sessionsCtrl.dispose();
    super.dispose();
  }

  void _hydrate(Map<String, dynamic>? config) {
    if (_loaded) return;
    _loaded = true;
    if (config == null) return;
    _nameCtrl.text = (config['name'] as String?) ?? '';
    _descCtrl.text = (config['description'] as String?) ?? '';
    final rawPrice = (config['price'] ?? config['price_monthly']) as num?;
    _priceCtrl.text = rawPrice?.toString() ?? '';
    final rawSessions = config['sessions_count'] as num?;
    _sessionsCtrl.text = rawSessions?.toString() ?? '';
    _includeAll = config['includes_all_classes'] as bool? ?? true;
    _active = config['is_active'] as bool? ?? true;
    final relations =
        (config['organization_vip_plan_classes'] as List?) ?? const [];
    for (final relation in relations.whereType<Map>()) {
      final id = relation['dance_class_id'] as String?;
      if (id != null) _classIds.add(id);
    }
  }

  Future<void> _save() async {
    final price = double.tryParse(_priceCtrl.text.replaceAll(',', '.'));
    if (price == null || price <= 0) {
      AppFeedback.warning(context, 'Ingresa un precio único mayor a 0.');
      return;
    }
    final sessionsCount = int.tryParse(_sessionsCtrl.text.trim());
    if (sessionsCount == null || sessionsCount <= 0) {
      AppFeedback.warning(
        context,
        'Ingresa una cantidad de sesiones mayor a 0.',
      );
      return;
    }
    if (!_includeAll) {
      final allowedIds = ref
          .read(organizationClassesProvider(widget.organizationId))
          .value
          ?.where((c) => c.isPublished)
          .map((c) => c.id)
          .toSet();
      final classIds = allowedIds == null
          ? _classIds.toList()
          : _classIds.where(allowedIds.contains).toList();
      if (classIds.isEmpty) {
        AppFeedback.warning(
          context,
          'Selecciona al menos una clase de la academia o incluye todas las clases.',
        );
        return;
      }
      _classIds
        ..clear()
        ..addAll(classIds);
    }

    setState(() => _saving = true);
    try {
      await ref
          .read(classPurchaseRepositoryProvider)
          .saveVipPlan(
            organizationId: widget.organizationId,
            name: _nameCtrl.text,
            description: _descCtrl.text,
            price: price,
            sessionsCount: sessionsCount,
            includesAllClasses: _includeAll,
            classIds: _classIds.toList(),
            isActive: _active,
          );
      ref.invalidate(vipPlanConfigProvider(widget.organizationId));
      ref.invalidate(vipPlanProvider(widget.organizationId));
      if (mounted) AppFeedback.success(context, 'Plan VIP guardado.');
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isOrgAdminProvider);
    final configAsync = ref.watch(vipPlanConfigProvider(widget.organizationId));
    final classesAsync = ref.watch(
      organizationClassesProvider(widget.organizationId),
    );
    final classes = (classesAsync.value ?? const <ClassModel>[])
        .where((c) => c.isPublished)
        .toList();

    return configAsync.when(
      loading: () => const LoadingIndicator(),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                friendlyError(e),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.textMuted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
                onPressed: () => ref.invalidate(
                  vipPlanConfigProvider(widget.organizationId),
                ),
              ),
            ],
          ),
        ),
      ),
      data: (config) {
        _hydrate(config);

        if (!isAdmin) {
          if (config == null) {
            return Center(
              child: Text(
                'Esta academia todavía no ofrece Pase VIP.',
                style: TextStyle(color: context.textMuted),
              ),
            );
          }
          return _VipSummary(
            organizationId: widget.organizationId,
            config: config,
            classes: classes,
          );
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.stars_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pase VIP',
                          style: TextStyle(
                            color: context.textOnBg,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Da acceso a un número de sesiones de distintas '
                          'clases. Elige si incluye todas las clases '
                          'publicadas o solo algunas clases.',
                          style: TextStyle(
                            color: context.textMuted,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Datos del pase',
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              style: TextStyle(color: context.textOnBg),
              decoration: _decoration(context, 'Nombre del pase'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              style: TextStyle(color: context.textOnBg),
              decoration: _decoration(context, 'Descripción (opcional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sessionsCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: context.textOnBg),
              decoration: _decoration(context, 'Cantidad de sesiones'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: context.textOnBg),
              decoration: _decoration(context, 'Precio único (Bs)'),
            ),
            const SizedBox(height: 8),
            Text(
              'Disponibilidad',
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.primary,
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              title: Text(
                'Ofrecer Pase VIP',
                style: TextStyle(color: context.textOnBg),
              ),
              subtitle: Text(
                'Si está apagado, los estudiantes no podrán comprarlo.',
                style: TextStyle(color: context.textMuted, fontSize: 12),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.primary,
              value: _includeAll,
              onChanged: (v) => setState(() => _includeAll = v),
              title: Text(
                'Incluir todas las clases publicadas',
                style: TextStyle(color: context.textOnBg),
              ),
              subtitle: Text(
                'Desactívalo para elegir clases específicas.',
                style: TextStyle(color: context.textMuted, fontSize: 12),
              ),
            ),
            if (!_includeAll) ...[
              const SizedBox(height: 4),
              Text(
                'Clases incluidas',
                style: TextStyle(
                  color: context.textOnBg,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              if (classes.isEmpty)
                Text(
                  'No hay clases publicadas disponibles.',
                  style: TextStyle(color: context.textMuted, fontSize: 12),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final danceClass in classes)
                      FilterChip(
                        label: Text(danceClass.title),
                        selected: _classIds.contains(danceClass.id),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _classIds.add(danceClass.id);
                          } else {
                            _classIds.remove(danceClass.id);
                          }
                        }),
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                        checkmarkColor: AppColors.primary,
                      ),
                  ],
                ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                ),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _saving ? 'Guardando...' : 'Guardar plan VIP',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  InputDecoration _decoration(BuildContext context, String label) {
    return InputDecoration(
      hintText: label,
      hintStyle: TextStyle(color: context.textMuted),
      filled: true,
      fillColor: context.cardBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        borderSide: BorderSide(color: context.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        borderSide: BorderSide(color: context.divider),
      ),
    );
  }
}

class _VipSummary extends StatelessWidget {
  const _VipSummary({
    required this.organizationId,
    required this.config,
    required this.classes,
  });

  final String organizationId;
  final Map<String, dynamic> config;
  final List<ClassModel> classes;

  @override
  Widget build(BuildContext context) {
    final price = (config['price'] ?? config['price_monthly']) as num? ?? 0;
    final sessions = (config['sessions_count'] as num?)?.toInt() ?? 0;
    final includesAll = config['includes_all_classes'] as bool? ?? true;
    final active = config['is_active'] as bool? ?? false;
    final ids = ((config['organization_vip_plan_classes'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e['dance_class_id']?.toString())
        .whereType<String>()
        .toSet();
    final names = classes
        .where((c) => ids.contains(c.id))
        .map((c) => c.title)
        .join(', ');

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          (config['name'] as String?) ?? 'Pase VIP',
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (config['description'] != null) ...[
          const SizedBox(height: 8),
          Text(
            config['description'] as String,
            style: TextStyle(color: context.textMuted, fontSize: 13),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          '${(config['currency'] ?? 'BOB') == 'BOB' ? 'Bs' : config['currency']} ${price.toStringAsFixed(2)} · $sessions sesiones',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          active ? 'Disponible para comprar' : 'No disponible por ahora',
          style: TextStyle(
            color: active ? AppColors.success : AppColors.error,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Incluye $sessions sesiones.',
          style: TextStyle(color: context.textMuted, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 4),
        Text(
          includesAll
              ? 'Incluye todas las clases publicadas de la academia.'
              : 'Incluye las clases: ${names.isEmpty ? 'sin clases configuradas' : names}.',
          style: TextStyle(color: context.textMuted, fontSize: 13, height: 1.4),
        ),
      ],
    );
  }
}
