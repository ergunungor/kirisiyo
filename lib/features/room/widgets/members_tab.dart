import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/kirisiyo_palette.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../models/room_model.dart';
import '../../../shared/widgets/motion.dart';

/// Odanın "Üyeler" sekmesi: oda kodu, katılımcılar ve ödeme bilgilerin.
class MembersTab extends StatelessWidget {
  const MembersTab({
    super.key,
    required this.room,
    required this.currentMemberId,
    required this.fullNameController,
    required this.ibanController,
    required this.onShare,
    required this.onSave,
    required this.onLeave,
    this.onDelete,
  });

  final RoomModel room;
  final String? currentMemberId;
  final TextEditingController fullNameController;
  final TextEditingController ibanController;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onLeave;

  /// Yalnızca odayı kurana verilir.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final section = paletteText(c.text, 20, FontWeight.w800, -.3);

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
      children: [
        Text(
          tr('Üyeler', 'Members'),
          style: paletteText(c.text, 34, FontWeight.w800, -1),
        ),
        const SizedBox(height: 16),
        _CodeCard(code: room.code, onShare: onShare),
        const SizedBox(height: 28),
        Text(peopleCount(room.members.length), style: section),
        const SizedBox(height: 4),
        for (final member in room.members)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: c.muted,
                  child: Text(
                    member.name.characters.first,
                    style: paletteText(c.text, 15, FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.id == currentMemberId
                            ? tr('${member.name} (sen)', '${member.name} (you)')
                            : member.name,
                        style: paletteText(c.text, 16, FontWeight.w700),
                      ),
                      Text(
                        (member.iban ?? '').isEmpty
                            ? tr('IBAN eklemedi', 'No IBAN yet')
                            : tr('IBAN hazır', 'IBAN added'),
                        style: paletteText(c.textSecondary, 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 28),
        Text(tr('Ödeme bilgilerin', 'Your payment details'), style: section),
        Text(
          tr(
            'Odadaki herkes bu bilgileri görebilir.',
            'Everyone in this room can see these.',
          ),
          style: paletteText(c.textSecondary, 13),
        ),
        const SizedBox(height: 12),
        PaletteField(
          label: tr('Hesap sahibinin adı soyadı', 'Account holder name'),
          controller: fullNameController,
          capitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 10),
        PaletteField(
          label: 'IBAN',
          hint: 'TR00 0000 0000 0000 0000 0000 00',
          controller: ibanController,
          capitalization: TextCapitalization.characters,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onSave,
          style: FilledButton.styleFrom(
            backgroundColor: c.green,
            minimumSize: const Size.fromHeight(50),
            shape: const StadiumBorder(),
          ),
          child: Text(
            tr('Kaydet', 'Save'),
            style: paletteText(c.onGreen, 16, FontWeight.w800),
          ),
        ),
        const SizedBox(height: 20),
        TextButton(
          onPressed: onLeave,
          child: Text(
            tr('Odadan çık', 'Leave room'),
            style: paletteText(c.red, 15, FontWeight.w800),
          ),
        ),
        if (onDelete != null)
          TextButton(
            onPressed: onDelete,
            child: Text(
              tr('Odayı herkes için sil', 'Delete room for everyone'),
              style: paletteText(c.red, 15, FontWeight.w800),
            ),
          ),
      ],
    );
  }
}

class _CodeCard extends StatefulWidget {
  const _CodeCard({required this.code, required this.onShare});

  final String code;
  final VoidCallback onShare;

  @override
  State<_CodeCard> createState() => _CodeCardState();
}

class _CodeCardState extends State<_CodeCard> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(28),
        boxShadow: c.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('Oda kodu', 'Room code'),
            style: paletteText(c.textSecondary, 14),
          ),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.code,
                    style: paletteText(c.text, 32, FontWeight.w800, 3),
                  ),
                ),
              ),
              IconButton(
                onPressed: _copy,
                tooltip: tr('Kodu kopyala', 'Copy code'),
                icon: IconSwap(
                  child: Icon(
                    _copied ? KirisiyoIcons.check : KirisiyoIcons.copy,
                    key: ValueKey(_copied),
                    color: c.green,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: widget.onShare,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
              side: BorderSide(color: c.line),
            ),
            child: Text(
              tr('Davet linki gönder', 'Send invite link'),
              style: paletteText(c.text, 15, FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
