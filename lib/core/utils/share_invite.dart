import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_constants.dart';
import '../services/app_settings.dart';

/// Oda davet linkini paylaşım sayfasıyla gönderir.
Future<void> shareInvite(BuildContext context, String roomCode) async {
  final link = AppConstants.roomInviteLink(roomCode);
  // iPad paylaşım penceresinin çıkacağı yeri ister.
  final box = context.findRenderObject() as RenderBox?;
  await Share.share(
    tr(
      'Kırışıyo grubuna katıl ve ortak harcamaları birlikte yönetelim!'
          '\n\nKatılım Bağlantısı: $link',
      'Join our Kırışıyo group and let\'s split shared expenses!'
          '\n\nJoin link: $link',
    ),
    subject: tr('Kırışıyo Oda Daveti', 'Kırışıyo room invite'),
    sharePositionOrigin:
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  );
}

/// Borcu olan kişiye gönderilecek hazır hatırlatma. Bildirim değil: mesajı
/// kullanıcı paylaşım menüsünden kendisi gönderir.
Future<void> shareNudge(
  BuildContext context, {
  required String roomCode,
  required String roomName,
  required String name,
  required String amount,
}) async {
  final link = AppConstants.roomInviteLink(roomCode);
  final box = context.findRenderObject() as RenderBox?;
  await Share.share(
    tr(
      'Selam $name, küçük bir dürtme: "$roomName" odasında bana $amount '
          'borcun görünüyor. Buradan bakabilirsin: $link',
      'Hi $name, a little nudge: you owe me $amount in "$roomName". '
          'Take a look: $link',
    ),
    sharePositionOrigin:
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  );
}
