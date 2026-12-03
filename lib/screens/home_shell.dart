import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../widgets/starfield_background.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'diary_screen.dart';
import 'search_screen.dart';

/// Estrutura principal: AppBar + NavigationBar com as abas
/// "Explorar" (busca na NASA) e "Meu Diário" (coleção pessoal).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});

  /// Usuário logado ou null (visitante).
  final User? user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _notifications = NotificationService.instance;

  @override
  void initState() {
    super.initState();
    _notifications.openedMessage.addListener(_onPushOpened);
    // Se o app foi aberto pela notificação antes desta tela existir,
    // o evento ficou guardado: tratamos assim que o 1º frame for desenhado.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPushOpened());
  }

  @override
  void dispose() {
    _notifications.openedMessage.removeListener(_onPushOpened);
    super.dispose();
  }

  /// Usuário tocou na notificação: volta para a raiz, abre "Meu Diário"
  /// (se estiver logado) e mostra a mensagem recebida em um SnackBar.
  void _onPushOpened() {
    final event = _notifications.openedMessage.value;
    if (event == null || !mounted) return;
    _notifications.openedMessage.value = null; // consome o evento

    rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    if (widget.user != null) setState(() => _index = 1);

    rootMessengerKey.currentState?.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Row(
          children: [
            const Icon(Icons.notifications_active, color: SpaceColors.amber),
            const SizedBox(width: 12),
            Expanded(child: Text(event.message)),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout),
        title: const Text('Sair da conta?'),
        content: const Text(
          'Seu diário continuará salvo na nuvem, mas ficará bloqueado '
          'até você entrar novamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await AuthService().signOut();
    rootMessengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text('Você saiu da conta. O diário ficou bloqueado.'),
      ),
    );
  }

  /// Diálogo "Diagnóstico Push": token MASCARADO + botão para copiar.
  void _showPushDiagnostics() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.satellite_alt),
        title: const Text('Diagnóstico Push'),
        content: ValueListenableBuilder<String?>(
          valueListenable: _notifications.token,
          builder: (ctx, token, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<String>(
                valueListenable: _notifications.permissionStatus,
                builder: (_, status, _) => Text('Notificações: $status'),
              ),
              const SizedBox(height: 12),
              const Text('Token FCM deste aparelho:'),
              const SizedBox(height: 4),
              SelectableText(
                token == null
                    ? 'Ainda não disponível.'
                    : NotificationService.mask(token),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  color: SpaceColors.cyan,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'O token completo não aparece na tela. Use o botão abaixo '
                'e cole no Firebase Console > Messaging > "Enviar mensagem de teste".',
                style: TextStyle(color: SpaceColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => _notifications.refreshToken(),
            child: const Text('Atualizar'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copiar token FCM'),
            onPressed: () async {
              final token = _notifications.token.value;
              final messenger = ScaffoldMessenger.of(context);
              if (token == null) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Token FCM ainda não disponível.'),
                  ),
                );
                return;
              }
              await Clipboard.setData(ClipboardData(text: token));
              if (ctx.mounted) Navigator.of(ctx).pop();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                    'Token FCM copiado para a área de transferência.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.radar, color: SpaceColors.cyan),
            const SizedBox(width: 10),
            Text(_index == 0 ? 'Explorar' : 'Meu Diário'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sobre o app',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AboutScreen())),
          ),
          IconButton(
            tooltip: 'Diagnóstico Push',
            icon: const Icon(Icons.satellite_alt_outlined),
            onPressed: _showPushDiagnostics,
          ),
          if (user == null)
            IconButton(
              tooltip: 'Entrar / Cadastrar',
              icon: const Icon(Icons.login),
              onPressed: () => AuthScreen.open(context),
            )
          else
            IconButton(
              tooltip: 'Sair (${user.email})',
              icon: const Icon(Icons.logout),
              onPressed: _confirmSignOut,
            ),
        ],
      ),
      // Céu estrelado ao fundo; IndexedStack mantém o estado da busca
      // ao trocar de aba.
      body: StarfieldBackground(
        child: IndexedStack(
          index: _index,
          children: [
            const SearchScreen(),
            DiaryScreen(
              user: user,
              onGoExplore: () => setState(() => _index = 0),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.travel_explore_outlined),
            selectedIcon: Icon(Icons.travel_explore),
            label: 'Explorar',
          ),
          NavigationDestination(
            icon: Icon(
              user == null ? Icons.lock_outline : Icons.menu_book_outlined,
            ),
            selectedIcon: Icon(user == null ? Icons.lock : Icons.menu_book),
            label: 'Meu Diário',
          ),
        ],
      ),
    );
  }
}
