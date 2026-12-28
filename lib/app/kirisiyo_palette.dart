import 'package:flutter/material.dart';

/// Yeni tasarımın renkleri. Telefonun açık/koyu ayarını izler.
///
/// Şimdilik bakiye ekranı ve cam gezinme çubuğu kullanıyor; diğer ekranlar
/// taşındıkça [AppColors]'ın yerini alacak.
class KirisiyoPalette {
  const KirisiyoPalette._({
    required this.brightness,
    required this.canvas,
    required this.card,
    required this.muted,
    required this.line,
    required this.text,
    required this.textSecondary,
    required this.green,
    required this.onGreen,
    required this.red,
    required this.platter,
    required this.positive,
    required this.shadow,
  });

  final Brightness brightness;
  final Color canvas, card, muted, line, text, textSecondary;
  /// [green] vurgu rengidir: açıkta mürekkep, koyuda limon.
  /// [positive] alacak tutarları için.
  final Color green, onGreen, red, platter, positive;
  final List<BoxShadow> shadow;

  static const light = KirisiyoPalette._(
    brightness: Brightness.light,
    canvas: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    muted: Color(0xFFF4F4F4),
    line: Color(0xFFEBEBEB),
    text: Color(0xFF222222),
    textSecondary: Color(0xFF6A6A6A),
    green: Color(0xFF16181D),
    onGreen: Color(0xFFC8F250),
    red: Color(0xFFB3261E),
    platter: Color(0x14000000),
    positive: Color(0xFF4D6A00),
    shadow: [
      BoxShadow(color: Color(0x0F000000), offset: Offset(0, 1), blurRadius: 3),
      BoxShadow(color: Color(0x14000000), offset: Offset(0, 8), blurRadius: 24),
    ],
  );

  static const dark = KirisiyoPalette._(
    brightness: Brightness.dark,
    canvas: Color(0xFF16181D),
    card: Color(0xFF1F222A),
    muted: Color(0xFF272B33),
    line: Color(0xFF2D313A),
    text: Color(0xFFF4F4F4),
    textSecondary: Color(0xFFA0A0A0),
    green: Color(0xFFC8F250),
    onGreen: Color(0xFF16181D),
    red: Color(0xFFFF7A6E),
    platter: Color(0x21FFFFFF),
    positive: Color(0xFFC8F250),
    shadow: [],
  );

  static KirisiyoPalette of(BuildContext context) =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark ? dark : light;
}

/// Phosphor Regular ikonları (phosphoricons.com, MIT).
abstract final class KirisiyoIcons {
  static const _f = 'PhosphorRegular';
  static const receipt = IconData(0xe3ec, fontFamily: _f);
  static const scales = IconData(0xe750, fontFamily: _f);
  static const people = IconData(0xe68e, fontFamily: _f);
  static const plus = IconData(0xe3d4, fontFamily: _f);
  static const share = IconData(0xeaf0, fontFamily: _f);
  static const copy = IconData(0xe1ca, fontFamily: _f);
  static const check = IconData(0xe182, fontFamily: _f);
  static const settings = IconData(0xe270, fontFamily: _f);
}
