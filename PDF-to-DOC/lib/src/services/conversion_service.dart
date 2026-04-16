import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as p;
import '../core/constants.dart';

class ConversionService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: AppConstants.baseUrl,
    connectTimeout: const Duration(minutes: 1),
    receiveTimeout: const Duration(minutes: 5),
    sendTimeout: const Duration(minutes: 5),
  ));

  Future<File?> convertPdfToDoc({
    required File pdfFile,
    required String savePath,
    required Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final String fileName = p.basename(pdfFile.path);
      final String docxFileName = fileName.replaceAll('.pdf', '.docx');

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          pdfFile.path,
          filename: fileName,
          contentType: MediaType('application', 'pdf'),
        ),
      });

      final response = await _dio.post(
        AppConstants.convertEndpoint,
        data: formData,
        onSendProgress: (sent, total) {
          if (total != -1) {
            // First 50% is upload
            onProgress(sent / total * 0.5);
          }
        },
        onReceiveProgress: (received, total) {
          if (total != -1) {
            // Second 50% is download
            onProgress(0.5 + (received / total * 0.5));
          }
        },
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
        ),
        cancelToken: cancelToken,
      );

      if (response.statusCode == 200) {
        final File docxFile = File(p.join(savePath, docxFileName));
        await docxFile.writeAsBytes(response.data as List<int>);
        return docxFile;
      }
      return null;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        throw 'Conversion cancelled';
      }
      throw _handleError(e);
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  String _handleError(DioException error) {
    if (error.response?.statusCode == 413) {
      return 'File size too large. Maximum limit is ${AppConstants.maxFileSizeMB} MB.';
    }
    return error.message ?? 'Unknown error occurred during conversion';
  }
}
