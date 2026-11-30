// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Sentin8:AuthUI
// SPDX-License-Identifier: Apache-2.0

// Visual regression tests for Auth UI pages - Story 1.2.14
//
// Tests that each page renders correctly with default branding and
// with custom org branding (primary color, accent color, organization
// name, logo URL, sign-in text).
//
// NOTE on package name: the pubspec package is `sentin8_auth_ui` (not
// `auth_ui`) - imports below must match. These tests run on the chrome
// platform (`flutter test --platform chrome`) because the app libs are
// web-coupled (`package:web` / `dart:js_interop`); `make test-flutter`
// handles this (see Makefile).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:sentin8_auth_ui/branding_provider.dart';
import 'package:sentin8_auth_ui/theme.dart';
import 'package:sentin8_auth_ui/api.dart';
import 'package:sentin8_auth_ui/pages/sign_in_page.dart';
import 'package:sentin8_auth_ui/pages/sign_up_page.dart';
import 'package:sentin8_auth_ui/pages/mfa_page.dart';
import 'package:sentin8_auth_ui/pages/forgot_password_page.dart';
import 'package:sentin8_auth_ui/pages/reset_password_page.dart';
import 'package:sentin8_auth_ui/pages/account_recovery_page.dart';

/// Pump a bare page under the given branding - the app shell
/// (`AuthApp`) touches `window.location` and fetches branding from the
/// Auth server, which does not exist under the test harness. Pages read
/// branding via `BrandingProvider.of(context)`, so a bare page + explicit
/// provider + theme is the stable render target for visual assertions.
Widget brandingHarness(Branding branding, {Widget? page}) {
  return MaterialApp(
    theme: sentin8ThemeForBranding(branding),
    home: BrandingProvider(
      branding: branding,
      child: page ?? const SignInPage(),
    ),
  );
}

