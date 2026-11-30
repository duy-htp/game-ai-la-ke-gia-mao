import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef SocialJson = Map<String, dynamic>;

abstract interface class SocialRepository {
  Future<SocialJson> call(String method, [Map<String, Object?>? parameters]);
  Stream<void> changes();
}

class SocialFailure implements Exception {
  const SocialFailure(this.code);
  final String code;
}

final socialRepositoryProvider = Provider<SocialRepository?>((ref) => null);
