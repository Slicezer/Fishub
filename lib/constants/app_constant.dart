import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  static String get geminiApiKey => dotenv.env['GEMINI_API_KEY'] ?? '';
  static const String geminiModel = 'gemini-2.5-flash';
  static const String geminiApiUrl = 
      'https://generativelanguage.googleapis.com/v1beta/models';

  // Cloudinary (For store image)
  static String get cloudinaryCloudName => dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  static String get cloudinaryApiKey => dotenv.env['CLOUDINARY_API_KEY'] ?? '';
  static String get cloudinaryApiSecret => dotenv.env['CLOUDINARY_API_SECRET'] ?? '';
  static const String cloudinaryUploadPreset = 'fishub_preset';

  //App Info
  static const String appname = 'Fishub';
  static const String appTagline = 'Komunitas Pemancing Indonesia';

  //Firebase Collections
  static const String usersCollection = 'users';
  static const String postsCollection = 'posts';
  static const String commentsCollection = 'comments';
  static const String likesCollection = 'likes';
  static const String notificationsCollection = 'notifications';
 
  // Pagination
  static const int postsPerPage = 10;
}