import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/splash/widgets/splash_overlay.dart';
import 'motion.dart';

/// Uygulamadaki küçük, gölgeli çizimler. Işık her zaman sol üstten gelir:
/// yüzeyler o yöne doğru açılır, her nesne altına yumuşak bir gölge bırakır.
enum Illustration {
  /// Boş harcama listesi: limon şeritli fiş ve bir bozuk para.
  receipt(Size(180, 176)),

  /// İlk açılış: fiş ve iki sütun bozuk para.
  coins(Size(240, 180)),

  /// Hesap kapalı: onay işaretli bozuk para.
  settled(Size(84, 84));

  const Illustration(this.size);

  final Size size;
}

/// Giriş animasyonunun toplam süresi (milisaniye).
const _introMs = 1140.0;

/// Yalnızca [Illustration.coins] bir kez hareketle gelir: ilk açılışta görülen
/// ekran. Sık görülen boş liste ve bakiye çizimleri sabit kalır.
class IllustrationView extends StatefulWidget {
  const IllustrationView(this.kind, {super.key});

  final Illustration kind;

  @override
  State<IllustrationView> createState() => _IllustrationViewState();
}

class _IllustrationViewState extends State<IllustrationView>
    with SingleTickerProviderStateMixin {
  AnimationController? _intro;

  @override
  void initState() {
    super.initState();
    if (widget.kind != Illustration.coins) return;
    _intro = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _introMs.toInt()),
    );
    if (splashLifted.value) {
      _intro!.forward();
    } else {
      splashLifted.addListener(_start);
    }
  }

  void _start() {
    splashLifted.removeListener(_start);
    _intro?.forward();
  }

  @override
  void dispose() {
    splashLifted.removeListener(_start);
    _intro?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paint = CustomPaint(
      size: widget.kind.size,
      painter: _Painter(
        widget.kind,
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        // Hareket azaltılmışsa parçalar yerinde durur, çizim yalnızca solar.
        MediaQuery.disableAnimationsOf(context) ? null : _intro,
      ),
    );
    final intro = _intro;
    return ExcludeSemantics(
      child:
          intro != null && MediaQuery.disableAnimationsOf(context)
              ? FadeTransition(
                opacity: CurvedAnimation(
                  parent: intro,
                  curve: const Interval(0, 300 / _introMs),
                ),
                child: paint,
              )
              : paint,
    );
  }
}

const _limeLight = Color(0xFFE4FF8F);
const _lime = Color(0xFFC8F250);
const _limeDeep = Color(0xFF93B82B);
const _ink = Color(0xFF16181D);

class _Painter extends CustomPainter {
  _Painter(this.kind, this.dark, this.intro) : super(repaint: intro);

  final Illustration kind;
  final bool dark;
  final Animation<double>? intro;

  /// [delay] anında başlayıp [duration] süren parçanın 0–1 ilerlemesi.
  double _at(double delay, double duration) =>
      intro == null
          ? 1
          : ((intro!.value * _introMs - delay) / duration).clamp(0.0, 1.0);

