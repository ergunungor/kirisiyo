import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../../app/kirisiyo_palette.dart';
import '../motion.dart';
import '../palette_widgets.dart';

/// Alttan kayarak gelen, "Geri al" düğmeli cam uyarı.
///
/// Yalnızca kaydırılır, soluklaştırılmaz: saydamlık cam efektini bozar.
class UndoToast extends StatelessWidget {
  const UndoToast({
    super.key,
    required this.visible,
    required this.message,
    required this.actionLabel,
    required this.onUndo,
  });

  final bool visible;
  final String message;
  final String actionLabel;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final dark = c.brightness == Brightness.dark;

    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 3),
          duration:
              MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
          curve: Motion.sheet,
          child: Semantics(
            liveRegion: true,
            child: LiquidGlassLayer(
              settings:
                  dark
                      ? LiquidGlassSettings.ios27RegularDark(tintAmount: .6)
                      : LiquidGlassSettings.ios27RegularLight(tintAmount: .6),
              defaultAppearance:
                  dark
                      ? const LiquidGlassAppearance.ios27RegularDark()
                      : const LiquidGlassAppearance.ios27RegularLight(),
              child: LiquidGlass(
                shape: const LiquidRoundedSuperellipse(borderRadius: 30),
                shadows: const [
                  BoxShadow(
                    color: Color(0x29000000),
                    offset: Offset(0, 8),
                    blurRadius: 24,
                  ),
                ],
                child: Material(
                  type: MaterialType.transparency,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 8, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: paletteText(c.text, 14, FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: onUndo,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(64, 44),
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            actionLabel,
                            style: paletteText(c.positive, 15, FontWeight.w800),
                          ),
                        ),
                      ],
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
