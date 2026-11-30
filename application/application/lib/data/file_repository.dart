import 'package:image_picker/image_picker.dart';

import 'http_api.dart';
import 'result.dart';

abstract class FileRepository {
  Future<Result<String>> upload(XFile file);
}

class HttpFileRepository implements FileRepository {
  HttpFileRepository(this.api);
  final HttpApi api;
  @override
  Future<Result<String>> upload(XFile file) => api.upload(file);
}
