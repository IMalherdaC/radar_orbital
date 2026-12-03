import 'package:flutter/material.dart';

import '../main.dart';
import '../services/auth_service.dart';
import '../widgets/radar_logo.dart';
import '../widgets/starfield_background.dart';

/// Tela de Entrar / Criar conta (e-mail e senha).
///
/// Pode aparecer de dois jeitos:
/// - como tela inicial (onContinueAsGuest != null): mostra o botão
///   "Explorar busca sem conta";
/// - aberta por cima de outra tela (Navigator.push): ao concluir,
///   fecha a si mesma retornando `true`.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.onContinueAsGuest});

  final VoidCallback? onContinueAsGuest;

  /// Abre a tela como rota e devolve true se o usuário entrou.
  static Future<bool> open(BuildContext context) async {
    final ok = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const AuthScreen()));
    return ok ?? false;
  }

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _auth = AuthService();

  bool _isSignUp = false;
  bool _loading = false;
  bool _obscure = true;

  bool get _isRoute => widget.onContinueAsGuest == null;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ---------- Validações do formulário ----------
  static final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  String? _validateEmail(String? v) {
    final email = v?.trim() ?? '';
    if (email.isEmpty) return 'Informe seu e-mail.';
    if (!_emailRegex.hasMatch(email)) return 'Formato de e-mail inválido.';
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Informe sua senha.';
    if (v.length < 6) return 'A senha precisa ter no mínimo 6 caracteres.';
    return null;
  }

  String? _validateConfirm(String? v) {
    if (v == null || v.isEmpty) return 'Confirme sua senha.';
    if (v != _passCtrl.text) return 'As senhas não conferem.';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (_isSignUp) {
        await _auth.signUp(_emailCtrl.text, _passCtrl.text);
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Conta criada com sucesso! Bem-vindo(a) ao Radar Orbital.',
            ),
          ),
        );
      } else {
        await _auth.signIn(_emailCtrl.text, _passCtrl.text);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Login realizado. Seu diário está liberado.'),
          ),
        );
      }
      if (_isRoute && mounted) navigator.pop(true);
    } on AuthFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: _isRoute ? AppBar(title: const Text('Entrar no Radar')) : null,
      body: StarfieldBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: RadarLogo(size: 96)),
                      const SizedBox(height: 18),
                      Text(
                        'Radar Orbital',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Explore o acervo da NASA e guarde as perguntas que cada '
                        'descoberta desperta em você.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: SpaceColors.muted,
                        ),
                      ),
                      const SizedBox(height: 28),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: false,
                            label: Text('Entrar'),
                            icon: Icon(Icons.login),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('Criar conta'),
                            icon: Icon(Icons.person_add_alt_1),
                          ),
                        ],
                        selected: {_isSignUp},
                        onSelectionChanged: _loading
                            ? null
                            : (s) => setState(() => _isSignUp = s.first),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'E-mail',
                          prefixIcon: Icon(Icons.alternate_email),
                        ),
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        textInputAction: _isSignUp
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: (_) => _isSignUp ? null : _submit(),
                        decoration: InputDecoration(
                          labelText: 'Senha (mín. 6 caracteres)',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Mostrar senha'
                                : 'Ocultar senha',
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: _validatePassword,
                      ),
                      if (_isSignUp) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmCtrl,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                            labelText: 'Confirmar senha',
                            prefixIcon: Icon(Icons.lock_reset),
                          ),
                          validator: _validateConfirm,
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        onPressed: _loading ? null : _submit,
                        icon: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _isSignUp ? Icons.rocket_launch : Icons.login,
                              ),
                        label: Text(_isSignUp ? 'Criar conta' : 'Entrar'),
                      ),
                      if (!_isRoute) ...[
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: _loading ? null : widget.onContinueAsGuest,
                          child: const Text('Explorar busca sem conta'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
