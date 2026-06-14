import 'dart:async';
import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../domain/repositories/i_auth_repository.dart';

/*
================================================================================
GOOGLE OAUTH PLATFORM SETUP CHECKLIST
================================================================================

ANDROID SETUP:
1. Generate SHA-1 fingerprint for your development keystores:
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
2. Register this SHA-1 fingerprint in the Google Cloud Console / Firebase Console.
3. Retrieve the "Web Client ID" (Client ID for Web Application) from your Google Cloud Credentials.
4. Pass the Web Client ID as a --dart-define during build:
   flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id
5. Ensure internet permissions exist in android/app/src/main/AndroidManifest.xml:
   <uses-permission android:name="android.permission.INTERNET"/>

iOS SETUP:
1. Retrieve the iOS Client ID from Google Cloud Console Credentials (represented by a string ending in .apps.googleusercontent.com).
2. Retrieve the REVERSED_CLIENT_ID from the same credentials (e.g. com.googleusercontent.apps.your-client-id).
3. Register the REVERSED_CLIENT_ID as a Custom URL Scheme in ios/Runner/Info.plist:
   <key>CFBundleURLTypes</key>
   <array>
       <dict>
           <key>CFBundleTypeRole</key>
           <string>Editor</string>
           <key>CFBundleURLSchemes</key>
           <array>
               <string>com.googleusercontent.apps.your-client-id</string>
           </array>
       </dict>
   </array>
4. Pass the iOS Client ID and Web Client ID via --dart-define parameters.
================================================================================
*/

class NetworkException implements Exception {
  final String message;
  const NetworkException(this.message);
  @override
  String toString() => message;
}

class AuthCancelledException implements Exception {
  final String message;
  const AuthCancelledException([this.message = 'Sign in was cancelled by the user.']);
  @override
  String toString() => message;
}

class CustomAuthException implements Exception {
  final String message;
  const CustomAuthException(this.message);
  @override
  String toString() => message;
}

@LazySingleton(as: IAuthRepository)
class AuthRepositoryImpl implements IAuthRepository {
  final SupabaseClient _supabase;
  final GoogleSignIn _googleSignIn;

  AuthRepositoryImpl()
      : _supabase = Supabase.instance.client,
        _googleSignIn = GoogleSignIn(
          serverClientId: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
        );

  @override
  Stream<User?> get authStateChanges =>
      _supabase.auth.onAuthStateChange.map((data) => data.session?.user);

  @override
  User? get currentUser => _supabase.auth.currentUser;

  @override
  Future<void> signInWithGoogle() async {
    // 1. Check network connectivity
    try {
      final result = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 4));
      if (result.isEmpty || result.first.rawAddress.isEmpty) {
        throw const NetworkException('No internet connection. Please verify your connection.');
      }
    } catch (_) {
      throw const NetworkException('No internet connection. Please verify your connection.');
    }

    try {
      // 2. Trigger native Google Sign-in dialog
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const AuthCancelledException();
      }

      // 3. Get Google auth details
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      final String? accessToken = googleAuth.accessToken;

      if (idToken == null) {
        throw const CustomAuthException('Failed to retrieve Google Identity Token.');
      }

      // 4. Authenticate in Supabase
      await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
    } on AuthException catch (e) {
      throw CustomAuthException(e.message);
    } on AuthCancelledException {
      rethrow;
    } on NetworkException {
      rethrow;
    } catch (e) {
      throw CustomAuthException('An unexpected error occurred during Google authentication: $e');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await Future.wait([
        _googleSignIn.signOut(),
        _supabase.auth.signOut(),
      ]);
    } catch (e) {
      throw CustomAuthException('Failed to sign out cleanly: $e');
    }
  }
}
