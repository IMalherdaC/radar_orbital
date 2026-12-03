import 'package:cloud_firestore/cloud_firestore.dart';

import 'nasa_item.dart';

/// Uma descoberta salva no diário pessoal.
/// Caminho no Firestore: users/{uid}/discoveries/{docId}
class DiscoveryEntry {
  const DiscoveryEntry({
    required this.id,
    required this.uid,
    required this.apiId,
    required this.title,
    required this.date,
    required this.description,
    required this.imageUrl,
    required this.note,
    required this.explored,
    this.center,
    this.originalTitle,
    this.createdAt,
    this.updatedAt,
  });

  final String id; // ID do documento no Firestore
  final String uid; // dono do registro (usado pelas regras de segurança)
  final String apiId; // nasa_id
  final String title;
  final String date;
  final String description;
  final String imageUrl;
  final String note; // pergunta que a descoberta despertou
  final bool explored; // false = "A explorar" | true = "Explorada"
  final String? center; // centro da NASA (opcional)
  final String? originalTitle; // título em inglês, quando foi traduzido
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get statusLabel => explored ? 'Explorada' : 'A explorar';

  /// Converte um documento do Firestore em objeto Dart, com valores padrão
  /// caso algum campo esteja ausente.
  factory DiscoveryEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return DiscoveryEntry(
      id: doc.id,
      uid: data['uid'] as String? ?? '',
      apiId: data['apiId'] as String? ?? '',
      title: data['title'] as String? ?? 'Sem título',
      date: data['date'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      note: data['note'] as String? ?? '',
      explored: data['explored'] as bool? ?? false,
      center: data['center'] as String?,
      originalTitle: data['originalTitle'] as String?,
      // serverTimestamp() fica null localmente até o servidor confirmar.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Mapa gravado ao CRIAR um registro. O campo `uid` é obrigatório porque
  /// as regras exigem request.resource.data.uid == request.auth.uid.
  static Map<String, dynamic> toCreateMap({
    required String uid,
    required NasaItem item,
    required String note,
    required bool explored,
  }) {
    return {
      'uid': uid,
      'apiId': item.nasaId,
      'title': item.title,
      'date': item.date,
      'description': item.description,
      'imageUrl': item.imageUrl,
      'note': note.trim(),
      'explored': explored,
      // Campos extras (não obrigatórios): ajudam a reabrir os detalhes.
      if (item.center != null) 'center': item.center,
      if (item.originalTitle != null) 'originalTitle': item.originalTitle,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Reconstrói um NasaItem para reabrir a tela de detalhes a partir do diário.
  NasaItem toNasaItem() => NasaItem(
    nasaId: apiId,
    title: title,
    date: date,
    description: description,
    imageUrl: imageUrl,
    center: center,
    originalTitle: originalTitle,
  );
}
