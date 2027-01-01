import '../../../core/utils/share_invite.dart';
import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kirisiyo/core/constants/app_constants.dart';
import 'package:provider/provider.dart';
import '../../../app/app_spacing.dart';
import '../../../app/router.dart';
import '../../../core/services/supabase_service.dart';
import '../providers/room_provider.dart';
import '../widgets/members_tab.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../../shared/widgets/motion.dart';
import 'package:flutter/services.dart';
import '../../expense/screens/expenses_screen.dart';
import '../../balance/screens/balances_screen.dart';
import 'package:kirisiyo/core/services/local_storage_service.dart';
import '../../../app/kirisiyo_palette.dart';
import '../../../shared/widgets/glass/room_nav_bar.dart';

/// Oda detay ekranı (ana hub).
///
/// Developer 2 (Room Management) bu ekranı yönetir.
///
/// Üç ana sekme:
///   - Harcamalar
///   - Bakiyeler
///   - Oda Bilgileri
///

class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen({super.key, required this.roomCode});

  final String roomCode;

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  int _selectedTab = 0;
  final _fullNameController = TextEditingController();
  final _ibanController = TextEditingController();
  bool _ibanInitialized = false;
  final _pages = PageController();

  /// Sekmeye dokunulunca kayarak gidilen sayfa; aradakiler çubuğu oynatmasın.
  int? _targetTab;

  @override
  void initState() {
    super.initState();
    // NOT: postFrameCallback KULLANMIYORUZ — loadRoomByCode senkron olarak
    // isLoading=true set ediyor (await'ten önce), bu yüzden ilk build'den
    // önce çağırmak gerekiyor; yoksa ilk frame "isLoading=false, room=null"
    // görüp yanlış bir ara-durum çizebiliyor.
    _initRoom();
  }

  Future<void> _initRoom() async {
    final roomProvider = context.read<RoomProvider>();
    await roomProvider.loadRoomByCode(widget.roomCode);
    if (!mounted) return;

    if (roomProvider.hasError || roomProvider.currentRoom == null) {
      // Oda silinmiş — kirli local kaydı temizle, ana sayfaya dön
      await LocalStorageService.remove(AppConstants.prefCurrentRoomCode);
      await LocalStorageService.remove(AppConstants.prefCurrentMemberId);
      if (!mounted) return;
      context.go(
        AppRoutes.home,
        extra: tr(
          'Bu oda artık mevcut değil. Silinmiş olabilir.',
          'This room no longer exists. It may have been deleted.',
        ),
      );
      return;
    }

    if (roomProvider.currentMember == null) {
      // Oda var ama kayıtlı üye artık geçersiz — tekrar sor
      context.go(AppRoutes.selectMemberPath(widget.roomCode));
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _ibanController.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RoomProvider>(
      builder: (context, provider, _) {
        final room = provider.currentRoom;

        final c = KirisiyoPalette.of(context);

        return Scaffold(
          extendBody: true,
          backgroundColor: c.canvas,
          appBar: AppBar(
            leading: BackButton(
              onPressed:
                  () =>
                      context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.home),
            ),
            backgroundColor: c.canvas,
            foregroundColor: c.text,
            iconTheme: IconThemeData(color: c.text),
            surfaceTintColor: Colors.transparent,
            systemOverlayStyle:
                c.brightness == Brightness.dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark,
            title: Text(
              room?.name ?? tr('Oda', 'Room'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: c.text,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                onPressed: () => context.push(AppRoutes.settings),
                icon: Icon(KirisiyoIcons.settings, color: c.text),
                tooltip: tr('Ayarlar', 'Settings'),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child:
                  provider.isLoading
                      ? const PaletteLoading()
                      : provider.hasError
                      ? PaletteMessage(
                        title: tr('Oda yüklenemedi', 'Couldn\'t load the room'),
                        description: provider.errorMessage ?? '',
                        onRetry: () => provider.loadRoomByCode(widget.roomCode),
                      )
                      // Sekmeler arasında parmakla kaydırarak da geçilir.
                      : PageView(
                        controller: _pages,
                        onPageChanged: (index) {
                          if (_targetTab != null) return;
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() => _selectedTab = index);
                        },
                        children: [
                          _buildExpensesTab(context),
                          _buildBalancesTab(context),
                          _buildRoomInfoTab(context, provider),
                        ],
                      ),
            ),
          ),
          bottomNavigationBar: _buildBottomNav(),
        );
      },
    );
  }

  Future<void> _selectTab(int index) async {
    if (index == _selectedTab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _selectedTab = index);
    if (!_pages.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
      return;
    }
    _targetTab = index;
    await _pages.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Motion.easeOut,
    );
    if (_targetTab == index) _targetTab = null;
  }

  Widget _buildExpensesTab(BuildContext context) {
    return ExpensesScreen(roomCode: widget.roomCode, embedded: true);
  }

  Widget _buildBalancesTab(BuildContext context) {
    return BalancesScreen(roomCode: widget.roomCode, embedded: true);
  }

  Widget _buildRoomInfoTab(BuildContext context, RoomProvider provider) {
    final room = provider.currentRoom;
    if (room == null) return const SizedBox.shrink();

    if (!_ibanInitialized) {
      _fullNameController.text = provider.currentMember?.fullName ?? '';
      _ibanController.text = provider.currentMember?.iban ?? '';
      _ibanInitialized = true;
    }

    return MembersTab(
      room: room,
      currentMemberId: provider.currentMember?.id,
      fullNameController: _fullNameController,
      ibanController: _ibanController,
      onShare: _shareInvite,
      onSave: () => _savePaymentInfo(context, provider),
      onLeave: () => _confirmLeaveRoom(context, provider),
      onDelete:
          room.createdBy != null &&
                  room.createdBy == SupabaseService.client.auth.currentUser?.id
              ? () => _confirmDeleteRoom(context, provider)
              : null,
    );
  }

  Future<void> _shareInvite() => shareInvite(context, widget.roomCode);

  Future<void> _savePaymentInfo(
    BuildContext context,
    RoomProvider provider,
  ) async {
    final fullName = _fullNameController.text.trim();
    final rawIban = _ibanController.text.trim().toUpperCase().replaceAll(
      ' ',
      '',
    );

    if (rawIban.isNotEmpty && !RegExp(r'^TR\d{24}$').hasMatch(rawIban)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: Duration(seconds: 2),
          content: Text(
            tr(
              'Geçerli bir IBAN girin (TR ile başlamalı, 26 karakter).',
              'Enter a valid IBAN (starts with TR, 26 characters).',
            ),
          ),
        ),
      );
      return;
    }

    await provider.updateMyPaymentInfo(fullName: fullName, iban: rawIban);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: Duration(seconds: 2),
          content: Text(
            provider.hasError
                ? (provider.errorMessage ??
                    tr(
                      'Bilgiler kaydedilemedi.',
                      'Couldn\'t save your details.',
                    ))
                : tr('Ödeme bilgilerin kaydedildi.', 'Payment details saved.'),
          ),
        ),
      );
    }
  }

  Future<void> _confirmLeaveRoom(
    BuildContext context,
    RoomProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: KirisiyoPalette.of(context).card,
            title: Text(
              tr('Odadan Çık', 'Leave room'),
              style: TextStyle(color: KirisiyoPalette.of(context).text),
            ),
            content: Text(
              tr(
                'Bu odadan çıkmak istediğine emin misin? Tekrar girmek için oda koduna ihtiyacın olacak.',
                'Leave this room? You\'ll need the room code to get back in.',
              ),
              style: TextStyle(
                color: KirisiyoPalette.of(context).textSecondary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(tr('Vazgeç', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(
                  tr('Odadan Çık', 'Leave room'),
                  style: TextStyle(color: Color(0xFFD13F5C)),
                ),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      await provider.leaveRoom();
      if (context.mounted) {
        context.go(AppRoutes.home);
      }
    }
  }

  Future<void> _confirmDeleteRoom(
    BuildContext context,
    RoomProvider provider,
  ) async {
    final c = KirisiyoPalette.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            backgroundColor: c.card,
            title: Text(
              tr('Oda silinsin mi?', 'Delete this room?'),
              style: TextStyle(color: c.text),
            ),
            content: Text(
              tr(
                'Oda, üyeler ve tüm harcamalar herkes için kalıcı olarak silinir. Geri alınamaz.',
                'The room, its members and all expenses are permanently deleted for everyone. This cannot be undone.',
              ),
              style: TextStyle(color: c.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(false),
                child: Text(tr('Vazgeç', 'Cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(true),
                child: Text(
                  tr('Sil', 'Delete'),
                  style: TextStyle(color: c.red),
                ),
              ),
            ],
          ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await provider.deleteRoom();
      router.go(AppRoutes.home);
    } catch (e) {
      debugPrint('delete_room failed: $e');
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Oda silinemedi. Bağlantını kontrol edip tekrar dene.',
              'Could not delete the room. Check your connection and try again.',
            ),
          ),
        ),
      );
    }
  }

  Widget _buildBottomNav() {
    return RoomNavBar(
      selectedIndex: _selectedTab,
      onSelected: _selectTab,
      onAdd: () => context.push(AppRoutes.addExpensePath(widget.roomCode)),
    );
  }
}
