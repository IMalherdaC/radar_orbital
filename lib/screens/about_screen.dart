import 'package:flutter/material.dart';

import '../main.dart';
import '../widgets/radar_logo.dart';
import '../widgets/starfield_background.dart';

/// Informações do app, tecnologias usadas e créditos.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// Edite aqui o nome que aparece como autor do app.
  static const String developer = 'Igor M.';
  static const String version = '1.0.0';

  static const _tecnologias = [
    (Icons.flutter_dash, 'Flutter + Dart', 'Interface Material 3 para Android'),
    (Icons.public, 'API de imagens da NASA', 'Busca HTTP + leitura de JSON'),
    (Icons.translate, 'Tradução automática', 'Busca e resultados em pt-BR'),
    (
      Icons.lock_person,
      'Firebase Authentication',
      'Cadastro e login por e-mail',
    ),
    (Icons.cloud_done, 'Cloud Firestore', 'Diário salvo na nuvem, por usuário'),
    (
      Icons.notifications_active,
      'Firebase Cloud Messaging',
      'Notificações push',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre o Radar Orbital')),
      body: StarfieldBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const SizedBox(height: 8),
            const Center(child: RadarLogo(size: 96)),
            const SizedBox(height: 14),
            Text(
              'Radar Orbital',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const Text(
              'Versão $version',
              textAlign: TextAlign.center,
              style: TextStyle(color: SpaceColors.muted),
            ),
            const SizedBox(height: 16),
            const Text(
              'Um diário de curiosidades espaciais: explore o acervo público '
              'da NASA, guarde as descobertas que chamaram sua atenção e '
              'anote a pergunta que cada uma despertou em você.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.45),
            ),
            const SizedBox(height: 24),
            Text(
              'Tecnologias',
              style: textTheme.titleMedium?.copyWith(
                color: SpaceColors.cyan,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (icon, titulo, sub) in _tecnologias)
                    ListTile(
                      leading: Icon(icon, color: SpaceColors.cyan),
                      title: Text(
                        titulo,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(sub),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Créditos',
              style: textTheme.titleMedium?.copyWith(
                color: SpaceColors.cyan,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Imagens e textos: NASA Image and Video Library '
                  '(images.nasa.gov), conteúdo de domínio público.\n\n'
                  'O Radar Orbital é um projeto acadêmico independente e não é '
                  'afiliado, patrocinado ou endossado pela NASA.',
                  style: TextStyle(height: 1.45),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Desenvolvido por $developer\n'
              'Atividade final de Programação Mobile — IFRO',
              textAlign: TextAlign.center,
              style: TextStyle(color: SpaceColors.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
