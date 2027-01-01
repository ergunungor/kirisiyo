import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/router.dart';
import '../../../app/kirisiyo_palette.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../../shared/widgets/privacy_link.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/room_provider.dart';

/// Odaya katılma ekranı.
///
/// Developer 2 (Room Management) bu ekranı yönetir.
///
/// Kullanıcı 6 karakterli oda kodunu girer ve odayı bulur.
class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final provider = context.watch<RoomProvider>();
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(color: color, width: 2),
    );

    return PaletteScaffold(
      bottom: ValueListenableBuilder(
        valueListenable: _codeController,
        builder:
            (context, value, _) => PaletteButton(
              label: tr('Odayı bul', 'Find room'),
              loading: provider.isLoading,
              onPressed:
                  value.text.length == AppConstants.roomCodeLength
                      ? () => _joinRoom(context, provider)
                      : null,
            ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          PaletteTitle(
            tr('Oda kodunu yaz', 'Enter the room code'),
            subtitle:
                tr(
              'Arkadaşının paylaştığı '
                  '${AppConstants.roomCodeLength} karakterli kod.',
              'The ${AppConstants.roomCodeLength}-character code '
                  'your friend shared.',
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _codeController,
            autofocus: true,
            maxLength: AppConstants.roomCodeLength,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.visiblePassword,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            cursorColor: c.green,
            style: paletteText(c.text, 30, FontWeight.w800, 6),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
              TextInputFormatter.withFunction(
                (old, value) => value.copyWith(text: value.text.toUpperCase()),
              ),
            ],
            onChanged: (value) {
              // Kod tamamlanınca kendiliğinden gönder.
              if (value.length == AppConstants.roomCodeLength) {
                _joinRoom(context, provider);
              }
            },
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: c.muted,
              contentPadding: const EdgeInsets.symmetric(vertical: 20),
              enabledBorder: border(Colors.transparent),
              focusedBorder: border(c.green),
            ),
          ),
          if (provider.hasError) ...[
            const SizedBox(height: 12),
            Text(
              provider.errorMessage ?? AppConstants.errorGeneric,
              textAlign: TextAlign.center,
              style: paletteText(c.red, 14, FontWeight.w700),
            ),
          ],
          const SizedBox(height: 20),
          const PrivacyLink(),
        ],
      ),
    );
  }
  Future<void> _joinRoom(BuildContext context, RoomProvider provider) async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.length != AppConstants.roomCodeLength) return;

    await provider.loadRoomByCode(code);

    if (!context.mounted) return;

    if (provider.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            provider.errorMessage ?? AppConstants.errorRoomNotFound,
          ),
        ),
      );
      return;
    }

    if (provider.currentRoom != null) {
      context.push(AppRoutes.selectMemberPath(code));
    }
  }
}
