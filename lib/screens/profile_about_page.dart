import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_theme.dart';
import '../routes/app_routing.dart';
import '../services/auth_service.dart';

class ProfileAboutPage extends StatefulWidget {
  const ProfileAboutPage({super.key});

  @override
  State<ProfileAboutPage> createState() => _ProfileAboutPageState();
}

class _ProfileAboutPageState extends State<ProfileAboutPage> {
  static const _photoKeyPrefix = 'rice_pasta_profile_photo_';
  static const _maxPhotoBytes = 1024 * 1024;

  final ImagePicker _imagePicker = ImagePicker();
  Map<String, dynamic>? _user;
  String? _profilePhoto;
  bool _loading = true;
  bool _photoLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await AuthService.instance.me();
      if (!mounted) return;
      setState(() {
        _user = user;
        _loading = false;
      });
      await _loadProfilePhoto(user['id'].toString());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _loadProfilePhoto(String userId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final photo = preferences.getString('$_photoKeyPrefix$userId');
      if (!mounted) return;
      setState(() => _profilePhoto = photo);
    } catch (error) {
      if (mounted) _showMessage('Gagal memuat foto profil: $error');
    }
  }

  Future<void> _pickProfilePhoto() async {
    if (_photoLoading) return;
    setState(() => _photoLoading = true);

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('File foto kosong.');
      }
      if (bytes.length > _maxPhotoBytes) {
        throw Exception('Ukuran foto terlalu besar. Pilih foto di bawah 1 MB.');
      }

      final photo = base64Encode(bytes);
      final userId = _user?['id']?.toString();
      if (userId == null || userId.isEmpty) {
        throw Exception('Data akun tidak ditemukan.');
      }

      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        '$_photoKeyPrefix$userId',
        photo,
      );
      if (!saved) {
        throw Exception('Foto profil gagal disimpan di perangkat.');
      }

      if (!mounted) return;
      setState(() => _profilePhoto = photo);
      _showMessage('Foto profil berhasil diperbarui.');
    } catch (error) {
      if (mounted) _showMessage('Gagal memilih foto: $error');
    } finally {
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService.instance.logout();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRouting.login,
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal logout: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Tentang'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang profil',
            onPressed: _loading ? null : _loadUser,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: appGold),
            )
          : _error != null
              ? _errorView()
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Card(
                      color: appSurface,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  radius: 42,
                                  backgroundColor: appGold,
                                  child: _photoLoading
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.black,
                                          ),
                                        )
                                      : _profilePhoto == null
                                          ? const Icon(
                                              Icons.person,
                                              color: Colors.black,
                                              size: 44,
                                            )
                                          : ClipOval(
                                              child: Image.memory(
                                                base64Decode(_profilePhoto!),
                                                width: 84,
                                                height: 84,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Material(
                                    color: appGold,
                                    shape: const CircleBorder(),
                                    child: IconButton(
                                      tooltip: 'Ganti foto profil',
                                      onPressed: _photoLoading
                                          ? null
                                          : _pickProfilePhoto,
                                      icon: const Icon(
                                        Icons.camera_alt,
                                        color: Colors.black,
                                        size: 17,
                                      ),
                                      constraints:
                                          const BoxConstraints.tightFor(
                                        width: 34,
                                        height: 34,
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed:
                                  _photoLoading ? null : _pickProfilePhoto,
                              icon: const Icon(Icons.add_a_photo_outlined),
                              label: Text(
                                _profilePhoto == null
                                    ? 'Pilih foto profil'
                                    : 'Ganti foto profil',
                              ),
                            ),
                            Text(
                              (_user?['name'] ?? 'Pengguna').toString(),
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (_user?['email'] ?? '').toString(),
                              style: const TextStyle(color: appMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'Foto profil disimpan di perangkat ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: appMuted, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _logout,
                      style: FilledButton.styleFrom(
                        backgroundColor: appOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                    ),
                  ],
                ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_off_outlined, color: appMuted, size: 44),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadUser,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
