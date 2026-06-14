import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import '../../../data/local/dao/entry_dao.dart';
import '../../../data/local/dao/pricing_dao.dart';
import '../../../data/local/dao/session_dao.dart';
import '../../../domain/entities/session_summary.dart';
import '../../../domain/repositories/i_session_repository.dart';

// Events
abstract class HistoryEvent {}

class HistoryInitialized extends HistoryEvent {}

class SessionDeleted extends HistoryEvent {
  final String sessionId;
  final bool deleteFromCloud;
  SessionDeleted(this.sessionId, {required this.deleteFromCloud});
}

class SearchQueryChanged extends HistoryEvent {
  final String query;
  SearchQueryChanged(this.query);
}

class SyncRequested extends HistoryEvent {
  final String sessionId;
  SyncRequested(this.sessionId);
}

// States
abstract class HistoryState {}

class HistoryInitial extends HistoryState {}

class HistoryLoading extends HistoryState {}

class HistoryLoaded extends HistoryState {
  final List<SessionSummary> allSummaries;
  final List<SessionSummary> filteredSummaries;
  final String searchQuery;
  final bool isSyncing;
  final int syncCount;

  HistoryLoaded({
    required this.allSummaries,
    required this.filteredSummaries,
    this.searchQuery = '',
    this.isSyncing = false,
    this.syncCount = 0,
  });

  HistoryLoaded copyWith({
    List<SessionSummary>? allSummaries,
    List<SessionSummary>? filteredSummaries,
    String? searchQuery,
    bool? isSyncing,
    int? syncCount,
  }) {
    return HistoryLoaded(
      allSummaries: allSummaries ?? this.allSummaries,
      filteredSummaries: filteredSummaries ?? this.filteredSummaries,
      searchQuery: searchQuery ?? this.searchQuery,
      isSyncing: isSyncing ?? this.isSyncing,
      syncCount: syncCount ?? this.syncCount,
    );
  }
}

class HistoryEmpty extends HistoryState {}

class HistoryError extends HistoryState {
  final String message;
  HistoryError(this.message);
}

@injectable
class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  final SessionDao _sessionDao;
  final EntryDao _entryDao;
  final PricingDao _pricingDao;
  final ISessionRepository _sessionRepository;

  List<SessionSummary> _allSummaries = [];

  HistoryBloc({
    SessionDao? sessionDao,
    EntryDao? entryDao,
    PricingDao? pricingDao,
    required ISessionRepository sessionRepository,
  })  : _sessionDao = sessionDao ?? SessionDao(),
        _entryDao = entryDao ?? EntryDao(),
        _pricingDao = pricingDao ?? PricingDao(),
        _sessionRepository = sessionRepository,
        super(HistoryInitial()) {
    on<HistoryInitialized>(_onHistoryInitialized);
    on<SessionDeleted>(_onSessionDeleted);
    on<SearchQueryChanged>(_onSearchQueryChanged);
    on<SyncRequested>(_onSyncRequested);
  }

  Future<void> _onHistoryInitialized(HistoryInitialized event, Emitter<HistoryState> emit) async {
    emit(HistoryLoading());
    try {
      await _loadSummaries(emit);

      // Perform background offline-sync check
      final unsynced = await _sessionDao.getUnsyncedSessions();
      if (unsynced.isNotEmpty) {
        // Check if online
        bool isOnline = false;
        try {
          final lookup = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 4));
          isOnline = lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
        } catch (_) {}

        if (isOnline) {
          final currentState = state;
          if (currentState is HistoryLoaded) {
            emit(currentState.copyWith(isSyncing: true, syncCount: unsynced.length));
          }

          for (final session in unsynced) {
            try {
              final entries = await _entryDao.getEntriesBySessionId(session.id);
              final pricing = await _pricingDao.getPricingBySessionId(session.id);

              await _sessionRepository.uploadSession(
                session: session,
                entries: entries,
                pricing: pricing,
              );

              // Update synced status in SQLite
              await _sessionDao.insertOrUpdateSession(session.copyWith(isSynced: true));
            } catch (_) {
              // Fail silently on single session sync errors, remain local only
            }
          }

          // Reload list with updated sync checkmarks
          await _loadSummaries(emit);
        }
      }
    } catch (e) {
      emit(HistoryError('Failed to load histories: $e'));
    }
  }

  Future<void> _onSessionDeleted(SessionDeleted event, Emitter<HistoryState> emit) async {
    try {
      // 1. Delete from Supabase if synced
      if (event.deleteFromCloud) {
        try {
          await _sessionRepository.deleteSession(event.sessionId);
        } catch (_) {
          // Continue deleting locally even if remote failed
        }
      }

      // 2. Cascade delete from SQLite
      await _sessionDao.deleteSession(event.sessionId);

      // 3. Reload summaries list
      await _loadSummaries(emit);
    } catch (e) {
      emit(HistoryError('Failed to delete session: $e'));
    }
  }

  void _onSearchQueryChanged(SearchQueryChanged event, Emitter<HistoryState> emit) {
    final currentState = state;
    if (currentState is HistoryLoaded) {
      final query = event.query.toLowerCase();
      if (query.isEmpty) {
        emit(currentState.copyWith(
          filteredSummaries: _allSummaries,
          searchQuery: '',
        ));
        return;
      }

      final filtered = _allSummaries.where((summary) {
        final title = summary.session.title.toLowerCase();
        final date = DateFormat('dd MMM yyyy, h:mm a')
            .format(DateTime.fromMillisecondsSinceEpoch(summary.session.createdAt))
            .toLowerCase();

        return title.contains(query) || date.contains(query);
      }).toList();

      emit(currentState.copyWith(
        filteredSummaries: filtered,
        searchQuery: event.query,
      ));
    }
  }

  Future<void> _onSyncRequested(SyncRequested event, Emitter<HistoryState> emit) async {
    try {
      final session = await _sessionDao.getSessionById(event.sessionId);
      if (session != null) {
        final entries = await _entryDao.getEntriesBySessionId(event.sessionId);
        final pricing = await _pricingDao.getPricingBySessionId(event.sessionId);

        await _sessionRepository.uploadSession(
          session: session,
          entries: entries,
          pricing: pricing,
        );

        await _sessionDao.insertOrUpdateSession(session.copyWith(isSynced: true));
        await _loadSummaries(emit);
      }
    } catch (e) {
      emit(HistoryError('Sync failed: $e'));
    }
  }

  Future<void> _loadSummaries(Emitter<HistoryState> emit) async {
    final sessions = await _sessionDao.getAllSessions();
    if (sessions.isEmpty) {
      emit(HistoryEmpty());
      return;
    }

    final summaries = <SessionSummary>[];
    for (final session in sessions) {
      final entries = await _entryDao.getEntriesBySessionId(session.id);
      final pricing = await _pricingDao.getPricingBySessionId(session.id);

      summaries.add(SessionSummary(
        session: session,
        logCount: entries.length,
        finalTotal: pricing?.finalTotal ?? 0.0,
        isSynced: session.isSynced,
      ));
    }

    _allSummaries = summaries;
    emit(HistoryLoaded(
      allSummaries: summaries,
      filteredSummaries: summaries,
    ));
  }
}
