// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Sentin8:AuthUI
// SPDX-License-Identifier: Apache-2.0

// Sentin8 Auth UI - API client for Auth server endpoints.
//
// Calls the Auth Rust server's frontend API endpoints:
//   POST /v1/sign-in   - email/password authentication
//   POST /v1/sign-up   - customer registration
//   POST /v1/sign-out   - session termination
//   GET  /v1/session    - return current session from cookie
//   POST /v1/mfa/verify - MFA verification (TOTP)
//   POST /v1/password/reset-request - password reset request
//   POST /v1/password/reset-confirm - password reset confirmation
//   POST /v1/email/verify - email verification
//
// Every request carries an `x-sentin8-correlation-id` header so the
// downstream Rust `sentin8-middleware::correlation_id` middleware can
// correlate the request back to the originating Flutter action.
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'observability.dart';

/// Auth API client.
class AuthApi {
  final String baseUrl;
  final http.Client _client;

  /// CSRF token of the RESTORED session (from `GET /v1/session`) or of the
  /// session established by the most recent `signIn` - both feed the
  /// `X-Sentin8-CSRF` header on cookie-authenticated mutations
  /// (hardening §3.22.1, F17). It is a value DERIVED from the session
  /// token, never the session token itself. Bearer paths ignore it. Set by
  /// `getSession()` and by `signIn` (a fresh sign-in must arm the CSRF
  /// header for the immediately-following cookie-authenticated mutation,
  /// e.g. the CIBA assisted-login `complete` call).
  String? _restoredSessionToken;

  AuthApi({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  /// Standard JSON headers for every request. Includes the session-level
  /// correlation ID so Auth can stamp it on every downstream log line, and
  /// the CSRF header when a restored session's token id is known.
  Map<String, String> get _jsonHeaders => {
        'content-type': 'application/json',
        'accept': 'application/json',
        'x-sentin8-correlation-id': sessionCorrelationId,
        if (_restoredSessionToken != null && _restoredSessionToken!.isNotEmpty)
          'x-sentin8-csrf': _restoredSessionToken!,
      };

  /// GET headers (no content-type, but still correlation_id).
  Map<String, String> get _getHeaders => {
        'accept': 'application/json',
        'x-sentin8-correlation-id': sessionCorrelationId,
      };

  /// Record a request's latency and outcome.
  void _record(String method, String path, int status, int millis) {
    AuthUiMetrics().recordApiLatency(path, millis);
    AuthUiLogger.info(
      'HTTP $method $path → $status (${millis}ms)',
      metadata: {'method': method, 'path': path, 'status': status, 'latency_ms': millis},
    );
  }

  /// Record an error response (4xx/5xx) for metrics and alerting.
  void _recordError(String method, String path, int status, int millis) {
    AuthUiMetrics().recordApiError(path);
    authUiAlerts.recordApiError(path);
    AuthUiLogger.warn(
      'HTTP $method $path → $status (${millis}ms)',
      metadata: {'method': method, 'path': path, 'status': status, 'latency_ms': millis},
    );
  }

  /// Sign in with email and password.
  Future<SignInResponse> signIn(String email, String password) async {
    AuthUiMetrics().recordSignInAttempt();
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/sign-in'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email, 'password': password}),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/sign-in', res.statusCode, sw.elapsedMilliseconds);
      authUiAlerts.recordAuthFailure();
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Sign-in failed');
    }
    _record('POST', '/v1/sign-in', res.statusCode, sw.elapsedMilliseconds);
    final body = _decode(res);
    // Record the just-established session's DERIVED CSRF token so the
    // next cookie-authenticated mutation carries a valid `X-Sentin8-CSRF`
    // (SEC-2.4.4, hardening §3.22.1). Without this, the CIBA
    // assisted-login `complete` call made immediately after sign-in failed
    // 403. `token` is still the session credential for the OAuth
    // continuation; it is never sent as the CSRF header.
    final csrf = body['csrf_token'] as String?;
    if (csrf != null && csrf.isNotEmpty) {
      _restoredSessionToken = csrf;
    }
    AuthUiMetrics().recordSignInSuccess();
    return SignInResponse.fromJson(body);
  }

