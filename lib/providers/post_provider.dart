import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../services/fish_ai_service.dart';
import '../services/notification_service.dart';
import '../models/post_model.dart';
import '../models/comment_model.dart';
import '../models/user_model.dart';

class PostProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final FishAiService _fishAiService = FishAiService();
  final NotificationService _notificationService = NotificationService();

  bool _isCreatingPost = false;
  bool _isAnalyzingFish = false;
  FishIdentification? _fishAnalysisResult;
  String? _errorMessage;

  bool get isCreatingPost => _isCreatingPost;
  bool get isAnalyzingFish => _isAnalyzingFish;
  FishIdentification? get fishAnalysisResult => _fishAnalysisResult;
  String? get errorMessage => _errorMessage;

  // Stream posts feed
  Stream<List<PostModel>> getPostsStream() {
    return _firestoreService.getPostsStream();
  }

  // Stream user posts
  Stream<List<PostModel>> getUserPostsStream(String userId) {
    return _firestoreService.getUserPostsStream(userId);
  }

  // Stream comments
  Stream<List<CommentModel>> getCommentsStream(String postId) {
    return _firestoreService.getCommentsStream(postId);
  }

  // Analyze fish from picture
  Future<void> analyzeFishImage(File imageFile) async {
    _isAnalyzingFish = true;
    _fishAnalysisResult = null;
    notifyListeners();

    _fishAnalysisResult = await _fishAiService.identifyFish(imageFile);

    _isAnalyzingFish = false;
    notifyListeners();
  }

  // Reset analysis
  void resetFishAnalysis() {
    _fishAnalysisResult = null;
    notifyListeners();
  }

  // Make new post
  Future<bool> createPost({
    required UserModel author,
    required String caption,
    File? imageFile,
    String location = '',
  }) async {
    _isCreatingPost = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String imageUrl = '';

      // Upload picture if exist
      if (imageFile != null) {
        imageUrl = await _storageService.uploadPostImage(imageFile, author.uid);
      }

      final post = PostModel(
        id: '',
        authorId: author.uid,
        authorName: author.displayName,
        authorUsername: author.username,
        authorPhotoUrl: author.photoUrl,
        caption: caption,
        imageUrl: imageUrl,
        fishIdentification: _fishAnalysisResult,
        location: location,
        createdAt: DateTime.now(),
      );

      await _firestoreService.createPost(post);

      // Notification success
      await _notificationService.showNotification(
        title: 'Post Berhasil! 🎣',
        body: 'Postingan kamu sudah berhasil diunggah.',
      );

      _fishAnalysisResult = null;
      _isCreatingPost = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal membuat post: $e';
      _isCreatingPost = false;
      notifyListeners();
      return false;
    }
  }

  // Like toggle
  Future<void> toggleLike(String postId, String userId) async {
    await _firestoreService.toggleLike(postId, userId);
  }

  // Add comment
  Future<bool> addComment({
    required String postId,
    required UserModel author,
    required String text,
  }) async {
    try {
      final comment = CommentModel(
        id: '',
        postId: postId,
        authorId: author.uid,
        authorName: author.displayName,
        authorUsername: author.username,
        authorPhotoUrl: author.photoUrl,
        text: text,
        createdAt: DateTime.now(),
      );

      await _firestoreService.addComment(comment);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menambah komentar: $e';
      notifyListeners();
      return false;
    }
  }

  // DELETE post
  Future<bool> deletePost(PostModel post) async {
    try {
      await _firestoreService.deletePost(post.id, post.authorId);
      if (post.imageUrl.isNotEmpty) {
        await _storageService.deleteImage(post.imageUrl);
      }
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus post: $e';
      notifyListeners();
      return false;
    }
  }

  // Update caption post
  Future<bool> updatePost(String postId, String newCaption) async {
    try {
      await _firestoreService.updatePost(postId, caption: newCaption);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal mengupdate post: $e';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}