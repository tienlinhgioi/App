import 'package:google_sign_in/google_sign_in.dart';

/// Cau hinh Google Sign-In.
/// Truyen qua CI bang:
///   flutter build apk ... --dart-define=GOOGLE_SERVER_CLIENT_ID=xxx.apps.googleusercontent.com
/// Neu de trong (mac dinh), nut Google se bao "chua cau hinh" thay vi crash.
class GoogleAuthConfig {
  static const String serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  static bool get isConfigured => serverClientId.isNotEmpty;
}

/// Lay auth_code/gui len /auth/google nhu ban goc NetTruyen.
class GoogleAuthService {
  final GoogleSignIn _googleSignIn;

  GoogleAuthService({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: const ['email', 'profile'],
              serverClientId: GoogleAuthConfig.isConfigured ? GoogleAuthConfig.serverClientId : null,
            );

  /// Tra ve serverAuthCode (uu tien) hoac idToken de doi lay access_token.
  /// Tra ve null neu nguoi dung huy chon tai khoan.
  Future<String?> signInForAuthCode() async {
    final account = await _googleSignIn.signIn();
    if (account == null) return null;
    final auth = await account.authentication;
    final code = auth.serverAuthCode ?? auth.idToken;
    return (code == null || code.isEmpty) ? null : code;
  }

  Future<void> signOut() => _googleSignIn.signOut();
}
