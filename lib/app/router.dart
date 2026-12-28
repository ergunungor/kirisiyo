import '../features/settings/screens/privacy_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../shared/widgets/palette_widgets.dart';
import '../shared/widgets/motion.dart';
import '../core/services/app_settings.dart';
import 'package:flutter/cupertino.dart' show CupertinoPage;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/splash/screens/splash_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/room/screens/create_room_screen.dart';
import '../features/room/screens/join_room_screen.dart';
import '../features/room/screens/select_member_screen.dart';
import '../features/room/screens/room_detail_screen.dart';
import '../features/expense/screens/expenses_screen.dart';
import '../features/expense/screens/add_expense_screen.dart';
import '../features/expense/screens/expense_details_screen.dart';
import '../features/balance/screens/balances_screen.dart';

/// Kırışıyo uygulama yönlendirici.
///
/// GoRouter kullanılarak tüm ekranlar bağlanmıştır.
/// Developer 1 (Frontend Lead) bu dosyayı yönetir.
/// Ekran eklerken [AppRoutes] sabitlerini kullanın.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String home = '/home';

  static const String settings = '/settings';
  static const String privacy = '/settings/privacy';

  // ── Oda Rotaları ─────────────────────────────────────────────────────────
  static const String createRoom = '/room/create';
  static const String joinRoom = '/room/join';

  /// Parametre: [roomCode]
  static const String selectMember = '/room/:roomCode/select-member';

  /// Parametre: [roomCode]
  static const String roomDetail = '/room/:roomCode';

  // ── Harcama Rotaları ─────────────────────────────────────────────────────

  /// Parametre: [roomCode]
  static const String expenses = '/room/:roomCode/expenses';

  /// Parametre: [roomCode]
  static const String addExpense = '/room/:roomCode/expenses/add';

  /// Parametreler: [roomCode], [expenseId]
  static const String expenseDetails = '/room/:roomCode/expenses/:expenseId';

  // ── Bakiye Rotaları ──────────────────────────────────────────────────────

  /// Parametre: [roomCode]
  static const String balances = '/room/:roomCode/balances';

  // ── Fiş Tarama Rotaları ──────────────────────────────────────────────────

  // ── Yardımcı Yol Üreticiler ──────────────────────────────────────────────

  static String roomDetailPath(String roomCode) => '/room/$roomCode';
  static String selectMemberPath(String roomCode) =>
      '/room/$roomCode/select-member';
  static String expensesPath(String roomCode) => '/room/$roomCode/expenses';
  static String addExpensePath(String roomCode) =>
      '/room/$roomCode/expenses/add';
  static String expenseDetailsPath(String roomCode, String expenseId) =>
      '/room/$roomCode/expenses/$expenseId';
  static String balancesPath(String roomCode) => '/room/$roomCode/balances';
}

/// Odayı ana ekranın üstüne açar; böylece geri dönüş ters yönde kayar.
void openRoom(BuildContext context, String roomCode) {
  final router = GoRouter.of(context);
  router.go(AppRoutes.home);
  router.push(AppRoutes.roomDetailPath(roomCode));
}

