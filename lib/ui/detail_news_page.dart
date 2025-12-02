import 'package:flutter/material.dart';
import '../models/news_model.dart';
import 'package:url_launcher/url_launcher.dart';

class DetailNewsPage extends StatelessWidget {
  final NewsArticle article;

  const DetailNewsPage({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300.0,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: article.urlToImage != null
                  ? Image.network(
                      article.urlToImage!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey,
                        child: const Icon(Icons.image),
                      ),
                    )
                  : Container(color: Colors.grey),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama Sumber
                  Row(
                    children: [
                      const Icon(Icons.newspaper, size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        article.sourceName,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Judul Berita Besar
                  Text(
                    article.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                      fontFamily: 'Serif', // Opsional: memberi kesan koran
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Divider Estetik
                  Divider(color: Colors.grey.shade300),
                  const SizedBox(height: 24),

                  // Isi placeholder (karena API free biasanya tidak ada konten full)
                  const Text(
                    "Simak berita selengkapnya dengan menekan tombol di bawah ini untuk membuka halaman asli dari penyedia berita.",
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Tombol Baca Selengkapnya
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      label: const Text("BACA BERITA LENGKAP"),
                      onPressed: () {
                        launchUrl(
                          Uri.parse(article.url),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
