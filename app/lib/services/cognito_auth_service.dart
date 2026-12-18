import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

enum CognitoAuthFlow { signIn, signUp }

class CognitoAuthException implements Exception {
  final String message;
  final String? code;

  const CognitoAuthException(this.message, {this.code});

  @override
  String toString() => message;
}

class CognitoSendResult {
  final CognitoAuthFlow flow;
  final int expectedDigits;
  final String message;

  const CognitoSendResult({
    required this.flow,
    required this.expectedDigits,
    required this.message,
  });
}

class CognitoAuthResult {
  final String authSub;
  final String email;
  final String idToken;

  const CognitoAuthResult({
    required this.authSub,
    required this.email,
    required this.idToken,
  });
}

class CognitoAuthService {
  static const String region = 'eu-north-1';
  static const String userPoolId = 'eu-north-1_Fuznd923Z';
  static const String clientId = '1chr1khb30ojugibtioufg1ma7';
  static const String endpointUrl =
      'https://cognito-idp.eu-north-1.amazonaws.com/';

  final http.Client _client;
  final Uri _uri;

  CognitoAuthFlow? _currentFlow;
  String? _session;
  String? _pendingEmail;
  String? _tempPassword;

  CognitoAuthService({http.Client? client, String? endpoint})
      : _client = client ?? http.Client(),
        _uri = Uri.parse(endpoint ?? endpointUrl);

  CognitoAuthFlow? get currentFlow => _currentFlow;
  String? get pendingEmail => _pendingEmail;

  void reset() {
    _currentFlow = null;
    _session = null;
    _pendingEmail = null;
    _tempPassword = null;
  }

  Future<Map<String, dynamic>> _call(
    String action,
    Map<String, dynamic> payload,
  ) async {
    late http.Response response;
    try {
      response = await _client
          .post(
            _uri,
            headers: {
              'Content-Type': 'application/x-amz-json-1.1',
              'X-Amz-Target': 'AWSCognitoIdentityProviderService.$action',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw CognitoAuthException(
        'Network error: Unable to reach Amazon Cognito ($e)',
      );
    }

    Map<String, dynamic> decoded = const {};
    if (response.body.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        if (response.statusCode >= 400) {
          throw CognitoAuthException(
            'Cognito error (${response.statusCode}): ${response.body}',
          );
        }
      }
    }

    if (response.statusCode >= 400) {
      final rawType =
          (decoded['__type'] ?? decoded['code'] ?? '').toString();
      final errorType = rawType.split('#').last.split(':').first;
      final message =
          (decoded['message'] ?? decoded['Message'] ?? 'Authentication failed.')
              .toString();
      throw CognitoAuthException(message, code: errorType);
    }

    return decoded;
  }

  /// Sends an email OTP via Cognito `InitiateAuth` (`USER_AUTH` + `EMAIL_OTP`),
  /// automatically falling back to `SignUp` (`UserNotFoundException`) or
  /// `ResendConfirmationCode` (`UserNotConfirmedException`).
  Future<CognitoSendResult> sendEmailOtp(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw const CognitoAuthException('Please enter a valid email address.');
    }

    try {
      final data = await _call('InitiateAuth', {
        'AuthFlow': 'USER_AUTH',
        'ClientId': clientId,
        'AuthParameters': {
          'USERNAME': cleanEmail,
          'PREFERRED_CHALLENGE': 'EMAIL_OTP',
        },
      });

      final challengeName = (data['ChallengeName'] ?? '').toString();
      final session = (data['Session'] ?? '').toString();
      if (challengeName != 'EMAIL_OTP' || session.isEmpty) {
        throw CognitoAuthException(
          'Unexpected Cognito challenge: ${challengeName.isEmpty ? 'none' : challengeName}',
        );
      }

      _currentFlow = CognitoAuthFlow.signIn;
      _session = session;
      _pendingEmail = cleanEmail;
      _tempPassword = null;

      return CognitoSendResult(
        flow: CognitoAuthFlow.signIn,
        expectedDigits: 8,
        message: '8-digit sign-in code sent to $cleanEmail.',
      );
    } on CognitoAuthException catch (e) {
      if (e.code == 'UserNotFoundException') {
        final password = _generateStrongPassword();
        await _call('SignUp', {
          'ClientId': clientId,
          'Username': cleanEmail,
          'Password': password,
          'UserAttributes': [
            {'Name': 'email', 'Value': cleanEmail},
          ],
        });

        _currentFlow = CognitoAuthFlow.signUp;
        _session = null;
        _pendingEmail = cleanEmail;
        _tempPassword = password;

        return CognitoSendResult(
          flow: CognitoAuthFlow.signUp,
          expectedDigits: 6,
          message: 'Account created! 6-digit verification code sent to $cleanEmail.',
        );
      }

      if (e.code == 'UserNotConfirmedException') {
        await _call('ResendConfirmationCode', {
          'ClientId': clientId,
          'Username': cleanEmail,
        });

        _currentFlow = CognitoAuthFlow.signUp;
        _session = null;
        _pendingEmail = cleanEmail;

        return CognitoSendResult(
          flow: CognitoAuthFlow.signUp,
          expectedDigits: 6,
          message: '6-digit verification code resent to $cleanEmail.',
        );
      }

      rethrow;
    }
  }

