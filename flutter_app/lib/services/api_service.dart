import 'dart:typed_data';
import 'package:dio/dio.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Change BASE_URL to match where you are running the app.
//
//  • Chrome / web      → http://localhost:5000
//  • Android emulator  → http://10.0.2.2:5000
//  • iOS simulator     → http://127.0.0.1:5000
//  • Physical device   → http://<your-machine-local-ip>:5000
// ─────────────────────────────────────────────────────────────────────────────
const String _baseUrl = 'http://localhost:5000';

class ApiService {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 5),
    ),
  );

  /// Upload file bytes to the Flask `/upload` endpoint.
  ///
  /// Uses [bytes] (works on web, Android, iOS, desktop — no file path needed).
  /// [folderName] is optional — Flask will create/reuse a Box sub-folder with
  /// that name before placing the file inside it.
  ///
  /// Returns the success message from the server.
  /// Throws a descriptive [Exception] on any error.
  static Future<String> uploadFile({
    required Uint8List bytes,
    required String fileName,
    String? folderName,
    void Function(int sent, int total)? onProgress,
  }) async {
    final map = <String, dynamic>{
      'file': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
      ),
    };

    if (folderName != null && folderName.trim().isNotEmpty) {
      map['folder_name'] = folderName.trim();
    }

    final formData = FormData.fromMap(map);

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/upload',
        data: formData,
        onSendProgress: onProgress,
      );

      final body = response.data;
      if (body != null && body['message'] != null) {
        return body['message'] as String;
      }
      return 'File uploaded successfully.';
    } on DioException catch (e) {
      if (e.response != null) {
        final body = e.response!.data;
        final detail = (body is Map && body['error'] != null)
            ? body['error']
            : e.response!.statusMessage ?? 'Unknown server error';
        throw Exception('Server error ${e.response!.statusCode}: $detail');
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Connection timed out. Is the Flask server running?');
      }
      throw Exception('Network error: ${e.message}');
    }
  }
}
