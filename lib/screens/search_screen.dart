import 'package:flutter/material.dart';

import '../main.dart';
import '../models/nasa_item.dart';
import '../services/nasa_api_service.dart';
import '../services/translation_service.dart';
import '../widgets/space_image.dart';
import 'detail_screen.dart';

/// Os 5 estados possíveis da tela de busca.
enum SearchStatus { initial, loading, empty, error, success }

/// Atalho rápido: rótulo em português + termo enviado à NASA (inglês).
class QuickTerm {
  const QuickTerm(this.label, this.query, this.icon);
  final String label;
  final String query;
  final IconData icon;
}

/// Aba "Explorar": busca no acervo de imagens da NASA.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.api, this.translator});

  /// Permitem injetar serviços falsos em testes.
  final NasaApiService? api;
  final TranslationService? translator;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const quickTerms = [
    QuickTerm('Apollo', 'Apollo', Icons.rocket_launch_outlined),
    QuickTerm('Marte', 'Mars', Icons.public),
    QuickTerm('Saturno', 'Saturn', Icons.blur_circular),
    QuickTerm('Hubble', 'Hubble', Icons.camera_outlined),
    QuickTerm('Nebulosa', 'Nebula', Icons.cloud_outlined),
    QuickTerm('Buraco negro', 'Black hole', Icons.radio_button_checked),
  ];

  final _formKey = GlobalKey<FormState>();
  final _queryCtrl = TextEditingController();
  late final NasaApiService _api = widget.api ?? NasaApiService();
  late final TranslationService _translator =
      widget.translator ?? TranslationService.instance;

  SearchStatus _status = SearchStatus.initial;
  List<NasaItem> _results = const [];
  String _errorMessage = '';
  String _lastQuery = ''; // o que a pessoa digitou
  String _englishQuery = ''; // o que foi enviado à NASA
  String _loadingMessage = '';

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  /// "galáxia espiral M83" -> "Galáxia espiral M83".
  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  void _submitForm() {
    if (!_formKey.currentState!.validate()) return;
    _search(_queryCtrl.text);
  }

  void _searchChip(QuickTerm term) {
    _queryCtrl.text = term.label;
    // Revalida para limpar um eventual erro de "campo vazio" anterior.
    _formKey.currentState?.validate();
    _search(term.label, englishQuery: term.query);
  }

  Future<void> _search(String query, {String? englishQuery}) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _status = SearchStatus.loading;
      _lastQuery = query.trim();
      _loadingMessage = 'Consultando a NASA por "$_lastQuery"...';
    });
    try {
      // 1) O acervo da NASA é em inglês: traduzimos o termo digitado.
      //    Ex.: "buraco negro" -> "black hole". Se falhar, usa o original.
      _englishQuery = englishQuery ?? await _translator.toEnglish(_lastQuery);

      // 2) Busca real na API da NASA.
      var items = await _api.search(_englishQuery);

      // 3) Títulos para o português em UMA única requisição.
      if (items.isNotEmpty && mounted) {
        setState(
          () => _loadingMessage = 'Traduzindo os títulos para o português...',
        );
        final titulos = await _translator.translateBatch([
          for (final i in items) i.title,
        ]);
        items = [
          for (var i = 0; i < items.length; i++)
            items[i].withTranslation(title: _capitalize(titulos[i])),
        ];
      }

      if (!mounted) return;
      setState(() {
        _results = items;
        _status = items.isEmpty ? SearchStatus.empty : SearchStatus.success;
      });
    } on NasaApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _status = SearchStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Form(
            key: _formKey,
            child: TextFormField(
              controller: _queryCtrl,
              textInputAction: TextInputAction.search,
              onFieldSubmitted: (_) => _submitForm(),
              decoration: InputDecoration(
                labelText: 'Buscar no acervo da NASA',
                hintText: 'Ex.: buraco negro, Júpiter, astronauta...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Buscar',
                  icon: const Icon(Icons.send),
                  onPressed: _submitForm,
                ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Digite um termo para buscar.'
                  : null,
            ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(key: ValueKey(_status), child: _buildBody()),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    switch (_status) {
      // 1) Estado inicial: chips de atalho.
      case SearchStatus.initial:
        return _CenteredMessage(
          icon: Icons.travel_explore,
          title: 'Explore o universo',
          message:
              'Pesquise em português: o Radar traduz sua busca, consulta '
              'o acervo oficial da NASA e mostra os resultados em pt-BR.',
          extra: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final term in quickTerms)
                ActionChip(
                  avatar: Icon(term.icon, size: 18, color: SpaceColors.cyan),
                  label: Text(term.label),
                  backgroundColor: SpaceColors.card.withValues(alpha: 0.85),
                  onPressed: () => _searchChip(term),
                ),
            ],
          ),
        );

      // 2) Carregando.
      case SearchStatus.loading:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(_loadingMessage, textAlign: TextAlign.center),
              ),
            ],
          ),
        );

      // 3) Busca sem resultados.
      case SearchStatus.empty:
        return _CenteredMessage(
          icon: Icons.search_off,
          title: 'Nenhum registro encontrado',
          message:
              'A NASA não retornou imagens para "$_lastQuery". '
              'Tente outro termo, como "Lua", "galáxia" ou "foguete".',
        );

      // 4) Erro de conexão / timeout / status != 200.
      case SearchStatus.error:
        return _CenteredMessage(
          icon: Icons.wifi_off,
          iconColor: Colors.redAccent,
          title: 'Falha na comunicação',
          message: _errorMessage,
          extra: FilledButton.icon(
            onPressed: () => _search(_lastQuery),
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar novamente'),
          ),
        );

      // 5) Sucesso: lista de cards.
      case SearchStatus.success:
        final traduziuBusca =
            _englishQuery.toLowerCase() != _lastQuery.toLowerCase();
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: _results.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  '${_results.length} registros para "$_lastQuery"'
                  '${traduziuBusca ? ' (buscado na NASA como "$_englishQuery")' : ''}',
                  style: const TextStyle(color: SpaceColors.muted),
                ),
              );
            }
            return _NasaCard(item: _results[i - 1]);
          },
        );
    }
  }
}

class _NasaCard extends StatelessWidget {
  const _NasaCard({required this.item});
  final NasaItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => DetailScreen(item: item))),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SpaceImage(
                  url: item.imageUrl,
                  width: 96,
                  height: 96,
                  compact: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.event,
                          size: 16,
                          color: SpaceColors.amber,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.date,
                          style: const TextStyle(color: SpaceColors.muted),
                        ),
                        if (item.center != null) ...[
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.location_city,
                            size: 16,
                            color: SpaceColors.cyan,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'NASA ${item.center}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: SpaceColors.muted),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: SpaceColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bloco centralizado reutilizado pelos estados inicial/vazio/erro.
class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.extra,
    this.iconColor = SpaceColors.cyan,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? extra;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor.withValues(alpha: 0.12),
                border: Border.all(color: iconColor.withValues(alpha: 0.4)),
              ),
              child: Icon(icon, size: 48, color: iconColor),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: SpaceColors.muted,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            if (extra != null) ...[const SizedBox(height: 22), extra!],
          ],
        ),
      ),
    );
  }
}
