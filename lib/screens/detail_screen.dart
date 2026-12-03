import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/nasa_item.dart';
import '../services/firestore_service.dart';
import '../services/translation_service.dart';
import '../widgets/discovery_form_dialog.dart';
import '../widgets/space_image.dart';
import 'auth_screen.dart';

/// Detalhes de um registro: imagem grande, título, data e descrição completa.
class DetailScreen extends StatefulWidget {
  const DetailScreen({
    super.key,
    required this.item,
    this.autoTranslate = true,
  });

  final NasaItem item;

  /// false quando o item vem do diário (o texto salvo já está em português).
  final bool autoTranslate;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final _firestore = FirestoreService();
  late NasaItem _item = widget.item;
  bool _saving = false;
  bool _translating = false;
  bool _showOriginal = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoTranslate) _translateDescription();
  }

  /// Traduz a descrição para o português (o título já veio traduzido da lista).
  Future<void> _translateDescription() async {
    if (_item.description == NasaItem.descricaoPadrao) return;
    setState(() => _translating = true);
    final pt = await TranslationService.instance.translate(_item.description);
    if (!mounted) return;
    setState(() {
      _item = _item.withTranslation(description: pt);
      _translating = false;
    });
  }

  // Stream "já está salvo?" guardado por uid, para não recriar a cada rebuild.
  String? _savedUid;
  Stream<bool>? _savedStream;
  Stream<bool> _isSavedStream(String uid) {
    if (_savedUid != uid || _savedStream == null) {
      _savedUid = uid;
      _savedStream = _firestore.watchIsSaved(uid, _item.nasaId);
    }
    return _savedStream!;
  }

  /// Fluxo do botão "Salvar no Diário".
  Future<void> _onSavePressed() async {
    var user = FirebaseAuth.instance.currentUser;

    // Visitante: em vez de gravar, leva para o login/cadastro.
    if (user == null) {
      final loggedIn = await AuthScreen.open(context);
      if (!loggedIn || !mounted) return;
      user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
    }

    // Evita duplicação: avisa antes mesmo de abrir o formulário.
    if (await _firestore.isSaved(user.uid, _item.nasaId)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta descoberta já está no seu diário.')),
      );
      return;
    }
    if (!mounted) return;

    final result = await DiscoveryFormDialog.show(
      context,
      discoveryTitle: _item.title,
    );
    if (result == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      // Grava a versão em português (título/descrição traduzidos).
      await _firestore.addDiscovery(
        uid: user.uid,
        item: _item,
        note: result.note,
        explored: result.explored,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Descoberta salva no seu diário!')),
      );
    } on DuplicateDiscoveryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    } on FirebaseException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Não foi possível salvar: ${e.message ?? e.code}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openFullScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _FullScreenImage(item: _item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final textTheme = Theme.of(context).textTheme;
    final hasOriginal =
        item.originalTitle != null || item.originalDescription != null;
    final title = _showOriginal
        ? (item.originalTitle ?? item.title)
        : item.title;
    final description = _showOriginal
        ? (item.originalDescription ?? item.description)
        : item.description;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Cabeçalho com a imagem grande que encolhe ao rolar.
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: SpaceColors.night,
            title: const Text('Detalhes'),
            actions: [
              IconButton(
                tooltip: 'Ver imagem em tela cheia',
                icon: const Icon(Icons.fullscreen),
                onPressed: _openFullScreen,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: GestureDetector(
                onTap: _openFullScreen,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SpaceImage(
                      url: item.largeImageUrl,
                      fallbackUrl: item.imageUrl,
                      fit: BoxFit.cover,
                    ),
                    // Degradê para o título da AppBar ficar legível.
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xAA0B1020),
                            Colors.transparent,
                            Color(0xDD0B1020),
                          ],
                          stops: [0, 0.35, 1],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            sliver: SliverList.list(
              children: [
                Text(
                  title,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(
                      icon: Icons.event,
                      color: SpaceColors.amber,
                      label: item.date,
                    ),
                    if (item.center != null)
                      _InfoChip(
                        icon: Icons.location_city,
                        color: SpaceColors.cyan,
                        label: 'NASA ${item.center}',
                      ),
                    _InfoChip(
                      icon: Icons.tag,
                      color: SpaceColors.muted,
                      label: item.nasaId,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Text(
                      'Descrição',
                      style: textTheme.titleMedium?.copyWith(
                        color: SpaceColors.cyan,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (_translating)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else if (hasOriginal)
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _showOriginal = !_showOriginal),
                        icon: const Icon(Icons.translate, size: 18),
                        label: Text(
                          _showOriginal
                              ? 'Ver em português'
                              : 'Ver original (inglês)',
                        ),
                      ),
                  ],
                ),
                if (hasOriginal && !_showOriginal)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Traduzido automaticamente do inglês.',
                      style: TextStyle(
                        color: SpaceColors.muted,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                SelectableText(
                  description,
                  style: textTheme.bodyLarge?.copyWith(height: 1.55),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Fonte: NASA Image and Video Library (images.nasa.gov)',
                  style: TextStyle(color: SpaceColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      // O botão reage ao login/logout e mostra se o item já está salvo.
      floatingActionButton: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnap) {
          final user = authSnap.data;
          if (user == null) {
            return FloatingActionButton.extended(
              onPressed: _onSavePressed,
              icon: const Icon(Icons.lock_outline),
              label: const Text('Entrar para salvar no Diário'),
            );
          }
          return StreamBuilder<bool>(
            stream: _isSavedStream(user.uid),
            builder: (context, savedSnap) {
              final saved = savedSnap.data ?? false;
              if (saved) {
                return FloatingActionButton.extended(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Esta descoberta já está no seu diário.'),
                    ),
                  ),
                  backgroundColor: const Color(0xFF232D4F),
                  foregroundColor: SpaceColors.amber,
                  icon: const Icon(Icons.bookmark_added),
                  label: const Text('Já está no Diário'),
                );
              }
              return FloatingActionButton.extended(
                onPressed: _saving ? null : _onSavePressed,
                backgroundColor: SpaceColors.cyan,
                foregroundColor: SpaceColors.night,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bookmark_add_outlined),
                label: const Text(
                  'Salvar no Diário',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.color,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18, color: color),
      label: Text(label),
      backgroundColor: SpaceColors.card,
    );
  }
}

/// Imagem em tela cheia com zoom por pinça (InteractiveViewer).
class _FullScreenImage extends StatelessWidget {
  const _FullScreenImage({required this.item});
  final NasaItem item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: SpaceImage(
            url: item.largeImageUrl,
            fallbackUrl: item.imageUrl,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
