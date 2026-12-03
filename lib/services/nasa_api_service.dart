import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/nasa_item.dart';

/// Erro com mensagem já pronta para mostrar ao usuário (pt-BR).
class NasaApiException implements Exception {
  const NasaApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Faz a busca na API pública de imagens da NASA (não precisa de chave).
class NasaApiService {
  NasaApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration timeout = Duration(seconds: 15);

  Future<List<NasaItem>> search(String query) async {
    // 1) Monta a URL: https://images-api.nasa.gov/search?q=...&media_type=image
    //    Uri.https já codifica espaços e acentos do termo de busca.
    final uri = Uri.https('images-api.nasa.gov', '/search', {
      'q': query.trim(),
      'media_type': 'image',
    });

    try {
      // 2) Requisição HTTP GET com limite de 15 segundos.
      final response = await _client.get(uri).timeout(timeout);

      // 3) Qualquer status diferente de 200 é tratado como erro.
      if (response.statusCode != 200) {
        throw NasaApiException(
          'A NASA respondeu com erro (status ${response.statusCode}). '
          'Tente novamente em instantes.',
        );
      }

      // 4) Texto da resposta -> Map Dart. Usamos bodyBytes + utf8 para
      //    preservar acentos e caracteres especiais.
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const NasaApiException('Resposta inesperada da NASA.');
      }

      // 5) Map -> List<NasaItem> (lê collection.items e ignora itens incompletos).
      return NasaItem.listFromSearchJson(decoded);
    } on TimeoutException {
      throw const NasaApiException(
        'A NASA demorou mais de 15 segundos para responder. '
        'Verifique sua conexão e tente novamente.',
      );
    } on http.ClientException {
      throw const NasaApiException(
        'Sem conexão com a internet ou servidor da NASA indisponível.',
      );
    } on FormatException {
      throw const NasaApiException('Não foi possível ler os dados da NASA.');
    }
  }
}
