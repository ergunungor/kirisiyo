import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/services/supabase_service.dart';
import 'core/services/local_storage_service.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/utils/url_strategy_stub.dart'
    if (dart.library.js_interop) 'core/utils/url_strategy_web.dart';

/// Kırışıyo — Uygulama giriş noktası.
///
/// Developer 1 (Frontend Lead) bu dosyayı yönetir.
///
/// Başlatma sırası:
///   1. Flutter binding
///   2. Local storage
///   3. Supabase
///   4. App çalıştır
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();

  await initializeDateFormatting('tr_TR', null);
  await initializeDateFormatting('en_US', null);

  // ── Servis Başlatma ───────────────────────────────────────────────────────
  await LocalStorageService.initialize();
  await SupabaseService.initialize();

  runApp(const KirisiyoApp());
}
