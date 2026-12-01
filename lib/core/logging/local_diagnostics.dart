import 'package:flutter_riverpod/flutter_riverpod.dart';

// Fixed identifiers only: no arbitrary error bodies, UID, tokens or game data.
enum DiagnosticEvent {
  startup,
  authentication,
  rpc,
  recovery,
  synchronization,
  purchase,
  rewardDelay,
  deletion,
  configuration,
}

enum DiagnosticCategory { unavailable, timeout, rejected, pending }

class LocalDiagnostics {
  static final shared = LocalDiagnostics();
  final List<String> _events = [];
  void record(DiagnosticEvent event, DiagnosticCategory category) {
    _events.add(
      '${DateTime.now().toUtc().toIso8601String()} ${event.name} ${category.name}',
    );
    if (_events.length > 50) _events.removeAt(0);
  }

  List<String> get snapshot => List.unmodifiable(_events);
}

final localDiagnosticsProvider = Provider((ref) => LocalDiagnostics.shared);
