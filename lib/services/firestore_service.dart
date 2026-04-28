import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/post_model.dart';
import '../models/comment_model.dart';
import '../constants/app_constant.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---POSTS---

  // CREATE
  Future<PostModel> createPost(PostModel post) async {
    final docRef = await _db
        .collection(AppConstants.postsCollection)
        .add(post.toMap());

    // UPDATE
    await _db
        .collection(AppConstants.usersCollection)
        .doc(post.authorId)
        .update({'postsCount': FieldValue.increment(1)});

    final doc = await docRef.get();
    return PostModel.fromFirestore(doc);
  }

  // READ: All
  Stream<List<PostModel>> getPostsStream() {
    return _db
        .collection(AppConstants.postsCollection)
        .orderBy('createdAt', descending: true)
        .limit(AppConstants.postsPerPage)
        .snapshots()
        .map((snap) => snap.docs.map(PostModel.fromFirestore).toList());
  }

  // READ: Get by ID/Username
  Stream<List<PostModel>> getUserPostsStream(String userId) {
    return _db
        .collection(AppConstants.postsCollection)
        .where('authorId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PostModel.fromFirestore).toList());
  }

  // READ: Get single post
  Future<PostModel?> getPost(String postId) async {
    final doc = await _db
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .get();
    if (!doc.exists) return null;
    return PostModel.fromFirestore(doc);
  }

  // UPDATE: Edit caption post
  Future<void> updatePost(String postId, {required String caption}) async {
    await _db
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({'caption': caption});
  }

  // DELETE
  Future<void> deletePost(String postId, String authorId) async {
    final comments = await _db
        .collection(AppConstants.commentsCollection)
        .where('postId', isEqualTo: postId)
        .get();

    final batch = _db.batch();
    for (final doc in comments.docs) {
      batch.delete(doc.reference);
    }

    // DELETE post
    batch.delete(_db.collection(AppConstants.postsCollection).doc(postId));

    // Reduce posts count
    batch.update(
      _db.collection(AppConstants.usersCollection).doc(authorId),
      {'postsCount': FieldValue.increment(-1)},
    );

    await batch.commit();
  }

  // LIKE / UNLIKE post
  Future<void> toggleLike(String postId, String userId) async {
    final postRef = _db.collection(AppConstants.postsCollection).doc(postId);

    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(postRef);
      final data = doc.data() as Map<String, dynamic>;
      final likedBy = List<String>.from(data['likedBy'] ?? []);

      if (likedBy.contains(userId)) {
        // Unlike
        likedBy.remove(userId);
        transaction.update(postRef, {
          'likedBy': likedBy,
          'likesCount': FieldValue.increment(-1),
        });
      } else {
        // Like
        likedBy.add(userId);
        transaction.update(postRef, {
          'likedBy': likedBy,
          'likesCount': FieldValue.increment(1),
        });
      }
    });
  }

  // COMMENTS

  // CREATE
  Future<CommentModel> addComment(CommentModel comment) async {
    final docRef = await _db
        .collection(AppConstants.commentsCollection)
        .add(comment.toMap());

    // Update comments count
    await _db
        .collection(AppConstants.postsCollection)
        .doc(comment.postId)
        .update({'commentsCount': FieldValue.increment(1)});

    final doc = await docRef.get();
    return CommentModel.fromFirestore(doc);
  }

  // READ
  Stream<List<CommentModel>> getCommentsStream(String postId) {
    return _db
        .collection(AppConstants.commentsCollection)
        .where('postId', isEqualTo: postId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(CommentModel.fromFirestore).toList());
  }

  // DELETE
  Future<void> deleteComment(String commentId, String postId) async {
    await _db
        .collection(AppConstants.commentsCollection)
        .doc(commentId)
        .delete();

    await _db
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({'commentsCount': FieldValue.increment(-1)});
  }
}