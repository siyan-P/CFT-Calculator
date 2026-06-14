import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/cft_calculator.dart';
import '../../../core/utils/class_classifier.dart';
import '../../../data/local/dao/entry_dao.dart';
import '../../../data/local/dao/session_dao.dart';
import '../../../data/local/models/local_entry_model.dart';
import '../../../data/local/models/local_session_model.dart';

// Events
abstract class EntryEvent {}

class EntryInitialized extends EntryEvent {
  final String? sessionId;
  EntryInitialized({this.sessionId});
}

class RowAdded extends EntryEvent {}

class RowDeleted extends EntryEvent {
  final String rowId;
  RowDeleted(this.rowId);
}

class FieldUpdated extends EntryEvent {
  final String rowId;
  final String field; // 'length' | 'circumference'
  final String value;
  FieldUpdated(this.rowId, this.field, this.value);
}

class ClassOverridden extends EntryEvent {
  final String rowId;
  final LogClass logClass;
  ClassOverridden(this.rowId, this.logClass);
}

class DraftSaved extends EntryEvent {}

class ValidateProceed extends EntryEvent {
  final VoidCallback onSuccess;
  final VoidCallback onFailure;
  ValidateProceed({required this.onSuccess, required this.onFailure});
}

// States
abstract class EntryState {}

class EntryInitial extends EntryState {}

class EntryLoading extends EntryState {}

class EntryLoaded extends EntryState {
  final List<LocalEntryModel> entries;
  final String sessionId;
  final Map<String, String?> validationErrors; // key: rowId_field, value: error message

  EntryLoaded({
    required this.entries,
    required this.sessionId,
    this.validationErrors = const {},
  });

  EntryLoaded copyWith({
    List<LocalEntryModel>? entries,
    String? sessionId,
    Map<String, String?>? validationErrors,
  }) {
    return EntryLoaded(
      entries: entries ?? this.entries,
      sessionId: sessionId ?? this.sessionId,
      validationErrors: validationErrors ?? this.validationErrors,
    );
  }
}

class EntryError extends EntryState {
  final String message;
  EntryError(this.message);
}

@injectable
class EntryBloc extends Bloc<EntryEvent, EntryState> {
  final SessionDao _sessionDao;
  final EntryDao _entryDao;
  final _uuid = const Uuid();

  // Cached Text Controllers to prevent keyboard focus loss
  final Map<String, ({TextEditingController len, TextEditingController cir})> _controllers = {};

  Timer? _debounceTimer;

  EntryBloc({
    SessionDao? sessionDao,
    EntryDao? entryDao,
  })  : _sessionDao = sessionDao ?? SessionDao(),
        _entryDao = entryDao ?? EntryDao(),
        super(EntryInitial()) {
    on<EntryInitialized>(_onEntryInitialized);
    on<RowAdded>(_onRowAdded);
    on<RowDeleted>(_onRowDeleted);
    on<FieldUpdated>(_onFieldUpdated);
    on<ClassOverridden>(_onClassOverridden);
    on<DraftSaved>(_onDraftSaved);
    on<ValidateProceed>(_onValidateProceed);
  }

  ({TextEditingController len, TextEditingController cir}) getControllers(String rowId, {double initialLen = 0, double initialCir = 0}) {
    if (!_controllers.containsKey(rowId)) {
      final lenText = initialLen > 0 ? initialLen.toString() : '';
      final cirText = initialCir > 0 ? initialCir.toString() : '';
      _controllers[rowId] = (
        len: TextEditingController(text: lenText),
        cir: TextEditingController(text: cirText),
      );
    }
    return _controllers[rowId]!;
  }

  Future<void> _onEntryInitialized(EntryInitialized event, Emitter<EntryState> emit) async {
    emit(EntryLoading());
    try {
      String activeSessionId;
      List<LocalEntryModel> entries = [];

      if (event.sessionId != null) {
        activeSessionId = event.sessionId!;
        entries = await _entryDao.getEntriesBySessionId(activeSessionId);
      } else {
        // Auto-create a brand new draft session
        final now = DateTime.now();
        final formattedDate = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";
        activeSessionId = _uuid.v4();

        final newSession = LocalSessionModel(
          id: activeSessionId,
          title: 'Session $formattedDate',
          status: 'draft',
          createdAt: now.millisecondsSinceEpoch,
          updatedAt: now.millisecondsSinceEpoch,
          isSynced: false,
        );

        await _sessionDao.insertOrUpdateSession(newSession);

        // Add 1 default empty row
        final initialEntry = LocalEntryModel(
          id: _uuid.v4(),
          sessionId: activeSessionId,
          rowNumber: 1,
          circumferenceInches: 0.0,
          lengthFeet: 0.0,
          cft: 0.0,
          logClass: 'unclassified',
          isClassOverridden: false,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        );

        await _entryDao.insertOrUpdateEntry(initialEntry);
        entries = [initialEntry];
      }

      // Populate text controllers
      for (final entry in entries) {
        getControllers(
          entry.id,
          initialLen: entry.lengthFeet,
          initialCir: entry.circumferenceInches,
        );
      }

      emit(EntryLoaded(entries: entries, sessionId: activeSessionId));
    } catch (e) {
      emit(EntryError('Failed to initialize session: $e'));
    }
  }

