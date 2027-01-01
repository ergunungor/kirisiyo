import '../services/app_settings.dart';

/// Kırışıyo uygulama sabitleri.
///
/// Developer 1 (Frontend Lead) bu dosyayı yönetir.
abstract final class AppConstants {
  // ── Uygulama Bilgileri ────────────────────────────────────────────────────
  static const String appName = 'Kırışıyo';
  static const String appVersion = '1.0.0';
  static String get appTagline => tr('Harcamalarını arkadaşlarınla kolayca paylaş', 'Split expenses with friends');

  // ── Oda Ayarları ─────────────────────────────────────────────────────────
  /// Oda kodunun uzunluğu
  static const int roomCodeLength = 8;

  /// Bir odada izin verilen maksimum katılımcı sayısı
  static const int maxParticipants = 20;

  /// Oda adı maksimum karakter sayısı
  static const int roomNameMaxLength = 50;

  // ── Harcama Ayarları ─────────────────────────────────────────────────────
  /// Harcama başlığı maksimum karakter sayısı
  static const int expenseTitleMaxLength = 100;

  /// Maksimum harcama miktarı (TL)
  static const double maxExpenseAmount = 1000000.0;

  /// Para birimi sembolü
  static const String defaultCurrency = 'TRY';

  /// Oda para birimleri: kod → (simge, Türkçe ad, İngilizce ad).
  /// Veritabanındaki rooms_currency_check ile aynı liste.
  static const Map<String, (String, String, String)> currencies = {
    'TRY': ('₺', 'Türk lirası', 'Turkish lira'),
    'EUR': ('€', 'Euro', 'Euro'),
    'USD': ('\$', 'ABD doları', 'US dollar'),
    'GBP': ('£', 'İngiliz sterlini', 'British pound'),
    'RSD': ('RSD', 'Sırp dinarı', 'Serbian dinar'),
    'BAM': ('KM', 'Bosna markı', 'Bosnian mark'),
    'MKD': ('MKD', 'Makedon dinarı', 'Macedonian denar'),
    'ALL': ('ALL', 'Arnavutluk leki', 'Albanian lek'),
    'MDL': ('MDL', 'Moldova leyi', 'Moldovan leu'),
    'GEL': ('₾', 'Gürcistan larisi', 'Georgian lari'),
    'AZN': ('₼', 'Azerbaycan manatı', 'Azerbaijani manat'),
    'CHF': ('CHF', 'İsviçre frangı', 'Swiss franc'),
    'PLN': ('zł', 'Polonya zlotisi', 'Polish zloty'),
    'CZK': ('Kč', 'Çek korunası', 'Czech koruna'),
    'HUF': ('Ft', 'Macar forinti', 'Hungarian forint'),
    'RON': ('RON', 'Romanya leyi', 'Romanian leu'),
    'SEK': ('SEK', 'İsveç kronu', 'Swedish krona'),
    'NOK': ('NOK', 'Norveç kronu', 'Norwegian krone'),
    'DKK': ('DKK', 'Danimarka kronu', 'Danish krone'),
  };

  // ── Paylaşım Ayarları ────────────────────────────────────────────────────
  /// Derin link base URL'i (Firebase Hosting üzerinde)

  static const String deepLinkBaseUrl = 'https://kirisiyoapp.web.app';

  /// Oda davet link şablonu — direkt üye seçim ekranına götürür,
  /// böylece linke ilk kez tıklayan biri her zaman "Kimsiniz?" sorusuyla
  /// karşılaşır (RoomDetailScreen'e atlamaz).
  static String roomInviteLink(String roomCode) =>
      '$deepLinkBaseUrl/room/$roomCode/select-member';

  // ── Cache Süreleri ────────────────────────────────────────────────────────
  static const Duration cacheExpiry = Duration(minutes: 5);

  // ── Animasyon Süreleri ────────────────────────────────────────────────────
  static const Duration splashDuration = Duration(milliseconds: 2500);
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 400);
  static const Duration animationSlow = Duration(milliseconds: 600);

  // ── Supabase Tablo Adları ─────────────────────────────────────────────────
  static const String tableRooms = 'rooms';
  static const String tableRoomMembers = 'room_members';
  static const String tableExpenses = 'expenses';
  static const String tableExpenseSplits = 'expense_splits';

  // ── SharedPreferences Key'leri ───────────────────────────────────────────
  static const String prefCurrentRoomCode = 'current_room_code';
  static const String prefCurrentMemberId = 'current_member_id';

  // ── Hata Mesajları ────────────────────────────────────────────────────────
  static String get errorGeneric => tr('Bir hata oluştu. Lütfen tekrar deneyin.', 'Something went wrong. Please try again.');
  static String get errorNetwork => tr('Bağlantı hatası. İnternet bağlantınızı kontrol edin.', 'Connection error. Check your internet.');
  static String get errorRoomNotFound => tr('Oda bulunamadı. Oda kodunu kontrol edin.', 'Room not found. Check the code.');
  static String get errorRoomFull => tr('Bu oda dolu. Maksimum katılımcı sayısına ulaşıldı.', 'This room is full.');
}
