import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../../core/utils/pagosya_errors.dart';
import '../models/class_publication_status.dart';
import '../models/event_purchase_result_model.dart';
import '../models/pagosya_checkout_model.dart';
import '../models/platform_commission_model.dart';
import 'ticket_service.dart';

/// Cliente de las Edge Functions de PagosYa.
///
/// La app nunca usa la clave `spk_`: solo envía el JWT del usuario y la
/// función `pagosya-api` habla con PagosYa desde el backend.
class PagosyaService {
  const PagosyaService();

  /// [kind]: `ticket` | `class_pass` | `class_monthly` | `vip_membership` |
  /// `membership`.
  /// [referenceId]: id de la orden, inscripción o suscripción. Para
  /// `vip_membership` se usa el id de la academia.
  Future<PagosyaCheckout> createCheckout({
    required String kind,
    required String referenceId,
    List<String>? seatIds,
    List<String>? sessionIds,
  }) async {
    final data = await _invoke({
      'action': 'create_checkout',
      'kind': kind,
      'reference_id': referenceId,
      if (seatIds != null && seatIds.isNotEmpty) 'seat_ids': seatIds,
      if (sessionIds != null && sessionIds.isNotEmpty)
        'session_ids': sessionIds,
    });
    return PagosyaCheckout.fromJson(data);
  }

  /// Genera un QR de publicación de evento o clase.
  ///
  /// El admin de plataforma define [amount]; la academia paga el precio
  /// configurado por la plataforma (no envía monto).
  Future<PagosyaCheckout> createPublicationCheckout({
    required String kind,
    required String referenceId,
    double? amount,
  }) async {
    final data = await _invoke({
      'action': 'create_checkout',
      'kind': kind,
      'reference_id': referenceId,
      'amount': ?amount,
    });
    return PagosyaCheckout.fromJson(data);
  }

  /// Precio único de publicación de eventos configurado por la plataforma.
  Future<double?> eventPublicationPrice() async {
    final data = await supabase
        .rpc('event_publication_price')
        .timeout(const Duration(seconds: 8));
    if (data is num) return data.toDouble();
    return double.tryParse(data?.toString() ?? '');
  }

