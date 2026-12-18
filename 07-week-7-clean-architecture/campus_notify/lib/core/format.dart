/// Fungsi pemformatan & parsing murni (bebas dependensi Flutter/Firebase).
String routeFromMessage(Map<String, dynamic> data) {
  final rawRoute = data['route']?.toString().trim();
  if (rawRoute != null && rawRoute.isNotEmpty) {
    return rawRoute.startsWith('/') ? rawRoute : '/$rawRoute';
  }

  final id = data['id']?.toString().trim();
  if (id != null && id.isNotEmpty) {
    return '/pengumuman/$id';
  }

  return '/';
}

String formatAnnouncementDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final day = date.day.toString().padLeft(2, '0');
  final month = months[date.month - 1];
  return '$day $month ${date.year}';
}

String formatTokenPreview(String? token, {int visibleChars = 12}) {
  if (token == null || token.isEmpty) return 'Memuat token...';
  if (token.length <= visibleChars) return '$token (Aktif)';
  return '${token.substring(0, visibleChars)}... (Aktif)';
}
