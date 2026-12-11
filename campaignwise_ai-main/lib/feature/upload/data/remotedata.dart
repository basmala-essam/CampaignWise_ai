
import 'package:dio/dio.dart';

 class UploadRemoteData
 {
  late final Dio dio;
  UploadRemoteData () : dio = Dio(  BaseOptions(
          connectTimeout: Duration(seconds: 30),
          receiveTimeout: Duration(minutes: 2),
          sendTimeout: Duration(minutes: 2),));

 

    Future<Map<String, dynamic>> uploadFile(String filePath) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath),
      });
      
      final response = await dio.post(
        'http://192.168.1.19:8000/api/predict',
        data: formData,
      );
      
      return response.data;
    } on Exception catch (e) {
      throw Exception('Failed to upload file: $e');
    }
  }


 }