  /// Estado de publicación de una clase (pago pendiente, precio y membresía).
  Future<ClassPublicationStatus> classPublicationStatus(String classId) async {
    final data = await supabase
        .rpc('class_publication_status', params: {'p_class_id': classId})
        .timeout(const Duration(seconds: 8));
    return ClassPublicationStatus.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  /// Consulta el estado del pago. Usa [intentId] para pases/membresías o
  /// [orderId] para tickets.
  Future<PagosyaCheckoutStatus> refreshCheckout({
    String? orderId,
    String? intentId,
  }) async {
    final data = await _invoke({
      'action': 'refresh_checkout',
      'intent_id': ?intentId,
      'reference_id': ?orderId,
    });
    return PagosyaCheckoutStatus.fromJson(data);
  }

  /// Confirma un checkout de **sandbox** sin pago real.
  ///
  /// Solo funciona con `PAGOSYA_MODE=sandbox` y sobre checkouts de prueba.
  /// Reutiliza el mismo camino que el webhook real (tickets, butacas, pases,
  /// membresías y publicaciones).
  Future<Map<String, dynamic>> sandboxConfirm({
    String? orderId,
    String? intentId,
  }) async {
    return _invoke({
      'action': 'sandbox_confirm',
      'order_id': ?orderId,
      'intent_id': ?intentId,
    });
  }

  Future<EventPurchaseResult> fetchOrderTickets(String orderId) async {
    try {
      final result = await supabase.rpc(
        'get_order_tickets',
        params: {'p_order_id': orderId},
      );
      return EventPurchaseResult.fromJson(
        Map<String, dynamic>.from(result as Map),
      );
    } on PostgrestException catch (e) {
      throw TicketException(e.message);
    }
  }

  Future<Map<String, dynamic>> bankSession(String organizationId) async {
    return _invoke({
      'action': 'create_bank_session',
      'organization_id': organizationId,
    });
  }

  Future<Map<String, dynamic>> merchantSummary(String organizationId) async {
    return _invoke({
      'action': 'merchant_summary',
      'organization_id': organizationId,
    });
  }

  Future<Map<String, dynamic>> merchantCreate(
    String organizationId, {
    String? email,
  }) async {
    return _invoke({
      'action': 'merchant_create',
      'organization_id': organizationId,
      'email': ?email,
    });
  }

  Future<Map<String, dynamic>> commissionSession(String organizationId) async {
    return _invoke({
      'action': 'create_commission_session',
      'organization_id': organizationId,
    });
  }

  /// Enlace de PagosYa con la comisión de una academia (solo admin).
  Future<Map<String, dynamic>> adminCommissionSession(
    String organizationId,
  ) async {
    return _invoke({
      'action': 'admin_commission_session',
      'organization_id': organizationId,
    });
  }

  /// Enlace de PagosYa con la comisión de la cuenta de la plataforma
  /// (membresías + publicación de eventos).
  Future<Map<String, dynamic>> platformCommissionSession() async {
    return _invoke({'action': 'platform_commission_session'});
  }

  /// Comisión que las academias le deben a Beat Dance (panel admin).
  Future<PlatformCommissionSummary> platformCommissions() async {
    final data = await supabase
        .rpc('platform_commission_summary')
        .timeout(const Duration(seconds: 10));
    return PlatformCommissionSummary.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  /// Comisión de Beat Dance que debe una academia (panel de la academia).
  Future<PlatformCommissionSummary> myPlatformCommissions(
    String organizationId,
  ) async {
    final data = await supabase
        .rpc(
          'my_platform_commissions',
          params: {'p_organization_id': organizationId},
        )
        .timeout(const Duration(seconds: 10));
    return PlatformCommissionSummary.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  /// Genera el QR de una factura de comisión. Lo puede pedir el admin de
  /// plataforma o la academia dueña de la factura.
  Future<PagosyaCheckout> createCommissionCheckout(String invoiceId) async {
    final data = await _invoke({
      'action': 'create_checkout',
      'kind': 'platform_commission',
      'reference_id': invoiceId,
    });
    return PagosyaCheckout.fromJson(data);
  }

  Future<void> setCommissionPercent(double percent) async {
    await supabase
        .rpc('admin_set_commission_percent', params: {'p_percent': percent})
        .timeout(const Duration(seconds: 10));
  }

  Future<void> markCommissionPaid(String invoiceId, {String? reference}) async {
    await supabase
        .rpc(
          'admin_mark_platform_commission',
          params: {
            'p_invoice_id': invoiceId,
            'p_status': 'paid',
            'p_reference': reference,
          },
        )
        .timeout(const Duration(seconds: 10));
  }

  Future<int> generatePlatformCommissions() async {
    final data = await supabase
        .rpc('admin_generate_platform_commissions')
        .timeout(const Duration(seconds: 20));
    return data is num ? data.toInt() : 0;
  }

  Future<Map<String, dynamic>> overview({int offset = 0}) async {
    return _invoke({'action': 'overview', 'offset': offset});
  }

  Future<Map<String, dynamic>> webhookGet() async {
    return _invoke({'action': 'webhook_get'});
  }

  Future<Map<String, dynamic>> webhookSet({
    required String url,
    required bool enabled,
    bool rotate = false,
  }) async {
    return _invoke({
      'action': 'webhook_set',
      'url': url,
      'enabled': enabled,
      'rotate': rotate,
    });
  }

  Future<Map<String, dynamic>> webhookRetry(String eventId) async {
    return _invoke({'action': 'webhook_retry', 'event_id': eventId});
  }

  Future<Map<String, dynamic>> registerPlatformMerchant() async {
    return _invoke({'action': 'platform_merchant_create'});
  }

  /// Estado del comercio de la plataforma (banco) según PagosYa.
  Future<Map<String, dynamic>> platformMerchantSummary() async {
    return _invoke({'action': 'platform_merchant_summary'});
  }

  /// Enlace temporal para conectar el banco del comercio de la plataforma.
  Future<Map<String, dynamic>> platformBankSession() async {
    return _invoke({'action': 'platform_bank_session'});
  }

  Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    try {
      final response = await supabase.functions.invoke(
        'pagosya-api',
        body: body,
      );
      final data = response.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final error = map['error'];
        if (error is String) {
          // Los mensajes de negocio ya vienen en español; los códigos se
          // traducen para no mostrar nunca el código técnico en la UI.
          final translated =
              pagosyaErrorTranslationFromText(error) ??
              (error.contains(' ') ? error : _translate(error));
          throw TicketException(translated);
        }
        return map;
      }
      throw const TicketException('Respuesta inválida del servicio de pago');
    } on FunctionException catch (e) {
      throw TicketException(_translate(_errorCode(e)));
    } on TicketException {
      rethrow;
    } catch (e) {
      debugPrint('[PAGOSYA] Error de conexión: $e');
      throw const TicketException(
        'No se pudo conectar con el servicio de pago. Revisá tu conexión e '
        'intentá de nuevo.',
      );
    }
  }

  String _errorCode(FunctionException e) {
    final details = e.details;
    if (details is Map) {
      final error = details['error'];
      if (error is String) return error;
    }
    return 'PAYMENT_ERROR_${e.status}';
  }

  String _translate(String code) {
    final translated = pagosyaErrorTranslation(code);
    if (translated != null) return translated;

    // No mostrar códigos técnicos al usuario; dejarlos en el log.
    debugPrint('[PAGOSYA] Código de error no traducido: $code');
    return 'No se pudo procesar el pago. Intentá de nuevo o avisá al administrador.';
  }
}
