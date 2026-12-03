# Radar Orbital

Diário de descobertas espaciais para Android, feito em **Flutter** com **Firebase**.

O app busca imagens reais no acervo público da **NASA**, traduz o conteúdo para o português e deixa cada pessoa guardar, no seu diário pessoal, **a pergunta que cada descoberta despertou**. O diário fica na nuvem e só o dono da conta tem acesso.

> Atividade final de Programação Mobile (IFRO). Opção A: Radar Orbital.

## Funcionalidades

- **Busca no acervo da NASA** (`images-api.nasa.gov`), com estados de carregamento, vazio, erro e "Tentar novamente".
- **Em português:** a busca digitada em pt-BR é traduzida para o inglês, e os títulos e descrições voltam em pt-BR. O botão "Ver original" mostra o texto em inglês.
- **Detalhes** com imagem grande, tela cheia com zoom, data, centro da NASA e descrição completa.
- **Conta de usuário** (Firebase Authentication): cadastro, login e logout, com erros traduzidos.
- **Meu Diário** (Cloud Firestore), com CRUD completo:
  - salvar com pergunta e status;
  - listar em tempo real, com filtros e painel de progresso;
  - editar e alternar o status;
  - excluir com confirmação.
- **Proteção por usuário:** regras do Firestore baseadas em `request.auth.uid`. Visitantes veem "Acesso restrito".
- **Notificações push** (Firebase Cloud Messaging):
  - funcionam com o app aberto, em segundo plano ou fechado;
  - o toque abre o "Meu Diário";
  - o diagnóstico mostra o token mascarado.
- **Identidade visual:** tema espacial com céu estrelado animado, ícone adaptativo, ícone próprio na notificação, splash escura e tela "Sobre" com créditos.

## Tecnologias

| Camada | Pacote |
|---|---|
| Interface | Flutter 3 / Dart 3, Material 3 |
| HTTP e JSON | `http`, `dart:convert`, `intl` |
| Login | `firebase_auth` |
| Banco | `cloud_firestore` |
| Push | `firebase_messaging`, `flutter_local_notifications` |

## Estrutura

```
lib/
├── main.dart                     # inicialização, tema e AuthGate (login x visitante)
├── firebase_options.dart         # gerado pelo FlutterFire CLI
├── models/
│   ├── nasa_item.dart            # JSON da NASA -> objeto Dart (parsing defensivo)
│   └── discovery_entry.dart      # documento do Firestore <-> objeto Dart
├── services/
│   ├── nasa_api_service.dart     # GET na API da NASA (timeout, erros)
│   ├── translation_service.dart  # tradução pt-BR <-> inglês (com fallback)
│   ├── auth_service.dart         # cadastro, login, logout e erros em pt-BR
│   ├── firestore_service.dart    # CRUD em users/{uid}/discoveries
│   └── notification_service.dart # FCM, canal Android, toque na notificação
├── screens/                      # auth, home_shell, search, detail, diary, about
└── widgets/                      # formulário do diário, imagem, logo, céu estrelado
firestore.rules                   # segurança: cada usuário só acessa os próprios dados
test/widget_test.dart             # 18 testes (JSON, API, tradução, mensagens de erro)
```

## Como rodar

```bash
flutter pub get
flutter run            # com um emulador Android com Google Play (necessário para o push)
flutter test           # testes unitários
flutter build apk --release
```

## Segurança (`firestore.rules`)

```
match /users/{userId}/discoveries/{docId} {
  allow read, delete: if request.auth != null && request.auth.uid == userId;
  allow create, update: if request.auth != null && request.auth.uid == userId
                        && request.resource.data.uid == request.auth.uid;
}
match /{document=**} { allow read, write: if false; }
```

## Créditos

As imagens e os textos vêm da **NASA Image and Video Library** (images.nasa.gov) e são de domínio público. Este é um projeto acadêmico independente, sem afiliação com a NASA.
