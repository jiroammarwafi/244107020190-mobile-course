import '../../../../core/failures.dart';

/// Kontrak layanan push notification di layer domain (bebas package Firebase/Flutter).
abstract class PushRepository {
  String? get currentToken;

  Future<Failure?> initialize({
    required void Function(String route) onNavigate,
    required Future<void> Function(String token) onToken,
  });

  Future<Failure?> subscribeTopic(String topic);

  Future<Failure?> unsubscribeTopic(String topic);
}
