// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Sentin8:AuthUI
// SPDX-License-Identifier: Apache-2.0

// Branding provider - fetches merged org+env branding from the Auth
// server and exposes it to the Flutter UI.
//
// The Auth server resolves the tenant from TLS headers and queries
// sys_branding to return the merged branding. If no tenant is resolved
// (platform auth), empty branding is returned and the UI uses defaults.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Branding data for the current tenant.
class Branding {
  final String logoUrl;
  final String logoIconUrl;
  final String logoUrlLight;
  final String logoIconUrlLight;
  final String primaryColor;
  final String accentColor;
  final String fontFamily;
  /// The tenant's brand typeface file. Never loaded directly: the browser
  /// fetches it from `/v1/branding/font` (same origin, so the platform CSP
  /// `font-src 'self'` admits it).
  final String fontUrl;
  final String themeMode;
  final String customCss;
  final String signInText;
  final String organizationName;
  final String privacyUrl;
  final String termsUrl;

  const Branding({
    this.logoUrl = '',
    this.logoIconUrl = '',
    this.logoUrlLight = '',
    this.logoIconUrlLight = '',
    this.primaryColor = '',
    this.accentColor = '',
    this.fontFamily = '',
    this.fontUrl = '',
    this.themeMode = '',
    this.customCss = '',
    this.signInText = '',
    this.organizationName = '',
    this.privacyUrl = '',
    this.termsUrl = '',
  });

  bool get hasLogo => logoUrl.isNotEmpty;
  bool get hasLogoIcon => logoIconUrl.isNotEmpty;
  /// True when the tenant set a light-theme logo asset.
  bool get hasLogoLight => logoUrlLight.isNotEmpty;
  /// True when the tenant set a light-theme icon asset.
  bool get hasLogoIconLight => logoIconUrlLight.isNotEmpty;
  bool get hasPrimaryColor => primaryColor.isNotEmpty;
  bool get hasAccentColor => accentColor.isNotEmpty;
  bool get hasFontFamily => fontFamily.isNotEmpty;
  /// True when the tenant serves a brand typeface file.
  bool get hasFontUrl => fontUrl.isNotEmpty;
  bool get hasThemeMode => themeMode.isNotEmpty;
  bool get hasSignInText => signInText.isNotEmpty;
  bool get hasOrganizationName => organizationName.isNotEmpty;
  /// True when the tenant set a custom privacy-policy link.
  bool get hasPrivacyUrl => privacyUrl.isNotEmpty;
  /// True when the tenant set a custom terms-of-service link.
  bool get hasTermsUrl => termsUrl.isNotEmpty;
  bool get isLightTheme => themeMode == 'light';
  bool get isDarkTheme => themeMode == 'dark';

  /// A copy with selected fields replaced.
  ///
  /// The font scope clears the family while the face it names is still being
  /// registered with the engine, so the theme never asks for a family the
  /// engine does not hold yet.
  Branding copyWith({String? fontFamily}) => Branding(
        logoUrl: logoUrl,
        logoIconUrl: logoIconUrl,
        logoUrlLight: logoUrlLight,
        logoIconUrlLight: logoIconUrlLight,
        primaryColor: primaryColor,
        accentColor: accentColor,
        fontFamily: fontFamily ?? this.fontFamily,
        fontUrl: fontUrl,
        themeMode: themeMode,
        customCss: customCss,
        signInText: signInText,
        organizationName: organizationName,
        privacyUrl: privacyUrl,
        termsUrl: termsUrl,
      );

  /// Parse the primary color hex string to a Color, falling back to gold.
  Color get primaryColorValue => _parseColor(primaryColor);
  /// Parse the accent color hex string to a Color, falling back to light gold.
  Color get accentColorValue => _parseColor(accentColor);

  static Color _parseColor(String hex) {
    if (hex.isEmpty) return const Color(0xFFD4AF37); // Royal Gold default
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return const Color(0xFFD4AF37);
    }
  }
}

