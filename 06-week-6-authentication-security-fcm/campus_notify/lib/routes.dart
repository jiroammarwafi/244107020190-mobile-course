class AppRoutes {
  static const String login = '/login';
  static const String home = '/';
  static const String announcementPattern = '/pengumuman/:id';

  static String announcement(String id) => '/pengumuman/$id';
}

/// Mengekstrak rute navigasi dari payload data FCM secara murni
/// sehingga dapat diuji dengan unit test tanpa dependensi Firebase.
String routeFromMessage(Map<String, dynamic> data) {
  final rawRoute = data['route']?.toString().trim();
  if (rawRoute != null && rawRoute.isNotEmpty) {
    return rawRoute.startsWith('/') ? rawRoute : '/$rawRoute';
  }

  final id = data['id']?.toString().trim();
  if (id != null && id.isNotEmpty) {
    return AppRoutes.announcement(id);
  }

  return AppRoutes.home;
}
