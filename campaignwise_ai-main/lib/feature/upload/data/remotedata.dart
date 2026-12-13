import 'package:dio/dio.dart';

class UploadRemoteData {
  late final Dio dio;

  UploadRemoteData()
      : dio = Dio(
          BaseOptions(
            baseUrl:"https://campaignwise-ai.onrender.com",
            connectTimeout: Duration(seconds: 30),
            receiveTimeout: Duration(minutes: 2),
            sendTimeout: Duration(minutes: 2),
            headers: {
              'Accept': 'application/json',
            },
          ),
        );

  Future<Map<String, dynamic>> uploadFile(String filePath) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath),
      });

      final response = await dio.post(
        '/api/predict',
        data: formData,
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      throw Exception(
        'Failed to upload file: ${e.response?.data ?? e.message}',
      );
    } catch (e) {
      throw Exception('Failed to upload file: $e');
    }
  }
}
  }


 }
