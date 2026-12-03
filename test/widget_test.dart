// Testes unitários do parsing JSON da NASA e da tradução de erros do Auth.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:radar_orbital/models/nasa_item.dart';
import 'package:radar_orbital/services/auth_service.dart';
import 'package:radar_orbital/services/nasa_api_service.dart';
import 'package:radar_orbital/services/translation_service.dart';

/// Item no formato real devolvido por images-api.nasa.gov/search.
Map<String, dynamic> itemValido() => {
  'href': 'https://images-assets.nasa.gov/image/as11-40-5874/collection.json',
  'data': [
    <String, dynamic>{
      'center': 'JSC',
      'title': 'Apollo 11 Mission image - Astronaut Edwin Aldrin',
      'nasa_id': 'as11-40-5874',
      'media_type': 'image',
      'date_created': '1969-07-20T00:00:00Z',
      'description': 'Astronaut Edwin E. Aldrin Jr. poses for a photograph.',
    },
  ],
  'links': [
    <String, dynamic>{
      'href': 'https://images-assets.nasa.gov/image/as11-40-5874/as11-40-5874~thumb.jpg',
      'rel': 'preview',
      'render': 'image',
    },
  ],
};

void main() {
  group('NasaItem.fromJson', () {
    test('converte um item válido da NASA', () {
      final item = NasaItem.fromJson(itemValido());

      expect(item.nasaId, 'as11-40-5874');
      expect(item.title, 'Apollo 11 Mission image - Astronaut Edwin Aldrin');
      expect(item.date, '20/07/1969');
      expect(item.description, startsWith('Astronaut Edwin E. Aldrin'));
      expect(item.imageUrl, endsWith('as11-40-5874~thumb.jpg'));
      expect(item.largeImageUrl, endsWith('as11-40-5874~medium.jpg'));
      expect(item.center, 'JSC');
    });

    test('withTranslation guarda o texto original em inglês', () {
      final item = NasaItem.fromJson(itemValido());
      final pt = item.withTranslation(title: 'Missão Apollo 11');
      expect(pt.title, 'Missão Apollo 11');
      expect(pt.originalTitle, startsWith('Apollo 11 Mission image'));
      expect(pt.originalDescription, isNull); // descrição não mudou
      expect(pt.nasaId, item.nasaId);
    });

    test('usa description_508 quando description não existe', () {
      final json = itemValido();
      final data = (json['data'] as List).first as Map<String, dynamic>;
      data.remove('description');
      data['description_508'] = 'Texto acessível alternativo.';

      expect(
        NasaItem.fromJson(json).description,
        'Texto acessível alternativo.',
      );
    });

    test('aplica fallbacks quando descrição e data são nulas', () {
      final json = itemValido();
      final data = (json['data'] as List).first as Map<String, dynamic>;
      data['description'] = null;
      data['description_508'] = '   ';
      data['date_created'] = null;

      final item = NasaItem.fromJson(json);
      expect(item.description, 'Descrição não informada pela NASA.');
      expect(item.date, 'Data não informada');
    });

    test('mantém o texto original quando a data não é ISO', () {
      final json = itemValido();
      ((json['data'] as List).first as Map)['date_created'] = 'julho de 1969';
      expect(NasaItem.fromJson(json).date, 'julho de 1969');
    });

    test('lança FormatException sem nasa_id', () {
      final json = itemValido();
      ((json['data'] as List).first as Map).remove('nasa_id');
      expect(() => NasaItem.fromJson(json), throwsFormatException);
    });

    test('lança FormatException sem links (imagem)', () {
      final json = itemValido()..remove('links');
      expect(() => NasaItem.fromJson(json), throwsFormatException);
    });

    test('lança FormatException com data vazia ou tipos errados', () {
      expect(() => NasaItem.fromJson({'data': []}), throwsFormatException);
      expect(() => NasaItem.fromJson({'data': 'texto'}), throwsFormatException);
      expect(
        () => NasaItem.fromJson(<String, dynamic>{}),
        throwsFormatException,
      );
    });
  });

  group('NasaItem.listFromSearchJson', () {
    test('lê collection.items e ignora itens incompletos', () {
      final incompleto = itemValido()..remove('links');
      final resposta = {
        'collection': {
          'items': [itemValido(), incompleto, 'lixo', null],
        },
      };

      final lista = NasaItem.listFromSearchJson(resposta);
      expect(lista, hasLength(1));
      expect(lista.first.nasaId, 'as11-40-5874');
    });

    test('retorna lista vazia quando a estrutura não existe', () {
      expect(NasaItem.listFromSearchJson({}), isEmpty);
      expect(NasaItem.listFromSearchJson({'collection': null}), isEmpty);
      expect(
        NasaItem.listFromSearchJson({
          'collection': {'items': []},
        }),
        isEmpty,
      );
    });
  });

  group('NasaApiService', () {
    test('monta a URL correta e converte a resposta', () async {
      late Uri chamada;
      final client = MockClient((request) async {
        chamada = request.url;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'collection': {
                'items': [itemValido()],
              },
            }),
          ),
          200,
        );
      });

      final itens = await NasaApiService(client: client).search('  Apollo ');
      expect(chamada.host, 'images-api.nasa.gov');
      expect(chamada.path, '/search');
      expect(chamada.queryParameters, {'q': 'Apollo', 'media_type': 'image'});
      expect(itens.single.title, contains('Apollo 11'));
    });

    test('status diferente de 200 vira NasaApiException', () async {
      final client = MockClient((_) async => http.Response('erro', 500));
      expect(
        NasaApiService(client: client).search('Mars'),
        throwsA(isA<NasaApiException>()),
      );
    });

    test('falha de rede vira NasaApiException', () async {
      final client = MockClient((_) async => throw http.ClientException('off'));
      expect(
        NasaApiService(client: client).search('Mars'),
        throwsA(isA<NasaApiException>()),
      );
    });
  });

  group('AuthService.translate', () {
    test('traduz os códigos comuns do Firebase Auth', () {
      const codigos = [
        'invalid-email',
        'user-disabled',
        'user-not-found',
        'wrong-password',
        'invalid-credential',
        'email-already-in-use',
        'weak-password',
        'too-many-requests',
        'network-request-failed',
      ];
      for (final c in codigos) {
        expect(AuthService.translate(c), isNot(contains(c)), reason: c);
      }
      expect(
        AuthService.translate('invalid-credential'),
        'E-mail ou senha incorretos.',
      );
    });
  });

  group('TranslationService', () {
    test('lê a resposta do tradutor juntando os trechos', () {
      const body =
          r'[[["Pegada Apolo\n","Apollo Footprint\n",null],'
          r'["Celebração de Marte","Mars Celebration",null]],null,"en"]';
      expect(
        TranslationService.parseResponse(body),
        'Pegada Apolo\nCelebração de Marte',
      );
    });

    test('traduz um lote mantendo a ordem', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'translate.googleapis.com');
        return http.Response.bytes(
          utf8.encode(r'[[["Pegada Apolo\nCelebração de Marte","x",null]]]'),
          200,
        );
      });
      final t = TranslationService(client: client);
      expect(await t.translateBatch(['Apollo Footprint', 'Mars Celebration']), [
        'Pegada Apolo',
        'Celebração de Marte',
      ]);
    });

    test('se o tradutor falhar, devolve o texto original', () async {
      final client = MockClient((_) async => throw http.ClientException('off'));
      final t = TranslationService(client: client);
      expect(await t.translate('Black hole'), 'Black hole');
      expect(await t.translateBatch(['A', 'B']), ['A', 'B']);
    });

    test('lote com contagem diferente cai no original', () async {
      final client = MockClient(
        (_) async => http.Response.bytes(
          utf8.encode('[[["só uma linha","x",null]]]'),
          200,
        ),
      );
      final t = TranslationService(client: client);
      expect(await t.translateBatch(['A', 'B']), ['A', 'B']);
    });
  });
}
