import 'package:flutter_test/flutter_test.dart';
import 'package:ai_la_ke_gia_mao/features/release/release_service.dart';

void main() {
  test('numeric build thresholds and missing information', () {
    expect(compareBuild(9, 10, 11), UpdateRequirement.required);
    expect(compareBuild(10, 10, 11), UpdateRequirement.optional);
    expect(compareBuild(11, 10, 11), UpdateRequirement.current);
    expect(compareBuild(100, 9, 11), UpdateRequirement.current);
    expect(compareBuild(null, 10, 11), UpdateRequirement.unknown);
    expect(compareBuild(10, 12, 11), UpdateRequirement.unknown);
  });
  test('maintenance respects UTC window and end boundary', () {
    final config = <String, dynamic>{
      'maintenance_enabled': true,
      'maintenance_starts_at': '2026-12-01T01:00:00Z',
      'maintenance_ends_at': '2026-12-01T02:00:00Z',
    };
    expect(
      maintenanceActive(config, DateTime.parse('2026-12-01T00:59:59Z')),
      false,
    );
    expect(
      maintenanceActive(config, DateTime.parse('2026-12-01T01:00:00Z')),
      true,
    );
    expect(
      maintenanceActive(config, DateTime.parse('2026-12-01T02:00:00Z')),
      false,
    );
  });
  test('diagnostics bounded and typed without arbitrary error payloads', () {
    final diagnostics = LocalDiagnostics();
    for (var i = 0; i < 100; i++) {
      diagnostics.record(DiagnosticEvent.deletion, DiagnosticCategory.pending);
    }
    expect(diagnostics.snapshot.length, 50);
    expect(
      diagnostics.snapshot.every((e) => e.endsWith('deletion pending')),
      true,
    );
    expect(() => diagnostics.snapshot.clear(), throwsUnsupportedError);
  });
}
