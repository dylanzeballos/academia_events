/// Formatea un monto con su moneda.
///
/// Para BOB usa el prefijo `Bs`; muestra decimales solo cuando el monto no es entero.
String formatMoney(num value, String currency) {
  final code = currency.trim().toUpperCase();
  final prefix = code == 'BOB' ? 'Bs' : currency;
  final decimals = value == value.roundToDouble() ? 0 : 2;
  return '$prefix ${value.toStringAsFixed(decimals)}';
}

/// Igual que [formatMoney], pero siempre con dos decimales y `Bs ` para BOB.
String formatMoneyFixed(num value, String currency) {
  final symbol = currency.trim().toUpperCase() == 'BOB' ? 'Bs ' : '';
  final text = value.toStringAsFixed(2);
  return symbol.isNotEmpty ? '$symbol$text' : '$text $currency';
}
