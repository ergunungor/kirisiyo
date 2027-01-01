import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/router.dart';
import '../../../app/kirisiyo_palette.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../models/room_model.dart';
import '../providers/room_provider.dart';

/// Üye seçim ekranı.
///
/// Developer 2 (Room Management) bu ekranı yönetir.
///
/// Odaya giren kullanıcı kimliğini seçer.
class SelectMemberScreen extends StatefulWidget {
  const SelectMemberScreen({super.key, required this.roomCode});

  final String roomCode;

  @override
  State<SelectMemberScreen> createState() => _SelectMemberScreenState();
}

class _SelectMemberScreenState extends State<SelectMemberScreen> {
  @override
  void initState() {
    super.initState();
    // NOT: postFrameCallback KULLANMIYORUZ — loadRoomByCode senkron olarak
    // isLoading=true set ediyor, bu yüzden ilk build'den önce çağırmak
    // gerekiyor. Yoksa ilk frame "room == null" görüp yanlışlıkla hata
    // ekranını gösteriyor (isLoading henüz true olmadığı için).
    final provider = context.read<RoomProvider>();
    if (provider.currentRoom?.code != widget.roomCode) {
      provider.loadRoomByCode(widget.roomCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final provider = context.watch<RoomProvider>();
    final room = provider.currentRoom;

    if (provider.isLoading) {
      return const PaletteScaffold(body: PaletteLoading());
    }

    if (room == null || provider.hasError) {
      return PaletteScaffold(
        body: PaletteMessage(
          title: tr('Oda yüklenemedi', 'Couldn\'t load the room'),
          description: provider.errorMessage ?? '',
          onRetry: () => provider.loadRoomByCode(widget.roomCode),
        ),
      );
    }

    return PaletteScaffold(
      bottom: PaletteButton(
        label: tr('Devam et', 'Continue'),
        onPressed:
            provider.currentMember == null
                ? null
                : () => openRoom(context, widget.roomCode),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          PaletteTitle(
            tr('Kimsin?', 'Who are you?'),
            subtitle: tr(
              '${room.name} odasında kendini seç.',
              'Pick yourself in ${room.name}.',
            ),
          ),
          const SizedBox(height: 12),
          if (room.members.isEmpty)
            Text(
              tr('Bu odada henüz üye yok.', 'No one is in this room yet.'),
              style: paletteText(c.textSecondary, 15),
            ),
          for (final member in room.members)
            _MemberRow(
              member: member,
              selected: provider.currentMember?.id == member.id,
              onTap: () => provider.selectMember(member),
            ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.selected,
    required this.onTap,
  });

  final MemberModel member;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: selected ? c.green : c.muted,
                child: Text(
                  member.name.characters.first.toUpperCase(),
                  style: paletteText(
                    selected ? c.onGreen : c.text,
                    16,
                    FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  member.name,
                  style: paletteText(c.text, 17, FontWeight.w700),
                ),
              ),
              if (selected) Icon(KirisiyoIcons.check, color: c.green),
            ],
          ),
        ),
      ),
    );
  }
}
