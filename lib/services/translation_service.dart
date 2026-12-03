import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Tradução automática (inglês <-> português) para deixar o conteúdo da
/// NASA em pt-BR.
///
/// Usa o endpoint público do Google Tradutor (sem chave). Como é um serviço
/// externo, TODA falha (sem internet, limite, formato inesperado) devolve o
/// texto original: a tradução é um bônus e nunca quebra o app.
class TranslationService {
  TranslationService({http.Client? client}) : _client = client ?? http.Client();

  /// Instância compartilhada (mantém o cache entre telas).
  static final TranslationService instance = TranslationService();

  final http.Client _client;
  final Map<String, String> _cache = {};
  static const Duration timeout = Duration(seconds: 10);

  /// Traduz vários textos curtos (ex.: títulos) em UMA requisição.
  /// Retorna uma lista do mesmo tamanho, na mesma ordem.
  Future<List<String>> translateBatch(
    List<String> texts, {
    String from = 'en',
    String to = 'pt',
  }) async {
    if (texts.isEmpty) return const [];

    // Quebras de linha separam os itens no lote; removemos as internas.
    final limpos = texts
        .map((t) => t.replaceAll(RegExp(r'\s+'), ' ').trim())
        .toList();
    final pendentes = <String>{
      for (final t in limpos)
        if (t.isNotEmpty && !_cache.containsKey('$from>$to:$t')) t,
    }.toList();

    if (pendentes.isNotEmpty) {
      final traduzidos = await _request(pendentes.join('\n'), from, to);
      final linhas = traduzidos?.split('\n').map((l) => l.trim()).toList();
      // Só aproveitamos o lote se vier uma linha para cada texto enviado.
      if (linhas != null && linhas.length == pendentes.length) {
        for (var i = 0; i < pendentes.length; i++) {
          if (linhas[i].isNotEmpty) {
            _cache['$from>$to:${pendentes[i]}'] = linhas[i];
          }
        }
      }
    }
    return [for (final t in limpos) _cache['$from>$to:$t'] ?? t];
  }

  /// Traduz um texto (ex.: descrição longa). Devolve o original se falhar.
  Future<String> translate(
    String text, {
    String from = 'en',
    String to = 'pt',
  }) async {
    final limpo = text.trim();
    if (limpo.isEmpty) return text;
    final chave = '$from>$to:$limpo';
    final emCache = _cache[chave];
    if (emCache != null) return emCache;
    final traduzido = await _request(limpo, from, to);
    if (traduzido == null || traduzido.trim().isEmpty) return text;
    _cache[chave] = traduzido.trim();
    return traduzido.trim();
  }

  /// Converte o termo digitado (português ou outro idioma) para inglês,
  /// idioma do acervo da NASA. Ex.: "buraco negro" -> "black hole".
  Future<String> toEnglish(String query) =>
      translate(query, from: 'auto', to: 'en');

  /// Chamada HTTP. Resposta no formato: [[["tradução","original",...],...],...]
  Future<String?> _request(String text, String from, String to) async {
    try {
      final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
        'client': 'gtx',
        'sl': from,
        'tl': to,
        'dt': 't',
      });
      final response = await _client
          .post(uri, body: {'q': text})
          .timeout(timeout);
      if (response.statusCode != 200) return null;
      return parseResponse(utf8.decode(response.bodyBytes));
    } catch (e) {
      debugPrint('[Tradução] indisponível: $e');
      return null;
    }
  }

  /// Junta os trechos traduzidos da resposta (exposto para testes).
  static String? parseResponse(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! List || decoded.isEmpty || decoded.first is! List) {
      return null;
    }
    final buffer = StringBuffer();
    for (final trecho in decoded.first as List) {
      if (trecho is List && trecho.isNotEmpty && trecho.first is String) {
        buffer.write(trecho.first as String);
      }
    }
    final resultado = buffer.toString();
    return resultado.isEmpty ? null : resultado;
  }
}
