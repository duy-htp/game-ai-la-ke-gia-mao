import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/localization_extension.dart';
import '../../../core/presentation/party_components.dart';
import '../../../core/presentation/presentation_preferences.dart';
import '../../../core/router/route_names.dart';

class FirstPlayGuide extends ConsumerWidget {
  const FirstPlayGuide({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(presentationPreferencesProvider);
    if (!settings.loaded || settings.introComplete)
      return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.introTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                TextButton.icon(
                  onPressed: () => context.go(RoutePaths.help),
                  icon: const Icon(Icons.help_outline),
                  label: Text(context.l10n.introStart),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(presentationPreferencesProvider.notifier)
                      .update(introComplete: true),
                  child: Text(context.l10n.skipIntro),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});
  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  int step = 0;
  Future<void> finish() async {
    await ref
        .read(presentationPreferencesProvider.notifier)
        .update(introComplete: true);
    if (mounted) context.go(RoutePaths.home);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.helpTitle),
        leading: BackButton(onPressed: () => context.go(RoutePaths.home)),
      ),
      body: SafeArea(
        child: ListView(
          padding: PartyTokens.pagePadding(context),
          children: [
            Semantics(
              label: '${step + 1} / 5',
              child: LinearProgressIndicator(value: (step + 1) / 5),
            ),
            const SizedBox(height: 24),
            PartyEntrance(
              key: ValueKey(step),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          [
                            Icons.meeting_room_outlined,
                            Icons.visibility_off_outlined,
                            Icons.forum_outlined,
                            Icons.how_to_vote_outlined,
                            Icons.emoji_events_outlined,
                          ][step],
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l.helpStepTitle('$step'),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      Text(l.helpStepBody('$step')),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: step == 4 ? finish : () => setState(() => step++),
              child: Text(step == 4 ? l.finishIntro : l.nextStep),
            ),
            if (step > 0)
              TextButton(
                onPressed: () => setState(() => step--),
                child: Text(l.previousStep),
              ),
            TextButton(onPressed: finish, child: Text(l.skipIntro)),
          ],
        ),
      ),
    );
  }
}
