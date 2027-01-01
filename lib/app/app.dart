import '../features/splash/widgets/splash_overlay.dart';
import '../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_theme.dart';
import 'router.dart';
import '../features/room/providers/room_provider.dart';
import '../features/expense/providers/expense_provider.dart';
import '../features/balance/providers/balance_provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Kırışıyo ana uygulama widget'ı.
///
/// Tüm Provider'lar burada kayıt edilmiştir.
/// Developer 1 (Frontend Lead) bu dosyayı yönetir.
///
/// Yeni bir feature provider'ı eklerken:
/// 1. [MultiProvider] listesine ekleyin
/// 2. Gerekli repository'yi inject edin
class KirisiyoApp extends StatefulWidget {
  const KirisiyoApp({super.key});

  @override
  State<KirisiyoApp> createState() => _KirisiyoAppState();
}

class _KirisiyoAppState extends State<KirisiyoApp> {
  @override
  void initState() {
    super.initState();
    AppSettings.instance.addListener(_applySettings);
  }

  @override
  void dispose() {
    AppSettings.instance.removeListener(_applySettings);
    super.dispose();
  }

  /// Dil ve tema her yerde anında değişsin diye tüm ağacı yeniden çizer.
  /// Ekran durumu ve gezinme geçmişi korunur.
  void _applySettings() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    setState(() {});
    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ── Developer 2: Oda Yönetimi ────────────────────────────────────
        ChangeNotifierProvider(create: (_) => RoomProvider()),

        // ── Developer 3: Harcama Yönetimi ────────────────────────────────
        ChangeNotifierProvider(create: (_) => ExpenseProvider()),

        // ── Developer 5: Bakiye Motoru ────────────────────────────────────
        ChangeNotifierProvider(create: (_) => BalanceProvider()),
      ],
      child: MaterialApp.router(
        title: 'Kırışıyo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: appRouter,
        // ── Lokalizasyon (Türkçe) ─────────────────────────────────────────
        locale: Locale(AppSettings.instance.language),
        builder: (context, child) {
          // Palet parlaklığı MediaQuery'den okur; seçilen tema burada geçer.
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              platformBrightness: switch (AppSettings.instance.themeMode) {
                ThemeMode.light => Brightness.light,
                ThemeMode.dark => Brightness.dark,
                ThemeMode.system => media.platformBrightness,
              },
            ),
            child: SplashOverlay(child: child ?? const SizedBox.shrink()),
          );
        },

        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('tr'), Locale('en')],
      ),
    );
  }
}
