/// Entity bisnis murni untuk pengumuman kampus (tanpa toMap/fromJson).
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.category = 'Umum',
  });

  final String id;
  final String title;
  final String body;
  final DateTime publishedAt;
  final String category;
}
