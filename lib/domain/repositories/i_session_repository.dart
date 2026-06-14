import '../../data/local/models/local_session_model.dart';
import '../../data/local/models/local_entry_model.dart';
import '../../data/local/models/local_pricing_model.dart';

abstract class ISessionRepository {
  /// Uploads a complete session, its logs, and its pricing calculations to Supabase.
  Future<void> uploadSession({
    required LocalSessionModel session,
    required List<LocalEntryModel> entries,
    required LocalPricingModel? pricing,
  });

  /// Fetches all completed sessions stored in Supabase for the current user.
  Future<List<LocalSessionModel>> fetchUserSessions();

  /// Deletes a session from Supabase by its unique ID.
  Future<void> deleteSession(String id);
}
