import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/kirisiyo_palette.dart';
import '../../app/router.dart';
import '../../core/services/app_settings.dart';
import 'palette_widgets.dart';

/// Bilgi girilen ekranlarda aydınlatma metnine bağlantı (KVKK m. 10).
class PrivacyLink extends StatelessWidget {
  const PrivacyLink({super.key});

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Center(
      child: TextButton(
        onPressed: () => context.push(AppRoutes.privacy),
        child: Text(
          tr(
            'Bilgilerin nasıl işlenir? Gizlilik ve KVKK',
            'How we handle your data: Privacy',
          ),
          textAlign: TextAlign.center,
          style: paletteText(
            c.textSecondary,
            13,
          ).copyWith(decoration: TextDecoration.underline),
        ),
      ),
    );
  }
}