  /// Identify step email-only - returns the continuation
  /// token + the account's auth-method hints so the credential step can
  /// route (password / passkey / MFA expectation). Unknown emails answer
  /// the same shape (default hints) - the step differentiates nothing but
  /// the throttled hints.
  Future<IdentifyResponse> identify(String email) async {
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/sign-in/identify'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email}),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/sign-in/identify', res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Identification failed');
    }
    _record('POST', '/v1/sign-in/identify', res.statusCode, sw.elapsedMilliseconds);
    return IdentifyResponse.fromJson(_decode(res));
  }

  /// Passkey-first begin: the server answers the WebAuthn assertion
  /// options (challenge + allowCredentials) for the identified account.
  Future<Map<String, dynamic>> passkeySignInBegin(String continuationToken) async {
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/passkey/sign-in/begin'),
      headers: _jsonHeaders,
      body: jsonEncode({'continuation_token': continuationToken}),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/passkey/sign-in/begin', res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Passkey sign-in failed');
    }
    _record('POST', '/v1/passkey/sign-in/begin', res.statusCode, sw.elapsedMilliseconds);
    return _decode(res);
  }

  /// Passkey-first finish: submit the assertion - the server creates the
  /// session `active` and sets the session cookie on this response.
  Future<Map<String, dynamic>> passkeySignInFinish(Map<String, dynamic> assertion) async {
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/passkey/sign-in/finish'),
      headers: _jsonHeaders,
      body: jsonEncode(assertion),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/passkey/sign-in/finish', res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Passkey verification failed');
    }
    _record('POST', '/v1/passkey/sign-in/finish', res.statusCode, sw.elapsedMilliseconds);
    return _decode(res);
  }

  /// Sign up a new customer.
  ///
  /// [clientId] is the OAuth client the hosted UI is signing up for (the
  /// authorize request's `client_id`). The server enforces that client's
  /// signup policy; an employee-app client refuses the registration.
  Future<SignUpResponse> signUp(String email, String password,
      {String? firstName, String? lastName, String? clientId}) async {
    AuthUiMetrics().recordSignUpAttempt();
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/sign-up'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'email': email,
        'password': password,
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (clientId != null && clientId.isNotEmpty) 'client_id': clientId,
      }),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/sign-up', res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Sign-up failed');
    }
    _record('POST', '/v1/sign-up', res.statusCode, sw.elapsedMilliseconds);
    final body = _decode(res);
    AuthUiMetrics().recordSignUpSuccess();
    return SignUpResponse.fromJson(body);
  }

  /// Sign out - terminate the current session.
  Future<void> signOut() async {
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/sign-out'),
      headers: _jsonHeaders,
    );
    sw.stop();
    _record('POST', '/v1/sign-out', res.statusCode, sw.elapsedMilliseconds);
  }

  /// Get the current session from the cookie. Remembers the DERIVED CSRF
  /// token so later mutations can present the CSRF header (SEC-2.4.4,
  /// hardening §3.22.1).
  Future<SessionResponse?> getSession() async {
    final sw = Stopwatch()..start();
    final res = await _client.get(
      Uri.parse('$baseUrl/v1/session'),
      headers: _getHeaders,
    );
    sw.stop();
    _record('GET', '/v1/session', res.statusCode, sw.elapsedMilliseconds);
    if (res.statusCode == 401 || res.statusCode == 404) return null;
    final body = _decode(res);
    if (res.statusCode >= 400) return null;
    final session = SessionResponse.fromJson(body);
    if (session.csrfToken.isNotEmpty) {
      _restoredSessionToken = session.csrfToken;
    }
    return session;
  }

  /// Fetch the REQUESTING client's DCR display metadata (RFC 7591
  /// §2.1: `logo_uri` / `policy_uri` / `tos_uri` are "SHOULD be displayed
  /// to the End-User") - the sign-in page renders the client's identity
  /// (the suite's oidcc-registration-logo/policy/tos-uri
  /// modules). Absent members = not registered; the page renders nothing
  /// client-specific for an unknown client.
  Future<ClientDisplay?> getClientDisplay(String clientId) async {
    final sw = Stopwatch()..start();
    final res = await _client.get(
      Uri.parse(
          '$baseUrl/v1/auth/client/display?client_id=${Uri.encodeQueryComponent(clientId)}'),
      headers: _getHeaders,
    );
    sw.stop();
    _record('GET', '/v1/auth/client/display', res.statusCode, sw.elapsedMilliseconds);
    if (res.statusCode >= 400) return null;
    final body = _decode(res);
    return ClientDisplay.fromJson(body);
  }

  /// Approve or deny a device sign-in (RFC 8628 §3.3/§3.4) - `POST /device/verify`.
  ///
  /// SEC-2.1.4: the approving user comes from the session server-side, so
  /// the body carries only the `user_code` and the decision. When
  /// `sessionToken` is passed the call uses `Authorization: Bearer <token>`
  /// (Bearer is CSRF-exempt, SEC-2.4.4); otherwise the `__session` cookie
  /// authenticates the request and `_jsonHeaders` supplies the
  /// `X-Sentin8-CSRF` header from the restored session token id.
  /// A 401 `mfa required` answer surfaces as `AuthApiException` so the
  /// page can render the TOTP step (MFA-SYNC: a password alone can never
  /// decide a device).
  Future<void> verifyDevice(String userCode,
      {String? sessionToken, String action = 'approve'}) async {
    final sw = Stopwatch()..start();
    final headers = Map<String, String>.from(_jsonHeaders);
    if (sessionToken != null && sessionToken.isNotEmpty) {
      headers['authorization'] = 'Bearer $sessionToken';
    }
    final res = await _client.post(
      Uri.parse('$baseUrl/device/verify'),
      headers: headers,
      body: jsonEncode({'user_code': userCode, 'action': action}),
    );
    sw.stop();
    _record('POST', '/device/verify', res.statusCode, sw.elapsedMilliseconds);
    if (res.statusCode >= 400) {
      _recordError('POST', '/device/verify', res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(
        res.statusCode,
        body['message'] as String? ??
            body['error'] as String? ??
            'Device verification failed',
      );
    }
  }

  /// Generic GET returning a decoded JSON map. Story 1.1.70.
  Future<Map<String, dynamic>> getRaw(String path) async {
    final sw = Stopwatch()..start();
    final res = await _client.get(
      Uri.parse('$baseUrl$path'),
      headers: _getHeaders,
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('GET', path, res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Request failed');
    }
    _record('GET', path, res.statusCode, sw.elapsedMilliseconds);
    return _decode(res);
  }

  /// Generic POST with an optional JSON body, returning a decoded JSON map.
  /// Story 1.1.70.
  Future<Map<String, dynamic>> postRaw(String path, Map<String, dynamic> body) async {
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl$path'),
      headers: _jsonHeaders,
      body: jsonEncode(body),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', path, res.statusCode, sw.elapsedMilliseconds);
      final decoded = _decode(res);
      throw AuthApiException(res.statusCode, decoded['message'] as String? ?? 'Request failed');
    }
    _record('POST', path, res.statusCode, sw.elapsedMilliseconds);
    return _decode(res);
  }

  /// Verify MFA (TOTP code).
  /// Verify MFA (TOTP). `pendingTokenId` is the `pending_token_id` the
  /// sign-in response carried (the server's `needs_mfa` contract,
  /// DESIGN §3) - never a session id: the pending row is a capability
  /// to complete the challenge, not a session, and consuming the
  /// challenge is what ACTIVATES the session.
  Future<void> verifyMfa(String code, {String? pendingTokenId}) async {
    AuthUiMetrics().recordMfaAttempt();
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/mfa/verify'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'code': code,
        if (pendingTokenId != null && pendingTokenId.isNotEmpty)
          'pending_token_id': pendingTokenId,
      }),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/mfa/verify', res.statusCode, sw.elapsedMilliseconds);
      authUiAlerts.recordAuthFailure();
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'MFA verification failed');
    }
    _record('POST', '/v1/mfa/verify', res.statusCode, sw.elapsedMilliseconds);
    AuthUiMetrics().recordMfaSuccess();
  }

  /// Request a password reset.
  Future<void> requestPasswordReset(String email) async {
    AuthUiMetrics().recordPasswordResetRequest();
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/password/reset-request'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email}),
    );
    sw.stop();
    _record('POST', '/v1/password/reset-request', res.statusCode, sw.elapsedMilliseconds);
  }

  /// Confirm a password reset with a token.
  Future<void> confirmPasswordReset(String token, String newPassword) async {
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/password/reset-confirm'),
      headers: _jsonHeaders,
      body: jsonEncode({'token': token, 'password': newPassword}),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/password/reset-confirm', res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Password reset failed');
    }
    _record('POST', '/v1/password/reset-confirm', res.statusCode, sw.elapsedMilliseconds);
  }

  /// Verify email with a token.
  Future<void> verifyEmail(String token) async {
    AuthUiMetrics().recordEmailVerifyAttempt();
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/v1/email/verify'),
      headers: _jsonHeaders,
      body: jsonEncode({'token': token}),
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('POST', '/v1/email/verify', res.statusCode, sw.elapsedMilliseconds);
      final body = _decode(res);
      throw AuthApiException(res.statusCode, body['message'] as String? ?? 'Email verification failed');
    }
    _record('POST', '/v1/email/verify', res.statusCode, sw.elapsedMilliseconds);
  }

  /// Continue the OAuth authorize flow after sign-in / sign-up.
  ///
  /// Calls POST /oauth/authorize/continue with the session token and OAuth
  /// params. Auth validates the session, issues an authorization code, and
  /// returns JSON with the redirect URL (e.g.
  /// https://sentin8-bff.ops.sys.local.sentin8.dev/auth/callback?code=...&state=...).
  ///
  /// The Flutter UI then navigates the browser to the redirect URL so
  /// that BFF receives the authorization code and sets the session cookie.
  Future<String> authorizeContinue({
    required String clientId,
    required String redirectUri,
    required String scope,
    required String state,
    String? codeChallenge,
    required String userId,
    required String sessionToken,
    List<String> selectedAccountIds = const [],
    // OIDC Core §3.1.2.1 protocol params (auth DESIGN §9a.11) - the
    // params the caller's authorize request carried, forwarded verbatim
    // so the issued code record binds the SAME request (nonce in the ID
    // token, response_mode JARM, the §5.5 claims selection, acr_values,
    // the RFC 8707 resource indicator).
    String? nonce,
    String? responseMode,
    // DESIGN 9a.13 - the CELL's response_type (the fragment cells).
    String? responseType,
    String? claims,
    String? acrValues,
    String? resource,
    // RFC 9449 dpop_jkt - forwarded into the code record.
    String? dpopJkt,
    // The USER DENIED the request (cancel) - auth redirects back with
    // error=access_denied instead of minting a code (RFC 6749).
    bool deny = false,
  }) async {
    final sw = Stopwatch()..start();
    final res = await _client.post(
      Uri.parse('$baseUrl/oauth/authorize/continue'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'client_id': clientId,
        'redirect_uri': redirectUri,
        'scope': scope,
        'state': state,
        if (codeChallenge != null) 'code_challenge': codeChallenge,
        'user_id': userId,
        'session_token': sessionToken,
        'selected_account_ids': selectedAccountIds,
        if (nonce != null && nonce.isNotEmpty) 'nonce': nonce,
        if (responseMode != null && responseMode.isNotEmpty)
          'response_mode': responseMode,
        if (responseType != null && responseType.isNotEmpty)
          'response_type': responseType,
        if (claims != null && claims.isNotEmpty) 'claims': claims,
        if (acrValues != null && acrValues.isNotEmpty) 'acr_values': acrValues,
        if (resource != null && resource.isNotEmpty) 'resource': resource,
        if (dpopJkt != null && dpopJkt.isNotEmpty) 'dpop_jkt': dpopJkt,
        if (deny) 'deny': true,
      }),
    );
    sw.stop();
    final body = _decode(res);
    if (res.statusCode >= 400) {
      _recordError('POST', '/oauth/authorize/continue', res.statusCode, sw.elapsedMilliseconds);
      throw AuthApiException(
        res.statusCode,
        body['message'] as String? ?? body['error'] as String? ?? 'authorize/continue failed',
      );
    }
    _record('POST', '/oauth/authorize/continue', res.statusCode, sw.elapsedMilliseconds);
    final redirectUrl = body['redirect_url'] as String?;
    if (redirectUrl == null || redirectUrl.isEmpty) {
      throw AuthApiException(res.statusCode, 'No redirect_url in response');
    }
    return redirectUrl;
  }

  /// Fetch the customer's accounts at this Data Provider for the FDX consent
  /// screen's account selection step (FDX UX Guidelines §3.1.6 "Select
  /// Accounts"). Called from the consent page on the provider's auth domain.
  Future<List<Map<String, dynamic>>> fetchConsentAccounts({
    required String userId,
    required String sessionToken,
  }) async {
    final sw = Stopwatch()..start();
    final res = await _client.get(
      Uri.parse('$baseUrl/v1/auth/consent/accounts?user_id=$userId&session_token=${Uri.encodeComponent(sessionToken)}'),
      headers: _getHeaders,
    );
    sw.stop();
    if (res.statusCode >= 400) {
      _recordError('GET', '/v1/auth/consent/accounts', res.statusCode, sw.elapsedMilliseconds);
      return [];
    }
    _record('GET', '/v1/auth/consent/accounts', res.statusCode, sw.elapsedMilliseconds);
    final body = _decode(res);
    final accounts = body['accounts'];
    if (accounts is List) {
      return accounts.cast<Map<String, dynamic>>();
    }
    return [];
  }

  Map<String, dynamic> _decode(http.Response res) {
    if (res.body.isEmpty) return {};
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }
}

