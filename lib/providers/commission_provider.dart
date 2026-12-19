// lib/providers/commission_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/platform_commission_model.dart';
import '../data/services/pagosya_service.dart';

/// Comisiones de Beat Dance que deben las academias (panel admin).
final adminPlatformCommissionsProvider =
    FutureProvider.autoDispose<PlatformCommissionSummary>((ref) {
      return const PagosyaService().platformCommissions();
    });

/// Comisión de Beat Dance que debe una academia concreta.
final orgPlatformCommissionsProvider = FutureProvider.autoDispose
    .family<PlatformCommissionSummary, String>((ref, organizationId) {
      return const PagosyaService().myPlatformCommissions(organizationId);
    });
