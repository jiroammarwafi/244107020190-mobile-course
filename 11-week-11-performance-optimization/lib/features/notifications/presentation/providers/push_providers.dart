import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../data/repositories/push_repository_impl.dart';
import '../../domain/repositories/push_repository.dart';

final pushRepositoryProvider = Provider<PushRepository>((ref) {
  return PushRepositoryImpl();
});

final fcmTokenPreviewProvider = Provider<String>((ref) {
  final token = ref.watch(pushRepositoryProvider).currentToken;
  return formatTokenPreview(token);
});

final rawFcmTokenProvider = Provider<String?>((ref) {
  return ref.watch(pushRepositoryProvider).currentToken;
});
