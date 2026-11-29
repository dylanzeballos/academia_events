// lib/features/tickets/views/student_tickets_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/theme_extensions.dart';
import '../../../providers/theme_provider.dart';
import 'event_tickets_tab.dart';

/// Tickets de **eventos** del estudiante.
///
/// Las entradas de clases ya no viven acá: se muestran en "Mis clases", en el
/// horario semanal (modal con el QR de la próxima sesión).
class StudentTicketsView extends ConsumerWidget {
  const StudentTicketsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Fuerza el rebuild aunque la rama del shell esté cacheada.
    ref.watch(themeModeProvider);
    final brightness = Theme.of(context).brightness;
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Mis entradas',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        // Recrea la lista al cambiar claro/oscuro. Sin esto, la rama del
        // StatefulShellRoute puede conservar los colores del tema anterior.
        child: KeyedSubtree(
          key: ValueKey('student_tickets_${brightness.name}'),
          child: const EventTicketsTab(),
        ),
      ),
    );
  }
}
