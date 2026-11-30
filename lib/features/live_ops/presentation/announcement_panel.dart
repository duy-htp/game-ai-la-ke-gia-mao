import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/localization_extension.dart';
import '../../auth/application/app_session_controller.dart';
import '../../auth/application/app_session_state.dart';
import '../../social/domain/social_repository.dart';

final announcementsProvider = FutureProvider.autoDispose<List<SocialJson>>((
  ref,
) async {
  final uid = ref.watch(
    appSessionControllerProvider.select(
      (s) => s is AppSessionReady ? s.profile.id : null,
    ),
  );
  final repo = ref.watch(socialRepositoryProvider);
  if (uid == null || repo == null) return [];
  final data = await repo.call('get_live_announcements');
  return (data['items'] as List? ?? [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
});

class AnnouncementPanel extends ConsumerStatefulWidget {
  const AnnouncementPanel({super.key});
  @override
  ConsumerState<AnnouncementPanel> createState() => _AnnouncementPanelState();
}

class _AnnouncementPanelState extends ConsumerState<AnnouncementPanel>
    with WidgetsBindingObserver {
  Timer? expiry;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed)
      ref.invalidate(announcementsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(announcementsProvider);
    return data.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => TextButton(
        onPressed: () => ref.invalidate(announcementsProvider),
        child: Text(context.l10n.announcementsRetry),
      ),
      data: (items) {
        final now = DateTime.now().toUtc();
        final visible = items
            .where(
              (i) => DateTime.parse(i['expires_at'] as String).isAfter(now),
            )
            .toList();
        expiry?.cancel();
        if (visible.isNotEmpty) {
          final dates =
              visible
                  .map((i) => DateTime.parse(i['expires_at'] as String))
                  .toList()
                ..sort();
          expiry = Timer(
            dates.first.difference(now) + const Duration(milliseconds: 1),
            () {
              if (mounted) setState(() {});
            },
          );
        }
        final lang = Localizations.localeOf(context).languageCode == 'vi'
            ? 'vi'
            : 'en';
        return Column(
          children: [
            for (final row in visible)
              Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: Text(row['title_$lang'] as String),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(row['body_$lang'] as String),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
