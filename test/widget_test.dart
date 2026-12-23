// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Sentin8:AuthUI
// SPDX-License-Identifier: Apache-2.0

// Smoke test for the Sentin8 Auth Hosted UI Sign In page.
//
// The app is web-coupled (`package:web` / `dart:js_interop` throughout
// `lib/`), so these run on the chrome platform - `make test-flutter`
// passes `--platform chrome` with `CHROME_EXECUTABLE` (see Makefile).
//
// The full app shell (`AuthApp`) fetches branding from the Auth server in
// `BrandingScope.initState`; that network call has no server under the test
// harness, so the stable smoke target is the bare page under an explicit
// `BrandingProvider` (same harness as `visual_regression_test.dart`).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:sentin8_auth_ui/main.dart';
import 'package:sentin8_auth_ui/branding_provider.dart';
import 'package:sentin8_auth_ui/theme.dart';
import 'package:sentin8_auth_ui/api.dart';
import 'package:sentin8_auth_ui/pages/sign_in_page.dart';
import 'package:sentin8_auth_ui/pages/sign_up_page.dart';

void main() {
  // Theme styles resolve Quicksand via google_fonts at first use; without
  // this the fetch goes to fonts.gstatic.com under the test harness and
  // every pump throws uncaught async errors.
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('ClientDisplay parses the signup policy (absent = allowed)', () {
    expect(ClientDisplay.fromJson(const {}).allowSignup, isTrue);
    expect(
      ClientDisplay.fromJson(const {'allow_signup': false}).allowSignup,
      isFalse,
    );
    expect(
      ClientDisplay.fromJson(const {'allow_signup': true}).allowSignup,
      isTrue,
    );
  });

  testWidgets('Sign In page offers Sign up when no client policy is known', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: sentin8Theme(),
        home: BrandingProvider(
          branding: const Branding(),
          child: const SignInPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign up'), findsOneWidget);
  });

  testWidgets('Sign Up page shows the form when no client policy is known', (
    WidgetTester tester,
  ) async {
    // Phone-shaped surface: the sign-up card is taller than the default
    // 800x600 harness viewport.
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: sentin8Theme(),
        home: BrandingProvider(
          branding: const Branding(),
          child: const SignUpPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign-up is not available'), findsNothing);
  });

  testWidgets('Sign In page renders its heading and inputs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: sentin8Theme(),
        home: BrandingProvider(
          branding: const Branding(),
          child: const SignInPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('AuthApp type exists and is constructible', (tester) async {
    // The app shell itself requires a live Auth server (branding fetch)  - 
    // verified in the e2e suite. Here we pin the public entry type.
    const AuthApp();
    expect(true, isTrue);
  });

  testWidgets('Sign In panel is vertically centred in the viewport', (
    WidgetTester tester,
  ) async {
    // A phone-height viewport: the form is much shorter than the screen, so
    // the panel must sit in the middle, not anchor to the top. The scroll view
    // gives its child unbounded height unless that child has a floor of the
    // viewport height, and a centring Column with no free space collapses to
    // the top.
    tester.view.physicalSize = const Size(420 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: sentin8Theme(),
        home: BrandingProvider(
          branding: const Branding(),
          child: const SignInPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final panel = find.byType(GlassPanel);
    expect(panel, findsOneWidget);

    final viewportCentreY =
        tester.view.physicalSize.height / tester.view.devicePixelRatio / 2;
    final panelCentreY = tester.getCenter(panel).dy;
    // The card is centred in the viewport; the footer is pinned to the bottom
    // and does not take part in that centring.
    expect(
      (panelCentreY - viewportCentreY).abs(),
      lessThan(4),
      reason:
          'the sign-in panel must sit in the vertical middle of the viewport '
          '(panel y=$panelCentreY, viewport centre y=$viewportCentreY)',
    );
  });

  testWidgets('Sign In strip shows the app host, not the instance id', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: sentin8Theme(),
        home: BrandingProvider(
          branding: const Branding(),
          child: const SignInPage(
            redirectUri: 'https://bff.app.demo.loon8.com/auth/callback',
            clientId: 'some-client-id',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('app.demo.loon8.com'), findsOneWidget);
    expect(find.textContaining('app-instance-'), findsNothing);
  });

  testWidgets('Sign In footer sits directly under the dialog, not at the page bottom', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: sentin8Theme(),
        home: BrandingProvider(
          branding: const Branding(),
          child: const SignInPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final panel = tester.getRect(find.byType(GlassPanel));
    // The visible footer is the last AuthUiFooter in the tree (the hidden
    // mirror copy for centring sits above the dialog).
    final footers = find.byType(AuthUiFooter);
    expect(footers, findsWidgets);
    final footer = tester.getRect(footers.last);
    final viewportHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;

    expect(
      footer.top - panel.bottom,
      lessThan(32),
      reason: 'the footer must sit directly under the dialog',
    );
    expect(
      viewportHeight - footer.bottom,
      greaterThan(100),
      reason: 'the footer must not be pinned to the bottom of the page',
    );
  });
}