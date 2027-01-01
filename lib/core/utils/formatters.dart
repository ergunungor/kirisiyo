import '../services/app_settings.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';

/// Para biriminin okunur adı.
String currencyName(String code) {
  final entry = AppConstants.currencies[code];
  return entry == null ? code : tr(entry.$2, entry.$3);
}

/// Para formatlama yardımcıları.
///
/// Tüm para birimi formatlamaları bu class üzerinden yapılır.
abstract final class CurrencyFormatter {
  static String get _locale => tr('tr_TR', 'en_US');

  /// Açık odanın para birimi; RoomProvider günceller.
  static String code = AppConstants.defaultCurrency;

  static String get symbol {
    final s = AppConstants.currencies[code]?.$1 ?? code;
    // Harfli simgeler sayıya yapışmasın (KM 12, CHF 12).
    return RegExp(r'^[A-Za-zÀ-ž]+$').hasMatch(s) ? '$s\u00a0' : s;
  }

  static NumberFormat get _format => NumberFormat.currency(
    locale: _locale,
    symbol: symbol,
    decimalDigits: 2,
  );

  static NumberFormat get _compact => NumberFormat.compactCurrency(
    locale: _locale,
    symbol: symbol,
  );

  /// Tam para formatı — ₺1.234,56
  static String format(double amount) => _format.format(amount);

  /// Kompakt para formatı — ₺1,2B
  static String formatCompact(double amount) => _compact.format(amount);

  /// Pozitif/negatif renk için işaret kontrolü
  static bool isNegative(double amount) => amount < 0;
}

/// Tarih formatlama yardımcıları.
abstract final class DateFormatter {
  static DateFormat get _short =>
      DateFormat(tr('dd MMM', 'MMM d'), tr('tr_TR', 'en_US'));
  static DateFormat get _long =>
      DateFormat(tr('dd MMMM yyyy', 'MMMM d, yyyy'), tr('tr_TR', 'en_US'));
  static DateFormat get _relative =>
      DateFormat(tr('dd MMM yyyy', 'MMM d, yyyy'), tr('tr_TR', 'en_US'));

  /// Kısa format — 15 Tem
  static String formatShort(DateTime date) => _short.format(date);

  /// Uzun format — 15 Temmuz 2025
  static String formatLong(DateTime date) => _long.format(date);

  /// Akıllı tarih — Bugün / Dün / tarih
  static String formatSmart(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(date.year, date.month, date.day);

    if (d == today) return tr('Bugün', 'Today');
    if (d == yesterday) return tr('Dün', 'Yesterday');
    return _relative.format(date);
  }
}

/// String yardımcıları.
abstract final class StringUtils {
  /// İlk harfi büyük yapar.
  static String capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  /// Kullanıcı adının baş harflerini döner (avatar için).
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
