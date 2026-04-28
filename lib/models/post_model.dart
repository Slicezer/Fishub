import 'package:cloud_firestore/cloud_firestore.dart';

class FishIdentification {
  final bool isFish;
  final String speciesName;
  final String localName;
  final String description;
  final String habitat;
  final String confidence;

  FishIdentification({
    required this.isFish,
    this.speciesName = '',
    this.localName = '',
    this.description = '',
    this.habitat = '',
    this.confidence = '',
  });

  factory FishIdentification.fromMap(Map<String, dynamic> map) {
    return FishIdentification(
      isFish: map['isFish'] ?? false,
      speciesName: map['speciesName'] ?? '',
      localName: map['localName'] ?? '',
      description: map['description'] ?? '',
      habitat: map['habitat'] ?? '',
      confidence: map['confidence'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isFish': isFish,
      'speciesName': speciesName,
      'localName': localName,
      'description': description,
      'habitat': habitat,
      'confidence': confidence,
    };
  }
}

class PostModel {
  final String id;
  final String authorId;
  final String authorName;
  final String authorUsername;
  final String authorPhotoUrl;
  final String caption;
  final String imageUrl;
  final int likesCount;
  final int commentsCount;
  final List<String> likedBy;
  final FishIdentification? fishIdentification;
  final String location;
  final DateTime createdAt;

  PostModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorUsername,
    this.authorPhotoUrl = '',
    required this.caption,
    this.imageUrl = '',
    this.likesCount = 0,
    this.commentsCount = 0,
    this.likedBy = const [],
    this.fishIdentification,
    this.location = '',
    required this.createdAt,
  });

  factory PostModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PostModel(
      id: doc.id,
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? '',
      authorUsername: data['authorUsername'] ?? '',
      authorPhotoUrl: data['authorPhotoUrl'] ?? '',
      caption: data['caption'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      likesCount: data['likesCount'] ?? 0,
      commentsCount: data['commentsCount'] ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      fishIdentification: data['fishIdentification'] != null
          ? FishIdentification.fromMap(data['fishIdentification'])
          : null,
      location: data['location'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorId': authorId,
      'authorName': authorName,
      'authorUsername': authorUsername,
      'authorPhotoUrl': authorPhotoUrl,
      'caption': caption,
      'imageUrl': imageUrl,
      'likesCount': likesCount,
      'commentsCount': commentsCount,
      'likedBy': likedBy,
      'fishIdentification': fishIdentification?.toMap(),
      'location': location,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  bool isLikedBy(String userId) => likedBy.contains(userId);
}