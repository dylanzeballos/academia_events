import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:academia_events/core/utils/class_presentation.dart';
import 'package:academia_events/core/utils/department_order.dart';
import 'package:academia_events/core/utils/error_handler.dart';
import 'package:academia_events/core/utils/excel_report_helpers.dart';
import 'package:academia_events/core/utils/pagosya_errors.dart';
import 'package:academia_events/core/utils/validators.dart';
import 'package:academia_events/core/utils/value_formatters.dart';
import 'package:academia_events/shared/widgets/app_feedback.dart' as ui;

void main() {
  group('value_formatters', () {
    test('formatea montos BOB y otras monedas', () {
      expect(formatMoney(100, 'BOB'), 'Bs 100');
      expect(formatMoney(12.5, 'BOB'), 'Bs 12.50');
      expect(formatMoneyFixed(5, 'BOB'), 'Bs 5.00');
      expect(formatMoney(10, 'USD'), 'USD 10');
    });
  });

  group('AppValidators', () {
    test('valida email y contraseña', () {
      expect(AppValidators.email(''), 'Ingresa tu correo');
      expect(AppValidators.email('mal-correo'), 'Correo inválido');
      expect(AppValidators.email('ok@ejemplo.com'), isNull);
      expect(AppValidators.password('123'), 'Debe tener al menos 8 caracteres');
    });

    test('valida montos con coma decimal y URL HTTPS pública', () {
      expect(AppValidators.amount('12,50'), isNull);
      expect(AppValidators.amount('0'), 'El monto debe ser mayor a 0');
      expect(
        AppValidators.httpsUrl('http://ejemplo.com'),
        'La URL debe usar HTTPS',
      );
      expect(
        AppValidators.httpsUrl('https://ejemplo.com/a?x=1'),
        'La URL no debe tener parámetros',
      );
      expect(AppValidators.httpsUrl('https://ejemplo.com/webhook'), isNull);
    });
  });

  group('class_presentation', () {
    test('extrae género, hora y día de la semana', () {
      expect(classGenre('salsa prueba sesión'), 'SALSA');
      expect(classGenre('  '), 'CLASE');
      expect(hhmm('19:00:00'), '19:00');
      expect(weekdayName(1), 'lunes');
      expect(weekdayName(0), 'domingo');
      expect(hourLabel(7), '07:00');
      expect(genreColor('salsa'), genreColor('salsa'));
      expect(genreColor('salsa'), isA<Color>());
    });
  });

  group('department_order', () {
    test('prioriza Cochabamba, Santa Cruz y La Paz y mantiene el resto', () {
      final sorted = sortBolivianDepartmentsFirst([
        'La Paz',
        'Oruro',
        'Cochabamba',
        'Tarija',
        'Santa Cruz',
      ], (d) => d);
      expect(sorted, ['Cochabamba', 'Santa Cruz', 'La Paz', 'Oruro', 'Tarija']);
    });
  });

  group('friendlyError', () {
    test('traduce errores conocidos de Supabase sin exponer inglés', () {
      expect(
        friendlyError('new row violates row-level security policy'),
        'No tienes permiso para realizar esta acción.',
      );
      expect(
        friendlyError(
          'duplicate key value violates unique constraint organizations_name_key',
        ),
        'Ya existe una academia con ese nombre.',
      );
      expect(
        friendlyError('password is too short'),
        'La contraseña debe tener al menos 8 caracteres.',
      );
      expect(
        friendlyError('connection timeout'),
        'La conexión tardó demasiado. Intenta de nuevo.',
      );
      expect(
        friendlyError('algo raro'),
        'Ocurrió un error inesperado. Intenta de nuevo.',
      );
    });
  });

  group('ExcelReportHelpers', () {
    test('formatea fechas, rangos y nombres de archivo', () {
      final start = DateTime(2026, 10, 1, 19, 5);
      final end = DateTime(2026, 10, 1, 20, 30);
      expect(ExcelReportHelpers.formatDateTime(start), '01/10 19:05');
      expect(ExcelReportHelpers.formatDate(start), '01/10/2026');
      expect(ExcelReportHelpers.formatRange(start, end), 'HRS 19:05-20:30');
      expect(ExcelReportHelpers.hoursLabel([start], [end]), 'HRS 19:05-20:30');
      expect(
        ExcelReportHelpers.sanitize('El mejor social!'),
        'El_mejor_social',
      );
    });
  });

  group('friendlyError de la UI (app_feedback)', () {
    test('conserva los mensajes de negocio de PagosYa', () {
      const blocked =
          'La plataforma tiene una comisión vencida con la pasarela de pagos y '
          'no puede generar nuevos QR. Avisá al administrador para que la pague.';
      expect(ui.friendlyError(blocked), blocked);
      const rate =
          'La pasarela de pagos está recibiendo demasiadas solicitudes. '
          'Esperá unos segundos.';
      expect(ui.friendlyError(rate), rate);
    });

    test('traduce códigos técnicos a español sin código ni marca', () {
      const blockedText =
          'La plataforma tiene una comisión vencida con la pasarela de pagos y '
          'no puede generar nuevos QR. Avisá al administrador para que la pague.';
      expect(ui.friendlyError('COMMISSION_PAYMENT_OVERDUE'), blockedText);
      expect(
        ui.friendlyError(
          'Exception: {"error":"SAAS_PROVIDER_SUBSCRIPTION_REQUIRED"}',
        ),
        'La suscripción SaaS de la plataforma no está vigente en la pasarela '
        'de pagos.',
      );
      expect(
        ui.friendlyError('RATE_LIMITED'),
        'La pasarela de pagos está recibiendo demasiadas solicitudes. Esperá '
        'unos segundos.',
      );
      for (final code in [
        'COMMISSION_PAYMENT_OVERDUE',
        'SAAS_PROVIDER_SUBSCRIPTION_REQUIRED',
        'RATE_LIMITED',
        'CODIGO_DESCONOCIDO_XYZ',
      ]) {
        final message = ui.friendlyError(code);
        expect(message, isNot(contains('PagosYa')));
        expect(message, isNot(contains('_OVERDUE')));
        expect(message, isNot(contains('CODIGO')));
      }
    });

    test('traduce permisos y conexión sin exponer el error crudo', () {
      expect(
        ui.friendlyError('PostgrestException: permission denied'),
        'No tienes permiso para realizar esta acción.',
      );
      expect(
        ui.friendlyError('SocketException: network unreachable'),
        'Revisa tu conexión e intenta de nuevo.',
      );
    });
  });

  group('pagosya_errors', () {
    test('resuelve códigos y etiquetas de bloqueo en español', () {
      final blockedMessage = pagosyaErrorTranslation(
        'COMMISSION_PAYMENT_OVERDUE',
      );
      expect(
        blockedMessage,
        contains('comisión vencida con la pasarela de pagos'),
      );
      expect(blockedMessage, isNot(contains('PagosYa')));
      expect(pagosyaErrorTranslation('NO_EXISTE'), isNull);
      expect(
        pagosyaBlockReasonLabel('COMMISSION_PAYMENT_OVERDUE'),
        'comisión de la plataforma vencida',
      );
      expect(
        pagosyaBlockReasonLabel('SAAS_PROVIDER_SUBSCRIPTION_REQUIRED'),
        'suscripción SaaS de la plataforma no vigente',
      );
      expect(
        pagosyaBlockReasonLabel('CODIGO_RARO'),
        'deuda pendiente con la pasarela de pagos',
      );
      expect(pagosyaBlockReasonLabel('CODIGO_RARO'), isNot(contains('CODIGO')));
      expect(
        pagosyaBlockReasonLabel('CODIGO_RARO'),
        isNot(contains('PagosYa')),
      );
    });
  });
}
