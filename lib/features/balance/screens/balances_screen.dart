import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../app/kirisiyo_palette.dart';
import '../../../app/app_spacing.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../../shared/widgets/motion.dart';
import '../../../core/utils/share_invite.dart';
import '../../../shared/widgets/illustrations.dart';
import '../../../core/utils/formatters.dart';
import '../../room/providers/room_provider.dart';
import '../models/balance_model.dart';
import '../providers/balance_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';

/// Bakiyeler ekranı.
class BalancesScreen extends StatefulWidget {
  const BalancesScreen({
    super.key,
    required this.roomCode,
    this.embedded = false,
  });

  final String roomCode;

  /// true ise (RoomDetailScreen'de sekme olarak gömülüyken) kendi
  /// Scaffold/AppBar'ını göstermez — dıştaki appbar'la çakışmasın diye.
  final bool embedded;

  @override
  State<BalancesScreen> createState() => _BalancesScreenState();
}

class _BalancesScreenState extends State<BalancesScreen> {
  RealtimeChannel? _channel;
  String? _subscribedRoomId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBalances(context);
      _subscribeToChanges(context);
    });
  }

  void _subscribeToChanges(BuildContext context) {
    final roomId = context.read<RoomProvider>().currentRoom?.id;
    if (roomId == null || roomId == _subscribedRoomId) return;

    _channel?.unsubscribe();
    _subscribedRoomId = roomId;

    _channel =
        SupabaseService.client
            .channel('balances-room-$roomId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'expenses',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'room_id',
                value: roomId,
              ),
              callback: (_) => _loadBalances(context),
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'expense_splits',
              callback: (_) => _loadBalances(context),
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'settlements',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'room_id',
                value: roomId,
              ),
              callback: (_) => _loadBalances(context),
            )
            .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  void _loadBalances(BuildContext context) {
    final roomProvider = context.read<RoomProvider>();
    final roomId = roomProvider.currentRoom?.id;
    if (roomId != null) {
      context.read<BalanceProvider>().loadAll(
        roomId: roomId,
        memberId: roomProvider.currentMember?.id,
      );
    }
  }

  Future<void> _openPaymentSheet(BuildContext context) async {
    final roomProvider = context.read<RoomProvider>();
    final balanceProvider = context.read<BalanceProvider>();
    final roomId = roomProvider.currentRoom?.id;
    final memberId = roomProvider.currentMember?.id;
    final debts = balanceProvider.myBalance?.owes ?? const <DebtRecord>[];
    if (roomId == null || memberId == null || debts.isEmpty) return;

    final members = {
      for (final m in roomProvider.currentRoom?.members ?? const []) m.id: m,
    };
    final c = KirisiyoPalette.of(context);

    final paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder:
          (sheetContext) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final debt in debts)
                    _PaymentDetails(
                      palette: c,
                      debt: debt,
                      iban: members[debt.toMemberId]?.iban,
                      fullName: members[debt.toMemberId]?.fullName,
                    ),
                  const SizedBox(height: 8),
                  _PillButton(
                    palette: c,
                    label: tr('Ödedim', 'I\'ve paid'),
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Dokununca borcun ödendi sayılır ve bakiyen sıfırlanır.',
                      'This marks your debt as paid and resets your balance.',
                    ),
                    textAlign: TextAlign.center,
                    style: paletteText(c.textSecondary, 13),
                  ),
                ],
              ),
            ),
          ),
    );

    if (paid == true) {
      await balanceProvider.settleAllMyDebts(
        roomId: roomId,
        memberId: memberId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: Consumer2<BalanceProvider, RoomProvider>(
          builder: (context, provider, roomProvider, _) {
            if (provider.isLoading) {
              return const PaletteLoading();
            }

            if (provider.hasError) {
              return PaletteMessage(
                title: tr('Bakiyeler yüklenemedi', 'Couldn\'t load balances'),
                description: provider.errorMessage ?? '',
                onRetry: () => _loadBalances(context),
              );
            }

            final me = provider.myBalance;
            final myId = roomProvider.currentMember?.id;
            // Önce ben, sonra alacaklılar, en son en çok borçlu olan.
            final others = [...provider.balances]
              ..sort((a, b) => b.netBalance.compareTo(a.netBalance));

            return FadeIn(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  MediaQuery.paddingOf(context).bottom + 16,
                ),
                children: [
                  Text(
                    tr('Bakiye', 'Balance'),
                    style: paletteText(c.text, 34, FontWeight.w800, -1),
                  ),
                  const SizedBox(height: 16),
                  if (me != null) ...[
                    _StatusCard(
                      palette: c,
                      balance: me,
                      onPay: () => _openPaymentSheet(context),
                    ),
                    const SizedBox(height: 28),
                  ],
                  Text(
                    tr('Herkes', 'Everyone'),
                    style: paletteText(c.text, 20, FontWeight.w800, -.3),
                  ),
                  const SizedBox(height: 4),
                  for (final b in others)
                    _PersonRow(
                      palette: c,
                      balance: b,
                      isMe: b.memberId == myId,
                      // Yalnızca bana borcu olanlar dürtülebilir.
                      owesMe:
                          me?.isOwed
                              .where((d) => d.fromMemberId == b.memberId)
                              .firstOrNull
                              ?.amount,
                      onNudge: (context, amount) {
                        final room = roomProvider.currentRoom;
                        if (room == null) return;
                        shareNudge(
                          context,
                          roomCode: room.code,
                          roomName: room.name,
                          name: b.memberName,
                          amount: CurrencyFormatter.format(amount),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: AppBar(backgroundColor: c.canvas, foregroundColor: c.text),
      body: content,
    );
  }
}

/// "Benim durumum" kartı.
class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.palette,
    required this.balance,
    required this.onPay,
  });

  final KirisiyoPalette palette;
  final BalanceModel balance;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    final debt = balance.isInDebt;
    final credit = balance.isInCredit;
    final label =
        debt
            ? tr('Borcun', 'You owe')
            : credit
            ? tr('Alacağın', 'You\'re owed')
            : tr('Hesabın kapalı', 'All settled');
    final people = debt ? balance.owes : balance.isOwed;
    final who =
        people.isEmpty
            ? tr(
              'Kimseye borcun yok, kimsenin sana borcu yok.',
              'You owe no one, and no one owes you.',
            )
            : people.length == 1
            ? (debt
                ? tr(
                  '${people.first.toMemberName} kişisine ödeyeceksin',
                  'You pay ${people.first.toMemberName}',
                )
                : tr(
                  '${people.first.fromMemberName} sana ödeyecek',
                  '${people.first.fromMemberName} pays you',
                ))
            : (debt
                ? tr(
                  '${people.length} kişiye ödeyeceksin',
                  'You pay ${people.length} people',
                )
                : tr(
                  '${people.length} kişi sana ödeyecek',
                  '${people.length} people pay you',
                ));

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: paletteText(
                        debt
                            ? c.red
                            : credit
                            ? c.positive
                            : c.textSecondary,
                        14,
                        FontWeight.w700,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(balance.netBalance.abs()),
                      style: paletteText(c.text, 40, FontWeight.w800, -1.5),
                    ),
                  ],
                ),
              ),
              if (!debt && !credit)
                const IllustrationView(Illustration.settled),
            ],
          ),
          Text(who, style: paletteText(c.textSecondary, 14)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.muted,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('Toplam harcaman', 'You\'ve spent'),
                    style: paletteText(c.textSecondary, 14, FontWeight.w700),
                  ),
                ),
                Text(
                  CurrencyFormatter.format(balance.totalSpent),
                  style: paletteText(c.text, 18, FontWeight.w800),
                ),
              ],
            ),
          ),
          if (debt && balance.owes.isNotEmpty) ...[
            const SizedBox(height: 16),
            _PillButton(palette: c, label: tr('Öde', 'Pay'), onPressed: onPay),
          ],
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.palette,
    required this.label,
    required this.onPressed,
  });

  final KirisiyoPalette palette;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: palette.green,
        foregroundColor: palette.onGreen,
        minimumSize: const Size.fromHeight(50),
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: paletteText(palette.onGreen, 16, FontWeight.w800),
      ),
    );
    return PressScale(child: button);
  }
}

