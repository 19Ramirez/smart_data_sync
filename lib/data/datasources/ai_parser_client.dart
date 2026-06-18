import 'package:dio/dio.dart';
import '../models/digest_model.dart';
import '../../config/app_config.dart';

class AIParserClient {
  final Dio _dio;

  AIParserClient() : _dio = Dio(BaseOptions(
    baseUrl: AppConfig.aiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  Future<Map<String, dynamic>> parseTextWithAI(String text) async {
    try {
      final response = await _dio.post(
        '/parse',
        data: {'text': text},
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Error en análisis IA: ${response.statusCode}');
      }
    } on DioException catch (e) {
      print('Error en IA, usando parseo básico: ${e.message}');
      return _basicParse(text);
    } catch (e) {
      print('Error inesperado en IA: $e');
      return _basicParse(text);
    }
  }

  Map<String, dynamic> _basicParse(String text) {
    try {
      List<String> lines = text.split('\n');
      String title = lines.isNotEmpty ? lines[0].substring(0, text.length > 50 ? 50 : text.length) : 'Sin título';
      String content = lines.length > 1 ? lines.sublist(1).join('\n') : text;
      
      if (title.length > 100) title = title.substring(0, 97) + '...';
      if (content.length > 500) content = content.substring(0, 497) + '...';

      return {
        'title': title,
        'content': content,
        'parsedAt': DateTime.now().toIso8601String(),
        'usingAI': false,
      };
    } catch (e) {
      return {
        'title': 'Error al procesar',
        'content': text.substring(0, text.length > 200 ? 200 : text.length),
        'parsedAt': DateTime.now().toIso8601String(),
        'usingAI': false,
      };
    }
  }

  Future<DigestModel> enrichDigest(DigestModel digest) async {
    try {
      final response = await _dio.post(
        '/enrich',
        data: digest.toJson(),
      );

      if (response.statusCode == 200) {
        return DigestModel.fromJson(response.data);
      } else {
        return digest;
      }
    } catch (e) {
      print('Error en enriquecimiento IA: $e');
      return digest;
    }
  }

  Future<List<String>> extractKeywords(String text) async {
    try {
      final response = await _dio.post(
        '/keywords',
        data: {'text': text},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = response.data['keywords'] ?? [];
        return data.map((e) => e.toString()).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Error extrayendo keywords: $e');
      return [];
    }
  }

  Future<String> summarizeText(String text, {int maxLength = 100}) async {
    try {
      final response = await _dio.post(
        '/summarize',
        data: {'text': text, 'maxLength': maxLength},
      );

      if (response.statusCode == 200) {
        return response.data['summary'] ?? text.substring(0, text.length > maxLength ? maxLength : text.length);
      } else {
        return text.substring(0, text.length > maxLength ? maxLength : text.length);
      }
    } catch (e) {
      print('Error resumiendo texto: $e');
      return text.substring(0, text.length > maxLength ? maxLength : text.length);
    }
  }
}