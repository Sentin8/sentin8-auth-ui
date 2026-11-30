// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Sentin8:AuthUI
// SPDX-License-Identifier: Apache-2.0

// Sentin8 Auth UI - MFA verification page (TOTP input).
//
// Presents a 6-digit code input for TOTP-based MFA verification.
// Calls POST /v1/mfa/verify with the code and the pending session
// token id; on success the pending session is ACTIVATED (the
// set-cookie in the response completes the sign-in).
import 'package:web/web.dart' as web;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../branding_provider.dart';
import '../api.dart';

class MfaPage extends StatefulWidget {
  /// The `pending_token_id` from the sign-in response (the server's
  /// `needs_mfa` contract): the challenge capability whose consumption
  /// ACTIVATES the session. Never a session id - a pending MFA session
  /// authenticates nothing (MFA-SYNC, DESIGN §3).
  final String? pendingTokenId;
  final String? redirectUri;

  const MfaPage({super.key, this.pendingTokenId, this.redirectUri});

  @override
  State<MfaPage> createState() => _MfaPageState();
}

class _MfaPageState extends State<MfaPage> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    if (_code.length != 6) {
      setState(() => _error = 'Please enter all 6 digits');
      return;
    }

    setState(() { _isLoading = true; _error = null; });

    try {
      final api = AuthApi(baseUrl: web.window.location.origin);
      await api.verifyMfa(_code, pendingTokenId: widget.pendingTokenId);

      // Success - redirect
      if (widget.redirectUri != null && widget.redirectUri!.isNotEmpty) {
        web.window.location.href = widget.redirectUri!;
      } else {
        web.window.location.href = '/';
      }
    } on AuthApiException catch (e) {
      setState(() => _error = e.statusCode == 401 ? 'Invalid code. Please try again.' : e.message);
      // Clear inputs
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
    } catch (e) {
      setState(() => _error = 'Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    // Auto-submit when all 6 digits are entered
    if (_code.length == 6 && !_isLoading) {
      _verify();
    }
  }

  @override
  Widget build(BuildContext context) {
    final branding = BrandingProvider.of(context);
    return Scaffold(
      body: GlassPanel(
        maxWidth: 440,
        padding: const EdgeInsets.all(Sentin8Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Sentin8Logo(
                size: 36,
                logoUrl: branding.logoUrl,
                logoIconUrl: branding.logoIconUrl,
                logoUrlLight: branding.logoUrlLight,
                logoIconUrlLight: branding.logoIconUrlLight),
            const SizedBox(height: Sentin8Spacing.lg),
            Text('Two-Factor Authentication', style: h2For(context), textAlign: TextAlign.center),
            const SizedBox(height: Sentin8Spacing.sm),
            Text('Enter the 6-digit code from your authenticator app.', style: bodySecondaryFor(context), textAlign: TextAlign.center),
            const SizedBox(height: Sentin8Spacing.xl),
            if (_error != null) ...[
              ErrorBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
              const SizedBox(height: Sentin8Spacing.md),
            ],
            // 6-digit code input
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(6, (i) {
                return SizedBox(
                  width: 48,
                  child: RawKeyboardListener(
                    focusNode: _focusNodes[i],
                    child: TextField(
                      controller: _controllers[i],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: textPrimaryFor(context)),
                      decoration: const InputDecoration(counterText: '', contentPadding: EdgeInsets.symmetric(vertical: 16)),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) => _onChanged(i, v),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: Sentin8Spacing.xl),
            FilledButton(
              onPressed: _isLoading ? null : _verify,
              child: _isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Sentin8Colors.obsidianBlack))
                  : const Text('Verify'),
            ),
            const SizedBox(height: Sentin8Spacing.lg),
            TextButton(onPressed: () => web.window.location.href = '/sign-in', child: const Text('Back to sign in')),
          ],
        ),
      ),
    );
  }
}