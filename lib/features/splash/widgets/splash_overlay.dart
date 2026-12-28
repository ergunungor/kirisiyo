import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/app_settings.dart';
import '../../../shared/widgets/motion.dart';

/// Açılış yönlendirmesi bitince [SplashScreen] bunu `true` yapar.
final ValueNotifier<bool> splashReady = ValueNotifier(false);

/// Açılış örtüsü sayfayı büyük ölçüde açınca `true` olur. Giriş animasyonları
/// örtünün arkasında oynayıp kaybolmasın diye bunu bekler.
final ValueNotifier<bool> splashLifted = ValueNotifier(false);

/// Zaman çizelgesi (milisaniye).
const _total = 2900.0;
const _growStart = 550.0;
const _textStart = 950.0;
const _full = 1650.0;
const _liftStart = 2200.0;

double _at(double ms, double start, double duration) =>
    ((ms - start) / duration).clamp(0.0, 1.0);

/// Açılış animasyonu: logonun şeritleri dalgalanarak büyüyüp ekranı kaplar,
/// yazı belirir ve limon örtü yukarı kayarak alttaki sayfayı açar.
///
/// Sayfaların üstünde durur; alttaki sayfa animasyon sürerken hazırlanır.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _total.toInt()),
  );
  Timer? _fallback;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // Örtü, alttaki sayfa hazır olana kadar limon ekranda bekler.
    await _controller.animateTo(_liftStart / _total);
    if (!mounted) return;
    if (!splashReady.value) {
      final ready = Completer<void>();
      void complete() {
        if (!ready.isCompleted) ready.complete();
      }

      splashReady.addListener(complete);
      _fallback = Timer(const Duration(seconds: 6), complete);
      await ready.future;
      splashReady.removeListener(complete);
      _fallback?.cancel();
      if (!mounted) return;
    }
    _fallback = Timer(
      const Duration(milliseconds: 300),
      () => splashLifted.value = true,
    );
    await _controller.forward();
    if (mounted) setState(() => _done = true);
  }

  @override
  void dispose() {
    _fallback?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        // Alttaki sayfa örtü kalkarken hafifçe yerine oturur.
        AnimatedBuilder(
          animation: _controller,
          child: widget.child,
          builder: (context, child) {
            final q =
                _done || still
                    ? 1.0
                    : Motion.easeOut.transform(
                      _at(_controller.value * _total, _liftStart + 80, 500),
                    );
            return Transform.translate(
              offset: Offset(0, (1 - q) * 14),
              child: child,
            );
          },
        ),
        if (!_done)
          Positioned.fill(
            child: AbsorbPointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final ms = _controller.value * _total;
                  // Limon üst kenara ulaşınca durum çubuğu koyu yazıya döner.
                  final onLime = ms > 1300 && ms < _liftStart + 200;
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value:
                        onLime
                            ? SystemUiOverlayStyle.dark
                            : SystemUiOverlayStyle.light,
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _SplashPainter(
                        ms: ms,
                        still: still,
                        title: AppConstants.appName,
                        tagline: tr(
                          'Hesap kırışmaya geldi',
                          'Split it, settle it',
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _SplashPainter extends CustomPainter {
  _SplashPainter({
    required this.ms,
    required this.still,
    required this.title,
    required this.tagline,
  });

  final double ms;

  /// "Hareketi azalt": dalga ve büyüme yok, logo durur ve ekran solarak geçer.
  final bool still;
  final String title;
  final String tagline;

  static const _ink = Color(0xFF16181D);
  static const _lime = Color(0xFFC8F250);
  static const _inOut = Cubic(0.77, 0, 0.175, 1);

  /// Logonun ₺ gövdesi (600 birimlik çizimde).
  static final Path _stem =
      Path()
        ..moveTo(229.5, 112)
        ..lineTo(276.5, 112)
        ..lineTo(276.5, 426)
        ..cubicTo(345, 426, 402, 390, 424, 332)
        ..lineTo(476, 314)
        ..cubicTo(468, 405, 380, 473, 276.5, 473)
        ..lineTo(229.5, 473)
        ..close();

  /// Eğik bir şerit; [topWave] ve [bottomWave] kenarların dalga boyu.
  Path _band(double top, double bottom, double topWave, double bottomWave) {
    const left = -900.0, right = 1500.0, steps = 90;
    final phase = ms / 170;
    double x(int i) => left + (right - left) * i / steps;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final y = top - .325 * x(i) + topWave * math.sin(x(i) / 150 + phase);
      i == 0 ? path.moveTo(x(i), y) : path.lineTo(x(i), y);
    }
    for (var i = steps; i >= 0; i--) {
      final y =
          bottom - .325 * x(i) + bottomWave * math.sin(x(i) / 170 - phase + 2);
      path.lineTo(x(i), y);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (still) {
      final fade = 1 - _at(ms, _liftStart, 500);
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, fade),
      );
      canvas.drawColor(_ink, BlendMode.srcOver);
      _paintMark(canvas, size, 1, 0, 1);
      canvas.restore();
      return;
    }

    final s = size.width / 270;
    final lift = Motion.sheet.transform(_at(ms, _liftStart, 700));
    final travel = lift * size.height * 1.17;

    if (ms < _full) {
      canvas.drawRect(Offset.zero & size, Paint()..color = _ink);
      final enter = Motion.easeOut.transform(_at(ms, 0, 400));
      final grow = _inOut.transform(_at(ms, _growStart, 1100));
      _paintMark(canvas, size, .94 + .06 * enter, grow, enter);
    } else {
      final bottom = size.height - travel;
      final wave = math.sin(math.pi * lift) * 28 * s;
      final sheet =
          Path()
            ..moveTo(0, -40 * s)
            ..lineTo(size.width, -40 * s);
      for (var i = 0; i <= 30; i++) {
        final x = size.width * (1 - i / 30);
        sheet.lineTo(x, bottom + wave * math.sin(x / (38 * s) + ms / 170));
      }
      canvas.drawPath(sheet..close(), Paint()..color = _lime);
    }

    if (ms >= _textStart) _paintHello(canvas, size, s, -travel);
  }

  /// Ortadaki logo; [grow] arttıkça şeritler yukarı ve aşağı büyür.
  void _paintMark(
    Canvas canvas,
    Size size,
    double scale,
    double grow,
    double opacity,
  ) {
    final unit = math.min(size.width * .49, 210.0) / 600 * scale;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(unit);
    canvas.translate(-300, -300);

    // Logonun kare sınırı büyümeyle birlikte ekranın dışına açılır.
    // Yanlar erkenden ekran dışına çıkar; dik kenar görünmez.
    final wide = Motion.easeOut.transform(math.min(1.0, grow * 4)) * 900;
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-wide, -grow * 2800, 600 + 2 * wide, 600 + grow * 5600),
        Radius.circular(134 * (1 - grow)),
      ),
    );

    final paint = Paint()..color = _lime.withValues(alpha: opacity);
    final up = grow * 2400;
    final wave = math.min(1.0, grow * 5) * 75 * (1 - .3 * grow);
    canvas.drawPath(_stem, paint);
    canvas.drawPath(_band(325 - up, 374, wave, 0), paint);
    canvas.drawPath(_band(421, 470 + up, 0, wave), paint);

    // Şeritlerin arasında koyu çizgi kalmasın.
    final fill = Motion.easeOut.transform(_at(ms, _growStart, 320));
    if (fill > 0) {
      canvas.drawPath(
        _band(350 - up, 446 + up, wave, wave),
        Paint()..color = _lime.withValues(alpha: fill),
      );
    }
    canvas.restore();
  }

  /// Limon zeminde mürekkep logo, ad ve slogan; sırayla belirir.
  void _paintHello(Canvas canvas, Size size, double s, double offset) {
    final centerY = size.height / 2 + offset;
    double shown(int i) =>
        Motion.easeOut.transform(_at(ms, _textStart + i * 70, 400));

    final mark = shown(0);
    final ink = Paint()..color = _ink.withValues(alpha: mark);
    canvas.save();
    canvas.translate(
      size.width / 2 - 60 * s,
      centerY - 102 * s + (1 - mark) * 12,
    );
    canvas.scale(.2 * s);
    canvas.clipRect(const Rect.fromLTWH(0, 0, 600, 600));
    canvas.drawPath(_stem, ink);
    for (final top in const [325.0, 421.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(0, top)
          ..lineTo(600, top - 195)
          ..lineTo(600, top - 146)
          ..lineTo(0, top + 49)
          ..close(),
        ink,
      );
    }
    canvas.restore();

    void line(String text, double y, double font, FontWeight weight, double q) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: font,
            fontWeight: weight,
            letterSpacing: font > 20 ? -1 : 0,
            color: _ink.withValues(alpha: q),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          (size.width - painter.width) / 2,
          centerY + y - painter.height / 2 + (1 - q) * 12,
        ),
      );
      painter.dispose();
    }

    line(title, 40 * s, 34 * s, FontWeight.w800, shown(1));
    line(tagline, 74 * s, 14 * s, FontWeight.w600, shown(2));
  }

  @override
  bool shouldRepaint(_SplashPainter old) =>
      old.ms != ms || old.still != still || old.tagline != tagline;
}
