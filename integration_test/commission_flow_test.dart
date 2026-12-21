import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:academia_events/main.dart' as app;

const _testRefreshToken = String.fromEnvironment('TEST_REFRESH_TOKEN');
const _testAccessToken = String.fromEnvironment('TEST_ACCESS_TOKEN');

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) return;
  }
  final texts = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data ?? '')
      .where((t) => t.isNotEmpty)
      .take(25)
      .toList();
  fail('No apareció el widget esperado: $finder. Textos visibles: $texts');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dancec ve la notificación y la opción de pagar la comisión', (
    tester,
  ) async {
    await app.main();
    await tester.pump(const Duration(seconds: 2));

    // La app de test se instala limpia: se inyecta la sesión real de dancec
    // para probar el flujo autenticado sin usar contraseña.
    if (_testRefreshToken.isNotEmpty) {
      await Supabase.instance.client.auth.setSession(
        _testRefreshToken,
        accessToken: _testAccessToken.isEmpty ? null : _testAccessToken,
      );
      await tester.pump(const Duration(seconds: 1));
    }

    // Dejar que la sesión y el modo de layout terminen de resolverse.
    await _pumpUntilFound(tester, find.text('Avisos').last);
    await Future<void>.delayed(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));

    // Ir al centro de avisos (reintenta si el shell se acaba de reconstruir).
    for (var i = 0; i < 4; i++) {
      if (find.text('Centro de Avisos').evaluate().isNotEmpty) break;
      await tester.tap(find.text('Avisos').last, warnIfMissed: false);
      await Future<void>.delayed(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
    }
    await _pumpUntilFound(tester, find.text('Centro de Avisos'));

    // Debe estar la notificación semanal con el desglose legible.
    await _pumpUntilFound(
      tester,
      find.textContaining('Comisión de Beat Dance por pagar'),
    );
    expect(find.textContaining('ventas de clases'), findsWidgets);
    expect(find.textContaining('entradas de eventos'), findsWidgets);
    expect(find.textContaining('× 2 %'), findsWidgets);

    // Tocar la notificación abre Cobros con el desglose y el botón de pago.
    await tester.tap(
      find.textContaining('Comisión de Beat Dance por pagar').first,
    );
    await _pumpUntilFound(tester, find.text('Cobros'));
    await _pumpUntilFound(tester, find.text('Pagar con QR'));

    expect(find.textContaining('Ventas confirmadas:'), findsWidgets);
    expect(find.textContaining('Cálculo: Bs 100 × 2 % = Bs 2'), findsWidgets);

    // El botón dispara el checkout real; PagosYa lo bloquea por la deuda de
    // Bs 0.60 de la plataforma y la app debe mostrarlo con mensaje claro.
    // El botón puede quedar debajo del pliegue: desplazarse hasta él.
    final payButton = find.text('Pagar con QR').first;
    await tester.ensureVisible(payButton);
    await tester.pumpAndSettle();
    await tester.tap(payButton);
    final blocked = find.textContaining(
      'comisión vencida con la pasarela de pagos',
    );
    await _pumpUntilFound(
      tester,
      blocked,
      timeout: const Duration(seconds: 30),
    );
    expect(blocked, findsWidgets);
    expect(find.textContaining('COMMISSION_PAYMENT_OVERDUE'), findsNothing);
    expect(find.textContaining('PagosYa'), findsNothing);
  });
}
