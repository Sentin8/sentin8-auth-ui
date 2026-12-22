// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Sentin8:AuthUI
// SPDX-License-Identifier: Apache-2.0

// Sentin8 Auth UI - Design system theme.
// Implements the design system defined in design/sentin8-design-system.md.
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web/web.dart' as web;
import 'api.dart';
import 'branding_provider.dart';

/// Resolves a tenant `fontFamily` branding string (e.g. "Inter", "Lato", or a
/// CSS-style "Inter, sans-serif") to a [TextTheme] with that Google Font
/// applied to every style. Returns `null` when [fontFamily] is empty, so the
/// caller can fall back to the default Material text theme.
///
/// The branding field may carry a CSS font-stack like `"Inter, sans-serif"`;
/// only the first token is used as the Google Font family name. When the name
/// isn't in the google_fonts catalog (or network fetching is blocked, e.g.
/// e2e), the font name is preserved on each [TextStyle.fontFamily] so a
/// preloaded web `@font-face` can still resolve it.
TextTheme? sentin8TextThemeForFont(String fontFamily, TextTheme base) {
  // Strip CSS fallbacks ("Inter, sans-serif" → "Inter") and surrounding quotes.
  final family = fontFamily
      .split(',')
      .first
      .trim()
      .replaceAll("'", '')
      .replaceAll('"', '');
  if (family.isEmpty) return null;
  try {
    return GoogleFonts.getTextTheme(family, base);
  } catch (_) {
    // Unknown font family - fall back to the system font but still set the
    // fontFamily hint so a web @font-face can pick it up if preloaded.
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(fontFamily: family),
      displayMedium: base.displayMedium?.copyWith(fontFamily: family),
      displaySmall: base.displaySmall?.copyWith(fontFamily: family),
      headlineLarge: base.headlineLarge?.copyWith(fontFamily: family),
      headlineMedium: base.headlineMedium?.copyWith(fontFamily: family),
      headlineSmall: base.headlineSmall?.copyWith(fontFamily: family),
      titleLarge: base.titleLarge?.copyWith(fontFamily: family),
      titleMedium: base.titleMedium?.copyWith(fontFamily: family),
      titleSmall: base.titleSmall?.copyWith(fontFamily: family),
      bodyLarge: base.bodyLarge?.copyWith(fontFamily: family),
      bodyMedium: base.bodyMedium?.copyWith(fontFamily: family),
      bodySmall: base.bodySmall?.copyWith(fontFamily: family),
      labelLarge: base.labelLarge?.copyWith(fontFamily: family),
      labelMedium: base.labelMedium?.copyWith(fontFamily: family),
      labelSmall: base.labelSmall?.copyWith(fontFamily: family),
    );
  }
}

/// Sentin8 color palette.
class Sentin8Colors {
  static const obsidianBlack = Color(0xFF0A0A0A);
  static const carbonBlack = Color(0xFF111111);
  static const matteGraphite = Color(0xFF1C1C1C);
  static const royalGold = Color(0xFFD4AF37);
  static const softGold = Color(0xFFE6C878);
  static const successGold = Color(0xFFC6A667);
  static const warningAmber = Color(0xFFFFB84D);
  static const errorCrimson = Color(0xFFD64545);
  static const infoSoftGold = Color(0xFFE8D9A8);
  static const textPrimary = Color(0xFFF0F0F0);
  static const textSecondary = Color(0xFFA0A0A0);
  static const textMuted = Color(0xFF6E6E6E);
  static const glassFill = Color(0x0FFFFFFF);
  static const glassBorder = Color(0x1AFFFFFF);

  // Light theme colors
  static const lightSurface = Color(0xFFF5F5F5);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightInputFill = Color(0xFFE8E8E8);
  static const lightBorder = Color(0xFFD0D0D0);
  static const lightTextPrimary = Color(0xFF1A1A1A);
  static const lightTextSecondary = Color(0xFF555555);
  static const lightTextMuted = Color(0xFF888888);
}

