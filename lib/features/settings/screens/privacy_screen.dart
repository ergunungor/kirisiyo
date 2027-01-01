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
        tr('Veri sorumlusu', 'Data controller'),
        tr(
          'Kırışıyo\'da kişisel verilerin sorumlusu Ergün Üngör\'dür. Bu metin, 6698 sayılı Kişisel Verilerin Korunması Kanunu\'nun (KVKK) 10. maddesi uyarınca aydınlatma metnidir. E-posta: ergun6e@gmail.com',
          'Ergün Üngör is the controller of personal data in Kırışıyo. This text is also the notice required by article 10 of the Turkish Personal Data Protection Law (KVKK). Email: ergun6e@gmail.com',
        ),
      ),
      (
        tr('Hangi bilgiler saklanır', 'What we store'),
        tr(
          'Oda adı, kişi adları, harcamalar (başlık, tutar, tarih, emoji, bölüşüm), ödeme kayıtları, istersen ekleyeceğin ad soyad ve IBAN, bir de cihazına atanan anonim bir kimlik. E-posta, telefon, konum ya da rehber istenmez.',
          'The room name, member names, expenses (title, amount, date, emoji, split), settlement records, the full name and IBAN you may choose to add, and an anonymous ID assigned to your device. We never ask for your email, phone number, location or contacts.',
        ),
      ),
      (
        tr('Neden işlenir', 'Why we process it'),
        tr(
          'Bilgiler; sen uygulamaya ya da siteye girdikçe ve kullanım sırasında otomatik olarak, elektronik ortamda toplanır. Odayı kurmak, harcamaları bölüşmek, bakiyeleri hesaplamak ve eklediğin IBAN\'ı odadakilere göstermek için işlenir (KVKK m. 5/2-c, hizmetin sunulması). Teknik kayıtlar güvenlik amacıyla işlenir (m. 5/2-f, meşru menfaat).',
          'Data is collected electronically, as you enter it and automatically while you use the app or website. It is used to create rooms, split expenses, calculate balances and show the IBAN you add to people in the room (KVKK art. 5/2-c, providing the service). Technical logs are processed for security (art. 5/2-f, legitimate interest).',
        ),
      ),
      (
        tr('Kim görebilir', 'Who can see it'),
        tr(
          'Oda kodunu bilen herkes odadaki her şeyi, IBAN dahil, görebilir. Kodu yalnızca güvendiğin kişilerle paylaş. Bilgilerin, barındırma sağlayıcıları ve kanunen zorunlu olduğunda yetkili kurumlar dışında kimseye aktarılmaz.',
          'Anyone who has the room code can see everything in the room, including IBANs. Share the code only with people you trust. Your data is not passed to anyone other than our hosting providers and, where the law requires it, public authorities.',
        ),
      ),
      (
        tr('Nerede saklanır', 'Where it is stored'),
        tr(
          'Veriler Türkiye dışında işlenir: oda verileri Supabase altyapısında Frankfurt, Almanya\'da saklanır; web sürümü Google Firebase Hosting üzerinden yayınlanır. Bu sağlayıcılar IP adresi gibi teknik kayıtları işleyebilir. Son girdiğin odalar, seçtiğin kişi, tema ve dil yalnızca cihazında tutulur.',
          'Data is processed outside Türkiye: room data is stored on Supabase in Frankfurt, Germany; the web version is served by Google Firebase Hosting. These providers may process technical logs such as your IP address. Your recent rooms, who you are in them, theme and language are kept only on your device.',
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
        tr('Saklama ve silme', 'Retention and deletion'),
        tr(
          'Oda kayıtları sen ya da odayı kuran kişi silene kadar saklanır. Harcamaları uygulamadan ya da siteden silebilirsin. Ad soyad ve IBAN\'ı ödeme bilgilerinde alanı boşaltıp Kaydet diyerek kaldırırsın (uygulamada Üyeler sekmesi). "Odadan çık" odayı yalnızca bu cihazdan kaldırır. Odayı kuran kişi, uygulamada Üyeler sekmesinden odayı herkes için silebilir. Ayarlar > "Verilerimi sil" adını, IBAN\'ını ve anonim hesabını kaldırır; yalnızca senin kullandığın odaları siler.',
          'Room records are kept until you or the room\'s creator delete them. You can delete expenses in the app or on the website. To remove your name and IBAN, clear the fields in your payment details and tap Save (the Members tab in the app). "Leave room" only removes the room from this device. The room\'s creator can delete the room for everyone from the Members tab in the app. Settings > "Delete my data" removes your name, IBAN and anonymous account, and deletes rooms only you use.',
        ),
      ),
      (
        tr('Hakların', 'Your rights'),
        tr(
          'KVKK\'nın 11. maddesine göre; verilerinin işlenip işlenmediğini öğrenebilir, bilgi isteyebilir, amacına uygun kullanılıp kullanılmadığını ve kimlere aktarıldığını öğrenebilir, düzeltilmesini, silinmesini ya da yok edilmesini ve bunun aktarılan kişilere bildirilmesini isteyebilir, yalnızca otomatik analizle aleyhine çıkan sonuca itiraz edebilir ve zarara uğrarsan giderilmesini talep edebilirsin. Başvurun en geç 30 gün içinde ücretsiz yanıtlanır (ayrıca maliyet doğarsa Kurul tarifesi uygulanabilir). Yanıtı yeterli bulmazsan Kişisel Verileri Koruma Kurulu\'na şikâyet edebilirsin.',
          'Under article 11 of KVKK you may ask whether your data is processed, request information about it, learn whether it is used for its purpose and who it is shared with, have it corrected, deleted or destroyed and have recipients told, object to a result against you produced solely by automated analysis, and claim compensation for damage. Requests are answered free of charge within 30 days (the Board\'s tariff may apply if there is an extra cost). If you are not satisfied, you can complain to the Personal Data Protection Board.',
        ),
      ),
      (
        tr('İletişim', 'Contact'),
        tr(
          'Sorular, başvurular ve silme istekleri için: ergun6e@gmail.com',
          'Questions, requests and deletion: ergun6e@gmail.com',
        ),
      ),
    ];

    return PaletteScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          PaletteTitle(
            tr('Gizlilik ve KVKK', 'Privacy'),
            subtitle: tr(
              'Son güncelleme: 29 Aralık 2026',
              'Last updated: December 29, 2026',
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
