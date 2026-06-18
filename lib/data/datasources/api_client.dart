import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/digest_model.dart';
import '../../config/app_config.dart';

class ApiClient {
  late final Dio _dio;
  final Connectivity _connectivity;
  String? _deviceId;

  ApiClient()
      : _dio = Dio(BaseOptions(
          baseUrl: AppConfig.baseUrl,
          connectTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 60),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        )),
        _connectivity = Connectivity() {
    _deviceId = _getDeviceId();
    _setupLogging();
  }

  void _setupLogging() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        print('🌐 Request: ${options.method} ${options.baseUrl}${options.path}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        print('✅ Response: ${response.statusCode}');
        return handler.next(response);
      },
      onError: (DioException e, handler) {
        print('❌ Error: ${e.message}');
        return handler.next(e);
      },
    ));
  }

  String _getDeviceId() {
    return 'mobile_${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<bool> hasInternet() async {
    try {
      var connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult != ConnectivityResult.none;
    } catch (e) {
      return false;
    }
  }

  Future<Map<int, int>> syncPendingDigests(List<DigestModel> digests) async {
    try {
      final List<Map<String, dynamic>> data = digests.map((d) {
        final json = d.toJson();
        json['localId'] = d.localId;
        json['serverId'] = d.id;
        json['operation'] = d.operation ?? 'add';
        return json;
      }).toList();

      print('📤 Enviando ${data.length} registros pendientes...');

      final response = await _dio.post(
        '/sync',
        data: {
          'digests': data,
          'deviceId': _deviceId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        Map<int, int> result = {};
        Map<String, dynamic> responseData = response.data;
        if (responseData['server_ids'] != null) {
          responseData['server_ids'].forEach((localId, serverId) {
            result[int.parse(localId.toString())] = serverId as int;
          });
        }
        print('✅ Sincronización exitosa: ${result.length} registros');
        return result;
      } else {
        throw Exception('Error al sincronizar: ${response.statusCode}');
      }
    } on DioException catch (e) {
      print('❌ Error de conexión en sync: ${e.message}');
      throw Exception('Error de conexión: ${e.message}');
    }
  }

  Future<List<DigestModel>> fetchRemoteDigests() async {
    try {
      print('🌐 Obteniendo datos del servidor...');
      final response = await _dio.get('/digests');

      if (response.statusCode == 200) {
        List<dynamic> data = response.data;
        print('✅ Obtenidos ${data.length} registros del servidor');
        return data.map((json) => DigestModel.fromJson(json)).toList();
      } else {
        throw Exception('Error al obtener datos: ${response.statusCode}');
      }
    } on DioException catch (e) {
      print('❌ Error de conexión: ${e.message}');
      throw Exception('No se puede conectar al servidor');
    }
  }

  Future<DigestModel> createDigest(DigestModel digest) async {
    try {
      final response = await _dio.post(
        '/digests',
        data: digest.toJson(),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return DigestModel.fromJson(response.data);
      } else {
        throw Exception('Error al crear: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception('Error de conexión: ${e.message}');
    }
  }

  Future<DigestModel> updateDigest(int serverId, DigestModel digest) async {
    try {
      final response = await _dio.put(
        '/digests/$serverId',
        data: digest.toJson(),
      );

      if (response.statusCode == 200) {
        return DigestModel.fromJson(response.data);
      } else {
        throw Exception('Error al actualizar: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception('Error de conexión: ${e.message}');
    }
  }

  Future<void> deleteDigest(int serverId) async {
    try {
      final response = await _dio.delete('/digests/$serverId');

      if (response.statusCode != 200) {
        throw Exception('Error al eliminar: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception('Error de conexión: ${e.message}');
    }
  }

  Future<bool> testConnection() async {
    try {
      print('🔍 Probando conexión al servidor...');
      final response = await _dio.get('/health',
          options: Options(
            sendTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
          ));
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Servidor no disponible: $e');
      return false;
    }
  }
}