/// Sentin8 typography.
/// Uses Quicksand (via Google Fonts) to match the Dash app and the
/// Sentin8 brand wordmark.
class Sentin8Text {
  static TextStyle get h1 => GoogleFonts.quicksand(
      fontSize: 32, fontWeight: FontWeight.w600,
      color: Sentin8Colors.textPrimary, height: 1.2);
  static TextStyle get h2 => GoogleFonts.quicksand(
      fontSize: 24, fontWeight: FontWeight.w600,
      color: Sentin8Colors.textPrimary, height: 1.3);
  static TextStyle get h3 => GoogleFonts.quicksand(
      fontSize: 20, fontWeight: FontWeight.w500,
      color: Sentin8Colors.textPrimary, height: 1.4);
  static TextStyle get body => GoogleFonts.quicksand(
      fontSize: 15, fontWeight: FontWeight.w400,
      color: Sentin8Colors.textPrimary, height: 1.5);
  static TextStyle get bodySecondary => GoogleFonts.quicksand(
      fontSize: 15, fontWeight: FontWeight.w400,
      color: Sentin8Colors.textSecondary, height: 1.5);
  static TextStyle get caption => GoogleFonts.quicksand(
      fontSize: 12, fontWeight: FontWeight.w400,
      color: Sentin8Colors.textMuted, height: 1.4);
  static TextStyle get label => GoogleFonts.quicksand(
      fontSize: 12, fontWeight: FontWeight.w500,
      color: Sentin8Colors.textSecondary, height: 1.2);

  // Light theme variants
  static TextStyle get h1Light => GoogleFonts.quicksand(
      fontSize: 32, fontWeight: FontWeight.w600,
      color: Sentin8Colors.lightTextPrimary, height: 1.2);
  static TextStyle get h2Light => GoogleFonts.quicksand(
      fontSize: 24, fontWeight: FontWeight.w600,
      color: Sentin8Colors.lightTextPrimary, height: 1.3);
  static TextStyle get h3Light => GoogleFonts.quicksand(
      fontSize: 20, fontWeight: FontWeight.w500,
      color: Sentin8Colors.lightTextPrimary, height: 1.4);
  static TextStyle get bodyLight => GoogleFonts.quicksand(
      fontSize: 15, fontWeight: FontWeight.w400,
      color: Sentin8Colors.lightTextPrimary, height: 1.5);
  static TextStyle get bodySecondaryLight => GoogleFonts.quicksand(
      fontSize: 15, fontWeight: FontWeight.w400,
      color: Sentin8Colors.lightTextSecondary, height: 1.5);
  static TextStyle get captionLight => GoogleFonts.quicksand(
      fontSize: 12, fontWeight: FontWeight.w400,
      color: Sentin8Colors.lightTextMuted, height: 1.4);
  static TextStyle get labelLight => GoogleFonts.quicksand(
      fontSize: 12, fontWeight: FontWeight.w500,
      color: Sentin8Colors.lightTextSecondary, height: 1.2);
}

/// Sentin8 spacing (4px grid).
class Sentin8Spacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

/// Sentin8 border radii.
class Sentin8Radii {
  static const small = 4.0;
  static const medium = 8.0;
  static const large = 12.0;
  static const xl = 16.0;
}

/// Builds the Sentin8 dark theme.
/// When [primary]/[accent] are provided, they override the default gold
/// colors for buttons, focused borders, and other accent points.
ThemeData sentin8Theme({Color? primary, Color? accent}) {
  final p = primary ?? Sentin8Colors.royalGold;
  final a = accent ?? Sentin8Colors.softGold;
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p,
      brightness: Brightness.dark,
    ).copyWith(
      surface: Sentin8Colors.obsidianBlack,
      primary: p,
      onPrimary: Sentin8Colors.obsidianBlack,
      secondary: a,
      error: Sentin8Colors.errorCrimson,
    ),
    scaffoldBackgroundColor: Sentin8Colors.obsidianBlack,
    cardColor: Sentin8Colors.carbonBlack,
    dividerColor: Sentin8Colors.glassBorder,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Sentin8Colors.matteGraphite,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: const BorderSide(color: Sentin8Colors.glassBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: const BorderSide(color: Sentin8Colors.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: BorderSide(color: p, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: const BorderSide(color: Sentin8Colors.errorCrimson),
      ),
      labelStyle: GoogleFonts.quicksand(color: Sentin8Colors.textMuted),
      hintStyle: GoogleFonts.quicksand(color: Sentin8Colors.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p,
        foregroundColor: Sentin8Colors.obsidianBlack,
        minimumSize: const Size(double.infinity, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Sentin8Radii.medium)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p,
        side: BorderSide(color: p),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Sentin8Radii.medium)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: a),
    ),
    textTheme: GoogleFonts.quicksandTextTheme(
      ThemeData(brightness: Brightness.dark).textTheme,
    ),
  );
}

