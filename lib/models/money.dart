import 'package:intl/intl.dart';

/// Currencies the profile can choose, by code.
const currencySymbols = {'BDT': '৳', 'USD': '\$', 'EUR': '€'};

String currencySymbol(String code) => currencySymbols[code] ?? code;

/// `12345` minor units in BDT -> `৳123.45`; negative amounts get a leading minus.
String formatMoney(int minor, {String currency = 'BDT'}) {
  final format = NumberFormat.currency(symbol: currencySymbol(currency), decimalDigits: 2);
  return format.format(minor / 100);
}

/// Like [formatMoney] but with an explicit `+` for gains, for profit columns.
String formatSigned(int minor, {String currency = 'BDT'}) =>
    (minor > 0 ? '+' : '') + formatMoney(minor, currency: currency);

/// Parses what the user typed (`1,250.5`) into minor units; empty or invalid input is 0.
int parseMoney(String text) {
  final value = double.tryParse(text.replaceAll(',', '').trim()) ?? 0;
  return (value * 100).round();
}

/// Minor units as an editable string: `125050` -> `1250.50`, `0` -> empty.
String editableMoney(int minor) => minor == 0 ? '' : (minor / 100).toStringAsFixed(2);
