import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/class_classifier.dart';
import '../../../data/local/dao/entry_dao.dart';
import '../../../data/local/dao/pricing_dao.dart';
import '../../../data/local/dao/session_dao.dart';
import '../../../data/local/models/local_entry_model.dart';
import '../../../data/local/models/local_pricing_model.dart';
import '../../../data/local/models/local_session_model.dart';

// Entity structure for Review Screen
class ReviewData {
  final Map<LogClass, List<LocalEntryModel>> groupedEntries;
  final Map<LogClass, double> rates;
  final Map<LogClass, double> subtotals;
  final double totalAmount; // Sum of class subtotals
  final double deductionAmount;
  final String? deductionComment;
  final double finalTotal;

  const ReviewData({
    required this.groupedEntries,
    required this.rates,
    required this.subtotals,
    required this.totalAmount,
    required this.deductionAmount,
    this.deductionComment,
    required this.finalTotal,
  });

  ReviewData copyWith({
    Map<LogClass, List<LocalEntryModel>>? groupedEntries,
    Map<LogClass, double>? rates,
    Map<LogClass, double>? subtotals,
    double? totalAmount,
    double? deductionAmount,
    String? deductionComment,
    double? finalTotal,
  }) {
    return ReviewData(
      groupedEntries: groupedEntries ?? this.groupedEntries,
      rates: rates ?? this.rates,
      subtotals: subtotals ?? this.subtotals,
      totalAmount: totalAmount ?? this.totalAmount,
      deductionAmount: deductionAmount ?? this.deductionAmount,
      deductionComment: deductionComment ?? this.deductionComment,
      finalTotal: finalTotal ?? this.finalTotal,
    );
  }
}

// Events
abstract class ReviewEvent {}

class ReviewInitialized extends ReviewEvent {
  final String sessionId;
  ReviewInitialized(this.sessionId);
}

class RateUpdated extends ReviewEvent {
  final LogClass logClass;
  final double rate;
  RateUpdated(this.logClass, this.rate);
}

class ApplyRateToAll extends ReviewEvent {
  final double rate;
  ApplyRateToAll(this.rate);
}

class DeductionUpdated extends ReviewEvent {
  final double amount;
  DeductionUpdated(this.amount);
}

class CommentUpdated extends ReviewEvent {
  final String text;
  CommentUpdated(this.text);
}

class ReviewSubmitted extends ReviewEvent {}

class PricingSaved extends ReviewEvent {}

// States
abstract class ReviewState {}

class ReviewInitial extends ReviewState {}

class ReviewLoading extends ReviewState {}

class ReviewLoaded extends ReviewState {
  final ReviewData data;
  final String sessionId;
  final String? warningMessage;

  ReviewLoaded({
    required this.data,
    required this.sessionId,
    this.warningMessage,
  });

  ReviewLoaded copyWith({
    ReviewData? data,
    String? sessionId,
    String? warningMessage,
  }) {
    return ReviewLoaded(
      data: data ?? this.data,
      sessionId: sessionId ?? this.sessionId,
      warningMessage: warningMessage, // Allow setting to null explicitly
    );
  }
}

class ReviewError extends ReviewState {
  final String message;
  ReviewError(this.message);
}

@injectable
class ReviewBloc extends Bloc<ReviewEvent, ReviewState> {
  final SessionDao _sessionDao;
  final EntryDao _entryDao;
  final PricingDao _pricingDao;
  final _uuid = const Uuid();

  Timer? _autoSaveTimer;

  ReviewBloc({
    SessionDao? sessionDao,
    EntryDao? entryDao,
    PricingDao? pricingDao,
  })  : _sessionDao = sessionDao ?? SessionDao(),
        _entryDao = entryDao ?? EntryDao(),
        _pricingDao = pricingDao ?? PricingDao(),
        super(ReviewInitial()) {
    on<ReviewInitialized>(_onReviewInitialized);
    on<RateUpdated>(_onRateUpdated);
    on<ApplyRateToAll>(_onApplyRateToAll);
    on<DeductionUpdated>(_onDeductionUpdated);
    on<CommentUpdated>(_onCommentUpdated);
    on<ReviewSubmitted>(_onReviewSubmitted);
    on<PricingSaved>(_onPricingSaved);
  }

  Future<void> _onReviewInitialized(ReviewInitialized event, Emitter<ReviewState> emit) async {
    emit(ReviewLoading());
    try {
      final entries = await _entryDao.getEntriesBySessionId(event.sessionId);

      // Group entries by classification
      final grouped = <LogClass, List<LocalEntryModel>>{
        LogClass.classA: [],
        LogClass.classB: [],
        LogClass.secondClass: [],
        LogClass.thirdClass: [],
        LogClass.unclassified: [],
      };

      for (final entry in entries) {
        final lc = LogClass.values.firstWhere(
          (e) => e.name == entry.logClass,
          orElse: () => LogClass.unclassified,
        );
        grouped[lc]!.add(entry);
      }

      // Remove classifications with zero entries for cleaner loops
      grouped.removeWhere((key, value) => value.isEmpty);

      // Load pricing from local sqflite if available
      final existingPricing = await _pricingDao.getPricingBySessionId(event.sessionId);

      final rates = <LogClass, double>{};
      for (final lc in LogClass.values) {
        rates[lc] = 0.0;
      }

      double deduction = 0.0;
      String? comment;

      if (existingPricing != null) {
        rates[LogClass.classA] = existingPricing.classARate;
        rates[LogClass.classB] = existingPricing.classBRate;
        rates[LogClass.secondClass] = existingPricing.secondClassRate;
        rates[LogClass.thirdClass] = existingPricing.thirdClassRate;
        deduction = existingPricing.deductionAmount;
        comment = existingPricing.deductionComment;
      }

      final data = _calculateData(grouped, rates, deduction, comment);
      final warning = deduction > data.totalAmount ? 'Deduction cannot exceed subtotal' : null;

      emit(ReviewLoaded(
        data: data,
        sessionId: event.sessionId,
        warningMessage: warning,
      ));
    } catch (e) {
      emit(ReviewError('Failed to initialize pricing: $e'));
    }
  }

