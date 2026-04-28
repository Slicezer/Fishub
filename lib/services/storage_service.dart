import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_constant.dart';

class StorageService {
  final String _baseUrl =
      'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload';

  // Upload Post picture
  Future<String> uploadPostImage(File imageFile, String userId) async {
    return await _uploadImage(imageFile, folder: 'fishub_posts');
  }

  // Upload profile picture
  Future<String> uploadProfileImage(File imageFile, String userId) async {
    return await _uploadImage(imageFile, folder: 'fishub_profiles');
  }

  // Multipart upload
  Future<String> _uploadImage(File imageFile, {required String folder}) async {
    final request = http.MultipartRequest('POST', Uri.parse(_baseUrl));

    request.fields['upload_preset'] = AppConstants.cloudinaryUploadPreset;
    request.fields['folder'] = folder;

    request.files.add(await http.MultipartFile.fromPath(
      'file',
      imageFile.path,
    ));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['secure_url'] as String;
    } else {
      final error = jsonDecode(response.body);
      throw Exception('Cloudinary error: ${error['error']['message']}');
    }
  }

  Future<void> deleteImage(String imageUrl) async {
    
  }
}