/// Bir alacaklının ödeme bilgisi: tutar, IBAN ve hesap sahibi.
class _PaymentDetails extends StatelessWidget {
  const _PaymentDetails({
    required this.palette,
    required this.debt,
    this.iban,
    this.fullName,
  });

  final KirisiyoPalette palette;
  final DebtRecord debt;
  final String? iban;
  final String? fullName;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    final hasIban = iban != null && iban!.trim().isNotEmpty;
    final holder =
        fullName != null && fullName!.trim().isNotEmpty
            ? fullName!
            : debt.toMemberName;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('${debt.toMemberName} kişisine', 'To ${debt.toMemberName}'),
            style: paletteText(c.textSecondary, 14),
          ),
          Text(
            CurrencyFormatter.format(debt.amount),
            style: paletteText(c.text, 32, FontWeight.w800, -1),
          ),
          const SizedBox(height: 8),
          if (hasIban) ...[
            _CopyRow(palette: c, label: 'IBAN', value: iban!),
            _CopyRow(
              palette: c,
              label: tr('Hesap sahibi', 'Account holder'),
              value: holder,
            ),
          ] else
            Text(
              tr(
                '${debt.toMemberName} henüz IBAN eklemedi.',
                '${debt.toMemberName} hasn\'t added an IBAN yet.',
              ),
              style: paletteText(c.textSecondary, 14),
            ),
        ],
      ),
    );
  }
}