  /// Completes Cognito verification (`RespondToAuthChallenge` for `SIGN_IN`, or
  /// `ConfirmSignUp` + `USER_PASSWORD_AUTH` for `SIGN_UP`) and extracts `sub`.
  Future<CognitoAuthResult> verifyEmailOtp(String email, String code) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanCode = code.trim();

    if (_currentFlow == null || _pendingEmail != cleanEmail) {
      throw const CognitoAuthException(
        'Please tap "Send Code" first to receive your verification code.',
      );
    }
    if (!RegExp(r'^\d{6,8}$').hasMatch(cleanCode)) {
      throw const CognitoAuthException(
        'Please enter the 6 to 8 digit code from your email.',
      );
    }

    late Map<String, dynamic> authResponse;

    if (_currentFlow == CognitoAuthFlow.signIn) {
      final session = _session;
      if (session == null || session.isEmpty) {
        throw const CognitoAuthException(
          'Your login session expired. Please tap "Send Code" again.',
        );
      }

      authResponse = await _call('RespondToAuthChallenge', {
        'ClientId': clientId,
        'ChallengeName': 'EMAIL_OTP',
        'Session': session,
        'ChallengeResponses': {
          'USERNAME': cleanEmail,
          'EMAIL_OTP_CODE': cleanCode,
        },
      });
    } else {
      await _call('ConfirmSignUp', {
        'ClientId': clientId,
        'Username': cleanEmail,
        'ConfirmationCode': cleanCode,
      });

      final tempPassword = _tempPassword;
      if (tempPassword == null || tempPassword.isEmpty) {
        // Account is now confirmed, but temp password from an earlier session
        // is not in memory; trigger EMAIL_OTP sign-in cleanly.
        final next = await sendEmailOtp(cleanEmail);
        throw CognitoAuthException(
          'Email verified! ${next.message} Please enter that new code to sign in.',
        );
      }

      authResponse = await _call('InitiateAuth', {
        'AuthFlow': 'USER_PASSWORD_AUTH',
        'ClientId': clientId,
        'AuthParameters': {
          'USERNAME': cleanEmail,
          'PASSWORD': tempPassword,
        },
      });
      _tempPassword = null;
    }

    final result = authResponse['AuthenticationResult'];
    if (result is! Map<String, dynamic>) {
      throw const CognitoAuthException(
        'Cognito did not return authentication tokens.',
      );
    }
    final idToken = (result['IdToken'] ?? '').toString();
    if (idToken.isEmpty) {
      throw const CognitoAuthException('Cognito IdToken missing in response.');
    }

    final claims = decodeJwtPayload(idToken);
    final sub = (claims['sub'] ?? '').toString();
    if (sub.isEmpty) {
      throw const CognitoAuthException('Cognito token missing "sub" claim.');
    }

    reset();
    return CognitoAuthResult(
      authSub: sub,
      email: cleanEmail,
      idToken: idToken,
    );
  }

  /// Decodes the middle JWT payload segment using base64Url.
  static Map<String, dynamic> decodeJwtPayload(String jwt) {
    final parts = jwt.split('.');
    if (parts.length != 3) {
      throw const CognitoAuthException('Invalid JWT token format.');
    }
    final normalized = base64Url.normalize(parts[1]);
    final decodedBytes = base64Url.decode(normalized);
    final decodedJson = jsonDecode(utf8.decode(decodedBytes));
    if (decodedJson is! Map<String, dynamic>) {
      throw const CognitoAuthException('Invalid JWT payload.');
    }
    return decodedJson;
  }

  static String _generateStrongPassword() {
    const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnopqrstuvwxyz';
    const digits = '23456789';
    const symbols = '!@#\$%^&*()-_=+';
    const all = '$upper$lower$digits$symbols';

    final rand = Random.secure();
    final chars = <String>[
      upper[rand.nextInt(upper.length)],
      lower[rand.nextInt(lower.length)],
      digits[rand.nextInt(digits.length)],
      symbols[rand.nextInt(symbols.length)],
      ...List.generate(20, (_) => all[rand.nextInt(all.length)]),
    ];
    chars.shuffle(rand);
    return chars.join();
  }
}