  /// Parçayı saydamlık, dikey kayma ve ölçekle çizer.
  void _enter(
    Canvas canvas,
    VoidCallback draw, {
    required double opacity,
    double dy = 0,
    double scale = 1,
    Offset origin = Offset.zero,
  }) {
    if (opacity <= 0) return;
    if (opacity >= 1 && dy == 0 && scale == 1) return draw();
    canvas
      ..saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, opacity))
      ..translate(origin.dx, origin.dy + dy)
      ..scale(scale)
      ..translate(-origin.dx, -origin.dy);
    draw();
    canvas.restore();
  }

  /// Fiş hafifçe yükselir, yığınlar para para düşer, ₺ en son oturur.
  void _coinsScene(Canvas canvas) {
    final r = Motion.easeOut.transform(_at(0, 420));
    _enter(
      canvas,
      () {
        _floor(canvas, const Offset(120, 166), 200);
        _receipt(canvas, const Offset(96, 80), -0.12);
      },
      opacity: r,
      dy: (1 - r) * 14,
      scale: .96 + .04 * r,
      origin: const Offset(96, 80),
    );
    _stack(canvas, const Offset(164, 152), 5, delay: 180);
    _stack(canvas, const Offset(56, 158), 2, delay: 240);

    // %70'te hedefi 2 px geçip geri oturur.
    final t = _at(620, 520);
    final fall = Motion.easeOut.transform((t / .7).clamp(0.0, 1.0));
    final settle = Motion.easeOut.transform(((t - .7) / .3).clamp(0.0, 1.0));
    _enter(
      canvas,
      () => _coin(canvas, const Offset(190, 60), 24, check: false),
      opacity: fall,
      dy: t < .7 ? -18 + 20 * fall : 2 * (1 - settle),
      scale: t < .7 ? .9 + .13 * fall : 1.03 - .03 * settle,
      origin: const Offset(190, 60),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case Illustration.receipt:
        _floor(canvas, const Offset(92, 164), 132);
        _receipt(canvas, const Offset(82, 82), -0.08);
        _coin(canvas, const Offset(140, 132), 28, check: false);
      case Illustration.coins:
        _coinsScene(canvas);
      case Illustration.settled:
        _floor(canvas, const Offset(42, 78), 60);
        _coin(canvas, const Offset(40, 40), 34, check: true);
    }
  }

  Paint _blur(double sigma, double alpha) =>
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? alpha * 2.2 : alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

  Paint _gradient(Rect rect, List<Color> colors) =>
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect);

  /// Nesnelerin yere değdiği yumuşak gölge.
  void _floor(Canvas canvas, Offset center, double width) {
    canvas.drawOval(
      Rect.fromCenter(center: center, width: width, height: 14),
      _blur(9, 0.13),
    );
  }

  void _receipt(Canvas canvas, Offset center, double angle) {
    const paper = Rect.fromLTRB(-48, -70, 48, 68);
    final path =
        Path()
          ..moveTo(paper.left, paper.top + 14)
          ..quadraticBezierTo(paper.left, paper.top, paper.left + 14, paper.top)
          ..lineTo(paper.right - 14, paper.top)
          ..quadraticBezierTo(
            paper.right,
            paper.top,
            paper.right,
            paper.top + 14,
          )
          ..lineTo(paper.right, paper.bottom);
    // Alt kenar: açılış ekranındaki dalganın küçüğü.
    for (var x = paper.right; x >= paper.left; x -= 2) {
      final t = (paper.right - x) / paper.width;
      path.lineTo(x, paper.bottom + math.sin(t * math.pi * 6) * 4);
    }
    path.close();

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle)
      ..drawPath(path.shift(const Offset(5, 10)), _blur(10, 0.14))
      ..drawPath(
        path,
        _gradient(
          paper,
          dark
              ? const [Color(0xFF454B58), Color(0xFF2A2E38)]
              : const [Color(0xFFFFFFFF), Color(0xFFE9EBEF)],
        ),
      );

    final line =
        Paint()
          ..color = dark ? const Color(0xFF6B7280) : const Color(0xFFC9CDD4)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(-30, -46), const Offset(8, -46), line)
      ..drawLine(const Offset(-30, -28), const Offset(28, -28), line)
      ..drawLine(const Offset(-30, 46), const Offset(-6, 46), line)
      ..drawLine(const Offset(14, 46), const Offset(28, 46), line);

    // Logodaki iki eğik şerit; fişin dışına taşar.
    for (final y in const [-4.0, 18.0]) {
      final stripe =
          Path()
            ..moveTo(-64, y + 14)
            ..lineTo(64, y - 18)
            ..lineTo(64, y - 6)
            ..lineTo(-64, y + 26)
            ..close();
      canvas
        ..drawPath(stripe.shift(const Offset(2, 6)), _blur(4, 0.14))
        ..drawPath(
          stripe,
          _gradient(stripe.getBounds(), const [_limeLight, _lime, _limeDeep]),
        );
    }
    canvas.restore();
  }

  /// Karşıdan görünen kalın bozuk para.
  void _coin(Canvas canvas, Offset c, double r, {required bool check}) {
    final face = Rect.fromCircle(center: c, radius: r);
    final depth = Offset(r * 0.14, r * 0.18);
    canvas
      ..drawCircle(c + depth * 2, r, _blur(r * 0.25, 0.18))
      ..drawCircle(c + depth, r, Paint()..color = _limeDeep)
      ..drawCircle(
        c,
        r,
        _gradient(face, const [_limeLight, _lime, Color(0xFFADD63A)]),
      )
      // İç halka: açık alt kenar, koyu üst kenar, yani basılmış yüzey.
      ..drawCircle(
        c,
        r * 0.74,
        _gradient(face, const [Color(0xFFA9D036), _limeLight]),
      )
      ..drawCircle(
        c,
        r * 0.66,
        _gradient(face, const [Color(0xFFD6FA69), Color(0xFFBDE747)]),
      );

    final mark =
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.13
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => c + Offset(x * r, y * r);
    final glyph = Path();
    if (check) {
      glyph
        ..moveTo(p(-.3, .02).dx, p(-.3, .02).dy)
        ..lineTo(p(-.08, .24).dx, p(-.08, .24).dy)
        ..lineTo(p(.32, -.22).dx, p(.32, -.22).dy);
    } else {
      // ₺: dik gövde, alttan dönen kol, iki eğik çizgi.
      glyph
        ..moveTo(p(-.1, -.4).dx, p(-.1, -.4).dy)
        ..lineTo(p(-.1, .36).dx, p(-.1, .36).dy)
        ..quadraticBezierTo(
          p(.3, .38).dx,
          p(.3, .38).dy,
          p(.32, .02).dx,
          p(.32, .02).dy,
        )
        ..moveTo(p(-.3, -.02).dx, p(-.3, -.02).dy)
        ..lineTo(p(.14, -.22).dx, p(.14, -.22).dy)
        ..moveTo(p(-.3, .2).dx, p(-.3, .2).dy)
        ..lineTo(p(.14, 0).dx, p(.14, 0).dy);
    }
    canvas.drawPath(glyph, mark);
  }

  /// Üst üste yatan bozuk paralar; [base] en alttakinin merkezi.
  void _stack(Canvas canvas, Offset base, int count, {required double delay}) {
    const w = 52.0, h = 18.0, t = 9.0;
    final ground = Motion.easeOut.transform(_at(delay, 380));
    canvas.drawOval(
      Rect.fromCenter(
        center: base + const Offset(6, 8),
        width: w + 6,
        height: h,
      ),
      _blur(5, 0.2 * ground),
    );
    for (var i = 0; i < count; i++) {
      final center = base - Offset(i.isOdd ? -2 : 0, i * (t + 1));
      final top = Rect.fromCenter(
        center: center - const Offset(0, t),
        width: w,
        height: h,
      );
      final bottom = top.shift(const Offset(0, t));
      final side =
          Path()
            ..moveTo(top.left, top.center.dy)
            ..lineTo(bottom.left, bottom.center.dy)
            ..arcTo(bottom, math.pi, -math.pi, false)
            ..lineTo(top.right, top.center.dy)
            ..close();
      final p = Motion.easeOut.transform(_at(delay + i * 70, 380));
      _enter(canvas, opacity: p, dy: (1 - p) * -22, () {
        canvas
          ..drawPath(
            side,
            Paint()
              ..shader = const LinearGradient(
                colors: [_lime, _limeDeep, Color(0xFF6F8E1C)],
              ).createShader(bottom),
          )
          ..drawOval(top, _gradient(top, const [_limeLight, _lime]))
          ..drawOval(
            top.deflate(4),
            _gradient(top, const [Color(0xFFADD63A), _limeLight]),
          );
      });
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.kind != kind || old.dark != dark;
}
