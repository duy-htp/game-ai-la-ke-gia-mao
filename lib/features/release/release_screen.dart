import '../../core/localization/localization_extension.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/presentation/party_components.dart';
import '../auth/application/app_session_controller.dart';
import 'release_service.dart';

// This screen also remains reachable before login and from active gameplay.
class ReleaseSupportScreen extends ConsumerStatefulWidget {
  const ReleaseSupportScreen({super.key, this.onClose});
  final VoidCallback? onClose;
  @override
  ConsumerState<ReleaseSupportScreen> createState() =>
      _ReleaseSupportScreenState();
}

class _ReleaseSupportScreenState extends ConsumerState<ReleaseSupportScreen> {
  bool busy = false;
  String status = '';
  final requestId = const Uuid().v4();
  bool get vi => Localizations.localeOf(context).languageCode == 'vi';
  String tr(String viText, String enText) => vi ? viText : enText;
  Future<void> deleteAccount() async {
    final client = ref.read(releaseClientProvider);
    if (client == null || client.auth.currentSession == null) return;
    final diagnostics = ref.read(localDiagnosticsProvider);
    final notice = ref.read(deletionNoticeProvider.notifier);
    final sessionController = ref.read(appSessionControllerProvider.notifier);
    setState(() {
      busy = true;
      status = '';
    });
    try {
      // Refresh proves possession of the current refresh session; getUser bypasses cache.
      await client.auth.refreshSession();
      final user = (await client.auth.getUser()).user;
      if (user == null || user.id != client.auth.currentUser?.id)
        throw StateError('identity_changed');
      final preparation = await client.rpc('prepare_account_deletion') as Map;
      if (!mounted) return;
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            tr('Xóa tài khoản vĩnh viễn?', 'Permanently delete account?'),
          ),
          content: SingleChildScrollView(
            child: Text(
              tr(
                'Bạn sẽ mất quyền truy cập hồ sơ, coins, XP và vật phẩm. Bạn bè và lời mời sẽ bị xóa. Lịch sử trận và bằng chứng giao dịch/báo cáo tối thiểu có thể được giữ để bảo vệ tính toàn vẹn. Trận đang chơi tiếp tục theo thời gian hiện có. Không chuyển quyền mua Remove Ads sang tài khoản khác và không tự động hoàn tiền. Hành động này không thể hoàn tác.',
                'You lose access to your profile, coins, XP and cosmetics. Friends and invitations are removed. Minimum match, transaction and report evidence may be retained for integrity. Active games continue under existing timers. Remove Ads is not transferred to another account and deletion does not automatically refund purchases. This cannot be undone.',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Hủy', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                tr('Xác nhận xóa vĩnh viễn', 'Confirm permanent deletion'),
              ),
            ),
          ],
        ),
      );
      if (accepted != true) return;
      if (client.auth.currentUser?.id != user.id)
        throw StateError('identity_changed');
      final result = await client.rpc(
        'request_account_deletion',
        params: {
          'p_request_id': requestId,
          'p_confirmation': preparation['confirmation'],
        },
      ) as Map;
      if (result['state'] != 'access_revoked' &&
          result['state'] != 'auth_removed')
        throw StateError('unconfirmed');
      // Durable backend acceptance is the boundary. Cleanup may need reconciliation.
      var removed = result['state'] == 'auth_removed';
      try {
        final response = await client.functions.invoke('account-deletion');
        removed =
            response.data is Map && response.data['state'] == 'auth_removed';
      } catch (_) {
        /* Accepted request is retained for trusted reconciliation. */
      }
      notice.accepted(removed);
      if (client.auth.currentUser == null ||
          client.auth.currentUser?.id == user.id) {
        await client.auth.signOut(scope: SignOutScope.local);
        await sessionController.initialize();
      }
      if (mounted)
        setState(
          () => status = removed
              ? tr(
                  'Đã xóa danh tính đăng nhập. Các bản ghi lưu giữ giới hạn được xử lý theo chính sách.',
                  'Login identity removed. Limited retained records follow the retention policy.',
                )
              : tr(
                  'Đã khóa truy cập. Yêu cầu đang chờ hoàn tất phía máy chủ; chưa xác nhận xóa danh tính.',
                  'Access revoked. Server completion is pending; identity removal is not yet confirmed.',
                ),
        );
    } catch (_) {
      diagnostics.record(
        DiagnosticEvent.deletion,
        DiagnosticCategory.unavailable,
      );
      if (mounted)
        setState(
          () => status = tr(
            'Chưa thể xác nhận hoàn tất. Kiểm tra trạng thái hoặc thử lại. Tài khoản quản trị cần quy trình riêng.',
            'Completion could not be confirmed. Check status or retry. Administrators require separate deprovisioning.',
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> checkStatus() async {
    if (busy) return;
    setState(() => busy = true);
    final notice = ref.read(deletionNoticeProvider.notifier);
    final sessionController = ref.read(appSessionControllerProvider.notifier);
    final client = ref.read(releaseClientProvider);
    final uid = client?.auth.currentUser?.id;
    try {
      final result = await client?.rpc('account_deletion_status');
      if (result != null &&
          client != null &&
          client.auth.currentUser?.id == uid) {
        var removed = false;
        try {
          final response = await client.functions.invoke('account-deletion');
          removed =
              response.data is Map && response.data['state'] == 'auth_removed';
        } catch (_) {}
        notice.accepted(removed);
        if (client.auth.currentUser == null ||
            client.auth.currentUser?.id == uid) {
          await client.auth.signOut(scope: SignOutScope.local);
          await sessionController.initialize();
        }
        if (mounted)
          setState(
            () => status = removed
                ? tr('Đã xóa danh tính đăng nhập.', 'Login identity removed.')
                : tr(
                    'Đã khóa truy cập; máy chủ cần hoàn tất yêu cầu.',
                    'Access revoked; server reconciliation is pending.',
                  ),
          );
      } else if (mounted)
        setState(() => status = tr('Chưa có yêu cầu.', 'No request recorded.'));
    } catch (_) {
      if (mounted)
        setState(
          () =>
              status = tr('Không lấy được trạng thái.', 'Status unavailable.'),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const contact = String.fromEnvironment('SUPPORT_CONTACT');
    final metadata = ref.watch(buildMetadataProvider).asData?.value ?? {};
    final version = metadata['version'] ?? 'unknown';
    final build = metadata['build'] ?? 'unknown';
    final signedIn =
        ref.watch(releaseClientProvider)?.auth.currentSession != null;
    final deletionNotice = ref.watch(deletionNoticeProvider);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: busy ? () {} : widget.onClose),
          title: Text(tr('Hỗ trợ & tài khoản', 'Support & account')),
        ),
        body: SafeArea(
          child: ListView(
            padding: PartyTokens.pagePadding(context),
            children: [
              if (deletionNotice.isNotEmpty)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    deletionNotice == 'auth_removed'
                        ? tr(
                            'Đã xóa danh tính đăng nhập. Bản ghi lưu giữ giới hạn còn theo chính sách.',
                            'Login identity removed. Limited records remain under the retention policy.',
                          )
                        : tr(
                            'Đã khóa truy cập; đang chờ máy chủ xóa danh tính.',
                            'Access revoked; server identity removal is pending.',
                          ),
                  ),
                ),
              Text(
                tr(
                  'Phiên bản $version • Build $build',
                  'Version $version • Build $build',
                ),
              ),
              SelectableText(
                contact.isEmpty
                    ? tr(
                        'Thông tin liên hệ hỗ trợ chưa được cấu hình.',
                        'Support contact is not configured.',
                      )
                    : contact,
              ),
              const SizedBox(height: 16),
              ExpansionTile(
                title: Text(context.l10n.helpTitle),
                children: [
                  for (var step = 0; step < 5; step++)
                    ListTile(
                      title: Text(context.l10n.helpStepTitle('$step')),
                      subtitle: Text(context.l10n.helpStepBody('$step')),
                    ),
                ],
              ),
              for (final entry in [
                [
                  tr('Tài khoản', 'Account'),
                  tr(
                    'Khách chỉ khôi phục được khi còn phiên trên thiết bị. Google đã liên kết dùng đăng nhập Google đã có; không tạo hồ sơ mới.',
                    'Guest access relies on the device session. Linked Google accounts use returning Google login; do not create a new profile.',
                  ),
                ],
                [
                  tr('Phòng & kết nối', 'Rooms & connection'),
                  tr(
                    'Nhờ chủ phòng cung cấp mã. Khi mất mạng, kết nối lại và dùng Thử lại; không xóa dữ liệu ứng dụng.',
                    'Ask the host for the room code. Reconnect and use Retry after network loss; do not clear app data.',
                  ),
                ],
                [
                  tr('Quảng cáo nhận thưởng', 'Rewarded ads'),
                  tr(
                    'Chỉ nhận +50 coins sau xác minh máy chủ, tối đa 10 lượt mỗi ngày UTC. Phản hồi có thể chậm; không tự cộng thưởng.',
                    'Only server verification grants +50 coins, up to 10 grants per UTC day. Verification may be delayed.',
                  ),
                ],
                [
                  tr('Mua & khôi phục', 'Purchase & restore'),
                  tr(
                    'Dùng Khôi phục giao dịch tại hồ sơ với đúng tài khoản cửa hàng và game. Không bảo đảm chuyển Remove Ads sang UID khác hoặc hoàn tiền.',
                    'Use Restore in Profile with the correct store and game accounts. Transfer to another UID and refunds are not guaranteed.',
                  ),
                ],
                [
                  tr('Cộng đồng & quyền riêng tư', 'Community & privacy'),
                  tr(
                    'Tôn trọng người chơi; không quấy rối, spam, gian lận hoặc dùng tên xúc phạm. Dùng Chặn và Báo cáo. Xét báo cáo chưa phải hệ thống cấm tự động.',
                    'Respect others; no harassment, spam, cheating or offensive names. Use Block and Report. Report review is not an automatic ban system.',
                  ),
                ],
              ])
                ExpansionTile(
                  title: Text(entry[0]),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(entry[1]),
                    ),
                  ],
                ),
              for (final entry in const {
                'PRIVACY_URL': String.fromEnvironment('PRIVACY_URL'),
                'TERMS_URL': String.fromEnvironment('TERMS_URL'),
                'DELETION_URL': String.fromEnvironment('DELETION_URL'),
              }.entries)
                ListTile(
                  title: Text(switch (entry.key) {
                    'PRIVACY_URL' => tr(
                      'Chính sách quyền riêng tư',
                      'Privacy Policy',
                    ),
                    'TERMS_URL' => tr('Điều khoản sử dụng', 'Terms of Service'),
                    _ => tr(
                      'Yêu cầu xóa ngoài ứng dụng',
                      'External deletion request',
                    ),
                  }),
                  subtitle: SelectableText(
                    entry.value.isEmpty
                        ? tr(
                            'Chưa công bố — cần duyệt trước phát hành',
                            'Not published — release review required',
                          )
                        : entry.value,
                  ),
                ),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) {
                    final report =
                        'version=$version build=$build\n${ref.read(localDiagnosticsProvider).snapshot.join('\n')}';
                    return AlertDialog(
                      title: Text(
                        tr('Xem chẩn đoán cục bộ', 'Review local diagnostics'),
                      ),
                      content: SingleChildScrollView(
                        child: SelectableText(report),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Clipboard.setData(ClipboardData(text: report)),
                          child: Text(
                            tr('Sao chép để tự gửi', 'Copy to share manually'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                child: Text(
                  tr(
                    'Xem chẩn đoán — không tự gửi',
                    'Review diagnostics — never sent automatically',
                  ),
                ),
              ),
              if (signedIn) ...[
                const Divider(),
                FilledButton(
                  onPressed: busy ? null : deleteAccount,
                  child: Text(
                    busy
                        ? tr('Đang xử lý…', 'Processing…')
                        : tr('Xóa tài khoản', 'Delete account'),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : checkStatus,
                  child: Text(
                    tr('Kiểm tra trạng thái xóa', 'Check deletion status'),
                  ),
                ),
              ],
              if (status.isNotEmpty)
                Semantics(liveRegion: true, child: Text(status)),
            ],
          ),
        ),
      ),
    );
  }
}
