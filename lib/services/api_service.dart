import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/news_model.dart';
import '../models/bookmark_model.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8080/api/';
  static const String newsApiKey = '79e813a55a1fd0ace2349178ead7d8a6';

  // --- Auth ---
  Future<bool> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      body: {'email': email, 'password': password},
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      return true;
    }
    return false;
  }

  Future<bool> register(String nama, String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/registrasi'),
      body: {'nama': nama, 'email': email, 'password': password},
    );
    print('STATUS: ${response.statusCode}');
    debugPrint('BODY: ${response.body}', wrapWidth: 1024);

    return response.statusCode == 201;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  // --- External API (NewsAPI) ---
  Future<List<NewsArticle>> getTopHeadlines() async {
    final url =
        'https://gnews.io/api/v4/top-headlines?country=id&lang=id&apikey=79e813a55a1fd0ace2349178ead7d8a6';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      List<dynamic> articles = data['articles'];
      return articles
          .map(
            (e) => NewsArticle(
              title: e['title'] ?? '',
              sourceName: e['source']['name'] ?? 'Tidak diketahui',
              url: e['url'] ?? '',
              urlToImage: e['image'],
            ),
          )
          .toList();
    } else {
      throw Exception('Gagal load berita dari GNews');
    }
  }

  Future<List<NewsArticle>> searchNews(String query) async {
    final url =
        'https://gnews.io/api/v4/search?q=$query&lang=id&apikey=$newsApiKey';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      List<dynamic> articles = data['articles'];
      return articles
          .map(
            (e) => NewsArticle(
              title: e['title'] ?? '',
              sourceName: e['source']['name'] ?? 'Tidak diketahui',
              url: e['url'] ?? '',
              urlToImage: e['image'],
            ),
          )
          .toList();
    } else {
      throw Exception('Gagal load berita hasil pencarian');
    }
  }

  // --- Internal API (Bookmarks) ---
  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return {'Authorization': 'Bearer $token'};
  }

  Future<List<Bookmark>> getBookmarks() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/bookmarks'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      List<dynamic> data = jsonResponse['data'];
      return data.map((e) => Bookmark.fromJson(e)).toList();
    }
    return [];
  }

  Future<bool> addBookmark(NewsArticle article) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/bookmarks'),
      headers: headers,
      body: {
        'title': article.title,
        'source_name': article.sourceName,
        'article_url': article.url,
        'url_image': article.urlToImage ?? '',
      },
    );
    return response.statusCode == 201;
  }

  Future<bool> updateNote(String id, String note) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/bookmarks/$id'),
      headers: headers
        ..addAll({'Content-Type': 'application/x-www-form-urlencoded'}),
      body: {'personal_notes': note},
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteBookmark(String id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/bookmarks/$id'),
      headers: headers,
    );
    return response.statusCode == 200;
  }

  // --- Profile API ---

  // Ambil data user
  Future<Map<String, dynamic>?> getProfile() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/profile'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['data'];
    }
    return null;
  }

  // Update profile
  Future<bool> updateProfile(String nama, String password) async {
    final headers = await _getHeaders();

    // Siapkan body, jika password kosong jangan dikirim
    Map<String, String> body = {'nama': nama};
    if (password.isNotEmpty) {
      body['password'] = password;
    }

    // Gunakan x-www-form-urlencoded untuk PUT agar kompatibel dengan CI4 getRawInput
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: headers
        ..addAll({'Content-Type': 'application/x-www-form-urlencoded'}),
      body: body,
    );

    return response.statusCode == 200;
  }

  // Fungsi baru untuk Upload Foto
  Future<String?> uploadProfilePhoto(File imageFile) async {
    final headers = await _getHeaders();

    // Gunakan MultipartRequest untuk upload file
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/profile/photo'),
    );

    // Tambahkan headers (token auth)
    request.headers.addAll(headers);

    // Tambahkan file gambar ke request
    request.files.add(
      await http.MultipartFile.fromPath('photo', imageFile.path),
    );

    try {
      // Kirim request stream
      var streamedResponse = await request.send();

      // Baca response
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['photo_url'];
      } else {
        debugPrint("STATUS CODE: ${response.statusCode}");
        debugPrint("Upload failed: ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("Error uploading photo: $e");
      return null;
    }
  }
}
