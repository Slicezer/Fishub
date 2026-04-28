import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../models/post_model.dart';
import '../providers/auth_provider.dart';
import '../providers/post_provider.dart';
import '../theme/app_theme.dart';
import 'fish_ai_result_widget.dart';
import '../screens/post/post_detail_screen.dart';
import '../screens/profile/profile_screen.dart';

class PostCard extends StatelessWidget {
  final PostModel post;

  const PostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final postProvider = context.read<PostProvider>();
    final currentUserId = authProvider.currentUser?.uid ?? '';
    final isLiked = post.isLikedBy(currentUserId);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar + Nama + Waktu + Menu
Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                // 1. Bungkus info user (Avatar & Nama) dengan Expanded dan GestureDetector
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque, // Agar seluruh area kosong bisa di-tap
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProfileScreen(userId: post.authorId),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppTheme.accent,
                          backgroundImage: post.authorPhotoUrl.isNotEmpty
                              ? CachedNetworkImageProvider(post.authorPhotoUrl)
                              : null,
                          child: post.authorPhotoUrl.isEmpty
                              ? Text(
                                  post.authorName.isNotEmpty ? post.authorName[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                post.authorName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    '@${post.authorUsername}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textGrey,
                                    ),
                                  ),
                                  const Text(' · ', style: TextStyle(color: AppTheme.textGrey, fontSize: 12)),
                                  Text(
                                    timeago.format(post.createdAt, locale: 'id'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textGrey,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Menu (edit/delete - hanya untuk pemilik post)
                if (post.authorId == currentUserId)
                  _PostMenu(post: post),
              ],
            ),
          ),

          // Caption
          if (post.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                post.caption,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textDark,
                  height: 1.5,
                ),
              ),
            ),

          // Gambar post
          if (post.imageUrl.isNotEmpty)
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PostDetailScreen(post: post),
                ),
              ),
              child: CachedNetworkImage(
                imageUrl: post.imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, _) => Container(
                  height: 300,
                  color: AppTheme.divider,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, _, _) => Container(
                  height: 200,
                  color: AppTheme.divider,
                  child: const Icon(Icons.broken_image, size: 40, color: AppTheme.textGrey),
                ),
              ),
            ),

          // Fish AI Result (compact)
          if (post.fishIdentification?.isFish == true)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: FishAiResultWidget(
                fish: post.fishIdentification!,
                compact: true,
              ),
            ),

          // Lokasi
          if (post.location.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Row(
                children: [
                  const Icon(Icons.location_on, size: 14, color: AppTheme.textGrey),
                  const SizedBox(width: 3),
                  Text(
                    post.location,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textGrey),
                  ),
                ],
              ),
            ),

          // Action buttons: Like, Comment
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 12, 12),
            child: Row(
              children: [
                // Like button
                _ActionButton(
                  icon: isLiked ? Icons.favorite : Icons.favorite_border,
                  iconColor: isLiked ? AppTheme.error : AppTheme.textGrey,
                  label: post.likesCount > 0 ? '${post.likesCount}' : '',
                  onTap: () => postProvider.toggleLike(post.id, currentUserId),
                ),
                const SizedBox(width: 4),
                // Comment button
                _ActionButton(
                  icon: Icons.chat_bubble_outline,
                  iconColor: AppTheme.textGrey,
                  label: post.commentsCount > 0 ? '${post.commentsCount}' : '',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PostDetailScreen(post: post),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppTheme.divider),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 22, color: iconColor),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 13, color: AppTheme.textGrey),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PostMenu extends StatelessWidget {
  final PostModel post;

  const _PostMenu({required this.post});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz, color: AppTheme.textGrey),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) async {
        final postProvider = context.read<PostProvider>();
        if (value == 'delete') {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Hapus Post'),
              content: const Text('Yakin ingin menghapus post ini?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
                  child: const Text('Hapus'),
                ),
              ],
            ),
          );
          if (confirm == true) await postProvider.deletePost(post);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, color: AppTheme.error, size: 18),
              SizedBox(width: 8),
              Text('Hapus Post', style: TextStyle(color: AppTheme.error)),
            ],
          ),
        ),
      ],
    );
  }
}