/// InheritedWidget that provides branding to descendant widgets.
class BrandingProvider extends InheritedWidget {
  final Branding branding;
  const BrandingProvider({
    super.key,
    required this.branding,
    required super.child,
  });

  static Branding of(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<BrandingProvider>();
    return w?.branding ?? const Branding();
  }

  @override
  bool updateShouldNotify(BrandingProvider oldWidget) =>
      branding.logoUrl != oldWidget.branding.logoUrl ||
      branding.logoIconUrl != oldWidget.branding.logoIconUrl ||
      branding.logoUrlLight != oldWidget.branding.logoUrlLight ||
      branding.logoIconUrlLight != oldWidget.branding.logoIconUrlLight ||
      branding.customCss != oldWidget.branding.customCss ||
      branding.primaryColor != oldWidget.branding.primaryColor ||
      branding.accentColor != oldWidget.branding.accentColor ||
      branding.fontFamily != oldWidget.branding.fontFamily ||
      branding.fontUrl != oldWidget.branding.fontUrl ||
      branding.themeMode != oldWidget.branding.themeMode ||
      branding.signInText != oldWidget.branding.signInText ||
      branding.organizationName != oldWidget.branding.organizationName ||
      branding.privacyUrl != oldWidget.branding.privacyUrl ||
      branding.termsUrl != oldWidget.branding.termsUrl;
}

/// Stateful wrapper that fetches branding on startup and provides it
/// to the child widget tree via [BrandingProvider].
class BrandingScope extends StatefulWidget {
  final Widget child;
  const BrandingScope({super.key, required this.child});

  @override
  State<BrandingScope> createState() => _BrandingScopeState();
}

class _BrandingScopeState extends State<BrandingScope> {
  Branding _branding = const Branding();

  @override
  void initState() {
    super.initState();
    _fetchBranding();
  }

  /// The `client_id` on the current URL, when present.
  ///
  /// The hosted UI is reached from an authorize redirect that carries the
  /// requesting client's `client_id`, so the branding fetch resolves the
  /// app scope for exactly the app being signed into. Absent (platform
  /// sign-in, direct deep link) the env merge answers.
  String _currentClientId() {
    final params = web.window.location.search;
    if (params.isEmpty) return '';
    return Uri.parse(params).queryParameters['client_id'] ?? '';
  }

  Future<void> _fetchBranding() async {
    try {
      final clientId = _currentClientId();
      final url = clientId.isEmpty
          ? '/v1/branding'
          : '/v1/branding?client_id=${Uri.encodeQueryComponent(clientId)}';
      final response = await web.window.fetch(
        url.toJS,
        web.RequestInit(method: 'GET', credentials: 'include'),
      ).toDart;
      if (response.status != 200) return;
      final raw = (await response.text().toDart).toDart;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _branding = Branding(
          logoUrl: data['logo_url'] as String? ?? '',
          logoIconUrl: data['logo_icon_url'] as String? ?? '',
          logoUrlLight: data['logo_url_light'] as String? ?? '',
          logoIconUrlLight: data['logo_icon_url_light'] as String? ?? '',
          primaryColor: data['primary_color'] as String? ?? '',
          accentColor: data['accent_color'] as String? ?? '',
          fontFamily: data['font_family'] as String? ?? '',
          fontUrl: data['font_url'] as String? ?? '',
          themeMode: data['theme_mode'] as String? ?? '',
          customCss: data['custom_css'] as String? ?? '',
          signInText: data['sign_in_text'] as String? ?? '',
          organizationName: data['organization_name'] as String? ?? '',
          privacyUrl: data['privacy_url'] as String? ?? '',
          termsUrl: data['terms_url'] as String? ?? '',
        );
      });
    } catch (_) {
      // Graceful degradation: keep the compiled defaults on any failure.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show the app immediately with default branding, then update when
    // the fetch completes. This avoids blocking the UI on branding.
    return BrandingProvider(
      branding: _branding,
      child: widget.child,
    );
  }
}