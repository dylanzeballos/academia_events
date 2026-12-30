// lib/core/utils/pagosya_errors.dart

/// Traducciones legibles de los códigos de error de PagosYa / pagosya-api.
/// La UI nunca debe mostrar el código técnico crudo.
const Map<String, String> _pagosyaErrorMessages = {
  'ORGANIZATION_NOT_ONBOARDED':
      'La academia todavía no activó los cobros QR. Pedile a un '
      'administrador que configure la cuenta de cobros.',
  'BANK_INTEGRATION_REQUIRED':
      'La academia ya inició los cobros QR, pero el banco todavía no está '
      'conectado.',
  'ORDER_ALREADY_PAID': 'Esta orden ya fue pagada.',
  'ORDER_NOT_PENDING': 'La orden no está pendiente de pago.',
  'ORDER_NOT_FOUND': 'No se encontró la orden.',
  'CHECKOUT_NOT_CREATED': 'Todavía no se generó el cobro para esta operación.',
  'CLASS_PASS_NOT_AVAILABLE': 'El pase de clase no está disponible.',
  'QUOTE_FAILED':
      'No se pudo calcular el pase. Revisá que la clase tenga sesiones '
      'programadas.',
  'SESSION_IDS_REQUIRED': 'Seleccioná al menos una sesión para comprar.',
  'CLASS_MONTHLY_NOT_AVAILABLE': 'Esta clase no ofrece pase mensual.',
  'VIP_NOT_AVAILABLE': 'La academia no ofrece Pase VIP.',
  'MEMBERSHIP_REQUIRED':
      'La academia necesita una suscripción mensual activa para publicar.',
  'FORBIDDEN': 'No tenés acceso a esta operación.',
  'SUBSCRIPTION_NOT_FOUND': 'No se encontró la membresía.',
  'SUBSCRIPTION_NOT_PAYABLE': 'La membresía no está pendiente de pago.',
  'PLATFORM_MERCHANT_NOT_CONFIGURED':
      'La cuenta de cobros de la plataforma no está configurada.',
  'COMMISSION_PAYMENT_OVERDUE':
      'La plataforma tiene una comisión vencida con la pasarela de pagos y '
      'no puede generar nuevos QR. Avisá al administrador para que la pague.',
  'SAAS_PROVIDER_SUBSCRIPTION_REQUIRED':
      'La suscripción SaaS de la plataforma no está vigente en la pasarela de '
      'pagos.',
  'EXISTING_MERCHANT_CONTACT_ADMIN':
      'El comercio ya existe en la pasarela de pagos. Contactá al soporte para '
      'vincularlo.',
  'RATE_LIMITED':
      'La pasarela de pagos está recibiendo demasiadas solicitudes. Esperá '
      'unos segundos.',
  'MERCHANT_LIMIT_REACHED':
      'El plan de la pasarela de pagos alcanzó el límite de comercios '
      'afiliados.',
  'PERIOD_CAPACITY_REACHED':
      'La pasarela de pagos no tiene cupo disponible en este período.',
  'INVALID_EMAIL': 'Ingresá un correo electrónico válido para el comercio.',
  'PROVISIONING_IN_PROGRESS':
      'PagosYa está terminando de crear el comercio. Esperá unos minutos y '
      'volvé a intentar.',
  'PLATFORM_UNAVAILABLE':
      'La pasarela de pagos está temporalmente no disponible. Intentá de nuevo '
      'en unos minutos.',
  'SESSION_WITHOUT_TOKEN':
      'El servicio de pago no devolvió un enlace válido. Intentá de nuevo.',
  'INTENT_NOT_FOUND': 'No se encontró el cobro.',
  'AMOUNT_REQUIRED': 'Ingresá un monto válido para la publicación.',
  'PUBLICATION_TARGET_NOT_FOUND': 'No se encontró el evento o la clase.',
  'PUBLICATION_ALREADY_PAID': 'La publicación ya fue pagada.',
  'COMMISSION_NOT_FOUND': 'No se encontró la comisión a pagar.',
  'COMMISSION_ALREADY_PAID': 'La comisión ya está pagada o anulada.',
  'CLASS_PUBLICATION_INCLUDED':
      'La publicación de clases está incluida en la suscripción activa.',
  'PUBLICATION_PRICE_NOT_CONFIGURED':
      'La plataforma todavía no configuró el precio de publicación. Pedile '
      'el QR al administrador.',
  'WEBHOOK_URL_REQUIRED': 'Ingresá la URL pública del webhook.',
  'INVALID_WEBHOOK_URL': 'La URL debe ser HTTPS, pública y sin parámetros.',
  'EVENT_ID_REQUIRED': 'Falta el identificador del evento.',
  'UNAUTHENTICATED': 'Tu sesión expiró. Volvé a iniciar sesión.',
  'PAGOSYA_NOT_CONFIGURED': 'La pasarela de pagos no está configurada.',
  'PAGOSYA_SANDBOX_NOT_CONFIGURED':
      'El modo de prueba está activo pero falta la clave de prueba.',
  'PAGOSYA_SANDBOX_KEY_INVALID':
      'La clave de prueba debe empezar con sk_test_.',
  'SANDBOX_DISABLED':
      'La confirmación simulada solo está disponible en modo de prueba.',
  'NOT_A_SANDBOX_CHECKOUT': 'Este cobro no fue generado en modo de prueba.',
  'SANDBOX_CONFIRM_FAILED': 'No se pudo simular el pago (error del servidor).',
  'SANDBOX_CONFIRM_REJECTED':
      'La confirmación simulada fue rechazada. Revisá los datos del pedido.',
};

/// Devuelve el mensaje en español de un código de error de PagosYa, o `null`
/// si el código no tiene traducción.
String? pagosyaErrorTranslation(String code) {
  final normalized = code.trim().toUpperCase();
  if (normalized.isEmpty) return null;
  return _pagosyaErrorMessages[normalized];
}

/// Busca un código conocido de PagosYa dentro del texto de una excepción y
/// devuelve su mensaje en español.
String? pagosyaErrorTranslationFromText(Object error) {
  final upper = error.toString().toUpperCase();
  for (final entry in _pagosyaErrorMessages.entries) {
    if (upper.contains(entry.key)) return entry.value;
  }
  return null;
}

/// Etiqueta legible para el motivo de bloqueo que devuelve `merchant_summary`.
String pagosyaBlockReasonLabel(String? code) {
  final normalized = code?.trim().toUpperCase();
  return switch (normalized) {
    'COMMISSION_PAYMENT_OVERDUE' => 'comisión de la plataforma vencida',
    'SAAS_PROVIDER_SUBSCRIPTION_REQUIRED' =>
      'suscripción SaaS de la plataforma no vigente',
    'BANK_INTEGRATION_REQUIRED' => 'banco del comercio sin conectar',
    null || '' => 'deuda pendiente con la pasarela de pagos',
    _ => 'deuda pendiente con la pasarela de pagos',
  };
}