  Future<void> _onRowAdded(RowAdded event, Emitter<EntryState> emit) async {
    final currentState = state;
    if (currentState is EntryLoaded) {
      final newRowId = _uuid.v4();
      final newRow = LocalEntryModel(
        id: newRowId,
        sessionId: currentState.sessionId,
        rowNumber: currentState.entries.length + 1,
        circumferenceInches: 0.0,
        lengthFeet: 0.0,
        cft: 0.0,
        logClass: 'unclassified',
        isClassOverridden: false,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );

      getControllers(newRowId, initialLen: 0, initialCir: 0);

      final updatedEntries = [...currentState.entries, newRow];
      await _entryDao.insertOrUpdateEntry(newRow);

      emit(currentState.copyWith(entries: updatedEntries));
    }
  }

  Future<void> _onRowDeleted(RowDeleted event, Emitter<EntryState> emit) async {
    final currentState = state;
    if (currentState is EntryLoaded) {
      final updatedEntries = currentState.entries
          .where((e) => e.id != event.rowId)
          .toList();

      // Recalculate row numbers sequentially
      for (int i = 0; i < updatedEntries.length; i++) {
        updatedEntries[i] = updatedEntries[i].copyWith(rowNumber: i + 1);
      }

      // Cleanup text controllers
      final ctrls = _controllers.remove(event.rowId);
      ctrls?.len.dispose();
      ctrls?.cir.dispose();

      await _entryDao.deleteEntry(event.rowId);

      // Re-save re-numbered entries
      await _entryDao.insertEntriesBatch(updatedEntries, currentState.sessionId);

      emit(currentState.copyWith(entries: updatedEntries));
    }
  }

  void _onFieldUpdated(FieldUpdated event, Emitter<EntryState> emit) {
    final currentState = state;
    if (currentState is EntryLoaded) {
      final entries = List<LocalEntryModel>.from(currentState.entries);
      final index = entries.indexWhere((e) => e.id == event.rowId);

      if (index != -1) {
        final currentEntry = entries[index];
        double len = currentEntry.lengthFeet;
        double cir = currentEntry.circumferenceInches;

        final doubleVal = double.tryParse(event.value) ?? 0.0;

        if (event.field == 'length') {
          len = doubleVal;
        } else {
          cir = doubleVal;
        }

        // Auto-calculate CFT and Classification
        double computedCFT = 0.0;
        String logClass = 'unclassified';

        if (len > 0 && cir > 0) {
          computedCFT = CftCalculator.calculateCFT(cir, len);
          final logClassEnum = ClassClassifier.classify(computedCFT);
          logClass = logClassEnum.name;
        }

        final updatedEntry = currentEntry.copyWith(
          lengthFeet: len,
          circumferenceInches: cir,
          cft: computedCFT,
          logClass: logClass,
          isClassOverridden: false, // Reset override on measurements updates
        );

        entries[index] = updatedEntry;
        emit(currentState.copyWith(entries: entries));

        // Schedule auto-saves utilizing debounce
        _debounceTimer?.cancel();
        _debounceTimer = Timer(const Duration(milliseconds: 500), () {
          add(DraftSaved());
        });
      }
    }
  }

  Future<void> _onClassOverridden(ClassOverridden event, Emitter<EntryState> emit) async {
    final currentState = state;
    if (currentState is EntryLoaded) {
      final entries = List<LocalEntryModel>.from(currentState.entries);
      final index = entries.indexWhere((e) => e.id == event.rowId);

      if (index != -1) {
        final currentEntry = entries[index];
        final updatedEntry = currentEntry.copyWith(
          logClass: event.logClass.name,
          isClassOverridden: true,
        );

        entries[index] = updatedEntry;
        await _entryDao.insertOrUpdateEntry(updatedEntry);

        emit(currentState.copyWith(entries: entries));
      }
    }
  }

  Future<void> _onDraftSaved(DraftSaved event, Emitter<EntryState> emit) async {
    final currentState = state;
    if (currentState is EntryLoaded) {
      await _entryDao.insertEntriesBatch(currentState.entries, currentState.sessionId);
    }
  }

  Future<void> _onValidateProceed(ValidateProceed event, Emitter<EntryState> emit) async {
    final currentState = state;
    if (currentState is EntryLoaded) {
      final errors = <String, String?>{};
      bool hasError = false;

      if (currentState.entries.isEmpty) {
        hasError = true;
      }

      for (final entry in currentState.entries) {
        if (entry.lengthFeet <= 0.0) {
          errors['${entry.id}_length'] = 'Required';
          hasError = true;
        }
        if (entry.circumferenceInches <= 0.0) {
          errors['${entry.id}_circumference'] = 'Required';
          hasError = true;
        }
      }

      emit(currentState.copyWith(validationErrors: errors));

      if (hasError) {
        event.onFailure();
      } else {
        // Save batch offline and execute proceed
        await _entryDao.insertEntriesBatch(currentState.entries, currentState.sessionId);
        event.onSuccess();
      }
    }
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    for (final ctrls in _controllers.values) {
      ctrls.len.dispose();
      ctrls.cir.dispose();
    }
    return super.close();
  }
}
