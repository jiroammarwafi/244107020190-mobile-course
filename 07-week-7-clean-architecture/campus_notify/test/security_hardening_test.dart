import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/core/monitoring/telemetry_service.dart';
import 'package:campus_notify/features/ai_assistant/data/datasources/ai_key_store.dart';
import 'package:campus_notify/features/ai_assistant/data/repositories/ai_repository_impl.dart';
import 'package:campus_notify/features/announcements/data/datasources/api_client.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/home_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/auth/data/datasources/token_store.dart';
import 'package:campus_notify/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/notifications/domain/repositories/push_repository.dart';
import 'package:campus_notify/features/notifications/presentation/providers/push_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySecureStorage extends FlutterSecureStorage {
  _InMemorySecureStorage() : super();

  final Map<String, String> _data = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _data[key];

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.clear();
  }
}

class _SpyAuthRepository implements AuthRepository {
  _SpyAuthRepository({this.failRefresh = true});

  final bool failRefresh;
  int logoutCalls = 0;

  @override
  Future<({bool isLoggedIn, Failure? failure})> hasActiveSession() async =>
      (isLoggedIn: false, failure: null);

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async => (session: null, failure: const AuthFailure('Not implemented'));

  @override
  Future<Failure?> logout() async {
    logoutCalls++;
    return null;
  }

  @override
  Future<({String? accessToken, Failure? failure})> refreshAccessToken() async {
    if (failRefresh) {
      return (
        accessToken: null,
        failure: const AuthFailure('Refresh token ditolak.'),
      );
    }
    return (accessToken: 'renewed-token', failure: null);
  }
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onFetch(options);
}

class _EmptyAnnouncementRepo implements AnnouncementRepository {
  @override
  Future<({Announcement? item, Failure? failure})> fetchAnnouncementById(
    String id,
  ) async => (item: null, failure: null);

  @override
  Future<({List<Announcement> items, Failure? failure})> fetchAnnouncements({
    bool forceRefresh = false,
  }) async => (items: const <Announcement>[], failure: null);
}

class _MockPushRepo implements PushRepository {
  @override
  String? get currentToken => 'mock-fcm-token-rahasia-123456';

  @override
  Future<Failure?> initialize({
    required void Function(String route) onNavigate,
    required Future<void> Function(String token) onToken,
  }) async => null;

  @override
  Future<Failure?> subscribeTopic(String topic) async => null;

  @override
  Future<Failure?> unsubscribeTopic(String topic) async => null;
}

