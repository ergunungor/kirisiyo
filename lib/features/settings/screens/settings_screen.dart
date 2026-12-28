import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/kirisiyo_palette.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/app_settings.dart';
import '../../../core/services/recent_rooms.dart';
import '../../../core/services/supabase_service.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../room/providers/room_provider.dart';

/// Ayarlar: tema, dil ve gizlilik.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final settings = AppSettings.instance;
    final label = paletteText(c.textSecondary, 14, FontWeight.w700);

    return PaletteScaffold(
      bottom: Text(
        'Kırışıyo v${AppConstants.appVersion}',
        textAlign: TextAlign.center,
        style: paletteText(c.textSecondary, 12),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          PaletteTitle(tr('Ayarlar', 'Settings')),
          const SizedBox(height: 28),
          Text(tr('Görünüm', 'Appearance'), style: label),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (mode, name) in [
                (ThemeMode.system, tr('Otomatik', 'Auto')),
                (ThemeMode.light, tr('Açık', 'Light')),
                (ThemeMode.dark, tr('Koyu', 'Dark')),
              ]) ...[
                if (mode != ThemeMode.system) const SizedBox(width: 12),
                Expanded(
                  child: _ThemeTile(
                    mode: mode,
                    name: name,
                    selected: settings.themeMode == mode,
                    onTap: () => settings.setThemeMode(mode),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 28),
          Text(tr('Dil', 'Language'), style: label),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: ShapeDecoration(
              color: c.muted,
              shape: const StadiumBorder(),
            ),
            child: Row(
              children: [
                for (final (code, name) in [
                  (null, tr('Otomatik', 'Auto')),
                  ('tr', 'Türkçe'),
                  ('en', 'English'),
                ])
                  Expanded(
                    child: _Segment(
                      name: name,
                      selected: settings.chosenLanguage == code,
                      onTap: () => settings.setLanguage(code),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _LinkCard(
            title: tr('Gizlilik', 'Privacy'),
            subtitle: tr(
              'Neleri saklıyoruz, kimler görür',
              'What we store and who sees it',
            ),
            onTap: () => context.push(AppRoutes.privacy),
          ),
          const SizedBox(height: 12),
          _LinkCard(
            title: tr('Verilerimi sil', 'Delete my data'),
            subtitle: tr(
              'Adını, IBAN\'ını ve anonim hesabını kaldırır',
              'Removes your name, IBAN and anonymous account',
            ),
            onTap: () => _confirmDelete(context),
          ),
          const SizedBox(height: 28),
          Text(tr('Yapanlar', 'Made by'), style: label),
          const SizedBox(height: 10),
          for (final name in const [
            'Ergün Üngör',
            'Adem Orkun Akbulut',
            'Çağrı Peköz',
            'Emre Dertli',
            'Yunus Emre Kirazlı',
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                name,
                style: paletteText(c.text, 16, FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> _confirmDelete(BuildContext context) async {
  final c = KirisiyoPalette.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder:
        (dialog) => AlertDialog(
          backgroundColor: c.card,
          title: Text(
            tr('Verilerim silinsin mi?', 'Delete your data?'),
            style: TextStyle(color: c.text),
          ),
          content: Text(
            tr(
              'Yalnızca senin kullandığın odalar tamamen silinir. Ortak odalarda harcamalar kalır; adın "Silinen üye" olur, ad soyadın ve IBAN\'ın kaldırılır. Geri alınamaz.',
              'Rooms only you use are deleted. In shared rooms the expenses stay; your name becomes "Silinen üye" (deleted member) and your full name and IBAN are removed. This cannot be undone.',
            ),
            style: TextStyle(color: c.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: Text(tr('Vazgeç', 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: Text(
                tr('Sil', 'Delete'),
                style: const TextStyle(color: Color(0xFFD13F5C)),
              ),
            ),
          ],
        ),
  );
  if (confirmed != true || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final rooms = context.read<RoomProvider>();
  try {
    final auth = SupabaseService.client.auth;
    await SupabaseService.client.rpc('delete_my_data');
    await RecentRooms.clear();
    await rooms.leaveRoom();
    await auth.signOut(scope: SignOutScope.local);
    await auth.signInAnonymously();
    router.go(AppRoutes.home);
    messenger.showSnackBar(
      SnackBar(
        content: Text(tr('Verilerin silindi.', 'Your data was deleted.')),
      ),
    );
  } catch (e) {
    debugPrint('delete_my_data failed: $e');
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          tr(
            'Silinemedi. Bağlantını kontrol edip tekrar dene.',
            'Could not delete. Check your connection and try again.',
          ),
        ),
      ),
    );
  }
}

/// Temanın küçük önizlemesi; "Otomatik" yarı açık yarı koyu görünür.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.mode,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            Container(
              height: 120,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? c.green : c.line,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: switch (mode) {
                  ThemeMode.light => const _Preview(KirisiyoPalette.light),
                  ThemeMode.dark => const _Preview(KirisiyoPalette.dark),
                  ThemeMode.system => const Stack(
                    fit: StackFit.expand,
                    children: [
                      _Preview(KirisiyoPalette.light),
                      ClipRect(
                        clipper: _RightHalf(),
                        child: _Preview(KirisiyoPalette.dark),
                      ),
                    ],
                  ),
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              style: paletteText(
                selected ? c.text : c.textSecondary,
                14,
                selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.palette);

  final KirisiyoPalette palette;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height, Color color) => Container(
      width: width,
      height: height,
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    );
    return ColoredBox(
      color: palette.canvas,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(40, 9, palette.text),
            const SizedBox(height: 12),
            bar(double.infinity, 6, palette.muted),
            const SizedBox(height: 7),
            bar(double.infinity, 6, palette.muted),
            const Spacer(),
            bar(double.infinity, 16, palette.green),
          ],
        ),
      ),
    );
  }
}

class _RightHalf extends CustomClipper<Rect> {
  const _RightHalf();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(size.width / 2, 0, size.width, size.height);

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) => false;
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 44,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: selected ? c.green : Colors.transparent,
            shape: const StadiumBorder(),
          ),
          child: Text(
            name,
            style: paletteText(
              selected ? c.onGreen : c.text,
              14,
              FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final radius = BorderRadius.circular(24);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: c.shadow),
      child: Material(
        color: c.card,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: paletteText(c.text, 17, FontWeight.w800),
                      ),
                      Text(subtitle, style: paletteText(c.textSecondary, 13)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: c.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
