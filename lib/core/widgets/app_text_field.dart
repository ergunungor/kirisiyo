import '../utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_colors.dart';
import '../../app/app_spacing.dart';
import '../../app/app_text_styles.dart';

/// Kırışıyo uygulama metin alanı.
///
/// Material 3 InputDecoration ile özelleştirilmiş metin girişi.
/// Developer 1 (Frontend Lead) bu widget'ı yönetir.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.focusNode,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool enabled;
  final bool autofocus;
  final int? maxLines;
  final int? maxLength;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      enabled: enabled,
      autofocus: autofocus,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: textCapitalization,
      style: AppTextStyles.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon:
            prefixIcon != null
                ? Icon(prefixIcon, color: AppColors.textSecondary)
                : null,
        suffixIcon: suffixIcon,
        counterText: '',
      ),
    );
  }
}

/// Büyük numaral metin alanı (miktar girişi için).
class AppAmountTextField extends StatelessWidget {
  const AppAmountTextField({
    super.key,
    required this.controller,
    this.validator,
    this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      textAlign: TextAlign.center,
      style: AppTextStyles.amountLarge,
      decoration: InputDecoration(
        hintText: '0,00',
        hintStyle: AppTextStyles.amountLarge.copyWith(
          color: AppColors.textDisabled,
        ),
        prefixText: '${CurrencyFormatter.symbol} ',
        prefixStyle: AppTextStyles.amountLarge.copyWith(
          color: AppColors.textSecondary,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      ),
    );
  }
}

/// Oda kodu metin alanı.
class AppRoomCodeTextField extends StatefulWidget {
  const AppRoomCodeTextField({
    super.key,
    required this.controller,
    this.validator,
    this.onChanged,
    this.autofocus = true,
    this.length = 8,
  });

  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final int length;

  @override
  State<AppRoomCodeTextField> createState() => _AppRoomCodeTextFieldState();
}

/// Oda kodu girişi: kod uzunluğu kadar hücre.
/// Görünmez bir TextField klavyeyi ve yapıştırmayı yönetir.
class _AppRoomCodeTextFieldState extends State<AppRoomCodeTextField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _focus.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return FormField<String>(
      validator: (_) => widget.validator?.call(widget.controller.text),
      autovalidateMode: AutovalidateMode.disabled,
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focus.requestFocus,
              child: SizedBox(
                height: 56,
                child: Stack(
                  children: [
                    Row(
                      children: List.generate(widget.length, (i) {
                        final isCurrent = _focus.hasFocus && i == text.length;
                        final char = i < text.length ? text[i] : '';
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: i == 0 ? 0 : AppSpacing.xs + 2,
                            ),
                            child: _CodeCell(char: char, isCurrent: isCurrent),
                          ),
                        );
                      }),
                    ),
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0,
                        child: TextField(
                          controller: widget.controller,
                          focusNode: _focus,
                          autofocus: widget.autofocus,
                          maxLength: widget.length,
                          keyboardType: TextInputType.visiblePassword,
                          textCapitalization: TextCapitalization.characters,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[A-Za-z0-9]'),
                            ),
                            TextInputFormatter.withFunction(
                              (old, v) => v.copyWith(
                                text: v.text.toUpperCase(),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            // Yazmaya başlayınca eski hata mesajını temizle
                            if (state.hasError) state.reset();
                            widget.onChanged?.call(v);
                          },
                          decoration: const InputDecoration(
                            counterText: '',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  state.errorText!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.debtRed,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CodeCell extends StatelessWidget {
  const _CodeCell({required this.char, required this.isCurrent});

  final String char;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(
          color: isCurrent ? AppColors.primary : AppColors.divider,
          width: isCurrent ? 1.5 : 1,
        ),
      ),
      alignment: Alignment.center,
      child: isCurrent
          ? Container(width: 1.5, height: 22, color: AppColors.primary)
          : Text(
              char,
              style: const TextStyle(
                fontFamily: 'Menlo',
                fontFamilyFallback: ['Courier New', 'monospace'],
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
    );
  }
}
