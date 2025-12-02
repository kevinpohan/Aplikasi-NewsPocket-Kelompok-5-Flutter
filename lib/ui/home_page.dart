import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/news_model.dart';
import '../models/bookmark_model.dart';
import 'detail_news_page.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  final ApiService _api = ApiService();

  TextEditingController searchController = TextEditingController();
  bool isSearching = false;
  List<NewsArticle>? searchResults;

  // Set untuk menyimpan URL berita yang sudah di-bookmark agar ikon bisa berubah
  Set<String> bookmarkedUrls = {};

  @override
  void initState() {
    super.initState();
    _refreshBookmarks(); // Load data bookmark saat aplikasi dibuka
  }

  // Fungsi untuk mengambil data bookmark terbaru dan update ikon
  Future<void> _refreshBookmarks() async {
    try {
      final bookmarks = await _api.getBookmarks();
      setState(() {
        // Simpan URL-nya saja ke dalam Set untuk pengecekan cepat
        bookmarkedUrls = bookmarks.map((e) => e.articleUrl).toSet();
      });
    } catch (e) {
      print("Gagal load bookmark: $e");
    }
  }

  // ------------------------
  // TAB BERITA
  // ------------------------
  Widget _buildNewsTab() {
    return Column(
      children: [
        // SEARCH FIELD
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: "Cari topik menarik...",
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        searchController.clear();
                        setState(() {
                          isSearching = false;
                        });
                      },
                    )
                  : null,
            ),
            onSubmitted: (query) async {
              if (query.trim().isEmpty) return;
              setState(() => isSearching = true);
              final results = await _api.searchNews(query);
              setState(() => searchResults = results);
            },
          ),
        ),

        // Konten Berita
        Expanded(
          child: isSearching
              ? _buildNewsList(searchResults ?? [])
              : FutureBuilder<List<NewsArticle>>(
                  future: _api.getTopHeadlines(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text("Error: ${snapshot.error}"));
                    }
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(child: Text("Tidak ada berita"));
                    }
                    return _buildNewsList(snapshot.data!);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildNewsList(List<NewsArticle> articles) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: articles.length,
      itemBuilder: (context, index) {
        final article = articles[index];
        // Cek apakah artikel ini ada di daftar bookmark
        final isBookmarked = bookmarkedUrls.contains(article.url);

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailNewsPage(article: article),
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Gambar
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: article.urlToImage != null
                      ? Image.network(
                          article.urlToImage!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 180,
                            color: Colors.grey[200],
                            child: const Icon(
                              Icons.broken_image,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      : Container(
                          height: 180,
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.image,
                            size: 50,
                            color: Colors.grey,
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              article.sourceName,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              article.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Tombol Bookmark dengan Logika Warna
                      IconButton(
                        icon: Icon(
                          isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                          color: isBookmarked ? Colors.red : Colors.grey,
                        ),
                        onPressed: () async {
                          if (isBookmarked) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Berita sudah tersimpan'),
                              ),
                            );
                          } else {
                            bool success = await _api.addBookmark(article);
                            if (success) {
                              setState(() {
                                bookmarkedUrls.add(article.url);
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Berhasil disimpan ke kliping'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------------
  // TAB BOOKMARKS (KLIPING SAYA)
  // ------------------------
  Widget _buildBookmarkTab() {
    return FutureBuilder<List<Bookmark>>(
      future: _api.getBookmarks(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bookmark_outline, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 16),
                const Text(
                  "Belum ada kliping berita",
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final bookmark = snapshot.data![index];

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  // Konversi Bookmark ke NewsArticle agar bisa dipakai halaman Detail
                  final articleFromBookmark = NewsArticle(
                    title: bookmark.title,
                    sourceName: bookmark.sourceName,
                    url: bookmark.articleUrl,
                    urlToImage: bookmark.urlImage,
                  );

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          DetailNewsPage(article: articleFromBookmark),
                    ),
                  );
                },
                child: Column(
                  children: [
                    // Bagian Atas: Gambar & Judul (Mirip News Tab)
                    ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child:
                            bookmark.urlImage != null &&
                                bookmark.urlImage!.isNotEmpty
                            ? Image.network(
                                bookmark.urlImage!,
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 80,
                                  height: 80,
                                  color: Colors.grey[200],
                                  child: const Icon(
                                    Icons.broken_image,
                                    size: 30,
                                  ),
                                ),
                              )
                            : Container(
                                width: 80,
                                height: 80,
                                color: Colors.grey[200],
                                child: const Icon(
                                  Icons.article,
                                  color: Colors.grey,
                                ),
                              ),
                      ),
                      title: Text(
                        bookmark.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          bookmark.sourceName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),

                    const Divider(height: 1),

                    // Bagian Bawah: Catatan Pribadi & Tombol Aksi
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(12),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (bookmark.personalNotes != null &&
                              bookmark.personalNotes!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.note,
                                    size: 16,
                                    color: Colors.orange,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      bookmark.personalNotes!,
                                      style: const TextStyle(
                                        fontStyle: FontStyle.italic,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.edit, size: 18),
                                label: const Text("Catatan"),
                                onPressed: () => _showEditDialog(bookmark),
                              ),
                              TextButton.icon(
                                icon: const Icon(
                                  Icons.delete,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                label: const Text(
                                  "Hapus",
                                  style: TextStyle(color: Colors.red),
                                ),
                                onPressed: () async {
                                  await _api.deleteBookmark(bookmark.id);
                                  // Update state lokal dan refresh list
                                  setState(() {
                                    bookmarkedUrls.remove(bookmark.articleUrl);
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showEditDialog(Bookmark bookmark) {
    TextEditingController noteController = TextEditingController(
      text: bookmark.personalNotes,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Catatan Pribadi"),
        content: TextField(
          controller: noteController,
          decoration: const InputDecoration(
            hintText: "Tulis pendapatmu tentang berita ini...",
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            child: const Text("Simpan"),
            onPressed: () async {
              await _api.updateNote(bookmark.id, noteController.text);
              if (!mounted) return;
              Navigator.pop(context);
              setState(() {}); // Refresh UI
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NewsPocket'),
        actions: [
          // Tombol ke Profil
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
            },
          ),
        ],
      ),
      body: _currentIndex == 0 ? _buildNewsTab() : _buildBookmarkTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (idx) {
          setState(() => _currentIndex = idx);
          // Refresh bookmark saat pindah tab agar sinkron
          if (idx == 0) _refreshBookmarks();
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.newspaper), label: 'Berita'),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark),
            label: 'Kliping Saya',
          ),
        ],
      ),
    );
  }
}
