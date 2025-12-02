import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ApiService _api = ApiService();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isInitialLoading = true;
  bool _isUploadingPhoto = false;

  String? _currentPhotoUrl; // Menyimpan URL foto dari server

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  void _loadUserProfile() async {
    final userData = await _api.getProfile();
    if (userData != null) {
      setState(() {
        _nameController.text = userData['nama'] ?? '';
        _emailController.text = userData['email'] ?? '';
        // Simpan URL foto yang didapat dari server
        _currentPhotoUrl = userData['photo_profile'];
        _isInitialLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gagal memuat profil. Silakan login ulang."),
          ),
        );
        _api.logout();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    }
  }

  // Fungsi untuk memilih dan mengupload gambar
  Future<void> _pickAndUploadImage() async {
    final ImagePicker picker = ImagePicker();
    // Buka galeri
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70, // Kompresi gambar agar tidak terlalu besar
    );

    if (pickedFile == null) return;

    setState(() => _isUploadingPhoto = true);

    // Convert XFile ke File biasa
    File imageFile = File(pickedFile.path);

    // Upload ke server
    String? newPhotoUrl = await _api.uploadProfilePhoto(imageFile);

    setState(() => _isUploadingPhoto = false);

    if (newPhotoUrl != null && mounted) {
      // Jika sukses, update URL foto di tampilan
      setState(() {
        _currentPhotoUrl = newPhotoUrl;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto profil berhasil diubah!'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengupload foto'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _updateProfile() async {
    if (_nameController.text.isEmpty) return;
    setState(() => _isLoading = true);
    bool success = await _api.updateProfile(
      _nameController.text,
      _passwordController.text,
    );
    setState(() => _isLoading = false);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil diperbarui!'),
          backgroundColor: Colors.green,
        ),
      );
      _passwordController.clear();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal update profil'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Widget untuk menampilkan Avatar
  Widget _buildProfileAvatar() {
    if (_isUploadingPhoto) {
      return const CircleAvatar(
        radius: 55,
        backgroundColor: Colors.grey,
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    ImageProvider? backgroundImage;
    if (_currentPhotoUrl != null && _currentPhotoUrl!.isNotEmpty) {
      // Gunakan NetworkImage jika ada URLnya
      backgroundImage = NetworkImage(
        '$_currentPhotoUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
    }

    return CircleAvatar(
      radius: 55,
      backgroundColor: Colors.grey.shade300,
      backgroundImage: backgroundImage,
      child: backgroundImage == null
          ? Text(
              _nameController.text.isNotEmpty
                  ? _nameController.text[0].toUpperCase()
                  : 'U',
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Profil")),
      body: _isInitialLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Foto Profil dengan Tombol Edit
                  Center(
                    child: Stack(
                      children: [
                        _buildProfileAvatar(),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _isLoading || _isUploadingPhoto
                                ? null
                                : _pickAndUploadImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Form Nama
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Form Email
                  TextField(
                    controller: _emailController,
                    readOnly: true,
                    style: const TextStyle(color: Colors.grey),
                    decoration: InputDecoration(
                      labelText: 'Email (Tidak dapat diubah)',
                      prefixIcon: const Icon(Icons.email_outlined),
                      fillColor: Colors.grey.shade100,
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Form Password
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password Baru (Opsional)',
                      hintText: 'Isi jika ingin mengganti password',
                      prefixIcon: Icon(Icons.lock_outline),
                      helperText: "Kosongkan jika password tetap sama",
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Tombol Simpan
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _updateProfile,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text("SIMPAN PERUBAHAN DATA"),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Tombol Logout
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await _api.logout();
                        if (!mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                          (route) => false,
                        );
                      },
                      icon: const Icon(Icons.logout, color: Colors.red),
                      label: const Text(
                        "Keluar Akun",
                        style: TextStyle(color: Colors.red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
