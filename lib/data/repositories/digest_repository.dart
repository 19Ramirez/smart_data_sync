import 'package:flutter/foundation.dart';
import '../datasources/local_database.dart';
import '../datasources/api_client.dart';
import '../datasources/ai_parser_client.dart';
import '../models/digest_model.dart';

class DigestRepository {
  final LocalDatabase _localDb = LocalDatabase();
  final ApiClient _apiClient = ApiClient();
  final AIParserClient _aiParser = AIParserClient();

  Future<List<DigestModel>> getDigests() async {
    try {
      if (await _apiClient.hasInternet()) {
        try {
          await _syncData();
        } catch (e) {
          debugPrint('⚠️ Error en sincronización: $e');
        }
      } else {
        debugPrint('📱 Sin internet, mostrando datos locales');
      }
      
      return await _localDb.getAllDigests();
    } catch (e) {
      debugPrint('❌ Error obteniendo digests: $e');
      return [];
    }
  }

  Future<void> addDigest(String title, String content) async {
    try {
      String finalTitle = title.trim();
      String finalContent = content.trim();

      if (finalTitle.isEmpty) {
        finalTitle = 'Sin título';
      }

      if (await _apiClient.hasInternet()) {
        try {
          final parsed = await _aiParser.parseTextWithAI(finalContent);
          finalTitle = parsed['title']?.toString() ?? finalTitle;
          finalContent = parsed['content']?.toString() ?? finalContent;
        } catch (e) {
          debugPrint('⚠️ Error en IA: $e');
        }
      }

      DigestModel newDigest = DigestModel(
        title: finalTitle,
        content: finalContent,
        createdAt: DateTime.now(),
        syncStatus: 0,
        operation: 'add',
      );

      final localId = await _localDb.insertDigest(newDigest);
      debugPrint('📝 Guardado localmente (ID: $localId)');

      if (await _apiClient.hasInternet()) {
        try {
          await _syncData();
          debugPrint('✅ Sincronizado con servidor');
        } catch (e) {
          debugPrint('⚠️ No se pudo sincronizar: $e (se sincronizará después)');
        }
      } else {
        debugPrint('📱 Sin internet, datos guardados localmente');
      }

    } catch (e) {
      debugPrint('❌ Error agregando digest: $e');
      throw Exception('No se pudo guardar: $e');
    }
  }

  Future<void> updateDigest(DigestModel digest) async {
    try {
      if (digest.localId == null) {
        throw Exception('Digest no tiene ID local');
      }

      final updatedDigest = digest.copyWith(
        syncStatus: 0,
        operation: digest.id != null ? 'update' : 'add',
        updatedAt: DateTime.now(),
      );

      await _localDb.updateDigest(updatedDigest);
      debugPrint('✏️ Actualizado localmente (ID: ${digest.localId})');

      if (await _apiClient.hasInternet()) {
        try {
          await _syncData();
          debugPrint('✅ Sincronizado con servidor');
        } catch (e) {
          debugPrint('⚠️ No se pudo sincronizar: $e (se sincronizará después)');
        }
      } else {
        debugPrint('📱 Sin internet, actualización guardada localmente');
      }

    } catch (e) {
      debugPrint('❌ Error actualizando digest: $e');
      throw Exception('No se pudo actualizar: $e');
    }
  }

  Future<void> deleteDigest(int localId) async {
    try {
      await _localDb.markDigestForDeletion(localId);
      debugPrint('🗑️ Marcado para eliminar (ID: $localId)');

      if (await _apiClient.hasInternet()) {
        try {
          await _syncData();
          debugPrint('✅ Eliminado del servidor');
        } catch (e) {
          debugPrint('⚠️ No se pudo sincronizar: $e (se sincronizará después)');
        }
      } else {
        debugPrint('📱 Sin internet, eliminación guardada localmente');
      }

    } catch (e) {
      debugPrint('❌ Error eliminando digest: $e');
      throw Exception('No se pudo eliminar: $e');
    }
  }

  Future<void> _syncData() async {
    debugPrint('🔄 Iniciando sincronización...');

    final pending = await _localDb.getPendingDigests();
    if (pending.isNotEmpty) {
      try {
        debugPrint('📤 Subiendo ${pending.length} registros pendientes...');
        final Map<int, int> syncResult = await _apiClient.syncPendingDigests(pending);

        for (var digest in pending) {
          int? localId = digest.localId;
          if (localId != null && syncResult.containsKey(localId)) {
            int serverId = syncResult[localId]!;
            
            if (digest.operation == 'delete') {
              await _localDb.deleteDigest(localId);
              debugPrint('🗑️ Eliminado localmente: $localId');
            } else {
              await _localDb.updateSyncStatus(localId, 1, serverId: serverId);
              debugPrint('✅ Sincronizado: $localId -> $serverId');
            }
          }
        }
        debugPrint('✅ Subidos ${pending.length} registros');
      } catch (e) {
        debugPrint('❌ Error subiendo datos: $e');
        for (var digest in pending) {
          int? localId = digest.localId;
          if (localId != null) {
            await _localDb.updateSyncStatus(localId, 2);
          }
        }
        throw Exception('Error en subida: $e');
      }
    } else {
      debugPrint('📤 No hay datos pendientes para subir');
    }

    try {
      debugPrint('📥 Descargando datos del servidor...');
      final remoteDigests = await _apiClient.fetchRemoteDigests();
      final localDigests = await _localDb.getAllDigests();

      Set<int> localServerIds = localDigests
          .where((d) => d.id != null)
          .map((d) => d.id!)
          .toSet();

      int nuevos = 0;
      for (var remote in remoteDigests) {
        if (!localServerIds.contains(remote.id)) {
          final existing = await _localDb.getDigestByServerId(remote.id!);
          if (existing == null) {
            DigestModel newLocal = DigestModel(
              id: remote.id,
              title: remote.title,
              content: remote.content,
              createdAt: remote.createdAt,
              syncStatus: 1,
              operation: 'add',
            );
            await _localDb.insertDigest(newLocal);
            nuevos++;
          }
        }
      }
      if (nuevos > 0) {
        debugPrint('✅ Descargados $nuevos registros nuevos');
      } else {
        debugPrint('📥 No hay datos nuevos');
      }
    } catch (e) {
      debugPrint('❌ Error bajando datos: $e');
      throw Exception('Error en descarga: $e');
    }

    debugPrint('✅ Sincronización completada');
  }

  Future<void> syncManually() async {
    if (!await _apiClient.hasInternet()) {
      throw Exception('❌ Sin conexión a internet');
    }
    try {
      await _syncData();
    } catch (e) {
      throw Exception('Error en sincronización: $e');
    }
  }

  Future<int> getPendingCount() async {
    try {
      return await _localDb.countPendingDigests();
    } catch (e) {
      return 0;
    }
  }

  Future<bool> testConnection() async {
    return await _apiClient.testConnection();
  }
}