void main() {
  group('Secure Storage & Token Isolation (M1/M9)', () {
    test(
      'TokenStore.clear() tidak menghapus API key milik AiKeyStore',
      () async {
        final sharedStorage = _InMemorySecureStorage();
        final tokenStore = TokenStore(storage: sharedStorage);
        final aiKeyStore = AiKeyStore(storage: sharedStorage);

        await tokenStore.save(access: 'acc-1', refresh: 'ref-1');
        await aiKeyStore.saveApiKey('AIzaSy-test-key-only');

        await tokenStore.clear();

        expect(await tokenStore.readAccess(), isNull);
        expect(await tokenStore.readRefresh(), isNull);
        expect(await aiKeyStore.readApiKey(), equals('AIzaSy-test-key-only'));
      },
    );

    test(
      'AuthRepositoryImpl.login() tidak menyisipkan email mentah di token',
      () async {
        final store = TokenStore(storage: _InMemorySecureStorage());
        final repo = AuthRepositoryImpl(tokenStore: store);

        final result = await repo.login(
          email: 'mahasiswa.rahasia@polinema.ac.id',
          password: 'password123',
        );

        expect(result.failure, isNull);
        expect(result.session?.access, isNot(contains('mahasiswa.rahasia')));
        expect(result.session?.refresh, isNot(contains('polinema.ac.id')));
      },
    );
  });

  group('Network, HTTPS & Pinning Negative Tests (M5)', () {
    test('buildApiClient menolak URL non-HTTPS (cleartext http)', () {
      final store = TokenStore(storage: _InMemorySecureStorage());
      final auth = _SpyAuthRepository();

      expect(
        () => buildApiClient(
          store,
          auth,
          baseUrl: 'http://insecure.example-campus.test',
        ),
        throwsArgumentError,
      );
    });

    test(
      'buildPinnedHttpClient menolak bytes sertifikat kosong atau rusak',
      () {
        expect(() => buildPinnedHttpClient(const []), throwsArgumentError);
        expect(
          () => buildPinnedHttpClient(utf8.encode('not-a-valid-pem')),
          throwsA(isA<TlsException>()),
        );
      },
    );

    test(
      '401 saat refresh gagal memanggil logout dan meneruskan error',
      () async {
        final store = TokenStore(storage: _InMemorySecureStorage());
        await store.save(access: 'expired-acc', refresh: 'expired-ref');
        final auth = _SpyAuthRepository(failRefresh: true);
        final dio = buildApiClient(store, auth);

        RequestOptions? capturedOptions;
        dio.httpClientAdapter = _StubAdapter((options) async {
          capturedOptions = options;
          return ResponseBody.fromString('{"error":"unauthorized"}', 401);
        });

        await expectLater(
          dio.get<Map<String, dynamic>>('/announcements'),
          throwsA(isA<DioException>()),
        );
        expect(
          capturedOptions?.headers['Authorization'],
          equals('Bearer expired-acc'),
        );
        expect(auth.logoutCalls, equals(1));
      },
    );
  });

  group('AI Key Header & Rate Limiting (M1/M4)', () {
    test(
      'AiRepositoryImpl mengirim API key lewat header x-goog-api-key',
      () async {
        final storage = _InMemorySecureStorage();
        final keyStore = AiKeyStore(storage: storage);
        await keyStore.saveApiKey('test-gemini-header-key');

        RequestOptions? captured;
        final dio = Dio()
          ..httpClientAdapter = _StubAdapter((options) async {
            captured = options;
            return ResponseBody.fromString(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {'text': 'Jadwal UTS tersedia di SIAKAD.'},
                      ],
                    },
                  },
                ],
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          });

        final repo = AiRepositoryImpl(keyStore: keyStore, dio: dio);
        final res = await repo.ask(question: 'Kapan UTS?');

        expect(res.failure, isNull);
        expect(res.reply, contains('Jadwal UTS'));
        expect(captured?.queryParameters.containsKey('key'), isFalse);
        expect(
          captured?.headers['x-goog-api-key'],
          equals('test-gemini-header-key'),
        );
      },
    );

    test(
      'AiRepositoryImpl menolak permintaan setelah batas sesi tercapai',
      () async {
        final storage = _InMemorySecureStorage();
        final keyStore = AiKeyStore(storage: storage);
        await keyStore.saveApiKey('test-gemini-header-key');

        final dio = Dio()
          ..httpClientAdapter = _StubAdapter((options) async {
            return ResponseBody.fromString(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {'text': 'OK'},
                      ],
                    },
                  },
                ],
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          });

        final repo = AiRepositoryImpl(keyStore: keyStore, dio: dio);
        for (var i = 0; i < AiRepositoryImpl.maxRequestsPerSession; i++) {
          final ok = await repo.ask(question: 'Pertanyaan #$i');
          expect(ok.failure, isNull);
        }

        final blocked = await repo.ask(question: 'Pertanyaan ke-21');
        expect(blocked.reply, isNull);
        expect(blocked.failure, isA<NetworkFailure>());
      },
    );
  });

  group('UI Privacy Regression (M1/M6)', () {
    testWidgets('HomePage tidak menampilkan tombol salin raw FCM token', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementRepositoryProvider.overrideWithValue(
              _EmptyAnnouncementRepo(),
            ),
            pushRepositoryProvider.overrideWithValue(_MockPushRepo()),
            telemetryServiceProvider.overrideWithValue(
              const NoopTelemetryService(),
            ),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Token: mock-fcm-tok... (Aktif)'), findsOneWidget);
      expect(find.byTooltip('Salin Token'), findsNothing);
      expect(find.textContaining('rahasia-123456'), findsNothing);
    });
  });
}