/// Builds the Sentin8 light theme (used when branding themeMode is 'light').
/// When [primary]/[accent] are provided, they override the default gold.
ThemeData sentin8LightTheme({Color? primary, Color? accent}) {
  final p = primary ?? Sentin8Colors.royalGold;
  final a = accent ?? Sentin8Colors.softGold;
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p,
      brightness: Brightness.light,
    ).copyWith(
      surface: Sentin8Colors.lightSurface,
      primary: p,
      onPrimary: Sentin8Colors.obsidianBlack,
      secondary: a,
      error: Sentin8Colors.errorCrimson,
    ),
    scaffoldBackgroundColor: Sentin8Colors.lightSurface,
    cardColor: Sentin8Colors.lightCard,
    dividerColor: Sentin8Colors.lightBorder,
    textTheme: GoogleFonts.quicksandTextTheme(
      ThemeData(brightness: Brightness.light).textTheme,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Sentin8Colors.lightInputFill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: const BorderSide(color: Sentin8Colors.lightBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: const BorderSide(color: Sentin8Colors.lightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: BorderSide(color: p, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        borderSide: const BorderSide(color: Sentin8Colors.errorCrimson),
      ),
      labelStyle: GoogleFonts.quicksand(color: Sentin8Colors.lightTextMuted),
      hintStyle: GoogleFonts.quicksand(color: Sentin8Colors.lightTextMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p,
        foregroundColor: Sentin8Colors.obsidianBlack,
        minimumSize: const Size(double.infinity, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Sentin8Radii.medium)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p,
        side: BorderSide(color: p),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Sentin8Radii.medium)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p),
    ),
  );
}

/// Returns the appropriate theme based on branding themeMode and colors.
/// Defaults to dark theme with Sentin8 gold if no branding.
/// When branding provides primaryColor/accentColor, those are used
/// for buttons, focused borders, and other accent points.
/// When branding provides fontFamily, a Google Font text theme is applied.
ThemeData sentin8ThemeForBranding(Branding branding) {
  final primary = branding.hasPrimaryColor
      ? branding.primaryColorValue
      : Sentin8Colors.royalGold;
  final accent = branding.hasAccentColor
      ? branding.accentColorValue
      : Sentin8Colors.softGold;
  final base = branding.isLightTheme
      ? sentin8LightTheme(primary: primary, accent: accent)
      : sentin8Theme(primary: primary, accent: accent);
  if (!branding.hasFontFamily) return base;
  // A tenant that serves its own face has already registered it with the
  // engine (BrandingFontScope + FontLoader), so the family is applied
  // directly. Going through google_fonts here would try to download a face
  // the platform CSP forbids and that the tenant never asked Google for.
  if (branding.hasFontUrl) {
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: branding.fontFamily.trim()),
    );
  }
  final themed = sentin8TextThemeForFont(branding.fontFamily, base.textTheme);
  return themed == null ? base : base.copyWith(textTheme: themed);
}

/// Loads the tenant's brand typeface and makes it available to the theme.
///
/// The face is fetched from `/v1/branding/font` - same origin, so the platform
/// CSP (`font-src 'self'`) admits it and the browser never talks to the
/// tenant's own host. The served family name is the tenant's `fontFamily`
/// branding value, so the compiled styles resolve to it without knowing where
/// the bytes came from.
///
/// Fails soft in every direction: no `font_url`, an unreachable fetch, or an
/// undecodable file all leave the compiled face in place and the UI renders.
class BrandingFontScope extends StatefulWidget {
  /// The tenant branding to apply (read from [BrandingProvider]).
  final Branding branding;

