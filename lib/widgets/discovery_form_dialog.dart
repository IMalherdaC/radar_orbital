import 'package:flutter/material.dart';

import '../main.dart';

/// Resultado do formulário (pergunta + status).
class DiscoveryFormResult {
  const DiscoveryFormResult({required this.note, required this.explored});
  final String note;
  final bool explored;
}

/// Diálogo usado para SALVAR e para EDITAR uma descoberta no diário.
class DiscoveryFormDialog extends StatefulWidget {
  const DiscoveryFormDialog({
    super.key,
    required this.discoveryTitle,
    this.initialNote = '',
    this.initialExplored = false,
    this.isEditing = false,
  });

  final String discoveryTitle;
  final String initialNote;
  final bool initialExplored;
  final bool isEditing;

  /// Abre o diálogo e devolve os dados preenchidos (ou null se cancelar).
  static Future<DiscoveryFormResult?> show(
    BuildContext context, {
    required String discoveryTitle,
    String initialNote = '',
    bool initialExplored = false,
    bool isEditing = false,
  }) {
    return showDialog<DiscoveryFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DiscoveryFormDialog(
        discoveryTitle: discoveryTitle,
        initialNote: initialNote,
        initialExplored: initialExplored,
        isEditing: isEditing,
      ),
    );
  }

  @override
  State<DiscoveryFormDialog> createState() => _DiscoveryFormDialogState();
}

class _DiscoveryFormDialogState extends State<DiscoveryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteCtrl = TextEditingController(
    text: widget.initialNote,
  );
  late bool _explored = widget.initialExplored;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      DiscoveryFormResult(note: _noteCtrl.text.trim(), explored: _explored),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Editar descoberta' : 'Salvar no Diário'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.discoveryTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: SpaceColors.cyan,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              const Text('Qual pergunta esta descoberta despertou em você?'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _noteCtrl,
                autofocus: !widget.isEditing,
                maxLines: 3,
                maxLength: 280,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Pergunta que esta descoberta despertou',
                  hintText: 'Ex.: Como os astronautas treinavam para isso?',
                ),
                // Obrigatório, com no mínimo 5 caracteres.
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isEmpty) return 'Escreva a pergunta que surgiu.';
                  if (text.length < 5) return 'Use pelo menos 5 caracteres.';
                  return null;
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Já explorei esta descoberta?'),
                subtitle: Text(
                  _explored ? 'Status: Explorada' : 'Status: A explorar',
                ),
                value: _explored,
                onChanged: (v) => setState(() => _explored = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save_outlined),
          label: Text(widget.isEditing ? 'Salvar alterações' : 'Salvar'),
        ),
      ],
    );
  }
}
