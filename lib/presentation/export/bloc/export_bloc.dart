import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../../data/local/dao/entry_dao.dart';
import '../../../data/local/dao/pricing_dao.dart';
import '../../../data/local/dao/session_dao.dart';
import '../../../data/local/models/local_entry_model.dart';
import '../../../data/local/models/local_pricing_model.dart';
import '../../../data/local/models/local_session_model.dart';
import '../../../data/services/export_service.dart';
import '../../../domain/repositories/i_auth_repository.dart';
import '../../../domain/repositories/i_session_repository.dart';

// Structure of exported files details
class ExportResult {
  final File? pdfFile;
  final File? excelFile;
  final String fileName;
  final String fileSizeKb;

  const ExportResult({
    this.pdfFile,
    this.excelFile,
    required this.fileName,
    required this.fileSizeKb,
  });
}

// Events
abstract class ExportEvent {}

class ExportInitialized extends ExportEvent {
  final String sessionId;
  ExportInitialized(this.sessionId);
}

class ExportPdfRequested extends ExportEvent {
  final bool saveToCloud;
  ExportPdfRequested({required this.saveToCloud});
}

class ExportExcelRequested extends ExportEvent {
  final bool saveToCloud;
  ExportExcelRequested({required this.saveToCloud});
}

class ShareRequested extends ExportEvent {
  final File file;
  ShareRequested(this.file);
}

class SessionSaveRequested extends ExportEvent {}

// States
abstract class ExportState {}

class ExportInitial extends ExportState {}

class ExportLoading extends ExportState {
  final String message;
  ExportLoading({this.message = 'Generating document...'});
}

class ExportSuccess extends ExportState {
  final ExportResult result;
  final String? cloudSyncWarning; // Used for offline backup indicators

  ExportSuccess({
    required this.result,
    this.cloudSyncWarning,
  });
}

class ExportError extends ExportState {
  final String message;
  ExportError(this.message);
}

@injectable
class ExportBloc extends Bloc<ExportEvent, ExportState> {
  final SessionDao _sessionDao;
  final EntryDao _entryDao;
  final PricingDao _pricingDao;
  final ExportService _exportService;
  final ISessionRepository _sessionRepository;
  final IAuthRepository _authRepository;

  late String _sessionId;
  LocalSessionModel? _session;
  List<LocalEntryModel>? _entries;
  LocalPricingModel? _pricing;

  ExportBloc({
    SessionDao? sessionDao,
    EntryDao? entryDao,
    PricingDao? pricingDao,
    required ExportService exportService,
    required ISessionRepository sessionRepository,
    required IAuthRepository authRepository,
  })  : _sessionDao = sessionDao ?? SessionDao(),
        _entryDao = entryDao ?? EntryDao(),
        _pricingDao = pricingDao ?? PricingDao(),
        _exportService = exportService,
        _sessionRepository = sessionRepository,
        _authRepository = authRepository,
        super(ExportInitial()) {
    on<ExportInitialized>(_onExportInitialized);
    on<ExportPdfRequested>(_onExportPdfRequested);
    on<ExportExcelRequested>(_onExportExcelRequested);
    on<ShareRequested>(_onShareRequested);
    on<SessionSaveRequested>(_onSessionSaveRequested);
  }

  Future<void> _onExportInitialized(ExportInitialized event, Emitter<ExportState> emit) async {
    _sessionId = event.sessionId;
    emit(ExportLoading(message: 'Loading session data...'));
    try {
      _session = await _sessionDao.getSessionById(_sessionId);
      _entries = await _entryDao.getEntriesBySessionId(_sessionId);
      _pricing = await _pricingDao.getPricingBySessionId(_sessionId);

      if (_session == null || _entries == null || _pricing == null) {
        emit(ExportError('Could not load complete calculation details for session.'));
        return;
      }
      emit(ExportInitial());
    } catch (e) {
      emit(ExportError('Failed to load session details: $e'));
    }
  }

  Future<void> _onExportPdfRequested(ExportPdfRequested event, Emitter<ExportState> emit) async {
    if (_session == null || _entries == null || _pricing == null) {
      emit(ExportError('Data missing. Please initialize session first.'));
      return;
    }

    emit(ExportLoading(message: 'Generating print-quality PDF...'));
    try {
      final email = _authRepository.currentUser?.email;
      final file = await _exportService.generatePdf(_session!, _entries!, _pricing!, email);

      final sizeInBytes = await file.length();
      final sizeInKb = (sizeInBytes / 1024).toStringAsFixed(1);
      final fileName = file.path.split('/').last;

      String? cloudWarning;
      if (event.saveToCloud) {
        emit(ExportLoading(message: 'Saving to cloud...'));
        try {
          await _sessionRepository.uploadSession(
            session: _session!,
            entries: _entries!,
            pricing: _pricing!,
          );
        } catch (_) {
          cloudWarning = 'Saved locally. Will sync when online.';
        }
      }

      emit(ExportSuccess(
        result: ExportResult(
          pdfFile: file,
          fileName: fileName,
          fileSizeKb: '$sizeInKb KB',
        ),
        cloudSyncWarning: cloudWarning,
      ));
    } catch (e) {
      emit(ExportError('PDF Generation failed: $e'));
    }
  }

  Future<void> _onExportExcelRequested(ExportExcelRequested event, Emitter<ExportState> emit) async {
    if (_session == null || _entries == null || _pricing == null) {
      emit(ExportError('Data missing. Please initialize session first.'));
      return;
    }

    emit(ExportLoading(message: 'Compiling Excel Spreadsheet...'));
    try {
      final file = await _exportService.generateExcel(_session!, _entries!, _pricing!);

      final sizeInBytes = await file.length();
      final sizeInKb = (sizeInBytes / 1024).toStringAsFixed(1);
      final fileName = file.path.split('/').last;

      String? cloudWarning;
      if (event.saveToCloud) {
        emit(ExportLoading(message: 'Saving to cloud...'));
        try {
          await _sessionRepository.uploadSession(
            session: _session!,
            entries: _entries!,
            pricing: _pricing!,
          );
        } catch (_) {
          cloudWarning = 'Saved locally. Will sync when online.';
        }
      }

      emit(ExportSuccess(
        result: ExportResult(
          excelFile: file,
          fileName: fileName,
          fileSizeKb: '$sizeInKb KB',
        ),
        cloudSyncWarning: cloudWarning,
      ));
    } catch (e) {
      emit(ExportError('Excel Generation failed: $e'));
    }
  }

  Future<void> _onShareRequested(ShareRequested event, Emitter<ExportState> emit) async {
    try {
      await _exportService.shareFile(event.file, 'Timber Session Log Export: ${event.file.path.split("/").last}');
    } catch (e) {
      emit(ExportError('Failed to trigger sharing: $e'));
    }
  }

  Future<void> _onSessionSaveRequested(SessionSaveRequested event, Emitter<ExportState> emit) async {
    if (_session == null || _entries == null || _pricing == null) {
      emit(ExportError('Pricing summary is empty. Save aborted.'));
      return;
    }

    emit(ExportLoading(message: 'Saving session to history...'));
    try {
      await _sessionRepository.uploadSession(
        session: _session!,
        entries: _entries!,
        pricing: _pricing!,
      );
      emit(ExportInitial());
    } catch (e) {
      emit(ExportError('Supabase cloud backup failed: $e'));
    }
  }
}
