import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constant.dart';
import '../models/post_model.dart';

class FishAiService {
  Future<FishIdentification?> identifyFish(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      final extension = imageFile.path.split('.').last.toLowerCase();
      final mimeType = extension == 'png' ? 'image/png' : 'image/jpeg';

      // Call API configuration from AppConstants
      final url = Uri.parse(
        '${AppConstants.geminiApiUrl}/${AppConstants.geminiModel}:generateContent'
        '?key=${AppConstants.geminiApiKey}',
      );

      debugPrint('=== Gemini API Request ===');
      debugPrint('Image size: ${bytes.length} bytes');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'inline_data': {
                    'mime_type': mimeType,
                    'data': base64Image,
                  },
                },
                {
                  'text': 'Analisa gambar ini dan jawab dalam format JSON berikut.\n\nJika gambar MENGANDUNG IKAN:\n{"isFish": true, "speciesName": "Nama Latin", "localName": "Nama Indonesia", "description": "Deskripsi max 2 kalimat", "habitat": "Habitat ikan", "confidence": "tinggi/sedang/rendah"}\n\nJika TIDAK mengandung ikan:\n{"isFish": false}\n\nJawab HANYA dengan JSON murni tanpa markdown atau backtick.',
                },
              ],
            }
          ],
          'generationConfig': {
            'temperature': 0.1,
            'maxOutputTokens': 2048,
          },
        }),
      );

      debugPrint('=== Gemini Response ===');
      debugPrint('Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['candidates'][0]['content']['parts'][0]['text'] as String;
        debugPrint('AI raw response: $content');

        final cleanJson = content
            .trim()
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();

        final parsed = jsonDecode(cleanJson) as Map<String, dynamic>;
        return FishIdentification.fromMap(parsed);
      } else {
        debugPrint('Gemini Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e, stackTrace) {
      debugPrint('Fish AI Error: $e');
      debugPrint('Stack: $stackTrace');
      return null;
    }
  }
}