// lib/features/tickets/views/pagosya_checkout_screen.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/pagosya_checkout_model.dart';
import '../../../data/services/pagosya_service.dart';
import '../../../providers/ticket_provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_responsive_body.dart';
import 'ticket_qr_screen.dart';

/// Muestra el QR / enlace de pago y espera la confirmación del backend.
/// La app nunca marca una orden como pagada por sí sola.
class PagosyaCheckoutScreen extends ConsumerStatefulWidget {
  const PagosyaCheckoutScreen({super.key, required this.checkout});

  final PagosyaCheckout checkout;

  @override
  ConsumerState<PagosyaCheckoutScreen> createState() =>
      _PagosyaCheckoutScreenState();
}

class _PagosyaCheckoutScreenState extends ConsumerState<PagosyaCheckoutScreen> {
  static const _pollInterval = Duration(seconds: 4);
  static const _maxAttempts = 150; // ~10 minutos de sondeo silencioso
  static const _fallbackTtl = Duration(minutes: 15);

  Timer? _pollTimer;
  Timer? _countdownTimer;

  late PagosyaCheckout _checkout;
  Uint8List? _qrBytes;
  late DateTime _expiresAt;
  Duration _remaining = Duration.zero;

  bool _checking = false;
  bool _polling = false;
  bool _finishing = false;
  bool _expired = false;
  bool _regenerating = false;
  int _attempts = 0;

  /// Los tickets tienen su propio flujo de orden; el resto de cobros se puede
  /// regenerar desde esta pantalla cuando el QR vence.
  bool get _canRegenerate => _checkout.kind != 'ticket';

  @override
  void initState() {
    super.initState();
    _applyCheckout(widget.checkout);
    _startTimers();
  }

  void _applyCheckout(PagosyaCheckout next) {
    // Decodificar el QR una sola vez evita que se "recargue" en cada rebuild.
    _checkout = next;
    _qrBytes = _decodeQr(next.qrDataUrl);
    _expiresAt = next.expiresAt ?? DateTime.now().add(_fallbackTtl);
    _remaining = _expiresAt.difference(DateTime.now());
    if (_remaining < Duration.zero) _remaining = Duration.zero;
  }

  void _startTimers() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    _attempts = 0;
    if (_remaining <= Duration.zero) {
      _expired = true;
      _remaining = Duration.zero;
      return;
    }
    _expired = false;
    _pollTimer = Timer.periodic(_pollInterval, (_) => _poll(silent: true));
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tickCountdown(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _tickCountdown() {
    if (!mounted || _expired) return;

    final left = _expiresAt.difference(DateTime.now());
    if (left <= Duration.zero) {
      _pollTimer?.cancel();
      _countdownTimer?.cancel();
      setState(() {
        _expired = true;
        _remaining = Duration.zero;
      });
      return;
    }

    if (left.inSeconds != _remaining.inSeconds) {
      setState(() => _remaining = left);
    }
  }

  Future<void> _poll({required bool silent}) async {
    if (!mounted || _polling || _checking || _finishing || _expired) return;
    if (_attempts >= _maxAttempts) {
      _pollTimer?.cancel();
      return;
    }
    _attempts++;
    _polling = true;

    // El sondeo silencioso no toca el estado visual: así el QR no parpadea.
    if (!silent) setState(() => _checking = true);

    try {
      final status = await const PagosyaService().refreshCheckout(
        orderId: _checkout.isTicket ? _checkout.orderId : null,
        intentId: _checkout.intentId,
      );

      if (status.paid) {
        await _finish();
      } else if (!silent && mounted) {
        AppFeedback.info(
          context,
          _checkout.sandbox
              ? 'El modo de prueba no confirma pagos. Usa «Simular pago (prueba)» '
                    'para completar la prueba.'
              : 'Todavía no registramos el pago. Si ya pagaste, espera unos segundos.',
        );
      }
    } catch (e) {
      if (!silent && mounted) {
        AppFeedback.error(context, friendlyError(e));
      }
    } finally {
      _polling = false;
      if (!silent && mounted) {
        setState(() => _checking = false);
      }
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    _pollTimer?.cancel();
    _countdownTimer?.cancel();

    try {
      if (!_checkout.isTicket) {
        if (mounted) Navigator.of(context).pop(true);
        return;
      }

      final result = await ref
          .read(ticketRepositoryProvider)
          .fetchOrderTickets(_checkout.orderId);

      if (!mounted) return;

      ref.invalidate(userGroupedTicketsProvider);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => TicketQrScreen(result: result)),
      );
    } catch (e) {
      _finishing = false;
      if (!mounted) return;
      AppFeedback.error(context, friendlyError(e));
    }
  }

