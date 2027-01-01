import '../../../core/services/app_settings.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../app/kirisiyo_palette.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../../shared/widgets/motion.dart';
import '../../room/models/room_model.dart';
import '../../room/providers/room_provider.dart';
import '../models/expense_model.dart';
import '../providers/expense_provider.dart';

/// Harcama ekleme ekranı: tutar, başlık, ödeyen, tarih, emoji ve bölüşüm.
class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key, required this.roomCode});

  final String roomCode;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String? _selectedEmoji;
  String? _paidByMemberId;
  SplitType _splitType = SplitType.equal;
  final Set<String> _selectedMemberIds = {};
  final Map<String, String> _customTexts = {};

  double get _amount => _parse(_amountController.text);

  static double _parse(String text) =>
      double.tryParse(text.replaceAll(',', '.')) ?? 0;

  /// Kaydedilecek paylar. Eşit bölüşümde tutar kaydetme anında bölünür;
  /// artan kuruşlar ilk kişilere dağıtılır.
  Map<String, double> _shares() {
    final ids = _selectedMemberIds.toList();
    if (_splitType == SplitType.custom) {
      return {for (final id in ids) id: _parse(_customTexts[id] ?? '')};
    }
    if (ids.isEmpty) return {};
    final cents = (_amount * 100).round();
    final base = cents ~/ ids.length;
    final extra = cents % ids.length;
    return {
      for (var i = 0; i < ids.length; i++)
        ids[i]: (base + (i < extra ? 1 : 0)) / 100,
    };
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final members =
        context.watch<RoomProvider>().currentRoom?.members ??
        const <MemberModel>[];
    final provider = context.watch<ExpenseProvider>();
    final section = paletteText(c.text, 20, FontWeight.w800, -.3);
    final allSelected =
        members.isNotEmpty && _selectedMemberIds.length == members.length;
    final shares = _shares();

    // Başlık çubuğu kaydırılmaz: aşağı çekince pencere kapanır.
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: c.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Yeni harcama', 'New expense'),
                      style: paletteText(c.text, 22, FontWeight.w800, -.3),
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.pop(),
                    tooltip: tr('Kapat', 'Close'),
                    icon: Icon(Icons.close_rounded, color: c.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        // Klavye açıkken Kaydet klavyenin üstünde kalır.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: PaletteButton(
              label: tr('Kaydet', 'Save'),
              loading: provider.isLoading,
              onPressed: _save,
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _amountController,
                autofocus: true,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                cursorColor: c.green,
                style: paletteText(c.text, 52, FontWeight.w800, -1.5),
                onChanged: (_) => setState(() {}),
                validator:
                    (v) =>
                        _parse(v ?? '') <= 0
                            ? tr(
                              'Geçerli bir tutar gir.',
                              'Enter a valid amount.',
                            )
                            : null,
                decoration: InputDecoration(
                  hintText: '${CurrencyFormatter.symbol}0',
                  hintStyle: paletteText(
                    c.textSecondary,
                    52,
                    FontWeight.w800,
                    -1.5,
                  ),
                  errorStyle: paletteText(c.red, 13),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
              ),
              Text(
                currencyName(CurrencyFormatter.code),
                textAlign: TextAlign.center,
                style: paletteText(c.textSecondary, 13),
              ),
              const SizedBox(height: 20),
              PaletteField(
                label: tr('Ne için?', 'What for?'),
                hint: tr('Örn: Akşam yemeği', 'e.g. Dinner'),
                controller: _titleController,
                maxLength: AppConstants.expenseTitleMaxLength,
                capitalization: TextCapitalization.sentences,
                validator:
                    (v) =>
                        v == null || v.trim().isEmpty
                            ? tr('Başlık boş bırakılamaz.', 'Enter a title.')
                            : null,
              ),
              const SizedBox(height: 12),
              _Row(
                label: tr('Tarih', 'Date'),
                value: DateFormatter.formatLong(_selectedDate),
                onTap: _pickDate,
              ),
              _Row(
                label: 'Emoji',
                value: _selectedEmoji ?? tr('Seç', 'Choose'),
                onTap: _pickEmoji,
              ),
              const SizedBox(height: 28),
              Text(tr('Kim ödedi?', 'Who paid?'), style: section),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final member in members)
                    _Pill(
                      label: member.name,
                      selected: _paidByMemberId == member.id,
                      onTap: () => setState(() => _paidByMemberId = member.id),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Kimler bölüşüyor?', 'Split between'),
                      style: section,
                    ),
                  ),
                  TextButton(
                    onPressed:
                        () => setState(() {
                          if (allSelected) {
                            _selectedMemberIds.clear();
                          } else {
                            _selectedMemberIds.addAll(members.map((m) => m.id));
                          }
                        }),
                    child: Text(
                      allSelected
                          ? tr('Temizle', 'Clear')
                          : tr('Herkes', 'Everyone'),
                      style: paletteText(c.green, 14, FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _Pill(
                    label: tr('Eşit', 'Equal'),
                    selected: _splitType == SplitType.equal,
                    onTap: () => setState(() => _splitType = SplitType.equal),
                  ),
                  _Pill(
                    label: tr('Özel tutar', 'Custom'),
                    selected: _splitType == SplitType.custom,
                    onTap: () => setState(() => _splitType = SplitType.custom),
                  ),
                ],
              ),
              for (final member in members)
                _SplitRow(
                  key: ValueKey(member.id),
                  member: member,
                  selected: _selectedMemberIds.contains(member.id),
                  share:
                      _splitType == SplitType.equal ? shares[member.id] : null,
                  initialText: _customTexts[member.id],
                  onToggle:
                      () => setState(() {
                        if (!_selectedMemberIds.remove(member.id)) {
                          _selectedMemberIds.add(member.id);
                        }
                      }),
                  onAmount:
                      _splitType == SplitType.custom
                          ? (value) => _customTexts[member.id] = value
                          : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final c = KirisiyoPalette.of(context);
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: Locale(AppSettings.instance.language),
      builder:
          (context, child) => Theme(
            data: ThemeData(
              fontFamily: 'Manrope',
              colorScheme: ColorScheme.fromSeed(
                seedColor: c.green,
                brightness: c.brightness,
              ).copyWith(
                primary: c.green,
                onPrimary: c.onGreen,
                surface: c.card,
                onSurface: c.text,
              ),
            ),
            child: child!,
          ),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  void _pickEmoji() {
    FocusScope.of(context).unfocus();
    final c = KirisiyoPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.canvas,
      builder:
          (sheet) => SafeArea(
            child: SizedBox(
              height: 300,
              child: EmojiPicker(
                config: Config(
                  emojiViewConfig: EmojiViewConfig(backgroundColor: c.canvas),
                  categoryViewConfig: CategoryViewConfig(
                    backgroundColor: c.canvas,
                    indicatorColor: c.green,
                    iconColorSelected: c.green,
                  ),
                  bottomActionBarConfig: const BottomActionBarConfig(
                    enabled: false,
                  ),
                ),
                onEmojiSelected: (category, emoji) {
                  setState(() => _selectedEmoji = emoji.emoji);
                  Navigator.of(sheet).pop();
                },
              ),
            ),
          ),
    );
  }

  void _warn(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_paidByMemberId == null) {
      return _warn(tr('Kimin ödediğini seç.', 'Choose who paid.'));
    }
    if (_selectedMemberIds.isEmpty) {
      return _warn(tr('En az bir kişi seç.', 'Choose at least one person.'));
    }

    final shares = _shares();
    final sum = shares.values.fold(0.0, (a, b) => a + b);
    if ((_amount - sum).abs() > 0.009) {
      return _warn(
        tr(
          'Paylar (${CurrencyFormatter.format(sum)}) tutara '
              '(${CurrencyFormatter.format(_amount)}) eşit değil.',
          'Shares (${CurrencyFormatter.format(sum)}) don\'t add up to '
              '${CurrencyFormatter.format(_amount)}.',
        ),
      );
    }

    final roomId = context.read<RoomProvider>().currentRoom?.id;
    if (roomId == null) return;

    final provider = context.read<ExpenseProvider>();
    final expenseId = const Uuid().v4();
    await provider.createExpense(
      ExpenseModel(
        id: expenseId,
        roomId: roomId,
        title: _titleController.text.trim(),
        amount: _amount,
        paidByMemberId: _paidByMemberId!,
        date: _selectedDate,
        createdAt: DateTime.now(),
        emoji: _selectedEmoji,
        splitType: _splitType,
        splits: [
          for (final entry in shares.entries)
            ExpenseSplitModel(
              id: const Uuid().v4(),
              expenseId: expenseId,
              memberId: entry.key,
              amount: entry.value,
            ),
        ],
      ),
    );

    if (!mounted) return;
    if (provider.hasError) {
      _warn(provider.errorMessage ?? AppConstants.errorGeneric);
    } else {
      context.pop();
    }
  }
}

