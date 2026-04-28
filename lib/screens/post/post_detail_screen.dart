import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/post_model.dart';
import '../../models/comment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fish_ai_result_widget.dart';

class PostDetailScreen extends StatefulWidget {
  final PostModel post;

  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _commentCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _isSubmittingComment = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmittingComment = true);

    final authProvider = context.read<AuthProvider>();
    final postProvider = context.read<PostProvider>();

    if (authProvider.currentUser == null) return;

    await postProvider.addComment(
      postId: widget.post.id,
      author: authProvider.currentUser!,
      text: text,
    );

    _commentCtrl.clear();
    setState(() => _isSubmittingComment = false);

    // Scroll down
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final postProvider = context.read<PostProvider>();
    final authProvider = context.watch<AuthProvider>();
    final currentUserId = authProvider.currentUser?.uid ?? '';
    final post = widget.post;

    return Scaffold(
      appBar: AppBar(title: const Text('Post')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              children: [
                // Post picture
                if (post.imageUrl.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: post.imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),

                // Author info
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppTheme.accent,
                        backgroundImage: post.authorPhotoUrl.isNotEmpty
                            ? CachedNetworkImageProvider(post.authorPhotoUrl)
                            : null,
                        child: post.authorPhotoUrl.isEmpty
                            ? Text(
                                post.authorName.isNotEmpty ? post.authorName[0].toUpperCase() : '?',
                                style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold),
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
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            Text(
                              '@${post.authorUsername} · ${timeago.format(post.createdAt, locale: 'id')}',
                              style: const TextStyle(fontSize: 12, color: AppTheme.textGrey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Caption
                if (post.caption.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(post.caption, style: const TextStyle(fontSize: 15, height: 1.5)),
                  ),

                // Fish AI
                if (post.fishIdentification?.isFish == true)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: FishAiResultWidget(fish: post.fishIdentification!),
                  ),

                // Location
                if (post.location.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: AppTheme.textGrey),
                        const SizedBox(width: 3),
                        Text(post.location, style: const TextStyle(fontSize: 12, color: AppTheme.textGrey)),
                      ],
                    ),
                  ),

                // Like & comment count
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => postProvider.toggleLike(post.id, currentUserId),
                        child: Row(
                          children: [
                            Icon(
                              post.isLikedBy(currentUserId) ? Icons.favorite : Icons.favorite_border,
                              color: post.isLikedBy(currentUserId) ? AppTheme.error : AppTheme.textGrey,
                              size: 22,
                            ),
                            const SizedBox(width: 4),
                            Text('${post.likesCount}', style: const TextStyle(color: AppTheme.textGrey)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Icon(Icons.chat_bubble_outline, size: 22, color: AppTheme.textGrey),
                      const SizedBox(width: 4),
                      Text('${post.commentsCount}', style: const TextStyle(color: AppTheme.textGrey)),
                    ],
                  ),
                ),

                const Divider(color: AppTheme.divider),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Text(
                    'Komentar',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),

                // Comments stream
                StreamBuilder<List<CommentModel>>(
                  stream: postProvider.getCommentsStream(post.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final comments = snapshot.data ?? [];

                    if (comments.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Belum ada komentar. Jadilah yang pertama!',
                            style: TextStyle(color: AppTheme.textGrey),
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: comments.map((c) => _CommentTile(comment: c)).toList(),
                    );
                  },
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),

          // Comment input
          Container(
            padding: EdgeInsets.only(
              left: 12, right: 12, top: 8,
              bottom: MediaQuery.of(context).viewInsets.bottom + 8,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppTheme.divider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Tulis komentar...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                    ),
                  ),
                ),
                IconButton(
                  icon: _isSubmittingComment
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, color: AppTheme.primary),
                  onPressed: _isSubmittingComment ? null : _submitComment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final CommentModel comment;

  const _CommentTile({required this.comment});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.accent,
            backgroundImage: comment.authorPhotoUrl.isNotEmpty
                ? CachedNetworkImageProvider(comment.authorPhotoUrl)
                : null,
            child: comment.authorPhotoUrl.isEmpty
                ? Text(
                    comment.authorName.isNotEmpty ? comment.authorName[0].toUpperCase() : '?',
                    style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 12),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      comment.authorName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeago.format(comment.createdAt, locale: 'id'),
                      style: const TextStyle(fontSize: 11, color: AppTheme.textGrey),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(comment.text, style: const TextStyle(fontSize: 14, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}