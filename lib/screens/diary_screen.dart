import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/discovery_entry.dart';
import '../services/firestore_service.dart';
import '../widgets/discovery_form_dialog.dart';
import '../widgets/space_image.dart';
import 'auth_screen.dart';
import 'detail_screen.dart';

enum DiaryFilter { all, toExplore, explored }

/// Aba "Meu Diário": coleção pessoal protegida por login.
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key, required this.user, this.onGoExplore});
  final User? user;

  /// Leva para a aba "Explorar" (usado no estado vazio).
  final VoidCallback? onGoExplore;

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  final _firestore = FirestoreService();
  DiaryFilter _filter = DiaryFilter.all;
  Stream<List<DiscoveryEntry>>? _stream;

  @override
  void initState() {
    super.initState();
    _bindStream();
  }

  @override
  void didUpdateWidget(covariant DiaryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Trocou de usuário (login/logout): passa a ouvir a coleção certa.
    if (oldWidget.user?.uid != widget.user?.uid) _bindStream();
  }

  /// LISTAR em tempo real: users/{uid}/discoveries ordenado por createdAt desc.
  void _bindStream() {
    final uid = widget.user?.uid;
    _stream = uid == null ? null : _firestore.watchDiscoveries(uid);
  }

  List<DiscoveryEntry> _applyFilter(List<DiscoveryEntry> all) {
    return switch (_filter) {
      DiaryFilter.all => all,
      DiaryFilter.toExplore => all.where((e) => !e.explored).toList(),
      DiaryFilter.explored => all.where((e) => e.explored).toList(),
    };
  }

  // ---------------- Ações do CRUD ----------------

  /// EDITAR: pergunta + status pelo mesmo diálogo usado para salvar.
  Future<void> _edit(DiscoveryEntry entry) async {
    final result = await DiscoveryFormDialog.show(
      context,
      discoveryTitle: entry.title,
      initialNote: entry.note,
      initialExplored: entry.explored,
      isEditing: true,
    );
    if (result == null || !mounted) return;
    await _run(
      () => _firestore.updateDiscovery(
        uid: widget.user!.uid,
        docId: entry.id,
        note: result.note,
        explored: result.explored,
      ),
      'Descoberta atualizada.',
    );
  }

  /// Botão rápido do card: alterna "A explorar" <-> "Explorada".
  Future<void> _toggle(DiscoveryEntry entry) {
    final novo = !entry.explored;
    return _run(
      () => _firestore.setExplored(
        uid: widget.user!.uid,
        docId: entry.id,
        explored: novo,
      ),
      novo ? 'Marcada como "Explorada".' : 'Marcada como "A explorar".',
    );
  }

  /// EXCLUIR: sempre pede confirmação antes.
  Future<void> _delete(DiscoveryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
        title: const Text('Excluir descoberta?'),
        content: Text(
          '"${entry.title}" será removida definitivamente do seu diário.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => _firestore.deleteDiscovery(uid: widget.user!.uid, docId: entry.id),
      'Descoberta excluída do diário.',
    );
  }

  /// Executa a operação no Firestore e mostra SnackBar de sucesso/erro.
  Future<void> _run(Future<void> Function() action, String successMsg) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(successMsg)));
    } on FirebaseException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erro no Firestore: ${e.message ?? e.code}')),
      );
    }
  }

  // ---------------- Interface ----------------

  @override
  Widget build(BuildContext context) {
    if (widget.user == null) return const _RestrictedAccess();

    return StreamBuilder<List<DiscoveryEntry>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return _Info(
            icon: Icons.cloud_off,
            title: 'Não foi possível carregar o diário',
            message: '${snap.error}',
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final all = snap.data!;
        final visible = _applyFilter(all);
        final toExplore = all.where((e) => !e.explored).length;

        return Column(
          children: [
            if (all.isNotEmpty)
              _ProgressHeader(
                total: all.length,
                explored: all.length - toExplore,
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  _filterChip('Todas (${all.length})', DiaryFilter.all),
                  _filterChip('A explorar ($toExplore)', DiaryFilter.toExplore),
                  _filterChip(
                    'Exploradas (${all.length - toExplore})',
                    DiaryFilter.explored,
                  ),
                ],
              ),
            ),
            Expanded(
              child: all.isEmpty
                  ? _Info(
                      icon: Icons.auto_stories_outlined,
                      title: 'Seu diário está vazio',
                      message:
                          'Busque algo na aba "Explorar", abra os detalhes '
                          'e toque em "Salvar no Diário".',
                      action: widget.onGoExplore == null
                          ? null
                          : FilledButton.icon(
                              onPressed: widget.onGoExplore,
                              icon: const Icon(Icons.travel_explore),
                              label: const Text('Ir para Explorar'),
                            ),
                    )
                  : visible.isEmpty
                  ? const _Info(
                      icon: Icons.filter_alt_off_outlined,
                      title: 'Nada neste filtro',
                      message: 'Escolha outro filtro acima.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: visible.length,
                      itemBuilder: (_, i) => _DiaryCard(
                        entry: visible[i],
                        onEdit: _edit,
                        onToggle: _toggle,
                        onDelete: _delete,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _filterChip(String label, DiaryFilter value) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    ),
  );
}

class _DiaryCard extends StatelessWidget {
  const _DiaryCard({
    required this.entry,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final DiscoveryEntry entry;
  final ValueChanged<DiscoveryEntry> onEdit;
  final ValueChanged<DiscoveryEntry> onToggle;
  final ValueChanged<DiscoveryEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final statusColor = entry.explored
        ? const Color(0xFF5EE6A8)
        : SpaceColors.amber;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                DetailScreen(item: entry.toNasaItem(), autoTranslate: false),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SpaceImage(
                      url: entry.imageUrl,
                      width: 80,
                      height: 80,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Chip visual de status.
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.15),
                            border: Border.all(color: statusColor),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                entry.explored
                                    ? Icons.check_circle
                                    : Icons.explore_outlined,
                                size: 16,
                                color: statusColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                entry.statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.help_outline,
                    size: 18,
                    color: SpaceColors.cyan,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.note,
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: () => onToggle(entry),
                      icon: Icon(
                        entry.explored
                            ? Icons.undo
                            : Icons.check_circle_outline,
                      ),
                      label: Text(
                        entry.explored
                            ? 'Voltar para "A explorar"'
                            : 'Marcar como explorada',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => onEdit(entry),
                  ),
                  IconButton(
                    tooltip: 'Excluir',
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                    ),
                    onPressed: () => onDelete(entry),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Painel no topo do diário: quantas descobertas já foram exploradas.
class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.total, required this.explored});
  final int total;
  final int explored;

  @override
  Widget build(BuildContext context) {
    final progresso = total == 0 ? 0.0 : explored / total;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: progresso,
                    strokeWidth: 6,
                    backgroundColor: const Color(0xFF26304F),
                    color: const Color(0xFF5EE6A8),
                  ),
                  Center(
                    child: Text(
                      '${(progresso * 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$total ${total == 1 ? 'descoberta salva' : 'descobertas salvas'}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$explored de $total já ${explored == 1 ? 'explorada' : 'exploradas'}',
                    style: const TextStyle(color: SpaceColors.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.auto_awesome, color: SpaceColors.amber),
          ],
        ),
      ),
    );
  }
}

/// Tela mostrada ao visitante: a coleção pessoal exige login.
class _RestrictedAccess extends StatelessWidget {
  const _RestrictedAccess();

  @override
  Widget build(BuildContext context) {
    return _Info(
      icon: Icons.lock_outline,
      title: 'Acesso restrito',
      message:
          'O "Meu Diário" é a sua coleção pessoal de descobertas e fica '
          'protegido pela sua conta. Entre ou cadastre-se para ver, salvar '
          'e editar seus registros.',
      action: FilledButton.icon(
        onPressed: () => AuthScreen.open(context),
        icon: const Icon(Icons.login),
        label: const Text('Entrar ou cadastrar'),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: SpaceColors.cyan),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: SpaceColors.muted, fontSize: 15),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