/// "Etiket … değer" satırı.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: paletteText(c.textSecondary, 15)),
            ),
            Text(value, style: paletteText(c.text, 16, FontWeight.w700)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Seçilebilir hap.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: PressScale(
        child: Material(
          color: selected ? c.green : c.muted,
          shape: const StadiumBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              child: Text(
                label,
                style: paletteText(
                  selected ? c.onGreen : c.text,
                  15,
                  FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bölüşen kişi: eşit bölüşümde payı, özel bölüşümde tutar alanını gösterir.
class _SplitRow extends StatelessWidget {
  const _SplitRow({
    super.key,
    required this.member,
    required this.selected,
    required this.onToggle,
    this.share,
    this.initialText,
    this.onAmount,
  });

  final MemberModel member;
  final bool selected;
  final VoidCallback onToggle;
  final double? share;
  final String? initialText;
  final ValueChanged<String>? onAmount;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return InkWell(
      onTap: onToggle,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? c.green : c.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                member.name,
                style: paletteText(c.text, 16, FontWeight.w700),
              ),
            ),
            if (selected && onAmount != null)
              SizedBox(
                width: 110,
                child: TextFormField(
                  initialValue: initialText,
                  onChanged: onAmount,
                  textAlign: TextAlign.end,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  cursorColor: c.green,
                  style: paletteText(c.text, 16, FontWeight.w700),
                  decoration: InputDecoration(
                    hintText: '${CurrencyFormatter.symbol}0',
                    hintStyle: paletteText(c.textSecondary, 16),
                    isDense: true,
                    filled: true,
                    fillColor: c.muted,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              )
            else if (selected && share != null && share! > 0)
              Text(
                CurrencyFormatter.format(share!),
                style: paletteText(c.textSecondary, 15),
              ),
          ],
        ),
      ),
    );
  }
}
