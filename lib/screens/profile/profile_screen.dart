import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:midterm_project_fishub/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../constants/app_constant.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../services/storage_service.dart';
import '../../models/post_model.dart';
import '../../theme/app_theme.dart';
import '../post/post_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;

  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditMode = false;
  final _displayNameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  bool _isUpdatingProfile = false;
  final _storageSvc = StorageService();
  final _imagePicker = ImagePicker();

  UserModel? _otherUser;
  bool _isLoadingOtherUser = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    _displayNameCtrl.text = user?.displayName ?? '';
    _bioCtrl.text = user?.bio ?? '';
  }

  // ignore: unused_element
  Future<void> _loadProfileData() async {
    final currentUser = context.read<AuthProvider>().currentUser;
    final isMyProfile = widget.userId == null || widget.userId == currentUser?.uid;

    if (!isMyProfile && widget.userId != null) {
      setState(() => _isLoadingOtherUser = true);
      try {
        final doc = await FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .doc(widget.userId)
            .get();
            
        if (doc.exists) {
          setState(() => _otherUser = UserModel.fromMap(doc.data()!));
        }
      } catch (e) {
        debugPrint('Error fetching other user: $e');
      } finally {
        setState(() => _isLoadingOtherUser = false);
      }
    } else {
      _displayNameCtrl.text = currentUser?.displayName ?? '';
      _bioCtrl.text = currentUser?.bio ?? '';
    }
  }

  @override
  void dispose() {
    _displayNameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    setState(() => _isUpdatingProfile = true);

    await context.read<AuthProvider>().updateProfile(
      displayName: _displayNameCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
    );

    setState(() {
      _isEditMode = false;
      _isUpdatingProfile = false;
    });
  }

  Future<void> _changeProfilePhoto() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;

    setState(() => _isUpdatingProfile = true);

    // ignore: use_build_context_synchronously
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;
    if (user == null) return;

    final photoUrl = await _storageSvc.uploadProfileImage(
      File(picked.path),
      user.uid,
    );

    await authProvider.updateProfile(photoUrl: photoUrl);
    setState(() => _isUpdatingProfile = false);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final postProvider = context.read<PostProvider>();
    final currentUser = authProvider.currentUser;
    
    final bool isMyProfile = widget.userId == null || widget.userId == currentUser?.uid;
    final UserModel? displayUser = isMyProfile ? currentUser : _otherUser;

    if (_isLoadingOtherUser) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (displayUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: const Center(child: Text('User tidak ditemukan')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('@${displayUser.username}'),
        actions: [
          if (isMyProfile) ...[
            if (!_isEditMode)
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => setState(() => _isEditMode = true),
              )
            else
              TextButton(
                onPressed: _isUpdatingProfile ? null : _updateProfile,
                child: _isUpdatingProfile
                    ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
          ]
        ],
      ),
      body: Column(
        children: [
          // Profile Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Avatar
                    GestureDetector(
                      onTap: (_isEditMode && isMyProfile) ? _changeProfilePhoto : null,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: AppTheme.accent,
                            backgroundImage: displayUser.photoUrl.isNotEmpty
                                ? CachedNetworkImageProvider(displayUser.photoUrl)
                                : null,
                            child: displayUser.photoUrl.isEmpty
                                ? Text(
                                    displayUser.displayName.isNotEmpty
                                        ? displayUser.displayName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),
                          if (_isEditMode && isMyProfile)
                            Positioned(
                              bottom: 0, right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Stats
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _StatItem(count: displayUser.postsCount, label: 'Post'),
                          _StatItem(count: displayUser.followersCount, label: 'Followers'),
                          _StatItem(count: displayUser.followingCount, label: 'Following'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Name & Bio
                if (_isEditMode && isMyProfile) ...[
                  TextField(
                    controller: _displayNameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bioCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Bio'),
                  ),
                ] else ...[
                  Text(
                    displayUser.displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: AppTheme.textDark,
                    ),
                  ),
                  if (displayUser.bio.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      displayUser.bio,
                      style: const TextStyle(fontSize: 14, color: AppTheme.textDark, height: 1.4),
                    ),
                  ],
                ],
              ],
            ),
          ),

          const Divider(height: 1, color: AppTheme.divider),

          // Post Grid
          Expanded(
            child: StreamBuilder<List<PostModel>>(
              stream: postProvider.getUserPostsStream(displayUser.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final posts = snapshot.data ?? [];

                if (posts.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('🎣', style: TextStyle(fontSize: 48)),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada post',
                          style: TextStyle(color: AppTheme.textGrey, fontSize: 15),
                        ),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(2),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                  ),
                  itemCount: posts.length,
                  itemBuilder: (_, i) {
                    final post = posts[i];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          post.imageUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: post.imageUrl,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: AppTheme.background,
                                  child: const Icon(Icons.text_snippet_outlined, color: AppTheme.textGrey),
                                ),
                          // Fish badge
                          if (post.fishIdentification?.isFish == true)
                            Positioned(
                              top: 4, right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('🐟', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final int count;
  final String label;

  const _StatItem({required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.textDark,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textGrey),
        ),
      ],
    );
  }
}