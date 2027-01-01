import 'dart:async';

import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/kirisiyo_palette.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/recent_rooms.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../../shared/widgets/illustrations.dart';
import '../../../shared/widgets/glass/undo_toast.dart';

/// Ana ekran: daha önce girilen odalar, "Oda oluştur" ve "Odaya gir".
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.errorMessage});
  final String? errorMessage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  RecentRoom? _removed;
  int _removedIndex = 0;
  bool _toastVisible = false;
  Timer? _toastTimer;

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  /// Odayı yalnızca bu cihazın listesinden kaldırır; oda silinmez.
  void _removeRoom(int index, RecentRoom room) {
    RecentRooms.remove(room.code);
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(seconds: 5), () {
      setState(() => _toastVisible = false);
    });
    setState(() {
      _removed = room;
      _removedIndex = index;
      _toastVisible = true;
    });
  }

  void _undo() {
    final room = _removed;
    if (room == null) return;
    _toastTimer?.cancel();
    RecentRooms.insert(_removedIndex, room);
    setState(() => _toastVisible = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final rooms = RecentRooms.all();

    final page = PaletteScaffold(
      showAppBar: false,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PaletteButton(
            label: tr('Oda oluştur', 'Create room'),
            onPressed: () => context.push(AppRoutes.createRoom),
          ),
          const SizedBox(height: 10),
          PaletteButton(
            label: tr('Odaya gir', 'Join room'),
            filled: false,
            onPressed: () => context.push(AppRoutes.joinRoom),
          ),
          const SizedBox(height: 10),
          Text(
            'v${AppConstants.appVersion}',
            textAlign: TextAlign.center,
            style: paletteText(c.textSecondary, 12),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        children: [
          Row(
            children: [
              const BrandMark(size: 36),
              const SizedBox(width: 10),
              Text(
                AppConstants.appName,
                style: paletteText(c.text, 17, FontWeight.w800),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => context.push(AppRoutes.settings),
                tooltip: tr('Ayarlar', 'Settings'),
                icon: Icon(KirisiyoIcons.settings, color: c.text),
              ),
            ],
          ),
          if (widget.errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              widget.errorMessage!,
              style: paletteText(c.red, 14, FontWeight.w700),
            ),
          ],
          if (rooms.isEmpty) ...[
            const SizedBox(height: 32),
            const Center(child: IllustrationView(Illustration.coins)),
            const SizedBox(height: 32),
            PaletteTitle(
              tr('Hesap kırışmaya geldi', 'Split it, settle it'),
              subtitle: tr(
                'Arkadaşlarınla ortak harcamaları tek odada tut, '
                    'kimse hesap tutmasın.',
                'Keep shared expenses with friends in one room, '
                    'and nobody has to do the math.',
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(28),
                boxShadow: c.shadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Örnek: 4 kişi, 570,00 ₺', 'Example: 4 people, ₺570.00'),
                    style: paletteText(c.textSecondary, 14),
                  ),
                  Text(
                    tr('Kişi başı 142,50 ₺', '₺142.50 each'),
                    style: paletteText(c.text, 26, FontWeight.w800, -.5),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 32),
            PaletteTitle(tr('Odaların', 'Your rooms')),
            const SizedBox(height: 8),
            for (final (index, room) in rooms.indexed)
              Dismissible(
                key: ValueKey(room.code),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => _removeRoom(index, room),
                background: const _RemoveBackground(),
                child: _RoomRow(room: room),
              ),
          ],
        ],
      ),
    );

    return Stack(
      children: [
        page,
        Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom + 12,
          child: UndoToast(
            visible: _toastVisible,
            message: tr(
              '${_removed?.name ?? ''} listeden kaldırıldı',
              '${_removed?.name ?? ''} removed from your list',
            ),
            actionLabel: tr('Geri al', 'Undo'),
            onUndo: _undo,
          ),
        ),
      ],
    );
  }
}

/// Satır sola kaydırılınca arkasında görünen "Kaldır" şeridi.
class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Container(
      color: c.red,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        tr('Kaldır', 'Remove'),
        style: paletteText(Colors.white, 14, FontWeight.w800),
      ),
    );
  }
}

/// Dokununca doğrudan odaya gider.
class _RoomRow extends StatelessWidget {
  const _RoomRow({required this.room});

  final RecentRoom room;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return InkWell(
      onTap: () => context.push(AppRoutes.roomDetailPath(room.code)),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: c.muted,
              child: Text(
                room.name.characters.first.toUpperCase(),
                style: paletteText(c.text, 16, FontWeight.w800),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: paletteText(c.text, 16, FontWeight.w700),
                  ),
                  Text(
                    tr(
                      '${room.memberName} olarak · ${room.code}',
                      'as ${room.memberName} · ${room.code}',
                    ),
                    style: paletteText(c.textSecondary, 13),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}