class _CopyRow extends StatefulWidget {
  const _CopyRow({
    required this.palette,
    required this.label,
    required this.value,
  });

  final KirisiyoPalette palette;
  final String label;
  final String value;

  @override
  State<_CopyRow> createState() => _CopyRowState();
}

class _CopyRowState extends State<_CopyRow> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.palette;
    return InkWell(
      onTap: _copy,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.label, style: paletteText(c.textSecondary, 12)),
                  Text(
                    widget.value,
                    style: paletteText(c.text, 15, FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconSwap(
              child: Icon(
                _copied ? KirisiyoIcons.check : KirisiyoIcons.copy,
                key: ValueKey(_copied),
                size: 22,
                color: c.green,
                semanticLabel:
                    _copied
                        ? tr('Kopyalandı', 'Copied')
                        : tr('Kopyala', 'Copy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.palette,
    required this.balance,
    required this.isMe,
    required this.owesMe,
    required this.onNudge,
  });

  final KirisiyoPalette palette;
  final BalanceModel balance;
  final bool isMe;

  /// Bu kişinin bana borcu; yoksa `null` ve dürtme düğmesi çıkmaz.
  final double? owesMe;
  final void Function(BuildContext context, double amount) onNudge;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    final debt = balance.isInDebt;
    final credit = balance.isInCredit;
    final name = balance.memberName;
    final owed = owesMe;
    final status =
        owed != null
            ? tr(
              'sana ${CurrencyFormatter.format(owed)} borçlu',
              'owes you ${CurrencyFormatter.format(owed)}',
            )
            : debt
            ? balance.owes
                .map(
                  (d) => tr(
                    '${d.toMemberName} kişisine ödeyecek',
                    'pays ${d.toMemberName}',
                  ),
                )
                .join(', ')
            : credit
            ? tr('alacaklı', 'is owed')
            : tr('hesabı kapalı', 'settled');
    final amount = CurrencyFormatter.format(balance.netBalance.abs());

    return Container(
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
              name.characters.first,
              style: paletteText(c.text, 15, FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? tr('$name (sen)', '$name (you)') : name,
                  style: paletteText(c.text, 16, FontWeight.w700),
                ),
                Text(status, style: paletteText(c.textSecondary, 13)),
                Text(
                  tr(
                    '${CurrencyFormatter.format(balance.totalSpent)} harcadı',
                    'Spent ${CurrencyFormatter.format(balance.totalSpent)}',
                  ),
                  style: paletteText(c.text, 13, FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (owed != null)
            // Düğmenin kendi context'i: iPad paylaşım penceresi oradan çıkar.
            Builder(
              builder:
                  (context) => PressScale(
                    child: FilledButton(
                      onPressed: () => onNudge(context, owed),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.green,
                        foregroundColor: c.onGreen,
                        minimumSize: const Size(72, 44),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        tr('Dürt', 'Nudge'),
                        style: paletteText(c.onGreen, 14, FontWeight.w800),
                      ),
                    ),
                  ),
            )
          else
            Text(
              credit
                  ? '+$amount'
                  : debt
                  ? '−$amount'
                  : amount,
              style: paletteText(
                credit
                    ? c.positive
                    : debt
                    ? c.red
                    : c.textSecondary,
                16,
                FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}
