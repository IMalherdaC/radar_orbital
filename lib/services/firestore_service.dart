import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/discovery_entry.dart';
import '../models/nasa_item.dart';

/// Lançada ao tentar salvar uma descoberta que já está no diário.
class DuplicateDiscoveryException implements Exception {
  const DuplicateDiscoveryException();
  @override
  String toString() => 'Esta descoberta já está no seu diário.';
}

/// CRUD do diário pessoal no Cloud Firestore.
///
/// Cada usuário tem sua própria subcoleção:
///   users/{uid}/discoveries/{docId}
/// As regras (firestore.rules) só liberam acesso quando
/// request.auth.uid == uid do caminho.
class FirestoreService {
  FirestoreService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Referência à coleção pessoal do usuário.
  CollectionReference<Map<String, dynamic>> _discoveries(String uid) =>
      _db.collection('users').doc(uid).collection('discoveries');

  /// LISTAR em tempo real, mais recentes primeiro.
  /// Os filtros (Todas / A explorar / Exploradas) são aplicados no app,
  /// evitando a necessidade de índice composto no Firestore.
  Stream<List<DiscoveryEntry>> watchDiscoveries(String uid) {
    return _discoveries(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(DiscoveryEntry.fromDoc).toList());
  }

  /// Observa se um nasa_id já foi salvo (para mostrar "Já está no diário").
  Stream<bool> watchIsSaved(String uid, String apiId) {
    return _discoveries(uid)
        .where('apiId', isEqualTo: apiId)
        .limit(1)
        .snapshots()
        .map((snap) => snap.docs.isNotEmpty);
  }

  /// Consulta única: este nasa_id já está no diário?
  Future<bool> isSaved(String uid, String apiId) async {
    final snap = await _discoveries(uid)
        .where('apiId', isEqualTo: apiId)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  /// CRIAR: grava a descoberta vinculada ao uid do usuário logado.
  /// Antes, consulta pelo apiId para evitar duplicação acidental.
  Future<void> addDiscovery({
    required String uid,
    required NasaItem item,
    required String note,
    required bool explored,
  }) async {
    final existente = await _discoveries(uid)
        .where('apiId', isEqualTo: item.nasaId)
        .limit(1)
        .get();
    if (existente.docs.isNotEmpty) {
      throw const DuplicateDiscoveryException();
    }

    await _discoveries(uid).add(
      DiscoveryEntry.toCreateMap(
        uid: uid,
        item: item,
        note: note,
        explored: explored,
      ),
    );
  }

  /// EDITAR: atualiza a pergunta e o status.
  /// O `uid` é reenviado para satisfazer a regra de update.
  Future<void> updateDiscovery({
    required String uid,
    required String docId,
    required String note,
    required bool explored,
  }) {
    return _discoveries(uid).doc(docId).update({
      'uid': uid,
      'note': note.trim(),
      'explored': explored,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Alterna rapidamente entre "A explorar" e "Explorada".
  Future<void> setExplored({
    required String uid,
    required String docId,
    required bool explored,
  }) {
    return _discoveries(uid).doc(docId).update({
      'uid': uid,
      'explored': explored,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// EXCLUIR definitivamente o documento.
  Future<void> deleteDiscovery({required String uid, required String docId}) {
    return _discoveries(uid).doc(docId).delete();
  }
}
