import '../../core/logging/local_diagnostics.dart';
export '../../core/logging/local_diagnostics.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final releaseClientProvider = Provider<SupabaseClient?>((ref) => null);
final releaseConfigurationProvider = FutureProvider<Map<String, dynamic>?>((
  ref,
) async {
  final client = ref.watch(releaseClientProvider);
  if (client == null) return null;
  try {
    return Map<String, dynamic>.from(
      await client
              .rpc('get_release_configuration')
              .timeout(const Duration(seconds: 5))
          as Map,
    );
  } catch (_) {
    ref
        .read(localDiagnosticsProvider)
        .record(DiagnosticEvent.configuration, DiagnosticCategory.unavailable);
    return null;
  }
});

enum UpdateRequirement { unknown, current, optional, required }

UpdateRequirement compareBuild(int? build, int minimum, int latest) {
  if (build == null || build < 1 || minimum < 0 || latest < minimum)
    return UpdateRequirement.unknown;
  if (build < minimum) return UpdateRequirement.required;
  if (build < latest) return UpdateRequirement.optional;
  return UpdateRequirement.current;
}

bool maintenanceActive(Map<String, dynamic> config, DateTime now) {
  if (config['maintenance_enabled'] != true) return false;
  final start = DateTime.tryParse('${config['maintenance_starts_at']}');
  final end = DateTime.tryParse('${config['maintenance_ends_at']}');
  return (start == null || !now.isBefore(start)) &&
      (end == null || now.isBefore(end));
}

final buildMetadataProvider = FutureProvider<Map<String, String>>((ref) async {
  try {
    final values = await const MethodChannel('ai_la_ke_gia_mao/build_metadata')
        .invokeMapMethod<String, String>('get');
    return values ?? const {};
  } catch (_) {
    return const {};
  }
});

class DeletionNotice extends Notifier<String> {
  @override
  String build() => '';
  void accepted(bool removed) =>
      state = removed ? 'auth_removed' : 'access_revoked';
}

final deletionNoticeProvider = NotifierProvider<DeletionNotice, String>(
  DeletionNotice.new,
);
