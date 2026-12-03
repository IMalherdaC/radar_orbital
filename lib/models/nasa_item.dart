import 'package:intl/intl.dart';

/// Um registro espacial vindo da API de imagens da NASA
/// (https://images-api.nasa.gov/search).
///
/// Formato resumido de CADA item dentro de `collection.items`:
/// {
///   "data":  [ { "nasa_id": "...", "title": "...", "date_created": "...",
///                "description": "...", "description_508": "...",
///                "center": "JSC" } ],
///   "links": [ { "href": "https://.../imagem~thumb.jpg", "render": "image" } ]
/// }
class NasaItem {
  const NasaItem({
    required this.nasaId,
    required this.title,
    required this.date,
    required this.description,
    required this.imageUrl,
    this.center,
    this.originalTitle,
    this.originalDescription,
  });

  /// Identificador único da NASA (vira o campo `apiId` no Firestore).
  final String nasaId;

  /// Título exibido (em português quando a tradução automática funciona).
  final String title;

  /// Data já formatada em dd/MM/yyyy (ou o texto original, se não der para formatar).
  final String date;

  /// Descrição exibida (em português quando traduzida).
  final String description;

  /// URL da miniatura (links[0].href).
  final String imageUrl;

  /// Centro da NASA que produziu a imagem (ex.: JSC, JPL, GSFC). Opcional.
  final String? center;

  /// Textos originais em inglês (preenchidos só quando houve tradução).
  final String? originalTitle;
  final String? originalDescription;

  static const String descricaoPadrao = 'Descrição não informada pela NASA.';
  static const String dataPadrao = 'Data não informada';

  /// Versão maior da imagem: a NASA publica variações "~thumb", "~small",
  /// "~medium" e "~orig". Na tela de detalhes tentamos a "~medium" e,
  /// se ela não existir, voltamos para a miniatura (ver detail_screen.dart).
  String get largeImageUrl => imageUrl.replaceFirst('~thumb.', '~medium.');

  /// Converte UM item da lista `collection.items` em um objeto Dart.
  ///
  /// Parsing defensivo: nada é lido "às cegas". Cada campo é verificado
  /// quanto ao tipo e, quando um campo essencial (nasa_id, title ou imagem)
  /// está ausente, lançamos [FormatException] para que o item seja
  /// ignorado sem derrubar a lista inteira.
  factory NasaItem.fromJson(Map<String, dynamic> json) {
    // 1) "data" é uma LISTA; os metadados ficam no primeiro elemento.
    final dataList = json['data'];
    if (dataList is! List || dataList.isEmpty || dataList.first is! Map) {
      throw const FormatException('Item sem o bloco "data".');
    }
    final data = Map<String, dynamic>.from(dataList.first as Map);

    // 2) "links" também é uma LISTA; a imagem é links[0]['href'].
    final linksList = json['links'];
    String? href;
    if (linksList is List && linksList.isNotEmpty && linksList.first is Map) {
      href = _texto((linksList.first as Map)['href']);
    }

    final nasaId = _texto(data['nasa_id']);
    final title = _texto(data['title']);

    // 3) Campos essenciais: sem eles o card não faz sentido -> ignora o item.
    if (nasaId == null || title == null || href == null) {
      throw const FormatException(
        'Item incompleto (nasa_id, title ou imagem).',
      );
    }

    // 4) Descrição: tenta "description", depois "description_508", depois o padrão.
    final description =
        _texto(data['description']) ??
        _texto(data['description_508']) ??
        descricaoPadrao;

    return NasaItem(
      nasaId: nasaId,
      title: title,
      date: formatarData(data['date_created']),
      description: description,
      // Espaços em URLs quebram o carregamento da imagem; codificamos como %20.
      imageUrl: href.replaceAll(' ', '%20'),
      center: _texto(data['center']),
    );
  }

  /// Lê a resposta COMPLETA da busca: json['collection']['items'].
  /// Itens incompletos são descartados silenciosamente.
  static List<NasaItem> listFromSearchJson(Map<String, dynamic> json) {
    final collection = json['collection'];
    if (collection is! Map) return const [];
    final items = collection['items'];
    if (items is! List) return const [];

    final resultado = <NasaItem>[];
    for (final raw in items) {
      if (raw is! Map) continue;
      try {
        resultado.add(NasaItem.fromJson(Map<String, dynamic>.from(raw)));
      } on FormatException {
        // Item incompleto: pula para o próximo sem quebrar a lista.
        continue;
      }
    }
    return resultado;
  }

  /// Cópia com título/descrição traduzidos, guardando os originais.
  NasaItem withTranslation({String? title, String? description}) {
    final novoTitulo = title ?? this.title;
    final novaDescricao = description ?? this.description;
    return NasaItem(
      nasaId: nasaId,
      title: novoTitulo,
      date: date,
      description: novaDescricao,
      imageUrl: imageUrl,
      center: center,
      originalTitle:
          originalTitle ?? (novoTitulo != this.title ? this.title : null),
      originalDescription:
          originalDescription ??
          (novaDescricao != this.description ? this.description : null),
    );
  }

  /// "1969-07-20T00:00:00Z" -> "20/07/1969".
  /// Se o valor for nulo/vazio usa [dataPadrao]; se não for uma data ISO
  /// válida, devolve o texto original (fallback seguro).
  static String formatarData(dynamic valor) {
    final texto = _texto(valor);
    if (texto == null) return dataPadrao;
    final parsed = DateTime.tryParse(texto);
    if (parsed == null) return texto;
    return DateFormat('dd/MM/yyyy').format(parsed.toUtc());
  }

  /// Retorna a string sem espaços nas pontas, ou null se não for texto útil.
  static String? _texto(dynamic valor) {
    if (valor is! String) return null;
    final limpo = valor.trim();
    return limpo.isEmpty ? null : limpo;
  }
}
