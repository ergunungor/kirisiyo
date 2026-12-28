import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../widgets/splash_overlay.dart';
import '../../../core/constants/app_constants.dart';
import 'package:provider/provider.dart';
import '../../../core/services/local_storage_service.dart';
import '../../room/providers/room_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  Future<void> _navigateToHome() async {
    await _route();
    // Sayfa geçişi örtünün arkasında tamamlansın.
    await Future.delayed(const Duration(milliseconds: 500));
    splashReady.value = true;
  }

  Future<void> _route() async {
    // Bekleme yok: açılış animasyonu üstte oynarken sayfa hazırlanır.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    final savedRoomCode = LocalStorageService.getString(
      AppConstants.prefCurrentRoomCode,
    );

    if (savedRoomCode == null) {
      context.go(AppRoutes.home);
      return;
    }

    final roomProvider = context.read<RoomProvider>();
    await roomProvider.loadRoomByCode(savedRoomCode);

    if (!mounted) return;

    if (roomProvider.hasError || roomProvider.currentRoom == null) {
      // Oda artık yok / silinmiş → kirli kaydı temizle, home'a düş
      await LocalStorageService.remove(AppConstants.prefCurrentRoomCode);
      await LocalStorageService.remove(AppConstants.prefCurrentMemberId);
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
      // Oda hâlâ var ama kayıtlı üye artık geçersiz → tekrar "kimsiniz?" sor
      context.go(AppRoutes.selectMemberPath(savedRoomCode));
      return;
    }

    // Her şey geçerli → direkt odaya düş
    openRoom(context, savedRoomCode);
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF16181D));
}
