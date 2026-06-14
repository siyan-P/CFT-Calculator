import '../../data/local/models/local_session_model.dart';

class SessionSummary {
  final LocalSessionModel session;
  final int logCount;
  final double finalTotal;
  final bool isSynced;

  const SessionSummary({
    required this.session,
    required this.logCount,
    required this.finalTotal,
    required this.isSynced,
  });
}
