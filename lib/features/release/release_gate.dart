import 'dart:async';

import '../../core/recovery/recovery_controller.dart';
import '../auth/application/google_auth_controller.dart';
import '../monetization/application/monetization_controller.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/application/app_session_controller.dart';
import '../auth/application/app_session_state.dart';
import 'release_service.dart';
import 'release_screen.dart';

class ReleaseGate extends ConsumerStatefulWidget {
  const ReleaseGate({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<ReleaseGate> createState() => _ReleaseGateState();
}

class _ReleaseGateState extends ConsumerState<ReleaseGate>
    with WidgetsBindingObserver {
  Timer? timer;
  bool supportOpen = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => ref.invalidate(releaseConfigurationProvider),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed)
      ref.invalidate(releaseConfigurationProvider);
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void support() => setState(() => supportOpen = true);
  @override
  Widget build(BuildContext context) {
    ref.listen(appSessionControllerProvider, (_, next) {
      if (next is AppSessionRecoverableError ||
          next is AppSessionFatalConfigurationError)
        ref
            .read(localDiagnosticsProvider)
            .record(DiagnosticEvent.startup, DiagnosticCategory.unavailable);
    });
    ref.listen(googleAuthControllerProvider, (_, next) {
      if (next.error != null)
        ref
            .read(localDiagnosticsProvider)
            .record(
              DiagnosticEvent.authentication,
              DiagnosticCategory.rejected,
            );
    });
    ref.listen(recoveryControllerProvider, (_, next) {
      if (next.status == RecoveryStatus.failed)
        ref
            .read(localDiagnosticsProvider)
            .record(DiagnosticEvent.recovery, DiagnosticCategory.unavailable);
    });
    ref.listen(monetizationControllerProvider, (_, next) {
      if (next.error != null)
        ref
            .read(localDiagnosticsProvider)
            .record(DiagnosticEvent.purchase, DiagnosticCategory.unavailable);
    });
    final config = ref.watch(releaseConfigurationProvider).asData?.value;
    final session = ref.watch(appSessionControllerProvider);
    final active = session is AppSessionReady && session.room != null;
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios'
        : 'android';
    final buildString =
        ref.watch(buildMetadataProvider).asData?.value['build'] ?? '';
    final requirement = config == null
        ? UpdateRequirement.unknown
        : compareBuild(
            int.tryParse(buildString),
            config['${platform}_min_build'] as int? ?? 0,
            config['${platform}_latest_build'] as int? ?? 0,
          );
    final maintenance =
        config != null && maintenanceActive(config, DateTime.now().toUtc());
    final blocked =
        !active && (maintenance || requirement == UpdateRequirement.required);
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final language = vi ? 'vi' : 'en';
    final kind = maintenance
        ? 'maintenance'
        : requirement == UpdateRequirement.required
        ? 'required'
        : 'update';
    final message = config?['${kind}_$language'] as String? ?? '';
    return Stack(
      children: [
        Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(
                child: Material(
                  child: SafeArea(
                    bottom: false,
                    child: Row(
                      children: [
                        if (maintenance ||
                            requirement == UpdateRequirement.required ||
                            requirement == UpdateRequirement.optional)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    message.isEmpty
                                        ? (vi
                                              ? 'Có thông báo dịch vụ / cập nhật.'
                                              : 'Service / update notice available.')
                                        : message,
                                  ),
                                  if (requirement ==
                                          UpdateRequirement.optional &&
                                      config?['${platform}_store_url']
                                          is String)
                                    SelectableText(
                                      config!['${platform}_store_url']
                                          as String,
                                    ),
                                ],
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        TextButton(
                          onPressed: support,
                          child: Text(vi ? 'Hỗ trợ' : 'Support'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  // Keep the Navigator alive: maintenance must not destroy recovery/game state.
                  ExcludeSemantics(
                    excluding: blocked,
                    child: ExcludeFocus(
                      excluding: blocked,
                      child: widget.child,
                    ),
                  ),
                  if (blocked)
                    Positioned.fill(
                      child: Material(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  message.isEmpty
                                      ? (vi
                                            ? 'Dịch vụ tạm bảo trì hoặc cần cập nhật ứng dụng.'
                                            : 'Maintenance or an app update is required.')
                                      : message,
                                ),
                                if (config?['${platform}_store_url'] is String)
                                  SelectableText(
                                    config!['${platform}_store_url'] as String,
                                  ),
                                TextButton(
                                  onPressed: () => ref.invalidate(
                                    releaseConfigurationProvider,
                                  ),
                                  child: Text(vi ? 'Thử lại' : 'Retry'),
                                ),
                                TextButton(
                                  onPressed: support,
                                  child: Text(
                                    vi
                                        ? 'Hỗ trợ / Xóa tài khoản'
                                        : 'Support / Delete account',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (supportOpen)
          Positioned.fill(
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => ReleaseSupportScreen(
                  onClose: () => setState(() => supportOpen = false),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