  void _onRateUpdated(RateUpdated event, Emitter<ReviewState> emit) {
    final currentState = state;
    if (currentState is ReviewLoaded) {
      final data = currentState.data;
      final rates = Map<LogClass, double>.from(data.rates);
      rates[event.logClass] = event.rate;

      final updatedData = _calculateData(
        data.groupedEntries,
        rates,
        data.deductionAmount,
        data.deductionComment,
      );

      final warning = data.deductionAmount > updatedData.totalAmount ? 'Deduction cannot exceed subtotal' : null;

      emit(ReviewLoaded(
        data: updatedData,
        sessionId: currentState.sessionId,
        warningMessage: warning,
      ));

      _scheduleSave();
    }
  }

  void _onApplyRateToAll(ApplyRateToAll event, Emitter<ReviewState> emit) {
    final currentState = state;
    if (currentState is ReviewLoaded) {
      final data = currentState.data;
      final rates = <LogClass, double>{};

      for (final lc in LogClass.values) {
        rates[lc] = event.rate;
      }

      final updatedData = _calculateData(
        data.groupedEntries,
        rates,
        data.deductionAmount,
        data.deductionComment,
      );

      final warning = data.deductionAmount > updatedData.totalAmount ? 'Deduction cannot exceed subtotal' : null;

      emit(ReviewLoaded(
        data: updatedData,
        sessionId: currentState.sessionId,
        warningMessage: warning,
      ));

      _scheduleSave();
    }
  }

  void _onDeductionUpdated(DeductionUpdated event, Emitter<ReviewState> emit) {
    final currentState = state;
    if (currentState is ReviewLoaded) {
      final data = currentState.data;
      final updatedData = _calculateData(
        data.groupedEntries,
        data.rates,
        event.amount,
        data.deductionComment,
      );

      final warning = event.amount > updatedData.totalAmount ? 'Deduction cannot exceed subtotal' : null;

      emit(ReviewLoaded(
        data: updatedData,
        sessionId: currentState.sessionId,
        warningMessage: warning,
      ));

      _scheduleSave();
    }
  }

  void _onCommentUpdated(CommentUpdated event, Emitter<ReviewState> emit) {
    final currentState = state;
    if (currentState is ReviewLoaded) {
      final data = currentState.data;
      final updatedData = data.copyWith(deductionComment: event.text);

      emit(ReviewLoaded(
        data: updatedData,
        sessionId: currentState.sessionId,
        warningMessage: currentState.warningMessage,
      ));

      _scheduleSave();
    }
  }

  Future<void> _onReviewSubmitted(ReviewSubmitted event, Emitter<ReviewState> emit) async {
    final currentState = state;
    if (currentState is ReviewLoaded) {
      try {
        final session = await _sessionDao.getSessionById(currentState.sessionId);
        if (session != null) {
          final updatedSession = session.copyWith(
            status: 'submitted',
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          );
          await _sessionDao.insertOrUpdateSession(updatedSession);
        }
      } catch (e) {
        emit(ReviewError('Failed to submit session: $e'));
      }
    }
  }

  Future<void> _onPricingSaved(PricingSaved event, Emitter<ReviewState> emit) async {
    final currentState = state;
    if (currentState is ReviewLoaded) {
      try {
        final data = currentState.data;
        final existing = await _pricingDao.getPricingBySessionId(currentState.sessionId);

        final localPricing = LocalPricingModel(
          id: existing?.id ?? _uuid.v4(),
          sessionId: currentState.sessionId,
          classARate: data.rates[LogClass.classA] ?? 0.0,
          classBRate: data.rates[LogClass.classB] ?? 0.0,
          secondClassRate: data.rates[LogClass.secondClass] ?? 0.0,
          thirdClassRate: data.rates[LogClass.thirdClass] ?? 0.0,
          deductionAmount: data.deductionAmount,
          deductionComment: data.deductionComment,
          totalAmount: data.totalAmount,
          finalTotal: data.finalTotal,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        );

        await _pricingDao.insertOrUpdatePricing(localPricing);
      } catch (e) {
        emit(ReviewError('Failed to auto-save pricing values: $e'));
      }
    }
  }

  void _scheduleSave() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 500), () {
      add(PricingSaved());
    });
  }

  ReviewData _calculateData(
    Map<LogClass, List<LocalEntryModel>> grouped,
    Map<LogClass, double> rates,
    double deduction,
    String? comment,
  ) {
    final subtotals = <LogClass, double>{};
    double totalAmount = 0.0;

    for (final lc in LogClass.values) {
      double classCFT = 0.0;
      if (grouped.containsKey(lc)) {
        classCFT = grouped[lc]!.fold(0.0, (sum, entry) => sum + entry.cft);
      }
      final rate = rates[lc] ?? 0.0;
      final sub = classCFT * rate;
      subtotals[lc] = sub;
      totalAmount += sub;
    }

    double finalTotal = totalAmount - deduction;
    if (finalTotal < 0.0) {
      finalTotal = 0.0; // Enforce lower limit
    }

    return ReviewData(
      groupedEntries: grouped,
      rates: rates,
      subtotals: subtotals,
      totalAmount: totalAmount,
      deductionAmount: deduction,
      deductionComment: comment,
      finalTotal: finalTotal,
    );
  }

  @override
  Future<void> close() {
    _autoSaveTimer?.cancel();
    return super.close();
  }
}
