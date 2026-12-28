import 'package:flutter/material.dart';

import '../../../app/kirisiyo_palette.dart';
import '../../../core/services/app_settings.dart';
import '../../../shared/widgets/palette_widgets.dart';

/// Gizlilik politikası. Web kopyası: website/privacy.html (birlikte güncelle).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final sections = [
      (
        tr('Hangi bilgiler saklanır', 'What we store'),
        tr(
          'Oda adı, kişi adları, harcamalar (başlık, tutar, tarih, emoji, bölüşüm), ödeme kayıtları, istersen ekleyeceğin ad soyad ve IBAN, bir de cihazına atanan anonim bir kimlik. E-posta, telefon, konum ya da rehber istenmez.',
          'The room name, member names, expenses (title, amount, date, emoji, split), settlement records, the full name and IBAN you may choose to add, and an anonymous ID assigned to your device. We never ask for your email, phone number, location or contacts.',
        ),
      ),
      (
        tr('Kim görebilir', 'Who can see it'),
        tr(
          'Oda kodunu bilen herkes odadaki her şeyi, IBAN dahil, görebilir. Kodu yalnızca güvendiğin kişilerle paylaş.',
          'Anyone who has the room code can see everything in the room, including IBANs. Share the code only with people you trust.',
        ),
      ),
      (
        tr('Nerede saklanır', 'Where it is stored'),
        tr(
          'Oda verileri Supabase altyapısında saklanır; web sürümü Google Firebase Hosting üzerinden yayınlanır. Bu sağlayıcılar IP adresi gibi teknik kayıtları işleyebilir. Son girdiğin odalar, seçtiğin kişi, tema ve dil yalnızca cihazında tutulur.',
          'Room data is stored on Supabase; the web version is served by Google Firebase Hosting. These providers may process technical logs such as your IP address. Your recent rooms, who you are in them, theme and language are kept only on your device.',
        ),
      ),
      (
        tr('Reklam ve takip', 'Ads and tracking'),
        tr(
          'Reklam, analiz aracı ya da takip yok. Bilgilerin satılmaz.',
          'There are no ads, analytics or tracking. Your information is not sold.',
        ),
      ),
      (
        tr('Silme', 'Deleting your data'),
        tr(
          'Harcamayı listede sola kaydırarak silebilirsin. Ad soyad ve IBAN bilgini Üyeler sekmesinde alanı boşaltıp Kaydet diyerek kaldırırsın. "Odadan çık" odayı yalnızca bu cihazdan kaldırır. Uygulamada Ayarlar > "Verilerimi sil" adını, IBAN\'ını ve anonim hesabını kaldırır; yalnızca senin kullandığın odaları siler.',
          'Swipe an expense left to delete it. To remove your name and IBAN, clear the fields in the Members tab and tap Save. "Leave room" only removes the room from this device. In the app, Settings > "Delete my data" removes your name, IBAN and anonymous account, and deletes rooms only you use.',
        ),
      ),
      (
        tr('İletişim', 'Contact'),
        tr(
          'Sorular ve silme istekleri için: ergun6e@gmail.com',
          'Questions and deletion requests: ergun6e@gmail.com',
        ),
      ),
    ];

    return PaletteScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          PaletteTitle(
            tr('Gizlilik', 'Privacy'),
            subtitle: tr(
              'Son güncelleme: 28 Aralık 2026',
              'Last updated: December 28, 2026',
            ),
          ),
          for (final (title, body) in sections) ...[
            const SizedBox(height: 24),
            Text(title, style: paletteText(c.text, 18, FontWeight.w800)),
            const SizedBox(height: 6),
            SelectableText(
              body,
              style: paletteText(c.textSecondary, 15),
            ),
          ],
        ],
      ),
    );
  }
}
