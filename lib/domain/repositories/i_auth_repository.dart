import 'package:supabase_flutter/supabase_flutter.dart';

abstract class IAuthRepository {
  /// Stream of auth state changes (User changes) from Supabase.
  Stream<User?> get authStateChanges;

  /// Retrieves the currently authenticated Supabase User, or null if unauthenticated.
  User? get currentUser;

  /// Triggers Google OAuth Sign-in using supabase_flutter and native google_sign_in.
  Future<void> signInWithGoogle();

  /// Logs the user out from Google and Supabase.
  Future<void> signOut();
}