/// Sign-in response from POST /v1/sign-in.
///
/// The server answers one of two shapes (MFA-SYNC, DESIGN §3):
/// - `ok`: `{user_id, session_id, token, email}` + an active-session
///   cookie (no MFA enrolled for the account).
/// - `needs_mfa`: `{status: "needs_mfa", pending_token_id, factor_id}` -
///   NO active session exists; the page must collect the TOTP code
///   and complete `/v1/mfa/verify` with `pending_token_id`.
class SignInResponse {
  final String userId;
  final String sessionId;
  final String token;
  final String email;
  /// True when the response was the `needs_mfa` shape.
  final bool mfaRequired;
  /// The `needs_mfa` shape's `pending_token_id` - the challenge
  /// capability (empty on the `ok` shape).
  final String pendingTokenId;
  /// The `needs_mfa` shape's `factor_id` (empty on the `ok` shape).
  final String factorId;

  const SignInResponse({
    required this.userId,
    required this.sessionId,
    required this.token,
    required this.email,
    this.mfaRequired = false,
    this.pendingTokenId = '',
    this.factorId = '',
  });

  factory SignInResponse.fromJson(Map<String, dynamic> json) => SignInResponse(
        userId: json['user_id'] as String? ?? '',
        sessionId: json['session_id'] as String? ?? '',
        token: json['token'] as String? ?? '',
        email: json['email'] as String? ?? '',
        mfaRequired: json['status'] == 'needs_mfa',
        pendingTokenId: json['pending_token_id'] as String? ?? '',
        factorId: json['factor_id'] as String? ?? '',
      );
}

