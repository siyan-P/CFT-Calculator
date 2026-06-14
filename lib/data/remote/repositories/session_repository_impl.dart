import 'dart:io';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../domain/repositories/i_session_repository.dart';
import '../../local/models/local_session_model.dart';
import '../../local/models/local_entry_model.dart';
import '../../local/models/local_pricing_model.dart';

class ServerException implements Exception {
  final String message;
  const ServerException(this.message);
  @override
  String toString() => message;
}

class RemoteNetworkException implements Exception {
  final String message;
  const RemoteNetworkException(this.message);
  @override
  String toString() => message;
}

@LazySingleton(as: ISessionRepository)
class SessionRepositoryImpl implements ISessionRepository {
  final SupabaseClient _supabase;

  SessionRepositoryImpl() : _supabase = Supabase.instance.client;

  @override
  Future<void> uploadSession({
    required LocalSessionModel session,
    required List<LocalEntryModel> entries,
    required LocalPricingModel? pricing,
  }) async {
    try {
      // 1. Prepare data mappings
      final sessionData = {
        'id': session.id,
        'user_id': _supabase.auth.currentUser?.id,
        'title': session.title,
        'status': session.status,
        'created_at': DateTime.fromMillisecondsSinceEpoch(session.createdAt).toIso8601String(),
        'updated_at': DateTime.fromMillisecondsSinceEpoch(session.updatedAt).toIso8601String(),
      };

      final entriesData = entries.map((entry) => {
        'id': entry.id,
        'session_id': entry.sessionId,
        'row_number': entry.rowNumber,
        'circumference_inches': entry.circumferenceInches,
        'length_feet': entry.lengthFeet,
        'cft': entry.cft,
        'log_class': entry.logClass,
        'is_class_overridden': entry.isClassOverridden,
        'created_at': DateTime.fromMillisecondsSinceEpoch(entry.createdAt).toIso8601String(),
      }).toList();

      final pricingData = pricing == null ? null : {
        'id': pricing.id,
        'session_id': pricing.sessionId,
        'class_a_rate': pricing.classARate,
        'class_b_rate': pricing.classBRate,
        'second_class_rate': pricing.secondClassRate,
        'third_class_rate': pricing.thirdClassRate,
        'deduction_amount': pricing.deductionAmount,
        'deduction_comment': pricing.deductionComment,
        'total_amount': pricing.totalAmount,
        'final_total': pricing.finalTotal,
        'updated_at': DateTime.fromMillisecondsSinceEpoch(pricing.updatedAt).toIso8601String(),
      };

      // 2. Perform sequential upserts (Session, Log Entries, then Pricing)
      await _supabase.from('sessions').upsert(sessionData);

      if (entriesData.isNotEmpty) {
        await _supabase.from('log_entries').upsert(entriesData);
      }

      if (pricingData != null) {
        await _supabase.from('pricing').upsert(pricingData);
      }
    } on PostgrestException catch (e) {
      throw ServerException('Database synchronization failed: ${e.message}');
    } on SocketException catch (_) {
      throw const RemoteNetworkException('No internet connection. Upload failed.');
    } catch (e) {
      throw ServerException('Failed to upload session: $e');
    }
  }

  @override
  Future<List<LocalSessionModel>> fetchUserSessions() async {
    try {
      final List<dynamic> response = await _supabase
          .from('sessions')
          .select()
          .order('updated_at', ascending: false);

      return response.map((data) {
        final parsedMap = Map<String, dynamic>.from(data);
        return LocalSessionModel(
          id: parsedMap['id'] as String,
          title: parsedMap['title'] as String,
          status: parsedMap['status'] as String,
          createdAt: DateTime.parse(parsedMap['created_at'] as String).millisecondsSinceEpoch,
          updatedAt: DateTime.parse(parsedMap['updated_at'] as String).millisecondsSinceEpoch,
          isSynced: true, // Synced because fetched from server
        );
      }).toList();
    } on PostgrestException catch (e) {
      throw ServerException('Database fetch failed: ${e.message}');
    } on SocketException catch (_) {
      throw const RemoteNetworkException('No internet connection. Fetch failed.');
    } catch (e) {
      throw ServerException('Failed to fetch user sessions: $e');
    }
  }

  @override
  Future<void> deleteSession(String id) async {
    try {
      await _supabase.from('sessions').delete().eq('id', id);
    } on PostgrestException catch (e) {
      throw ServerException('Database delete failed: ${e.message}');
    } on SocketException catch (_) {
      throw const RemoteNetworkException('No internet connection. Deletion failed.');
    } catch (e) {
      throw ServerException('Failed to delete session: $e');
    }
  }
}