  /// The app subtree that should see the loaded face.
  final Widget child;

  const BrandingFontScope({
    super.key,
    required this.branding,
    required this.child,
  });

  @override
  State<BrandingFontScope> createState() => _BrandingFontScopeState();
}

class _BrandingFontScopeState extends State<BrandingFontScope> {
  /// The URL the loaded bytes came from, so a branding change re-fetches and
  /// a rebuild with identical branding does not.
  String? _loadedFrom;

  /// True once the face for [_loadedFrom] is registered with the engine.
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant BrandingFontScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.branding.fontUrl != widget.branding.fontUrl) _load();
  }

  Future<void> _load() async {
    final url = widget.branding.fontUrl.trim();
    final family = widget.branding.fontFamily.trim();

    // Nothing to load, or nothing to name it: keep the compiled face. Clearing
    // either field takes effect without a reload.
    if (url.isEmpty || family.isEmpty) {
      setState(() {
        _loadedFrom = null;
        _ready = false;
      });
      return;
    }

    try {
      final response = await web.window.fetch(
        '/v1/branding/font'.toJS,
        web.RequestInit(method: 'GET', credentials: 'include'),
      ).toDart;
      if (response.status != 200) return;
      final buffer = (await response.arrayBuffer().toDart).toDart;
      final bytes = buffer.asUint8List();
      if (bytes.isEmpty) return;

      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();

      if (!mounted) return;
      setState(() {
        _loadedFrom = url;
        _ready = true;
      });
    } catch (_) {
      // Graceful degradation: an unloadable font never blocks sign-in.
    }
  }

  @override
  Widget build(BuildContext context) {
    // The theme is rebuilt with the tenant family only once the bytes are
    // registered, so no glyph is ever requested for a face the engine does not
    // hold (a missing face would render in the fallback and never repaint).
    final effective = _ready && _loadedFrom == widget.branding.fontUrl.trim()
        ? widget.branding
        : widget.branding.copyWith(fontFamily: '');
    return _BrandedTheme(
      branding: effective,
      child: widget.child,
    );
  }
}

/// Rebuilds the app's theme from the given branding.
class _BrandedTheme extends StatelessWidget {
  final Branding branding;
  final Widget child;

  const _BrandedTheme({required this.branding, required this.child});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: sentin8ThemeForBranding(branding),
      child: child,
    );
  }
}

/// Returns the appropriate h1 style based on the current theme brightness.
TextStyle h1For(BuildContext context) => _branded(context, Sentin8Text.h1Light, Sentin8Text.h1);

/// Returns the appropriate h2 style based on the current theme brightness.
TextStyle h2For(BuildContext context) => _branded(context, Sentin8Text.h2Light, Sentin8Text.h2);

/// Returns the appropriate h3 style based on the current theme brightness.
TextStyle h3For(BuildContext context) => _branded(context, Sentin8Text.h3Light, Sentin8Text.h3);

/// Returns the appropriate body style based on the current theme brightness.
TextStyle bodyFor(BuildContext context) => _branded(context, Sentin8Text.bodyLight, Sentin8Text.body);

/// Returns the appropriate body-secondary style based on the current theme brightness.
TextStyle bodySecondaryFor(BuildContext context) =>
    _branded(context, Sentin8Text.bodySecondaryLight, Sentin8Text.bodySecondary);

/// Returns the appropriate caption style based on the current theme brightness.
TextStyle captionFor(BuildContext context) =>
    _branded(context, Sentin8Text.captionLight, Sentin8Text.caption);

/// Returns the appropriate label style based on the current theme brightness.
TextStyle labelFor(BuildContext context) => _branded(context, Sentin8Text.labelLight, Sentin8Text.label);