  Future<void> _openGateway() async {
    final url = _checkout.checkoutUrl;
    if (url == null || url.isEmpty) return;

    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      AppFeedback.error(context, 'No se pudo abrir la pasarela de pago.');
    }
  }

  /// Confirma el checkout de prueba sin pago real. Solo existe en sandbox.
  Future<void> _simulatePayment() async {
    if (_checking || _finishing || _expired) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardBg,
        title: Text(
          'Simular pago (prueba)',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Se marcará este pedido como pagado sin cobro real y se emitirán '
          'las entradas, butacas o el pase. ¿Continuar?',
          style: TextStyle(color: context.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancelar', style: TextStyle(color: context.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simular'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _checking = true);

    try {
      await const PagosyaService().sandboxConfirm(
        orderId: _checkout.isTicket ? _checkout.orderId : null,
        intentId: _checkout.isTicket ? null : _checkout.intentId,
      );
      await _finish();
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// Pide un cobro nuevo al backend y reemplaza el QR vencido.
  Future<void> _regenerate() async {
    if (_regenerating || _finishing || !_canRegenerate) return;
    final referenceId = _checkout.referenceId ?? _checkout.orderId;
    if (referenceId.isEmpty) return;

    setState(() => _regenerating = true);
    try {
      final service = const PagosyaService();
      final next = switch (_checkout.kind) {
        'membership' ||
        'vip_membership' ||
        'class_monthly' ||
        'class_pass' => await service.createCheckout(
          kind: _checkout.kind,
          referenceId: referenceId,
          sessionIds: _checkout.sessionIds,
        ),
        'event_publication' ||
        'class_publication' => await service.createPublicationCheckout(
          kind: _checkout.kind,
          referenceId: referenceId,
        ),
        'platform_commission' => await service.createCommissionCheckout(
          referenceId,
        ),
        _ => throw Exception(
          'No se pudo generar un nuevo QR. Volvé e intentá de nuevo.',
        ),
      };
      if (!mounted) return;
      setState(() {
        _applyCheckout(next);
        _regenerating = false;
      });
      _startTimers();
      if (_expired) {
        AppFeedback.error(
          context,
          'El cobro nuevo también nació vencido. Intentá nuevamente.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _regenerating = false);
      AppFeedback.error(context, friendlyError(e));
    }
  }

  static Uint8List? _decodeQr(String? raw) {
    if (raw == null || !raw.startsWith('data:image')) return null;
    final comma = raw.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(raw.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }

  static String _formatRemaining(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final checkout = _checkout;
    final qrBytes = _qrBytes;
    final title = switch (checkout.kind) {
      'class_pass' => 'Pagar pase de clase',
      'membership' => 'Pagar membresía',
      'platform_commission' => 'Pagar comisión',
      _ => 'Pagar orden ${checkout.orderNumber}',
    };
    final urgent = !_expired && _remaining <= const Duration(minutes: 1);
    final timerColor = _expired
        ? AppColors.error
        : (urgent ? AppColors.warning : context.textMuted);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          title,
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: AppResponsiveBody(
        maxWidth: 560,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                border: Border.all(color: context.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total a pagar',
                    style: TextStyle(color: context.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${checkout.currency} ${checkout.totalAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Escanea el QR desde la app de tu banco o abre la pasarela. '
                    'El pago se acredita automáticamente al confirmarse.',
                    style: TextStyle(color: context.textMuted, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        _expired
                            ? Icons.timer_off_outlined
                            : Icons.timer_outlined,
                        size: 16,
                        color: timerColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _expired
                            ? 'Cobro expirado'
                            : 'Vence en ${_formatRemaining(_remaining)}',
                        style: TextStyle(
                          color: timerColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (checkout.sandbox) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.science_outlined,
                      color: AppColors.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Modo de prueba: este QR es ficticio y no procesa pagos. '
                        'Usa «Simular pago» para probar entradas y butacas.',
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (_expired && _canRegenerate) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                  border: Border.all(color: context.divider),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.qr_code_2_rounded,
                      size: 48,
                      color: context.textMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'El QR venció',
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Generá un cobro nuevo para obtener otro QR.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _regenerating || _finishing ? null : _regenerate,
                icon: _regenerating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.qr_code_2),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  minimumSize: const Size.fromHeight(50),
                ),
                label: Text(
                  _regenerating ? 'Generando nuevo QR...' : 'Generar nuevo QR',
                ),
              ),
            ] else ...[
              if (qrBytes != null)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        AppSizes.radiusMedium,
                      ),
                    ),
                    child: Image.memory(
                      qrBytes,
                      width: 240,
                      height: 240,
                      gaplessPlayback: true,
                    ),
                  ),
                )
              else if (checkout.hasQr)
                Center(
                  child: Image.network(
                    checkout.qrDataUrl!,
                    width: 240,
                    height: 240,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
            ],
            const SizedBox(height: 20),
            if (checkout.hasUrl)
              FilledButton.icon(
                onPressed: _expired ? null : _openGateway,
                icon: const Icon(Icons.open_in_new),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(50),
                ),
                label: const Text('Abrir pasarela de pago'),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _finishing || _expired
                  ? null
                  : () => _poll(silent: false),
              icon: _checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(color: context.divider),
              ),
              label: const Text('Ya pagué, verificar pago'),
            ),
            if (checkout.sandbox) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _checking || _finishing || _expired
                    ? null
                    : _simulatePayment,
                icon: const Icon(Icons.play_circle_outline),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.warning,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                ),
                label: const Text('Simular pago (prueba)'),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              _expired
                  ? (_canRegenerate
                        ? 'El cobro expiró. Generá un nuevo QR para seguir pagando.'
                        : 'El cobro expiró. Cierra esta pantalla y genera uno nuevo.')
                  : checkout.isTicket
                  ? 'Si cierras la app, la confirmación no depende de esta '
                        'pantalla: verás tus entradas en "Mis entradas".'
                  : 'La operación se activa automáticamente cuando el backend '
                        'confirma el pago.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
