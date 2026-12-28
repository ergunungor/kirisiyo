import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../../app/kirisiyo_palette.dart';
import 'glass_tab_bar.dart';

/// Odanın alt çubuğu: cam sekme kapsülü ve yanında yeşil cam "+" düğmesi.
class RoomNavBar extends StatelessWidget {
  const RoomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.onAdd,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final dark = c.brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: LiquidGlassLayer(
          settings:
              dark
                  ? LiquidGlassSettings.ios27RegularDark(tintAmount: .5)
                  : LiquidGlassSettings.ios27RegularLight(tintAmount: .5),
          defaultAppearance:
              dark
                  ? const LiquidGlassAppearance.ios27RegularDark()
                  : const LiquidGlassAppearance.ios27RegularLight(),
          child: LiquidGlassBlendGroup(
            blend: 5,
            child: Row(
              children: [
                Expanded(
                  child: AppTabBar(
                    items: [
                      AppTabItem(
                        icon: KirisiyoIcons.receipt,
                        label: tr('Harcamalar', 'Expenses'),
                      ),
                      AppTabItem(icon: KirisiyoIcons.scales, label: tr('Bakiye', 'Balance')),
                      AppTabItem(icon: KirisiyoIcons.people, label: tr('Üyeler', 'Members')),
                    ],
                    selectedIndex: selectedIndex,
                    onSelected: onSelected,
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: tr('Harcama ekle', 'Add expense'),
                  child: GestureDetector(
                    onTap: onAdd,
                    child: LiquidStretch(
                      child: LiquidGlass.grouped(
                        shape: const LiquidOval(),
                        appearance:
                            dark
                                ? LiquidGlassAppearance.ios27RegularDark(
                                  tint: c.green,
                                )
                                : LiquidGlassAppearance.ios27RegularLight(
                                  tint: c.green,
                                ),
                        shadows: c.shadow,
                        child: SizedBox.square(
                          dimension: AppTabBar.height,
                          child: Icon(
                            KirisiyoIcons.plus,
                            size: 28,
                            color: c.onGreen,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