/// Apply the tenant font to a palette style.
///
/// The compiled styles hardcode Quicksand; the tenant `fontFamily` reaches them
/// through the [ThemeData] `textTheme` that [sentin8ThemeForBranding] builds.
/// Picking the family off the theme (rather than re-reading branding) keeps the
/// helpers pure and testable, and means a tenant font applies to every page -
/// not only the ones that call `Theme.of(context).textTheme` directly.
/// A theme that carries no explicit family (the compiled default) leaves the
/// style's own family untouched, so Quicksand remains the fallback.
TextStyle _branded(BuildContext context, TextStyle light, TextStyle dark) {
  final isLight = Theme.of(context).brightness == Brightness.light;
  final base = isLight ? light : dark;
  final family = Theme.of(context).textTheme.bodyMedium?.fontFamily;
  // google_fonts registers the compiled brand font as `Quicksand_regular`
  // (and the fallback text theme may report `Quicksand`); both mean "no
  // tenant font", so the palette style is returned untouched.
  if (family == null || family.startsWith('Quicksand')) return base;
  return base.copyWith(fontFamily: family);
}

/// Returns the appropriate text color based on the current theme brightness.
Color textPrimaryFor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.light
      ? Sentin8Colors.lightTextPrimary
      : Sentin8Colors.textPrimary;
}

/// Returns the appropriate text-muted icon color based on the current theme brightness.
Color iconMutedFor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.light
      ? Sentin8Colors.lightTextMuted
      : Sentin8Colors.textMuted;
}