void main() {
  // Theme styles resolve Quicksand via google_fonts at first use; without
  // this the fetch goes to fonts.gstatic.com under the test harness and
  // every pump throws uncaught async errors.
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Auth UI - Visual regression tests', () {
    testWidgets('Sign In page renders with default branding', (tester) async {
      await tester.pumpWidget(brandingHarness(const Branding()));
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsOneWidget);
    });

    testWidgets('Sign In page renders with org name', (tester) async {
      await tester.pumpWidget(
        brandingHarness(const Branding(organizationName: 'Acme Corp')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sign in to Acme Corp'), findsOneWidget);
    });

    testWidgets('Sign In page renders with signInText override', (
      tester,
    ) async {
      await tester.pumpWidget(
        brandingHarness(const Branding(signInText: 'Welcome back')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('Theme uses branding primary color', (tester) async {
      final branding = const Branding(primaryColor: '#FF0000');
      final theme = sentin8ThemeForBranding(branding);
      expect(theme.colorScheme.primary, const Color(0xFFFF0000));
    });

    testWidgets('Theme uses branding accent color', (tester) async {
      final branding = const Branding(accentColor: '#00FF00');
      final theme = sentin8ThemeForBranding(branding);
      expect(theme.colorScheme.secondary, const Color(0xFF00FF00));
    });

    testWidgets('Light theme selected when themeMode is light', (
      tester,
    ) async {
      final branding = const Branding(themeMode: 'light');
      final theme = sentin8ThemeForBranding(branding);
      expect(theme.brightness, Brightness.light);
    });

    testWidgets('Dark theme is the default (no themeMode)', (tester) async {
      final theme = sentin8ThemeForBranding(const Branding());
      expect(theme.brightness, Brightness.dark);
    });

    testWidgets('Dark theme selected when themeMode is dark', (tester) async {
      final branding = const Branding(themeMode: 'dark');
      final theme = sentin8ThemeForBranding(branding);
      expect(theme.brightness, Brightness.dark);
    });

    testWidgets('Branding hasLogo is true when logoUrl is set', (
      tester,
    ) async {
      const branding = Branding(logoUrl: 'https://example.com/logo.png');
      expect(branding.hasLogo, isTrue);
    });

    testWidgets('Branding hasLogoIcon is true when logoIconUrl is set', (
      tester,
    ) async {
      const branding = Branding(logoIconUrl: 'https://example.com/icon.png');
      expect(branding.hasLogoIcon, isTrue);
    });

    testWidgets('Branding primaryColorValue parses hex', (tester) async {
      const branding = Branding(primaryColor: '#FF0000');
      expect(branding.primaryColorValue, const Color(0xFFFF0000));
    });

    testWidgets('Branding falls back to gold when no primaryColor', (
      tester,
    ) async {
      const branding = Branding();
      expect(branding.primaryColorValue, const Color(0xFFD4AF37));
    });

    testWidgets('Branding carries the light-logo assets', (tester) async {
      const branding = Branding(
        logoUrl: 'https://example.com/logo-dark.svg',
        logoIconUrl: 'https://example.com/icon-dark.svg',
        logoUrlLight: 'https://example.com/logo-light.svg',
        logoIconUrlLight: 'https://example.com/icon-light.svg',
      );
      expect(branding.hasLogoLight, isTrue);
      expect(branding.hasLogoIconLight, isTrue);
      expect(branding.logoUrlLight, 'https://example.com/logo-light.svg');
      expect(branding.logoIconUrlLight, 'https://example.com/icon-light.svg');
    });

    testWidgets('Branding light-logo getters default to empty', (
      tester,
    ) async {
      const branding = Branding(logoUrl: 'https://example.com/logo.svg');
      expect(branding.hasLogoLight, isFalse);
      expect(branding.hasLogoIconLight, isFalse);
    });

    // ── BRAND-1: theme/text propagation across every page ──────────────

    group('Light + dark sweep (BRAND-1): every page renders under both modes',
        () {
      final pages = <String, Widget>{
        'sign-in': const SignInPage(),
        'sign-up': const SignUpPage(),
        'mfa': const MfaPage(),
        'forgot-password': const ForgotPasswordPage(),
        'reset-password': const ResetPasswordPage(),
        'account-recovery': const AccountRecoveryPage(),
      };
      for (final mode in ['light', 'dark']) {
        for (final entry in pages.entries) {
          testWidgets('${entry.key} renders in $mode theme', (tester) async {
            // Phone-shaped surface: the auth cards are 440px wide and some
            // pages are taller than the default 800x600 harness viewport.
            tester.view.physicalSize = const Size(1080, 1920);
            tester.view.devicePixelRatio = 2.0;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(
              brandingHarness(
                Branding(themeMode: mode, organizationName: 'Acme'),
                page: entry.value,
              ),
            );
            await tester.pumpAndSettle();
            // A build exception fails the pump; assert the mounted surface.
            expect(find.byType(Scaffold), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    });

    testWidgets('Tenant font reaches the text helpers through the theme', (
      tester,
    ) async {
      final branding = const Branding(fontFamily: 'Lato');
      late TextStyle bodyStyle;
      await tester.pumpWidget(
        MaterialApp(
          theme: sentin8ThemeForBranding(branding),
          home: BrandingProvider(
            branding: branding,
            child: Builder(
              builder: (context) {
                bodyStyle = bodyFor(context);
                return const Scaffold(body: SizedBox.shrink());
              },
            ),
          ),
        ),
      );
      // The helper resolves the family off the theme's textTheme, so the
      // tenant font applies to page copy that never reads the theme.
      expect(bodyStyle.fontFamily, contains('Lato'));
    });

    testWidgets('Empty fontFamily leaves the compiled family intact', (
      tester,
    ) async {
      late TextStyle bodyStyle;
      await tester.pumpWidget(
        MaterialApp(
          theme: sentin8ThemeForBranding(const Branding()),
          home: Builder(
            builder: (context) {
              bodyStyle = bodyFor(context);
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );
      // Quicksand (the compiled brand font) survives the empty-branding
      // path - the helper must not null it out. google_fonts registers the
      // family as `Quicksand_regular`, so assert the prefix.
      expect(bodyStyle.fontFamily, contains('Quicksand'));
    });

    testWidgets('Sentin8Logo accepts the light variants', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: sentin8ThemeForBranding(const Branding(themeMode: 'light')),
          home: const Scaffold(
            body: Sentin8Logo(
              size: 36,
              logoUrl: 'https://example.com/dark-logo.svg',
              logoUrlLight: 'https://example.com/light-logo.svg',
              logoIconUrl: 'https://example.com/dark-icon.svg',
              logoIconUrlLight: 'https://example.com/light-icon.svg',
            ),
          ),
        ),
      );
      // A network image never settles under the harness, so pump a bounded
      // frame rather than pumpAndSettle.
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Sentin8Logo), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    group('Identifier-first sign-in (IDFIRST-1)', () {
      testWidgets('Step 1 renders email field and Continue', (tester) async {
        await tester.pumpWidget(brandingHarness(const Branding()));
        await tester.pumpAndSettle();
        expect(find.text('Email'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
        // Step 2 elements are absent before the identify step.
        expect(find.text('Password'), findsNothing);
      });

      testWidgets('Identify DTO parses the wire shape', (tester) async {
        const res = IdentifyResponse(
          continuationToken: 'tok',
          methods: ['password', 'passkey'],
          mfaRequired: true,
        );
        expect(res.hasPasskey, isTrue);
        final parsed = IdentifyResponse.fromJson(const {
          'continuation_token': 't',
          'methods': ['passkey', 'password'],
          'mfa_required': false,
        });
        expect(parsed.hasPasskey, isTrue);
        expect(parsed.mfaRequired, isFalse);
        expect(parsed.continuationToken, 't');
      });

      testWidgets('Identify DTO defaults: password-only, no MFA',
          (tester) async {
        // The server always sends `methods`; a missing key degrades to
        // the password-only credential step (hasPasskey false).
        final parsed =
            IdentifyResponse.fromJson(const {'continuation_token': 't'});
        expect(parsed.methods, isEmpty);
        expect(parsed.hasPasskey, isFalse);
        expect(parsed.mfaRequired, isFalse);
      });
    });
  });
}