import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/localization_extension.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../social/domain/social_repository.dart';

class ReportDialog extends ConsumerStatefulWidget {
  const ReportDialog({super.key, required this.code});
  final String code;
  @override
  ConsumerState<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<ReportDialog> {
  final description = TextEditingController();
  String category = 'name';
  bool busy = false;
  String? error;
  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (busy) return;
    final before = ref.read(appSessionControllerProvider);
    final generation = ref
        .read(appSessionControllerProvider.notifier)
        .contextGeneration;
    if (before is! AppSessionReady) return;
    bool valid() =>
        mounted &&
        ref.read(appSessionControllerProvider) is AppSessionReady &&
        (ref.read(
              appSessionControllerProvider,
            ) as AppSessionReady).profile.id ==
            before.profile.id &&
        ref.read(appSessionControllerProvider.notifier).contextGeneration ==
            generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = ref.read(socialRepositoryProvider);
      if (repo == null) throw const SocialFailure('social_failed');
      await repo.call('report_player', {
        'p_code': widget.code,
        'p_category': category,
        'p_description': description.text.trim(),
      });
      if (!valid()) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.reportSent)));
      Navigator.pop(context);
    } catch (e) {
      if (valid())
        setState(() => error = e is SocialFailure ? e.code : 'social_failed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appSessionControllerProvider, (before, after) {
      if (after is! AppSessionReady ||
          (before is AppSessionReady &&
              (before.profile.id != after.profile.id ||
                  before.room?.roomId != after.room?.roomId ||
                  before.game?.gameId != after.game?.gameId))) {
        final route = ModalRoute.of(context);
        final navigator = Navigator.of(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && route != null && route.isActive)
            navigator.removeRoute(route);
        });
      }
    });
    return AlertDialog(
      title: Text(context.l10n.reportPlayer),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.code),
            Text(context.l10n.reportPrivacy),
            DropdownButtonFormField<String>(
              initialValue: category,
              items: [
                for (final key in [
                  'name',
                  'harassment',
                  'cheating',
                  'spam',
                  'other',
                ])
                  DropdownMenuItem(
                    value: key,
                    child: Text(context.l10n.reportCategory(key)),
                  ),
              ],
              onChanged: busy ? null : (v) => setState(() => category = v!),
            ),
            TextField(
              controller: description,
              maxLength: 500,
              maxLines: 4,
              enabled: !busy,
              decoration: InputDecoration(
                labelText: context.l10n.reportDescription,
              ),
            ),
            if (error != null) Text(context.l10n.reportError(error!)),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: busy ? null : send,
          child: Text(context.l10n.reportPlayer),
        ),
      ],
    );
  }
}
