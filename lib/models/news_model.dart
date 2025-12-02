class NewsArticle {
  final String title;
  final String sourceName;
  final String url;
  final String? urlToImage;

  NewsArticle({
    required this.title,
    required this.sourceName,
    required this.url,
    this.urlToImage,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      title: json['title'] ?? '',
      sourceName: json['source']?['name'] ?? 'Unknown',
      url: json['url'] ?? '',
      urlToImage: json['image'],
    );
  }
}
