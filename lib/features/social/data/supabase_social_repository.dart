import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/social_repository.dart';

class SupabaseSocialRepository implements SocialRepository {
  SupabaseSocialRepository(this.client);
  final SupabaseClient client;
  @override
  Future<SocialJson> call(
    String method, [
    Map<String, Object?>? parameters,
  ]) async {
    try {
      final value = await client.rpc<Object?>(method, params: parameters);
      final result = value is List
          ? <String, dynamic>{'items': value}
          : value == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(value as Map);
      if (result['error'] case final String code) throw SocialFailure(code);
      return result;
    } on SocialFailure {
      rethrow;
    } on SocketException {
      throw const SocialFailure('network');
    } on TimeoutException {
      throw const SocialFailure('network');
    } catch (_) {
      throw const SocialFailure('social_failed');
    }
  }

  @override
  Stream<void> changes() {
    final uid = client.auth.currentUser?.id;
    if (uid == null) return const Stream.empty();
    late final StreamController<void> controller;
    var active = true;
    final channel = client.channel(
      'social:$uid',
      opts: const RealtimeChannelConfig(private: true),
    );
    controller = StreamController<void>(
      onListen: () {
        channel
            .onBroadcast(
              event: 'social_changed',
              callback: (_) {
                if (active && !controller.isClosed) controller.add(null);
              },
            )
            .subscribe((status, _) {
              if (active &&
                  status == RealtimeSubscribeStatus.subscribed &&
                  !controller.isClosed)
                controller.add(null);
            });
      },
      onCancel: () async {
        active = false;
        await client.removeChannel(channel);
      },
    );
    return controller.stream;
  }
}
