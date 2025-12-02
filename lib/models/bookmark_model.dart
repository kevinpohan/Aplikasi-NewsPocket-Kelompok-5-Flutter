class Bookmark {
  final String id;
  final String title;
  final String articleUrl;
  final String? urlImage;
  final String? personalNotes;
  final String sourceName;

  Bookmark({
    required this.id,
    required this.title,
    required this.articleUrl,
    this.urlImage,
    this.personalNotes,
    this.sourceName = 'Simpanan',
  });

  factory Bookmark.fromJson(Map<String, dynamic> json) {
    return Bookmark(
      id: json['id'].toString(),
      title: json['title'],
      articleUrl: json['article_url'],
      urlImage: json['url_image'],
      personalNotes: json['personal_notes'],
      sourceName: json['source_name'] ?? 'Berita Tersimpan', // Ambil dari API
    );
  }
}
