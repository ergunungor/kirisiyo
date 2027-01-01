import '../../../core/utils/share_invite.dart';
import '../../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/router.dart';
import '../../../app/kirisiyo_palette.dart';
import '../../../shared/widgets/palette_widgets.dart';
import '../../../shared/widgets/privacy_link.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../providers/room_provider.dart';

/// Oda oluşturma ekranı.
///
/// Developer 2 (Room Management) bu ekranı yönetir.
///
/// Adımlar:
///   1. Oda adı girişi
///   2. Katılımcı isimleri girişi
///   3. Oda kodu üretme ve paylaşım
class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roomNameController = TextEditingController();
  final _memberNameController = TextEditingController();
  final _memberNameFocusNode = FocusNode();
  String _currency = AppConstants.defaultCurrency;

  @override
  void initState() {
    super.initState();
    // Ana ekrandan yeniden gelindiğinde önceki "oda hazır" görünümü kalmasın.
    context.read<RoomProvider>().startNewRoom();
  }

  @override
  void dispose() {
    _roomNameController.dispose();
    _memberNameController.dispose();
    _memberNameFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final provider = context.watch<RoomProvider>();

    if (provider.status == RoomStatus.success &&
        provider.generatedRoomCode != null) {
      return _buildSuccessView(context, provider.generatedRoomCode!);
    }

    final count = provider.pendingMemberNames.length;
    return PaletteScaffold(
      bottom: PaletteButton(
        label: tr('Oda oluştur', 'Create room'),
        loading: provider.isLoading,
        onPressed: () => _createRoom(context, provider),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            PaletteTitle(tr('Yeni oda', 'New room')),
            const SizedBox(height: 16),
            PaletteField(
              label: tr('Oda adı', 'Room name'),
              hint: tr('Örn: Yaz tatili', 'e.g. Summer trip'),
              controller: _roomNameController,
              maxLength: AppConstants.roomNameMaxLength,
              capitalization: TextCapitalization.sentences,
              validator:
                  (value) =>
                      value == null || value.trim().isEmpty
                          ? tr('Oda adı boş bırakılamaz.', 'Enter a room name.')
                          : null,
            ),
            const SizedBox(height: 24),
            Text(
              tr('Para birimi', 'Currency'),
              style: paletteText(c.text, 20, FontWeight.w800, -.3),
            ),
            const SizedBox(height: 12),
            Material(
              color: c.muted,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _pickCurrency,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${currencyName(_currency)} ($_currency)',
                          style: paletteText(c.text, 16, FontWeight.w700),
                        ),
                      ),
                      Icon(Icons.expand_more_rounded, color: c.textSecondary),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'Oda kurulunca değiştirilemez.',
                'Can\'t be changed later.',
              ),
              style: paletteText(c.textSecondary, 13),
            ),
            const SizedBox(height: 28),
            Text(
              count == 0 ? tr('Kimler var?', 'Who\'s in?') : peopleCount(count),
              style: paletteText(c.text, 20, FontWeight.w800, -.3),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PaletteField(
                    label: tr('Kişi adı', 'Name'),
                    controller: _memberNameController,
                    focusNode: _memberNameFocusNode,
                    capitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addMember(context, provider),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () => _addMember(context, provider),
                  tooltip: tr('Kişi ekle', 'Add person'),
                  style: IconButton.styleFrom(
                    backgroundColor: c.green,
                    fixedSize: const Size(54, 54),
                  ),
                  icon: Icon(KirisiyoIcons.plus, color: c.onGreen),
                ),
              ],
            ),
            for (final (index, name) in provider.pendingMemberNames.indexed)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: c.muted,
                      child: Text(
                        name.characters.first.toUpperCase(),
                        style: paletteText(c.text, 15, FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: paletteText(c.text, 16, FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: () => provider.removeMemberName(index),
                      tooltip: tr('$name kişisini çıkar', 'Remove $name'),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            const PrivacyLink(),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context, String code) {
    final c = KirisiyoPalette.of(context);
    return PaletteScaffold(
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PaletteButton(
            label: tr('Odaya git', 'Go to room'),
            onPressed: () => context.go(AppRoutes.selectMemberPath(code)),
          ),
          const SizedBox(height: 10),
          PaletteButton(
            label: tr('Davet linki gönder', 'Send invite link'),
            filled: false,
            onPressed: () => shareInvite(context, code),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          PaletteTitle(
            tr('Oda hazır', 'Room is ready'),
            subtitle: tr('Arkadaşların bu kodla katılabilir.', 'Friends can join with this code.'),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(28),
              boxShadow: c.shadow,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SelectableText(
                code,
                style: paletteText(c.text, 36, FontWeight.w800, 4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCurrency() async {
    FocusScope.of(context).unfocus();
    final c = KirisiyoPalette.of(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: c.card,
      builder:
          (sheet) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: .7,
            maxChildSize: .95,
            builder:
                (_, controller) => ListView(
                  controller: controller,
                  children: [
                    for (final code in AppConstants.currencies.keys)
                      ListTile(
                        selected: code == _currency,
                        title: Text(
                          currencyName(code),
                          style: paletteText(c.text, 16, FontWeight.w700),
                        ),
                        subtitle: Text(
                          code,
                          style: paletteText(c.textSecondary, 13),
                        ),
                        trailing:
                            code == _currency
                                ? Icon(Icons.check_rounded, color: c.text)
                                : null,
                        onTap: () => Navigator.pop(sheet, code),
                      ),
                  ],
                ),
          ),
    );
    if (picked != null && mounted) setState(() => _currency = picked);
  }

  void _addMember(BuildContext context, RoomProvider provider) {
    final name = _memberNameController.text.trim();
    if (name.isEmpty) return;

    final countBefore = provider.pendingMemberNames.length;
    provider.addMemberName(name);

    if (provider.pendingMemberNames.length == countBefore) {
      // Eklenmedi (isim boş, tekrarlı veya limit dolu)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? tr('Bu isim eklenemedi.', 'Couldn\'t add this name.'),
          ),
        ),
      );
    } else {
      _memberNameController.clear();
    }
    _memberNameFocusNode.requestFocus();
}

  Future<void> _createRoom(BuildContext context, RoomProvider provider) async {
    if (!_formKey.currentState!.validate()) return;
    if (provider.pendingMemberNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: Duration(seconds: 2),
          content: Text(tr('En az bir katılımcı ekleyin.', 'Add at least one person.')),
        ),
      );
      return;
    }

    await provider.createRoom(
      name: _roomNameController.text.trim(),
      memberNames: provider.pendingMemberNames,
      currency: _currency,
    );

    if (provider.hasError && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(provider.errorMessage ?? AppConstants.errorGeneric),
        ),
      );
    }
  }
}
