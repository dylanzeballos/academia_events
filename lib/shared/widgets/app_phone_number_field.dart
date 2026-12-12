import 'package:flutter/material.dart';
import 'package:intl_phone_field_continued/countries.dart';
import 'package:intl_phone_field_continued/intl_phone_field.dart';
import 'package:intl_phone_field_continued/phone_number.dart';

import '../../core/utils/theme_extensions.dart';
import '../../core/utils/validators.dart';

class AppPhoneNumberField extends StatefulWidget {
  const AppPhoneNumberField({
    super.key,
    required this.initialValue,
    required this.onChanged,
    required this.labelText,
    this.hintText,
  });

  final String initialValue;
  final ValueChanged<String> onChanged;
  final String labelText;
  final String? hintText;

  @override
  State<AppPhoneNumberField> createState() => _AppPhoneNumberFieldState();
}

class _AppPhoneNumberFieldState extends State<AppPhoneNumberField> {
  static const _commonCountryCodes = {
    'BO',
    'AR',
    'BR',
    'CL',
    'CO',
    'EC',
    'ES',
    'MX',
    'PE',
    'PY',
    'US',
    'UY',
    'VE',
  };

  late String _initialCountryCode;
  late String _initialNumber;
  late String _currentNumber;

  @override
  void initState() {
    super.initState();
    _setInitialPhoneNumber(widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant AppPhoneNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      _setInitialPhoneNumber(widget.initialValue);
    }
  }

  void _setInitialPhoneNumber(String value) {
    final trimmedValue = value.trim();
    final digits = trimmedValue.replaceAll(RegExp(r'\D'), '');
    if (trimmedValue.startsWith('+') && digits.isNotEmpty) {
      final parsed = PhoneNumber.fromCompleteNumber(completeNumber: '+$digits');
      if (parsed.countryISOCode.isNotEmpty) {
        _initialCountryCode = parsed.countryISOCode;
        _initialNumber = parsed.number;
        _currentNumber = parsed.number;
        return;
      }
    }
    _initialCountryCode = 'BO';
    _initialNumber = trimmedValue.startsWith('+') ? '' : digits;
    _currentNumber = _initialNumber;
  }

  bool _isUnchanged(PhoneNumber? phoneNumber) {
    return phoneNumber != null &&
        phoneNumber.countryISOCode == _initialCountryCode &&
        phoneNumber.number == _initialNumber;
  }

  String _completeNumber(PhoneNumber phoneNumber) {
    if (phoneNumber.number.isEmpty) return '';
    final countryCode = phoneNumber.countryCode.startsWith('+')
        ? phoneNumber.countryCode
        : '+${phoneNumber.countryCode}';
    return '$countryCode${phoneNumber.number}';
  }

  List<Country> get _availableCountries {
    final countryCodes = {..._commonCountryCodes, _initialCountryCode};
    final availableCountries = countries
        .where((country) => countryCodes.contains(country.code))
        .toList();
    availableCountries.sort((a, b) {
      if (a.code == b.code) return 0;
      if (a.code == 'BO') return -1;
      if (b.code == 'BO') return 1;
      return a.name.compareTo(b.name);
    });
    return availableCountries;
  }

  @override
  Widget build(BuildContext context) {
    return IntlPhoneField(
      key: ValueKey('${_initialCountryCode}_$_initialNumber'),
      initialCountryCode: _initialCountryCode,
      initialValue: _initialNumber,
      countries: _availableCountries,
      languageCode: 'es',
      disableLengthCheck: true,
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        labelStyle: TextStyle(color: context.textMuted),
        hintStyle: TextStyle(color: context.textMuted.withValues(alpha: 0.6)),
      ),
      style: TextStyle(color: context.textOnBg),
      validator: (phoneNumber) {
        if (phoneNumber == null ||
            _isUnchanged(phoneNumber) ||
            phoneNumber.number.isEmpty) {
          return null;
        }
        return AppValidators.phone(_completeNumber(phoneNumber));
      },
      onChanged: (phoneNumber) {
        _currentNumber = phoneNumber.number;
        widget.onChanged(_completeNumber(phoneNumber));
      },
      onCountryChanged: (country) {
        if (_currentNumber.isEmpty) return;
        widget.onChanged('+${country.fullCountryCode}$_currentNumber');
      },
    );
  }
}
