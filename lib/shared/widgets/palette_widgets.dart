import '../../core/services/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/kirisiyo_palette.dart';
import 'motion.dart';

/// Yeni tasarımın metin stili (Manrope, hizalı rakamlar).
TextStyle paletteText(
  Color color,
  double size, [
  FontWeight weight = FontWeight.w500,
  double spacing = 0,
]) => TextStyle(
  fontFamily: 'Manrope',
  color: color,
  fontSize: size,
  fontWeight: weight,
  letterSpacing: spacing,
  height: 1.3,
  fontFeatures: const [FontFeature.tabularFigures()],
);

/// Yükleniyor göstergesi.
class PaletteLoading extends StatelessWidget {
  const PaletteLoading({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: CircularProgressIndicator.adaptive(
      backgroundColor: KirisiyoPalette.of(context).textSecondary,
    ),
  );
}

/// Boş durum ve hata mesajı; açık ve koyu görünümde okunur.
class PaletteMessage extends StatelessWidget {
  const PaletteMessage({
    super.key,
    required this.title,
    required this.description,
    this.onRetry,
    this.art,
  });

  final String title;
  final String description;
  final VoidCallback? onRetry;

  /// Başlığın üstünde duran isteğe bağlı çizim.
  final Widget? art;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Center(
      child: Padding(
        // Alttaki cam çubuk varsa ortalama onun üstünde kalan alana göre.
        padding: EdgeInsets.fromLTRB(
          32,
          32,
          32,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (art != null) ...[art!, const SizedBox(height: 24)],
            Text(
              title,
              textAlign: TextAlign.center,
              style: paletteText(c.text, 20, FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: paletteText(c.textSecondary, 14),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: onRetry,
                child: Text(
                  tr('Tekrar dene', 'Try again'),
                  style: paletteText(c.green, 15, FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Açık/koyu görünüme uyan sayfa iskeleti: geri düğmesi ve büyük başlık.
class PaletteScaffold extends StatelessWidget {
  const PaletteScaffold({
    super.key,
    required this.body,
    this.showAppBar = true,
    this.bottom,
    this.leading,
  });

  final Widget? leading;

  final Widget body;
  final bool showAppBar;

  /// Ekranın altına sabitlenen ana eylem.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final overlay =
        c.brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        backgroundColor: c.canvas,
        appBar:
            showAppBar
                ? AppBar(
                  leading: leading,
                  backgroundColor: c.canvas,
                  foregroundColor: c.text,
                  iconTheme: IconThemeData(color: c.text),
                  surfaceTintColor: Colors.transparent,
                  systemOverlayStyle: overlay,
                )
                : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: body),
                  if (bottom != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: bottom,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Büyük sayfa başlığı ve isteğe bağlı açıklama.
class PaletteTitle extends StatelessWidget {
  const PaletteTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: paletteText(c.text, 34, FontWeight.w800, -1)),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: paletteText(c.textSecondary, 15)),
        ],
      ],
    );
  }
}

/// Hap biçimli düğme; [filled] ana eylem içindir.
class PaletteButton extends StatelessWidget {
  const PaletteButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final enabled = onPressed != null && !loading;
    final color =
        !enabled && !loading
            ? c.textSecondary
            : filled
            ? c.onGreen
            : c.text;
    final child =
        loading
            ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            )
            : Text(label, style: paletteText(color, 16, FontWeight.w800));

    final button = FilledButton(
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        backgroundColor: filled ? c.green : Colors.transparent,
        disabledBackgroundColor: c.muted,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        side: filled ? null : BorderSide(color: c.line, width: 1.5),
      ),
      child: child,
    );
    return PressScale(enabled: enabled, child: button);
  }
}

/// Dolgulu metin alanı.
class PaletteField extends StatelessWidget {
  const PaletteField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.focusNode,
    this.capitalization = TextCapitalization.none,
    this.textInputAction,
    this.maxLength,
    this.validator,
    this.onSubmitted,
  });

  final String label;
  final String? hint;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final TextCapitalization capitalization;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      textCapitalization: capitalization,
      textInputAction: textInputAction,
      maxLength: maxLength,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      autocorrect: false,
      cursorColor: c.green,
      style: paletteText(c.text, 16, FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        labelStyle: paletteText(c.textSecondary, 15),
        floatingLabelStyle: paletteText(c.textSecondary, 15),
        hintStyle: paletteText(c.textSecondary, 15),
        errorStyle: paletteText(c.red, 13),
        filled: true,
        fillColor: c.muted,
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(c.green, 2),
        errorBorder: border(c.red),
        focusedErrorBorder: border(c.red, 2),
      ),
    );
  }
}

/// Kırışıyo logosu (mürekkep zemin, limon ₺).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = KirisiyoPalette.of(context);
    final radius = BorderRadius.circular(size * .224);
    return Container(
      width: size,
      height: size,
      // Koyu zeminde logonun kenarı kaybolmasın.
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: c.line),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/logo/kirisiyo_icon.png',
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