/// Identify answer from `POST /v1/sign-in/identify`.
///
/// The continuation token is opaque; `methods` routes the credential
/// step ("password" always, "passkey" when an active WebAuthn factor
/// exists) and `mfaRequired` labels the TOTP expectation.
class IdentifyResponse {
  final String continuationToken;
  final List<String> methods;
  final bool mfaRequired;

  const IdentifyResponse({
    required this.continuationToken,
    required this.methods,
    required this.mfaRequired,
  });

  bool get hasPasskey => methods.contains('passkey');

  factory IdentifyResponse.fromJson(Map<String, dynamic> json) => IdentifyResponse(
        continuationToken: json['continuation_token'] as String? ?? '',
        methods: (json['methods'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
        mfaRequired: json['mfa_required'] as bool? ?? false,
      );
}

/// Sign-up response from POST /v1/sign-up.
class SignUpResponse {
  final String userId;
  final String sessionId;
  final String token;
  final String email;

  const SignUpResponse({
    required this.userId,
    required this.sessionId,
    required this.token,
    required this.email,
  });

  factory SignUpResponse.fromJson(Map<String, dynamic> json) => SignUpResponse(
        userId: json['user_id'] as String? ?? '',
        sessionId: json['session_id'] as String? ?? '',
        token: json['token'] as String? ?? '',
        email: json['email'] as String? ?? '',
      );
}

/// Session response from GET /v1/session.
class SessionResponse {
  final String userId;
  final String email;
  final String? firstName;
  final String? lastName;
  /// Session token id - the CSRF header value (SEC-2.4.4) for
  /// cookie-authenticated mutations after a page reload. Empty when the
  /// server did not include it (pre-1.2.2 responses).
  final String csrfToken;

  const SessionResponse({
    required this.userId,
    required this.email,
    this.firstName,
    this.lastName,
    this.csrfToken = '',
  });

  factory SessionResponse.fromJson(Map<String, dynamic> json) => SessionResponse(
        userId: json['user_id'] as String? ?? '',
        email: json['email'] as String? ?? '',
        firstName: json['first_name'] as String?,
        lastName: json['last_name'] as String?,
        csrfToken: json['csrf_token'] as String? ?? '',
      );
}

/// Exception thrown when an Auth API request fails.
class AuthApiException implements Exception {
  final int statusCode;
  final String message;
  AuthApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

/// The REQUESTING client's DCR display metadata (RFC 7591 §2.1 - the
/// OP displays `logo_uri`/`policy_uri`/`tos_uri` to the End-User;
/// Absent members = not registered.
class ClientDisplay {
  final String clientName;
  final String logoUri;
  final String clientUri;
  final String policyUri;
  final String tosUri;

  /// Whether this client's users may self-register. False is the
  /// employee-app posture: the hosted UI renders no Sign up link. Absent
  /// (unknown client) = true, so the default never hides a real door.
  final bool allowSignup;

  const ClientDisplay({
    this.clientName = '',
    this.logoUri = '',
    this.clientUri = '',
    this.policyUri = '',
    this.tosUri = '',
    this.allowSignup = true,
  });

  bool get hasAny =>
      clientName.isNotEmpty ||
      logoUri.isNotEmpty ||
      policyUri.isNotEmpty ||
      tosUri.isNotEmpty;

  factory ClientDisplay.fromJson(Map<String, dynamic> json) => ClientDisplay(
        clientName: json['client_name'] as String? ?? '',
        logoUri: json['logo_uri'] as String? ?? '',
        clientUri: json['client_uri'] as String? ?? '',
        policyUri: json['policy_uri'] as String? ?? '',
        tosUri: json['tos_uri'] as String? ?? '',
        allowSignup: json['allow_signup'] as bool? ?? true,
      );
}