/// Glass panel - the primary surface element for auth forms.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final double? maxWidth;

  const GlassPanel(
      {super.key,
      required this.child,
      this.padding,
      this.margin,
      this.maxWidth});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Center(
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth ?? 480),
        margin: margin ?? const EdgeInsets.all(Sentin8Spacing.lg),
        padding: padding ?? const EdgeInsets.all(Sentin8Spacing.xl),
        decoration: BoxDecoration(
          color: isLight ? Sentin8Colors.lightCard : Sentin8Colors.carbonBlack,
          borderRadius: BorderRadius.circular(Sentin8Radii.xl),
          border: Border.all(
              color:
                  isLight ? Sentin8Colors.lightBorder : Sentin8Colors.glassBorder),
          boxShadow: [
            BoxShadow(
              color:
                  isLight ? const Color(0x20000000) : const Color(0x80000000),
              blurRadius: 32,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// Sentin8 logo widget.
///
/// Renders the Sentin8 lockup using the SVG assets in assets/logos/.
/// For a small [size] (e.g. <= 32) only the mark is shown; for larger
/// sizes the long logo (mark + text) is shown horizontally.
///
/// Tenant resolution order, per current theme brightness:
/// - light theme: [logoIconUrlLight] -> [logoUrlLight], then the dark pair;
/// - dark theme: [logoIconUrl] -> [logoUrl].
/// Falling back to the bundled SVG when nothing is configured. The light
/// variant exists because a dark wordmark disappears on a light card.
class Sentin8Logo extends StatelessWidget {
  final double size;
  final String? logoUrl;
  final String? logoIconUrl;
  final String? logoUrlLight;
  final String? logoIconUrlLight;

  const Sentin8Logo({
    super.key,
    this.size = 32,
    this.logoUrl,
    this.logoIconUrl,
    this.logoUrlLight,
    this.logoIconUrlLight,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    // Light theme prefers its own assets, falling through to the dark pair.
    final icon = isLight
        ? (logoIconUrlLight ?? logoIconUrl)
        : logoIconUrl;
    final logo = isLight ? (logoUrlLight ?? logoUrl) : logoUrl;
    // Prefer the logo icon (small mark) when available.
    if (icon != null && icon.isNotEmpty) {
      return _networkImage(icon, fallback: logo);
    }
    // Fall back to full logo URL if provided.
    if (logo != null && logo.isNotEmpty) {
      return _networkImage(logo, fallback: null);
    }
    return _defaultLogo(size);
  }

  /// Render a network image, using SvgPicture.network for SVG URLs
  /// (Skia/CanvasKit can't decode SVGs via Image.network) and
  /// Image.network for raster formats (PNG, JPG, etc.).
  Widget _networkImage(String url, {String? fallback}) {
    final isSvg = url.toLowerCase().endsWith('.svg');
    if (isSvg) {
      return SvgPicture.network(
        url,
        height: size,
        placeholderBuilder: (context) => SizedBox(
          height: size,
          width: size,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorBuilder: (context, error, stackTrace) {
          if (fallback != null && fallback.isNotEmpty) {
            return _networkImage(fallback);
          }
          return _defaultLogo(size);
        },
      );
    }
    return Image.network(
      url,
      height: size,
      errorBuilder: (context, error, stackTrace) {
        if (fallback != null && fallback.isNotEmpty) {
          return _networkImage(fallback);
        }
        return _defaultLogo(size);
      },
    );
  }

  Widget _defaultLogo(double size) {
    final showText = size >= 40;
    if (showText) {
      return SvgPicture.asset(
        'assets/logos/sentin8-long-logo-gold.svg',
        height: size,
      );
    }
    return SvgPicture.asset(
      'assets/logos/sentin8-logo-icon.svg',
      height: size,
    );
  }
}

/// Injects the tenant `customCss` into the hosted document.
///
/// The CSS lands in a single same-origin `<style id="sentin8-tenant-css">`
/// element (created on first use, replaced on change) so tenant rules reach
/// the Flutter host document - scrollbars, focus rings, preloaded `@font-face`
/// declarations - without a network dependency. The browser's CSP still
/// applies: an `@import` or off-origin `url()` a tenant writes is governed by
/// the same policy as the rest of the document (see `DESIGN.md` §5).
///
/// Writes nothing when [css] is empty, and removes a previously injected
/// element so clearing the tenant field takes effect without a reload.
class TenantCssInjector extends StatefulWidget {
  /// The tenant custom-CSS string (may be empty).
  final String css;

  const TenantCssInjector({super.key, required this.css});

  @override
  State<TenantCssInjector> createState() => _TenantCssInjectorState();
}

class _TenantCssInjectorState extends State<TenantCssInjector> {
  static const _elementId = 'sentin8-tenant-css';

  @override
  void initState() {
    super.initState();
    _apply();
  }

  @override
  void didUpdateWidget(covariant TenantCssInjector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.css != widget.css) _apply();
  }

  void _apply() {
    final existing = web.document.getElementById(_elementId);
    if (widget.css.trim().isEmpty) {
      existing?.remove();
      return;
    }
    final style = (existing as web.HTMLStyleElement?) ??
        (web.document.createElement('style') as web.HTMLStyleElement);
    style.id = _elementId;
    style.textContent = widget.css;
    if (existing == null) {
      web.document.head?.append(style);
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// The REQUESTING client's identity strip (RFC 7591 §2.1 - CONFFIX-1):
/// the sign-in page displays the OAuth client's `logo_uri`, display
/// name, and its `policy_uri`/`tos_uri` links so the End-User sees
/// WHICH client they are authenticating to. Links open in a new tab;
/// absent members render nothing.
class ClientIdentityStrip extends StatelessWidget {
  /// The client's DCR display metadata (from /v1/auth/client/display).
  final ClientDisplay display;

  /// Optional label replacing [ClientDisplay.clientName] - the sign-in page
  /// passes the app's host (from the authorize request's `redirect_uri`) so
  /// the End-User sees the app address, not the DCR's generated
  /// `app-instance-<uuid>` name.
  final String label;

  const ClientIdentityStrip({super.key, required this.display, this.label = ''});

  void _open(String url) {
    web.window.open(url, '_blank');
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    if (display.logoUri.isNotEmpty) {
      children.add(ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.network(
          display.logoUri,
          width: 28,
          height: 28,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const SizedBox.shrink();
          },
        ),
      ));
    }
    final name = label.isNotEmpty ? label : display.clientName;
    if (name.isNotEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Text(
          name,
          style: GoogleFonts.quicksand(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: textPrimaryFor(context),
          ),
        ),
      ));
    }
    if (display.policyUri.isNotEmpty) {
      children.add(_link(context, 'Policy', display.policyUri));
    }
    if (display.tosUri.isNotEmpty) {
      children.add(_link(context, 'Terms', display.tosUri));
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: children,
    );
  }

  Widget _link(BuildContext context, String label, String url) {
    return TextButton(
      onPressed: () => _open(url),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: GoogleFonts.quicksand(fontSize: 12),
      ),
    );
  }
}

/// Hosted-UI footer - the legal links ("Privacy Policy" and
/// "Terms of Service") above the "Powered by Sentin8" lockup.///
/// The link URLs are tenant branding (`privacy_url` / `terms_url`) with
/// the platform defaults (sentin8.dev legal pages) when the tenant set
/// none - the footer always shows both links. Links open in a new tab
/// so a legal read never aborts an in-progress sign-in flow.
class AuthUiFooter extends StatelessWidget {
  /// Platform privacy-policy URL used when the tenant set none.
  static const String defaultPrivacyUrl = 'https://sentin8.dev/privacy';

  /// Platform terms-of-service URL used when the tenant set none.
  static const String defaultTermsUrl = 'https://sentin8.dev/terms';

  const AuthUiFooter({super.key});

  void _open(String url) {
    web.window.open(url, '_blank');
  }

  @override
  Widget build(BuildContext context) {
    final branding = BrandingProvider.of(context);
    final privacyUrl =
        branding.hasPrivacyUrl ? branding.privacyUrl : defaultPrivacyUrl;
    final termsUrl =
        branding.hasTermsUrl ? branding.termsUrl : defaultTermsUrl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => _open(privacyUrl),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Privacy Policy',
                style: GoogleFonts.quicksand(fontSize: 12),
              ),
            ),
            Text(
              '·',
              style: GoogleFonts.quicksand(fontSize: 12),
            ),
            TextButton(
              onPressed: () => _open(termsUrl),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Terms of Service',
                style: GoogleFonts.quicksand(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const PoweredBySentin8(),
      ],
    );
  }
}