/// Uygulama router instance'ı.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  debugLogDiagnostics: true,
  routes: [
    // ── Splash ──────────────────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.splash,
      name: 'splash',
      builder: (context, state) => const SplashScreen(),
    ),

    // ── Ana Ekran ────────────────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      pageBuilder:
          (context, state) => _buildFadePage(
            state: state,
            child: HomeScreen(errorMessage: state.extra as String?),
          ),
    ),

    // ── Ayarlar ──────────────────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.settings,
      name: 'settings',
      pageBuilder:
          (context, state) => _buildPage(
            context: context,
            state: state,
            child: const SettingsScreen(),
          ),
    ),
    GoRoute(
      path: AppRoutes.privacy,
      name: 'privacy',
      pageBuilder:
          (context, state) => _buildPage(
            context: context,
            state: state,
            child: const PrivacyScreen(),
          ),
    ),

    // ── Oda Yönetimi ─────────────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.createRoom,
      name: 'createRoom',
      pageBuilder:
          (context, state) => _buildPage(
            context: context,
            state: state,
            child: const CreateRoomScreen(),
          ),
    ),
    GoRoute(
      path: AppRoutes.joinRoom,
      name: 'joinRoom',
      pageBuilder:
          (context, state) => _buildPage(
            context: context,
            state: state,
            child: const JoinRoomScreen(),
          ),
    ),
    GoRoute(
      path: AppRoutes.selectMember,
      name: 'selectMember',
      pageBuilder: (context, state) {
        final roomCode = state.pathParameters['roomCode']!;
        return _buildPage(
          context: context,
          state: state,
          child: SelectMemberScreen(roomCode: roomCode),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.roomDetail,
      name: 'roomDetail',
      pageBuilder: (context, state) {
        final roomCode = state.pathParameters['roomCode']!;
        return _buildPage(
          context: context,
          state: state,
          child: RoomDetailScreen(roomCode: roomCode),
        );
      },
      routes: [
        // ── Harcamalar ─────────────────────────────────────────────────────
        GoRoute(
          path: 'expenses',
          name: 'expenses',
          pageBuilder: (context, state) {
            final roomCode = state.pathParameters['roomCode']!;
            return _buildPage(
              context: context,
              state: state,
              child: ExpensesScreen(roomCode: roomCode),
            );
          },
          routes: [
            GoRoute(
              path: 'add',
              name: 'addExpense',
              pageBuilder: (context, state) {
                final roomCode = state.pathParameters['roomCode']!;
                return _SheetPage(
                  key: state.pageKey,
                  child: AddExpenseScreen(roomCode: roomCode),
                );
              },
            ),

            GoRoute(
              path: ':expenseId',
              name: 'expenseDetails',
              pageBuilder: (context, state) {
                final roomCode = state.pathParameters['roomCode']!;
                final expenseId = state.pathParameters['expenseId']!;
                return _buildPage(
                  context: context,
                  state: state,
                  child: ExpenseDetailsScreen(
                    roomCode: roomCode,
                    expenseId: expenseId,
                  ),
                );
              },
            ),
          ],
        ),

        // ── Bakiyeler ──────────────────────────────────────────────────────
        GoRoute(
          path: 'balances',
          name: 'balances',
          pageBuilder: (context, state) {
            final roomCode = state.pathParameters['roomCode']!;
            return _buildPage(
              context: context,
              state: state,
              child: BalancesScreen(roomCode: roomCode),
            );
          },
        ),
      ],
    ),
  ],

  errorBuilder:
      (context, state) => PaletteScaffold(
        showAppBar: false,
        bottom: PaletteButton(
          label: tr('Ana sayfaya dön', 'Back to home'),
          onPressed: () => context.go(AppRoutes.home),
        ),
        body: PaletteMessage(
          title: tr('Sayfa bulunamadı', 'Page not found'),
          description: '404',
        ),
      ),
);

/// iOS'un kendi sayfa geçişi: yandan kayar ve kenardan çekerek geri dönülür.
/// "Hareketi azalt" açıkken yalnızca belirir.
Page<dynamic> _buildPage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  if (!MediaQuery.disableAnimationsOf(context)) {
    return CupertinoPage<void>(key: state.pageKey, child: child);
  }
  return _buildFadePage(state: state, child: child);
}

Page<dynamic> _buildFadePage({
  required GoRouterState state,
  required Widget child,
}) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: Motion.fast,
  reverseTransitionDuration: Motion.fast,
  transitionsBuilder:
      (context, animation, secondaryAnimation, child) => FadeTransition(
        opacity: animation.drive(CurveTween(curve: Motion.easeOut)),
        child: child,
      ),
);

/// Sayfayı alttan açılan, aşağı çekerek kapanan bir pencere olarak gösterir.
class _SheetPage extends Page<void> {
  const _SheetPage({required super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => ModalBottomSheetRoute<void>(
    settings: this,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    // Tutamaç sayfanın kendi başlığında; temadaki ikinciyi kapat.
    showDragHandle: false,
    // iOS'taki sheet gibi: hızlı başlar, uzun ve yumuşak yavaşlayarak oturur.
    sheetAnimationStyle:
        MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : AnimationStyle(
              duration: const Duration(milliseconds: 520),
              reverseDuration: const Duration(milliseconds: 380),
              curve: Motion.sheet,
              reverseCurve: Motion.sheet.flipped,
            ),
    builder: (context) {
      // Güncel sayfayı ayardan okur; tema ya da dil değişince yenilenir.
      final page = ModalRoute.of(context)!.settings as _SheetPage;
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: page.child,
        ),
      );
    },
  );
}
