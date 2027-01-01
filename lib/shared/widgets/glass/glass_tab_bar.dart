// Cam sekme çubuğu: liquid_glass_renderer 1.0.0-dev.3 örneğindeki iOS 27 sekme
// çubuğundan (example/lib/bottom_bar/loupe_tab_bar.dart, Apache License 2.0),
// Zinebooth uygulamasındaki uyarlaması üzerinden alındı.

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:motor/motor.dart';

import '../../../app/kirisiyo_palette.dart';
import 'listenable_transform.dart';
import 'tab_selection.dart';
import 'vibrant_tint.dart';

/// Yaylar (iOS 27 sekme çubuğuna göre).
abstract final class _Motion {
  static const Motion follow = Motion.interactiveSpring(snapToEnd: true);
  static const Motion settle = Motion.bouncySpring(snapToEnd: true);
  static const Motion thickness = Motion.smoothSpring(
    duration: Duration(milliseconds: 300),
    snapToEnd: true,
  );
  static const Motion squash = Motion.cupertino(
    duration: Duration(milliseconds: 150),
  );
  static const Motion recover = Motion.cupertino(
    duration: Duration(milliseconds: 618),
    bounce: .45,
  );
  static const Motion none = Motion.none();
}

/// Sekme çubuğundaki bir öğe.
class AppTabItem {
  const AppTabItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// Yüzen cam sekme kapsülü. Bir [LiquidGlassLayer] + [LiquidGlassBlendGroup]
/// altında kullanılır. Basılı tutunca seçim büyütece dönüşür ve parmağı izler.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const double height = 64;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: _GlassTabBar(
      items: items,
      selectedIndex: selectedIndex,
      onSelected: onSelected,
    ),
  );
}

// ---------------------------------------------------------------------------
// Cam çubuk

class _GlassTabBar extends StatefulWidget {
  const _GlassTabBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Basılı tutarken bütün çubuk bu kadar büyür (iOS 27: %4,2).
  static const double _pressScale = 1.042;

  /// Büyütecin içindeki renkli ikonlar diğerlerinden bu kadar büyük görünür.
  static const double _loupeIconScale = 1.1;

  /// Berrak, buzlanmasız büyüteç camı: çubuğu %14 küçük gösterir, renkleri yalnızca
  /// kenarındaki 3–4 pt'lik bantta büker.
  static const LiquidGlassSettings _loupeSettings = LiquidGlassSettings(
    refractionHeight: 15,
    refractionAmount: 10,
    refractionFitsShape: false,
    dispersion: -.3,
    frost: 0,
    contourStrength: .3,
    backdropShrink: 0.14,
  );

