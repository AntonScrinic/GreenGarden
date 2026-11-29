import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_exception.dart';
import 'api_client.dart';

class FileRepository {
  FileRepository(this.api);
  final ApiClient api;

  Future<String> upload(XFile file) => api.run(() async {
    if (await file.length() > 5 * 1024 * 1024) {
      throw const AppException('Photo must be smaller than 5 MB.');
    }
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        await file.readAsBytes(),
        filename: file.name,
        contentType: DioMediaType.parse(
          file.mimeType ??
              switch (file.name.split('.').last.toLowerCase()) {
                'png' => 'image/png',
                'jpg' || 'jpeg' => 'image/jpeg',
                'webp' => 'image/webp',
                'gif' => 'image/gif',
                _ => 'application/octet-stream',
              },
        ),
      ),
    });
    final response = await api.dio.post<Map<String, dynamic>>(
      '/files',
      data: form,
    );
    final url = response.data?['url'];
    if (url is! String || url.isEmpty) {
      throw const AppException('The server did not return a photo URL.');
    }
    return Uri.parse(api.dio.options.baseUrl).resolve(url).toString();
  });
}