/// "Powered by" footer - shows the Sentin8 icon + "Sentin8" wordmark.
/// Used at the bottom of sign-in and sign-up forms (nested inside
/// [AuthUiFooter], below the legal links).
class PoweredBySentin8 extends StatelessWidget {
  const PoweredBySentin8({super.key});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final textColor =
        isLight ? Sentin8Colors.lightTextMuted : Sentin8Colors.textMuted;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Powered by ',
          style: GoogleFonts.quicksand(
            fontSize: 12,
            color: textColor,
          ),
        ),
        SvgPicture.asset(
          'assets/logos/sentin8-logo-icon.svg',
          height: 20,
        ),
        const SizedBox(width: 6),
        Text(
          'Sentin8',
          style: GoogleFonts.quicksand(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Sentin8Colors.royalGold,
          ),
        ),
      ],
    );
  }
}

/// Error banner widget.
class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onDismiss;

  const ErrorBanner({super.key, required this.message, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: Sentin8Spacing.md, vertical: Sentin8Spacing.sm),
      decoration: BoxDecoration(
        color: const Color(0x26D64545),
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        border: Border.all(color: const Color(0x66D64545)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: Sentin8Colors.errorCrimson, size: 20),
          const SizedBox(width: Sentin8Spacing.sm),
          Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: Sentin8Colors.errorCrimson, fontSize: 14))),
          if (onDismiss != null)
            IconButton(
                icon: const Icon(Icons.close,
                    size: 18, color: Sentin8Colors.textMuted),
                onPressed: onDismiss),
        ],
      ),
    );
  }
}

/// Success banner widget.
class SuccessBanner extends StatelessWidget {
  final String message;
  const SuccessBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: Sentin8Spacing.md, vertical: Sentin8Spacing.sm),
      decoration: BoxDecoration(
        color: const Color(0x26C6A667),
        borderRadius: BorderRadius.circular(Sentin8Radii.medium),
        border: Border.all(color: const Color(0x66C6A667)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline,
              color: Sentin8Colors.successGold, size: 20),
          const SizedBox(width: Sentin8Spacing.sm),
          Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: Sentin8Colors.successGold, fontSize: 14))),
        ],
      ),
    );
  }
}

/// Loading spinner with optional label.
class LoadingSpinner extends StatelessWidget {
  final String? label;
  const LoadingSpinner({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
            height: 24,
            width: 24,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Sentin8Colors.royalGold)),
        if (label != null) ...[
          const SizedBox(height: Sentin8Spacing.md),
          Text(label!, style: Sentin8Text.bodySecondary),
        ],
      ],
    );
  }
}