  @override
  State<_GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<_GlassTabBar>
    with TickerProviderStateMixin {
  /// Sekme satırının kapsülden içeri payı (iOS 27: uçlardan 9, üst-alttan 4 pt).
  static const _padding = EdgeInsets.symmetric(horizontal: 9, vertical: 4);

  /// Uçlardan dışarı çekince çubuk en fazla `1 / _stretchResistance` pt esner.
  static const _stretchResistance = 1 / 12;

  /// Damlanın kenarı ile büyüteç arasındaki köşe yarıçapı (tam yuvarlak).
  static const double _loupeRadius = 64;

  late final _position = SingleMotionController(
    motion: _Motion.settle,
    vsync: this,
    initialValue: widget.selectedIndex.toDouble(),
  );
  late final _press = SingleMotionController(
    motion: _Motion.thickness,
    vsync: this,
  );
  late final _jelly = SingleMotionController(
    motion: _Motion.recover,
    vsync: this,
  );
  double _jellyTarget = 0;

  /// Büyüteç son dinlenmeye döndüğünden beri en güçlü yassılaşma.
  double _speedPeak = 0;
  late final _stretch = MotionController<Offset>(
    motion: _Motion.follow,
    vsync: this,
    converter: const OffsetMotionConverter(),
    initialValue: Offset.zero,
  );
  late final _selection = TabSelection(
    position: _position,
    press: _press,
    jelly: _jelly,
    tabCount: widget.items.length,
    backdropShrink: _GlassTabBar._loupeSettings.backdropShrink,
    iconScale: _GlassTabBar._loupeIconScale,
  );
  late final _barTransform = Listenable.merge([_press, _stretch]);
  final _showLoupe = ValueNotifier(false);
  final _loupeVisibility = ValueNotifier<double>(0);

  late int _selected = widget.selectedIndex;
  late int _target = widget.selectedIndex;
  Size _size = Size.zero;

  bool _held = false;
  bool _dragging = false;
  double _pressTarget = 0;

  /// Reduce Motion: büyüteç yok, geçişler anında.
  bool _reduceMotion = false;

  /// Parmağın sekme cinsinden son konumu (esnemesiz).
  double _finger = 0;

  /// Yayların henüz yönlendirilmediği son sürükleme konumu.
  Offset? _pendingDrag;
  int? _pendingDragFrame;

  int get _lastTab => widget.items.length - 1;
  double get _slot => (_size.width - _padding.horizontal) / widget.items.length;

  /// Büyütecin damlaya döndüğü, sekmeye kalan mesafe.
  double get _arrivalDistance => .15 * math.max(_lastTab, 1);

  Motion get _settle =>
      _reduceMotion ? _Motion.none : _Motion.settle;
  Motion get _follow =>
      _reduceMotion ? _Motion.none : _Motion.follow;

  @override
  void initState() {
    super.initState();
    _position
      ..addListener(_onPositionTick)
      ..addStatusListener(_onPositionStatus);
    _press.addListener(_onPressTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(_GlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selection.tabCount = widget.items.length;
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _selected = widget.selectedIndex;
      if (!_held) _moveTo(_selected);
    }
  }

  @override
  void dispose() {
    _cancelPendingDrag();
    _position
      ..removeListener(_onPositionTick)
      ..removeStatusListener(_onPositionStatus)
      ..dispose();
    _press
      ..removeListener(_onPressTick)
      ..dispose();
    _jelly.dispose();
    _stretch.dispose();
    _showLoupe.dispose();
    _loupeVisibility.dispose();
    super.dispose();
  }

  void _onPositionTick() {
    final speed = _position.velocity.abs() * _slot;
    final target = TabSelection.jellyTarget(speed);
    if (target > _speedPeak && target > .05) {
      // Hızlanırken yassılaşma hızı izler.
      _speedPeak = target;
      if (target - _jellyTarget > .01) {
        _jellyTarget = target;
        _springTo(_jelly, _Motion.squash, target);
      }
    } else if (_jellyTarget != 0 && target < _speedPeak * .85) {
      // Yavaşlayınca şekil doğrudan dinlenmeye yaylanır, bir kez geçip geri gelir.
      _speedPeak = 0;
      _jellyTarget = 0;
      _springTo<double>(_jelly, _Motion.recover, 0);
    }
    _updatePress();
  }

  /// Damla durdu: son karede hız kalmış olsa da büyüteç dinlenmeye döner.
  void _onPositionStatus(AnimationStatus status) {
    if (status.isAnimating || _jellyTarget == 0) return;
    _speedPeak = 0;
    _jellyTarget = 0;
    _springTo<double>(_jelly, _Motion.recover, 0);
  }

  void _onPressTick() {
    _loupeVisibility.value = _press.value.clamp(0.0, 1.0);
    _showLoupe.value = _pressTarget == 1 || _press.value > .005;
  }

  /// Basılıyken ve damla sekmesine neredeyse varana dek büyüteç açık kalır.
  void _updatePress() {
    final show =
        !_reduceMotion &&
        (_held || (_position.value - _target).abs() > _arrivalDistance);
    final target = show ? 1.0 : 0.0;
    if (target == _pressTarget) return;
    _pressTarget = target;
    _press.animateTo(target);
    _onPressTick();
  }

  /// [local] altındaki sekme konumu; çubuğun merkezden şişmesi geri alınır.
  double _positionAt(Offset local) {
    final scale = _swell;
    final center = _size.width / 2;
    final x = center + (local.dx - center) / scale;
    return (x - _padding.left) / _slot - .5;
  }

  int _tabAt(Offset local) => _positionAt(local).round().clamp(0, _lastTab);

  /// [controller]'ı yeniden hedefler; hareket yalnızca farklıysa değişir
  /// (hareketi değiştirmek simülasyonu baştan başlatır).
  static void _springTo<T extends Object>(
    MotionController<T> controller,
    Motion motion,
    T target,
  ) {
    if (controller.motion != motion) controller.motion = motion;
    controller.animateTo(target);
  }

  void _track(Offset local, {required Motion motion}) {
    _finger = _positionAt(local);
    final clamped = _finger.clamp(0.0, _lastTab.toDouble());
    // Büyüteç çubuğun içinde kalır.
    _springTo(_position, motion, clamped);

    // Uçlardan dışarı çekince kapsül o yöne biraz esner.
    final dx = local.dx;
    final past = dx < 0 ? dx : math.max(dx - _size.width, 0).toDouble();
    _springTo(
      _stretch,
      _follow,
      Offset(past, 0).withResistance(_stretchResistance),
    );
  }

  void _onDown(DragDownDetails details) {
    if (_size.isEmpty) return;
    _cancelPendingDrag();
    _held = true;
    _dragging = false;
    _track(details.localPosition, motion: _settle);
    _updatePress();
  }

  void _onDragUpdate(Offset local) {
    if (!_held) return;
    _dragging = true;
    _finger = _positionAt(local);
    final scheduled = _pendingDrag != null;
    _pendingDrag = local;
    if (!scheduled) {
      _pendingDragFrame = SchedulerBinding.instance.scheduleFrameCallback(
        _flushDrag,
      );
    }
  }

  /// Yayları son sürükleme konumuna karede bir kez yönlendirir: kare dışında
  /// yeniden başlatılan yay bir sonraki karede hâlâ başlangıç değerini gösterir.
  void _flushDrag(Duration timeStamp) {
    final local = _pendingDrag;
    _pendingDrag = null;
    _pendingDragFrame = null;
    if (local != null && _held) _track(local, motion: _follow);
  }

  void _cancelPendingDrag() {
    if (_pendingDragFrame case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    _pendingDrag = null;
    _pendingDragFrame = null;
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_held) return;
    final velocity = details.velocity.pixelsPerSecond.dx / _slot;
    final nearest = _finger.round().clamp(0, _lastTab);
    var target = nearest;
    // Hızlı bir fiske en az bir sekme öteye taşır (0,3 s ileri izdüşüm).
    if (velocity.abs() > .5 * math.max(_lastTab, 1)) {
      target = (_finger + velocity * .3).round().clamp(0, _lastTab);
      if (velocity > 0 && target <= nearest && nearest < _lastTab) {
        target = nearest + 1;
      } else if (velocity < 0 && target >= nearest && nearest > 0) {
        target = nearest - 1;
      }
    }
    _release(target);
  }

  void _onCancel() {
    if (!_held) return;
    _release(_dragging ? _finger.round().clamp(0, _lastTab) : _selected);
  }

  void _release(int tab, {bool reselect = false}) {
    _cancelPendingDrag();
    _held = false;
    _dragging = false;
    _springTo(_stretch, _settle, Offset.zero);
    _moveTo(tab);
    _select(tab, reselect: reselect);
  }

  void _moveTo(int tab) {
    _target = tab;
    _springTo(_position, _settle, tab.toDouble());
    _updatePress();
  }

  void _select(int tab, {bool reselect = false}) {
    if (tab == _selected) {
      if (reselect) widget.onSelected(tab);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _selected = tab);
    widget.onSelected(tab);
  }

  void _activate(int tab) {
    _moveTo(tab);
    _select(tab, reselect: true);
  }

  double get _swell =>
      1 + (_GlassTabBar._pressScale - 1) * math.max(_press.value, 0);

  /// Çubuğun şişmesi ve esnemesi, ikisi de merkezden.
  Matrix4 _barMatrix(Size size) {
    final swell = _swell;
    final stretch = _stretch.value;
    final (x, y) = _stretchScale(stretch, size);
    // Esnemenin yarısı uzak kenarı yerinde tutar.
    final center = size.center(Offset.zero) + stretch / 2;
    return Matrix4.translationValues(center.dx, center.dy, 0)
      ..scaleByDouble(x * swell, y * swell, 1, 1)
      ..translateByDouble(-size.width / 2, -size.height / 2, 0, 1);
  }

  /// Hacmi koruyan esneme ([RawLiquidStretch] ile aynı hesap).
  static (double, double) _stretchScale(Offset stretch, Size size) {
    if (stretch == Offset.zero || size.isEmpty) return (1, 1);
    final rx = stretch.dx.abs() / size.width;
    final ry = stretch.dy.abs() / size.height;
    final baseX = 1 + rx;
    final baseY = 1 + ry;
    final volume = 1 + math.sqrt(rx * rx + ry * ry) * .5;
    final correction = math.sqrt(volume / (baseX * baseY));
    return (baseX * correction, baseY * correction);
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final shadows = c.brightness == Brightness.light
        ? c.shadow
        : const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 8))];
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = Size(constraints.maxWidth, AppTabBar.height);
        final bar = LiquidGlass.grouped(
          shape: const LiquidRoundedSuperellipse(
            borderRadius: AppTabBar.height / 2,
          ),
          clipBehavior: Clip.none,
          shadows: shadows,
          child: SizedBox.fromSize(
            size: _size,
            child: Padding(
              padding: _padding,
              child: RepaintBoundary(
                child: _buildRows(
                  label: c.text,
                  tint: c.green,
                  brightness: c.brightness,
                  platter: [(c.platter, BlendMode.srcOver)],
                ),
              ),
            ),
          ),
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) =>
              _release(_tabAt(details.localPosition), reselect: true),
          onHorizontalDragDown: _onDown,
          onHorizontalDragStart: (details) =>
              _onDragUpdate(details.localPosition),
          onHorizontalDragUpdate: (details) =>
              _onDragUpdate(details.localPosition),
          onHorizontalDragEnd: _onDragEnd,
          onHorizontalDragCancel: _onCancel,
          child: ListenableTransform(
            listenable: _barTransform,
            transform: _barMatrix,
            child: Stack(
              clipBehavior: Clip.none,
              children: [bar, _buildLoupe(shadows)],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRows({
    required Color label,
    required Color tint,
    required Brightness brightness,
    required List<(Color, BlendMode)> platter,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: TabPlatterPainter(_selection, layers: platter)),
        ClipPath(
          clipper: TabSelectionClipper(_selection, inverse: true),
          child: _buildRow(label, semantics: true),
        ),
        // Seçili sekme: damlanın kenarına kadar marka renginde, ikinci kez çizilir.
        IgnorePointer(
          child: ExcludeSemantics(
            child: ClipPath(
              clipper: TabSelectionClipper(_selection),
              child: ListenableTransform(
                listenable: _selection.listenable,
                transform: (size) => scaleAbout(
                  _selection.rect(size).center,
                  _selection.tintScale,
                ),
                child: _buildRow(
                  tint,
                  foregrounds: vibrantTintPaints(tint, brightness),
                  magnify: true,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRow(
    Color color, {
    bool semantics = false,
    List<Paint>? foregrounds,
    bool magnify = false,
  }) {
    Widget item(AppTabItem tab) {
      final child = RepaintBoundary(
        child: _GlassTabItem(item: tab, color: color, foregrounds: foregrounds),
      );
      if (!magnify) return child;
      return ListenableTransform(
        listenable: _press,
        transform: (size) =>
            scaleAbout(size.center(Offset.zero), _selection.iconGrowth),
        child: child,
      );
    }

    return Row(
      children: [
        for (final (index, tab) in widget.items.indexed)
          Expanded(
            child: Semantics(
              container: semantics,
              button: semantics,
              selected: semantics && index == _selected,
              label: semantics ? tab.label : null,
              onTap: semantics ? () => _activate(index) : null,
              excludeSemantics: true,
              child: item(tab),
            ),
          ),
      ],
    );
  }

  Widget _buildLoupe(List<BoxShadow> shadows) {
    return Positioned.fill(
      child: IgnorePointer(
        child: ValueListenableBuilder(
          valueListenable: _showLoupe,
          builder: (context, show, loupe) =>
              show ? loupe! : const SizedBox.shrink(),
          child: CustomSingleChildLayout(
            delegate: LoupeLayoutDelegate(_selection, padding: _padding),
            child: ListenableTransform(
              listenable: _jelly,
              transform: (size) {
                final (:x, :y) = _selection.jellyScale;
                return scaleAbout(size.center(Offset.zero), x, y);
              },
              child: RepaintBoundary(
                child: ValueListenableBuilder(
                  valueListenable: _loupeVisibility,
                  builder: (context, visibility, child) => CustomPaint(
                    painter: _LoupeShadowPainter(
                      visibility,
                      shadow: shadows.first,
                    ),
                    child: LiquidGlass.withOwnLayer(
                      settings: _GlassTabBar._loupeSettings,
                      appearance: LiquidGlassAppearance(visibility: visibility),
                      shape: const LiquidRoundedSuperellipse(
                        borderRadius: _loupeRadius,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Büyütecin yumuşak gölgesi, yalnızca dışına çizilir (içi çubuk kadar parlak kalır).
class _LoupeShadowPainter extends CustomPainter {
  const _LoupeShadowPainter(this.visibility, {required this.shadow});

  final double visibility;
  final BoxShadow shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = visibility.clamp(0.0, 1.0);
    if (opacity == 0) return;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.shortestSide / 2),
    );
    final paint = shadow.toPaint()
      ..color = shadow.color.withValues(alpha: shadow.color.a * opacity);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..addRect(rrect.outerRect.inflate(shadow.blurRadius * 2))
          ..addRRect(rrect)
          ..fillType = PathFillType.evenOdd,
      )
      ..drawRRect(rrect, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_LoupeShadowPainter oldDelegate) =>
      oldDelegate.visibility != visibility || oldDelegate.shadow != shadow;
}

class _GlassTabItem extends StatelessWidget {
  const _GlassTabItem({
    required this.item,
    required this.color,
    this.foregrounds,
  });

  final AppTabItem item;
  final Color color;

  /// Glifleri üst üste çizen boyalar; null ise [color] ile çizilir.
  final List<Paint>? foregrounds;

  @override
  Widget build(BuildContext context) {
    final paints = foregrounds ?? <Paint?>[null];
    final icon = item.icon;
    final label = const TextStyle(
      fontFamily: 'Manrope',
      fontSize: 11,
      fontWeight: FontWeight.w700,
    );
    Widget layered(Widget Function(Paint? foreground) glyph) =>
        paints.length == 1
        ? glyph(paints.single)
        : Stack(
            alignment: Alignment.center,
            children: [for (final paint in paints) glyph(paint)],
          );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Icon boya almaz; glif Icon'un yerleştirdiği gibi metin olarak çizilir.
        SizedBox.square(
          dimension: 24.0,
          child: layered(
            (foreground) => Center(
              child: Text(
                String.fromCharCode(icon.codePoint),
                overflow: TextOverflow.visible,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  inherit: false,
                  color: foreground == null ? color : null,
                  foreground: foreground,
                  fontSize: 24.0,
                  fontFamily: icon.fontFamily,
                  package: icon.fontPackage,
                  fontFamilyFallback: icon.fontFamilyFallback,
                  height: 1,
                  leadingDistribution: TextLeadingDistribution.even,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 2.0),
        layered(
          (foreground) => Text(
            item.label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: label.copyWith(
              color: foreground == null ? color : null,
              foreground: foreground,
            ),
          ),
        ),
      ],
    );
  }
}
