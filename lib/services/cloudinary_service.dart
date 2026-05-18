import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CloudinaryService {
  static final _cloudName = dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  static final _uploadPreset = dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

  static Future<String?> uploadImage(File image) async {
    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', image.path));

      final response = await request.send();
      final body = await response.stream.bytesToString();
      final json = jsonDecode(body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        return json['secure_url'] as String;
      } else {
        throw Exception(json['error']?['message'] ?? 'Unknown error');
      }
    } catch (e) {
      throw Exception('Upload error: $e');
    }
  }
}
