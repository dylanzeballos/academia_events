import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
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

  Future<Map<String, dynamic>> merchantCreate(String organizationId) async {
    return _invoke({
      'action': 'merchant_create',
      'organization_id': organizationId,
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
          // mensajes de negocio (p. ej. "Ya tienes un pase activo") viajan tal cual
          throw TicketException(
            error.contains(' ') ? error : _translate(error),
          );
        }
        return map;
      }
      throw const TicketException('Respuesta inválida del servicio de pago');
    } on FunctionException catch (e) {
      throw TicketException(_translate(_errorCode(e)));
    } on TicketException {
      rethrow;
    } catch (e) {
      throw TicketException('No se pudo conectar con el servicio de pago: $e');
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
    switch (code) {
      case 'ORGANIZATION_NOT_ONBOARDED':
        return 'La academia todavía no activó los cobros QR. '
            'Pídele a un administrador que configure la cuenta de cobros.';
      case 'BANK_INTEGRATION_REQUIRED':
        return 'La academia ya inició los cobros QR, pero el banco '
            'todavía no está conectado.';
      case 'ORDER_ALREADY_PAID':
        return 'Esta orden ya fue pagada.';
      case 'ORDER_NOT_PENDING':
        return 'La orden no está pendiente de pago.';
      case 'ORDER_NOT_FOUND':
        return 'No se encontró la orden.';
      case 'CHECKOUT_NOT_CREATED':
        return 'Todavía no se generó el cobro para esta operación.';
      case 'CLASS_PASS_NOT_AVAILABLE':
        return 'El pase de clase no está disponible.';
      case 'QUOTE_FAILED':
        return 'No se pudo calcular el pase. Revisa que la clase tenga sesiones programadas.';
      case 'SESSION_IDS_REQUIRED':
        return 'Selecciona al menos una sesión para comprar.';
      case 'CLASS_MONTHLY_NOT_AVAILABLE':
        return 'Esta clase no ofrece pase mensual.';
      case 'VIP_NOT_AVAILABLE':
        return 'La academia no ofrece Pase VIP.';
      case 'MEMBERSHIP_REQUIRED':
        return 'La academia necesita una suscripción mensual activa para publicar.';
      case 'FORBIDDEN':
        return 'No tienes acceso a esta operación.';
      case 'SUBSCRIPTION_NOT_FOUND':
        return 'No se encontró la membresía.';
      case 'SUBSCRIPTION_NOT_PAYABLE':
        return 'La membresía no está pendiente de pago.';
      case 'PLATFORM_MERCHANT_NOT_CONFIGURED':
        return 'La cuenta de cobros de la plataforma no está configurada.';
      case 'SESSION_WITHOUT_TOKEN':
        return 'El servicio de pago no devolvió un enlace válido. Intenta de nuevo.';
      case 'INTENT_NOT_FOUND':
        return 'No se encontró el cobro.';
      case 'AMOUNT_REQUIRED':
        return 'Ingresa un monto válido para la publicación.';
      case 'PUBLICATION_TARGET_NOT_FOUND':
        return 'No se encontró el evento o la clase.';
      case 'PUBLICATION_ALREADY_PAID':
        return 'La publicación ya fue pagada.';
      case 'COMMISSION_NOT_FOUND':
        return 'No se encontró la comisión a pagar.';
      case 'COMMISSION_ALREADY_PAID':
        return 'La comisión ya está pagada o anulada.';
      case 'CLASS_PUBLICATION_INCLUDED':
        return 'La publicación de clases está incluida en la suscripción activa.';
      case 'PUBLICATION_PRICE_NOT_CONFIGURED':
        return 'La plataforma todavía no configuró el precio de publicación. Pídele el QR al administrador.';
      case 'WEBHOOK_URL_REQUIRED':
        return 'Ingresa la URL pública del webhook.';
      case 'INVALID_WEBHOOK_URL':
        return 'La URL debe ser HTTPS, pública y sin parámetros.';
      case 'EVENT_ID_REQUIRED':
        return 'Falta el identificador del evento.';
      case 'UNAUTHENTICATED':
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 'PAGOSYA_NOT_CONFIGURED':
        return 'La pasarela de pagos no está configurada.';
      case 'PAGOSYA_SANDBOX_NOT_CONFIGURED':
        return 'El modo de prueba está activo pero falta la clave de prueba.';
      case 'PAGOSYA_SANDBOX_KEY_INVALID':
        return 'La clave de prueba debe empezar con sk_test_.';
      case 'SANDBOX_DISABLED':
        return 'La confirmación simulada solo está disponible en modo de prueba.';
      case 'NOT_A_SANDBOX_CHECKOUT':
        return 'Este cobro no fue generado en modo de prueba.';
      case 'SANDBOX_CONFIRM_FAILED':
        return 'No se pudo simular el pago (error del servidor).';
      case 'SANDBOX_CONFIRM_REJECTED':
        return 'La confirmación simulada fue rechazada. Revisa los datos del pedido.';
      default:
        return 'No se pudo procesar el pago ($code).';
    }
  }
}
