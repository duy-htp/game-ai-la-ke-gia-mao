import '../../release/release_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/localization_extension.dart';
import '../../../core/presentation/party_components.dart';
import '../../../core/presentation/presentation_preferences.dart';
import '../../../core/router/route_names.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final state = ref.watch(presentationPreferencesProvider);
    final controller = ref.read(presentationPreferencesProvider.notifier);
    const version = String.fromEnvironment('APP_VERSION');
    return Scaffold(
      appBar: AppBar(
        title: Text(l.settings),
        leading: BackButton(onPressed: () => context.go(RoutePaths.home)),
      ),
      body: SafeArea(
        child: ListView(
          padding: PartyTokens.pagePadding(context),
          children: [
            Text(
              l.presentationSettings,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: state.language,
              decoration: InputDecoration(labelText: l.languageSetting),
              items: const [
                DropdownMenuItem(value: 'vi', child: Text('Tiếng Việt')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: state.loaded
                  ? (value) => controller.update(language: value)
                  : null,
            ),
            SwitchListTile(
              title: Text(l.soundSetting),
              subtitle: Text(l.soundPlaceholder),
              value: state.sound,
              onChanged: state.loaded
                  ? (v) => controller.update(sound: v)
                  : null,
            ),
            SwitchListTile(
              title: Text(l.hapticSetting),
              value: state.haptics,
              onChanged: state.loaded
                  ? (v) => controller.update(haptics: v)
                  : null,
            ),
            SwitchListTile(
              title: Text(l.motionSetting),
              subtitle: Text(l.motionHint),
              value: state.reducedMotion,
              onChanged: state.loaded
                  ? (v) => controller.update(reducedMotion: v)
                  : null,
            ),
            if (state.saveFailed)
              PartyStatus(
                message: l.preferenceSaveError,
                onRetry: () => controller.update(),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.support_agent),
              title: Text(
                Localizations.localeOf(context).languageCode == 'vi'
                    ? 'Hỗ trợ & xóa tài khoản'
                    : 'Support & account deletion',
              ),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) =>
                    const Dialog.fullscreen(child: ReleaseSupportScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.shield_outlined),
              title: Text(l.socialPrivacyShortcut),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('${RoutePaths.social}?page=privacy'),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l.privacyAndPurchases),
              subtitle: Text(l.privacyPurchaseHint),
              onTap: () => context.go(RoutePaths.profile),
            ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(l.helpTitle),
              onTap: () => context.go(RoutePaths.help),
            ),
            if (version.isNotEmpty)
              ListTile(
                title: Text(l.appVersionLabel),
                subtitle: const Text(version),
              ),
          ],
        ),
      ),
    );
  }
}
