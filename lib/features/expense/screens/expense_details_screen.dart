import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/kirisiyo_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../room/models/room_model.dart';
import '../providers/expense_provider.dart';
import '../../room/providers/room_provider.dart';

class ExpenseDetailsScreen extends StatefulWidget {
  const ExpenseDetailsScreen({
    super.key,
    required this.roomCode,
    required this.expenseId,
  });

  final String roomCode;
  final String expenseId;

  @override
  State<ExpenseDetailsScreen> createState() => _ExpenseDetailsScreenState();
}

class _ExpenseDetailsScreenState extends State<ExpenseDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpenseProvider>().loadExpenseById(widget.expenseId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final provider = context.watch<ExpenseProvider>();
    final members =
        context.watch<RoomProvider>().currentRoom?.members ??
        const <MemberModel>[];
    String nameOf(String id) =>
        members.where((m) => m.id == id).firstOrNull?.name ?? tr('Bilinmeyen', 'Unknown');

    if (provider.isLoading) {
      return const PaletteScaffold(body: PaletteLoading());
    }

    final expense = provider.selectedExpense;
    if (expense == null || provider.hasError) {
      return PaletteScaffold(
        body: PaletteMessage(
          title: tr('Harcama yüklenemedi', 'Couldn\'t load the expense'),
          description: provider.errorMessage ?? '',
          onRetry: () => provider.loadExpenseById(widget.expenseId),
        ),
      );
    }

    final emoji = expense.emoji;
    return PaletteScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(28),
              boxShadow: c.shadow,
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: c.muted,
                  child:
                      emoji == null || emoji.isEmpty
                          ? Icon(KirisiyoIcons.receipt, size: 30, color: c.text)
                          : Text(emoji, style: const TextStyle(fontSize: 32)),
                ),
                const SizedBox(height: 12),
                Text(
                  expense.title,
                  textAlign: TextAlign.center,
                  style: paletteText(c.text, 20, FontWeight.w800),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyFormatter.format(expense.amount),
                    style: paletteText(c.text, 44, FontWeight.w800, -1.5),
                  ),
                ),
                Text(
                  tr(
                    '${nameOf(expense.paidByMemberId)} ödedi · '
                        '${DateFormatter.formatLong(expense.date)}',
                    '${nameOf(expense.paidByMemberId)} paid · '
                        '${DateFormatter.formatLong(expense.date)}',
                  ),
                  textAlign: TextAlign.center,
                  style: paletteText(c.textSecondary, 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(tr('Bölüşüm', 'Split'), style: paletteText(c.text, 20, FontWeight.w800, -.3)),
          if (expense.splits.isEmpty)
            Text(
              tr('Bölüşüm bilgisi yok.', 'No split information.'),
              style: paletteText(c.textSecondary, 15),
            ),
          for (final split in expense.splits)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      nameOf(split.memberId),
                      style: paletteText(c.text, 16, FontWeight.w700),
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(split.amount),
                    style: paletteText(c.text, 16, FontWeight.w800),
                  ),
                ],
              ),
            ),
          if (expense.photoUrl != null) ...[
            const SizedBox(height: 28),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.network(expense.photoUrl!, fit: BoxFit.cover),
            ),
          ],
        ],
      ),
    );
  }
}
