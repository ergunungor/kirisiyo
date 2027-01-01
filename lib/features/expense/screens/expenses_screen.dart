import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_spacing.dart';
import '../../../app/kirisiyo_palette.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../../shared/widgets/motion.dart';
import '../../../app/router.dart';
import '../../../core/utils/formatters.dart';
import '../models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../../../shared/widgets/illustrations.dart';
import '../../room/providers/room_provider.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({
    super.key,
    required this.roomCode,
    this.embedded = false,
  });

  final String roomCode;

  /// true ise (RoomDetailScreen'de sekme olarak gömülüyken) kendi
  /// Scaffold/AppBar'ını göstermez — dıştaki appbar'la çakışmasın diye.
  final bool embedded;
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final roomId = context.read<RoomProvider>().currentRoom?.id;
      if (roomId != null) {
        context.read<ExpenseProvider>().loadExpenses(roomId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: Consumer<ExpenseProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const PaletteLoading();
            }

            if (provider.hasError) {
              return PaletteMessage(
                title: tr('Harcamalar yüklenemedi', 'Couldn\'t load expenses'),
                description: provider.errorMessage ?? '',
                onRetry: () {
                  final roomId = context.read<RoomProvider>().currentRoom?.id;
                  if (roomId != null) {
                    provider.loadExpenses(roomId);
                  }
                },
              );
            }

            if (provider.expenses.isEmpty) {
              return PaletteMessage(
                art: const IllustrationView(Illustration.receipt),
                title: tr('Henüz harcama yok', 'No expenses yet'),
                description: tr(
                  'İlk harcamayı alttaki + ile ekle.',
                  'Add the first one with the + below.',
                ),
              );
            }

            final total = provider.expenses.fold<double>(
              0,
              (sum, e) => sum + e.amount,
            );

            return FadeIn(
              child: ListView.builder(
                padding: EdgeInsets.only(
                  top: 8,
                  bottom: MediaQuery.paddingOf(context).bottom + 16,
                ),
                itemCount: provider.expenses.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Harcamalar', 'Expenses'),
                            style: paletteText(c.text, 34, FontWeight.w800, -1),
                          ),
                          Text(
                            tr(
                              'Toplam ${CurrencyFormatter.format(total)}',
                              'Total ${CurrencyFormatter.format(total)}',
                            ),
                            style: paletteText(c.textSecondary, 15),
                          ),
                        ],
                      ),
                    );
                  }

                  final expense = provider.expenses[index - 1];
                  return Dismissible(
                    key: Key(expense.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: c.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        tr('Sil', 'Delete'),
                        style: paletteText(c.canvas, 15, FontWeight.w800),
                      ),
                    ),
                    confirmDismiss: (direction) async {
                      // Sekmeler de kaydırılarak değişiyor; yanlışlıkla silinmesin.
                      final sure = await showDialog<bool>(
                        context: context,
                        builder:
                            (dialog) => AlertDialog(
                              backgroundColor: c.card,
                              title: Text(
                                tr('Harcama silinsin mi?', 'Delete expense?'),
                                style: TextStyle(color: c.text),
                              ),
                              content: Text(
                                expense.title,
                                style: TextStyle(color: c.textSecondary),
                              ),
                              actions: [
                                TextButton(
                                  onPressed:
                                      () => Navigator.of(dialog).pop(false),
                                  child: Text(tr('Vazgeç', 'Cancel')),
                                ),
                                TextButton(
                                  onPressed:
                                      () => Navigator.of(dialog).pop(true),
                                  child: Text(
                                    tr('Sil', 'Delete'),
                                    style: TextStyle(color: c.red),
                                  ),
                                ),
                              ],
                            ),
                      );
                      if (sure != true || !context.mounted) return false;
                      try {
                        await context.read<ExpenseProvider>().deleteExpense(
                          expense.id,
                        );
                        return true;
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                tr('Silinemedi: $e', 'Couldn\'t delete: $e'),
                              ),
                            ),
                          );
                        }
                        return false;
                      }
                    },
                    child: _ExpenseRow(
                      expense: expense,
                      onTap:
                          () => context.push(
                            AppRoutes.expenseDetailsPath(
                              widget.roomCode,
                              expense.id,
                            ),
                          ),
                    ),
                  );
                },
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

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.expense, required this.onTap});

  final ExpenseModel expense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final payer =
        context
            .watch<RoomProvider>()
            .currentRoom
            ?.members
            .where((m) => m.id == expense.paidByMemberId)
            .firstOrNull;
    final emoji = expense.emoji;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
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
                child:
                    emoji == null || emoji.isEmpty
                        ? Icon(KirisiyoIcons.receipt, size: 22, color: c.text)
                        : Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: paletteText(c.text, 16, FontWeight.w700),
                    ),
                    Text(
                      tr(
                        '${payer?.name ?? 'Bilinmeyen'} ödedi · '
                            '${DateFormatter.formatSmart(expense.date)}',
                        '${payer?.name ?? 'Unknown'} paid · '
                            '${DateFormatter.formatSmart(expense.date)}',
                      ),
                      style: paletteText(c.textSecondary, 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.format(expense.amount),
                style: paletteText(c.text, 16, FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
