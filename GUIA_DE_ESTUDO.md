# Guia de estudo: Radar Orbital

Este guia explica **tudo** o que existe no seu app, do zero, para você entender o que está apresentando. Leia na ordem. Cada parte se apoia na anterior.

Tempo de leitura: cerca de 40 minutos. Depois, use o `ROTEIRO_VIDEO_ENTREGA.md` para treinar a fala.

---

## Parte 1: O que é o app, em uma frase

O **Radar Orbital** é um app de celular em que a pessoa **pesquisa imagens reais da NASA**, abre os detalhes e **salva num diário pessoal** a pergunta que aquela imagem despertou. O diário fica guardado na internet (Firebase), protegido pela conta da pessoa. O app também recebe **notificações push** lembrando de voltar ao diário.

**Que problema resolve?** A curiosidade é passageira: você vê uma foto de Saturno, pensa "quantas luas ele tem?" e esquece. O app guarda essa pergunta e deixa você marcar depois que já foi atrás da resposta ("Explorada").

---

## Parte 2: Vocabulário básico (leia com calma)

| Termo | O que significa, sem complicação |
|---|---|
| **Flutter** | Ferramenta do Google para criar apps. Você escreve o código uma vez e ele vira um app Android. |
| **Dart** | A linguagem de programação usada no Flutter (como Java ou Python, só que outra). |
| **Widget** | Cada "peça" da tela: um botão, um texto, uma imagem, uma lista. No Flutter, **tudo é widget**, e eles se encaixam um dentro do outro. |
| **Material 3** | O "estilo visual" padrão do Google (botões arredondados, cartões, barra de navegação). |
| **Tela / Screen** | Uma página inteira do app (ex.: tela de login, tela de detalhes). |
| **Estado (state)** | Os dados que podem mudar enquanto o app está aberto (ex.: "está carregando?"). `setState()` avisa o Flutter para redesenhar a tela. |
| **API** | Um "balcão de atendimento" na internet. O app faz um pedido e recebe uma resposta. Aqui usamos a **API de imagens da NASA**. |
| **HTTP GET** | O tipo de pedido "me dá esses dados". É o mesmo que o navegador faz quando você abre um site. |
| **URL** | O endereço do pedido. Ex.: `https://images-api.nasa.gov/search?q=apollo&media_type=image`. |
| **JSON** | O formato de texto em que a NASA responde. Parece uma lista de "nome: valor" entre chaves `{ }` e colchetes `[ ]`. |
| **Parsing** | Ler o JSON e transformar em objetos do Dart, que o app consegue usar. |
| **Status 200** | Código que o servidor devolve quando "deu tudo certo". Outros números (404, 500…) indicam erro. |
| **Timeout** | Tempo máximo de espera. Se a NASA não responder em 15 segundos, o app desiste e mostra um erro. |
| **async / await** | Jeito do Dart de esperar algo demorado (internet, banco) sem travar a tela. `await` quer dizer "espere isto terminar". |
| **Firebase** | Plataforma do Google com serviços prontos na nuvem: login, banco de dados, notificações. |
| **Firebase Authentication** | O serviço de **login**. Guarda e-mails e senhas com segurança. |
| **UID** | Um código único que o Firebase dá para cada conta (ex.: `aB3x9...`). É a "identidade" do usuário. |
| **Cloud Firestore** | O **banco de dados** na nuvem. Organiza tudo em **coleções** (pastas) e **documentos** (fichas). |
| **Coleção e documento** | Coleção é a pasta; documento é a ficha dentro dela. No app: `users/{uid}/discoveries/{docId}`. |
| **CRUD** | As 4 operações básicas de dados: **C**riar, **R**ead (ler/listar), **U**pdate (editar) e **D**elete (excluir). |
| **Stream / StreamBuilder** | Um "cano" que entrega dados novos sempre que eles mudam. O `StreamBuilder` redesenha a tela a cada mudança. É o que faz o diário atualizar **em tempo real**. |
| **Regras de segurança** | Arquivo `firestore.rules`: diz **quem pode ler e escrever o quê** no banco. Ele roda no servidor do Google, então ninguém consegue burlar pelo app. |
| **FCM** | Firebase Cloud Messaging, o serviço que envia **notificações push**. |
| **Push** | Notificação que chega no celular mesmo com o app fechado. |
| **Token FCM** | O "endereço" do seu aparelho para receber push. É longo e sensível, por isso aparece **mascarado** no app. |
| **Primeiro plano / segundo plano / fechado** | App aberto na tela / minimizado (você apertou Home) / totalmente encerrado. |
| **Emulador** | Um celular Android "de mentira" que roda no computador (o Pixel_8). |
| **APK** | O arquivo instalável do app Android. |

---

## Parte 3: Como o app está organizado (as pastas)

Pense no app como um restaurante:

- **`screens/` são o salão:** o que o cliente vê.
- **`services/` são a cozinha:** quem busca os dados na NASA e no Firebase.
- **`models/` são as fichas dos pratos:** o formato dos dados.
- **`widgets/` são os utensílios reutilizáveis:** peças de tela usadas em vários lugares.

```
lib/
├── main.dart                 → liga o Firebase, define o tema e decide a primeira tela
├── models/
│   ├── nasa_item.dart        → um registro da NASA (título, data, descrição, imagem)
│   └── discovery_entry.dart  → uma descoberta salva no diário
├── services/
│   ├── nasa_api_service.dart     → faz o pedido HTTP à NASA
│   ├── translation_service.dart  → traduz português ⇄ inglês
│   ├── auth_service.dart         → cadastro, login, logout
│   ├── firestore_service.dart    → salvar, listar, editar, excluir
│   └── notification_service.dart → notificações push
├── screens/
│   ├── auth_screen.dart     → tela Entrar / Criar conta
│   ├── home_shell.dart      → "moldura": barra de cima + abas de baixo
│   ├── search_screen.dart   → aba Explorar (busca)
│   ├── detail_screen.dart   → detalhes de uma imagem
│   ├── diary_screen.dart    → aba Meu Diário
│   └── about_screen.dart    → tela Sobre
└── widgets/
    ├── discovery_form_dialog.dart → janelinha "Salvar no Diário" / "Editar"
    ├── space_image.dart           → imagem com "carregando" e "erro"
    ├── starfield_background.dart  → fundo de céu estrelado animado
    └── radar_logo.dart            → o logo do radar
```

Fora do `lib/`:

- **`firestore.rules`:** as regras de segurança do banco.
- **`test/widget_test.dart`:** 18 testes automáticos.
- **`android/`:** configurações do Android (permissões, ícone, splash).

---

## Parte 4: As telas, uma por uma

### 4.1 Splash (abertura)
Tela escura com o radar enquanto o app carrega. Substitui a tela branca padrão do Flutter. Fica em `android/app/src/main/res/drawable/launch_background.xml`.

### 4.2 Tela de entrada (`auth_screen.dart`)
- Botões **Entrar** e **Criar conta** no topo.
- Campos **E-mail**, **Senha** e, no cadastro, **Confirmar senha**.
- **Validação** (o formulário não envia se algo estiver errado):
  - e-mail precisa ter formato válido (linhas 53 a 59);
  - senha precisa ter no mínimo 6 caracteres (linhas 62 a 66);
  - a confirmação precisa ser igual à senha (linhas 68 a 72).
- Botão discreto **"Explorar busca sem conta"**, para usar como visitante (linha 236).
- Mensagens de erro do Firebase em português: "E-mail ou senha incorretos.", "Já existe uma conta com este e-mail." etc.

### 4.3 Moldura principal (`home_shell.dart`)
- **Barra de cima (AppBar):** título, ícone ⓘ **Sobre**, ícone 🛰️ **Diagnóstico Push** e botão **Entrar** ou **Sair**.
- **Barra de baixo (NavigationBar):** abas **Explorar** e **Meu Diário**. Quando a pessoa não está logada, o ícone do diário vira um **cadeado**.
- **Sair** pede confirmação ("Sair da conta?") antes de deslogar.

### 4.4 Explorar (`search_screen.dart`)
Tem **5 estados** (linha 11):

1. **Inicial:** "Explore o universo" com atalhos (Apollo, Marte, Saturno, Hubble, Nebulosa, Buraco negro).
2. **Carregando:** rodinha girando e "Consultando a NASA…".
3. **Vazio:** "Nenhum registro encontrado" e sugestões.
4. **Erro:** "Falha na comunicação" e o botão **Tentar novamente**.
5. **Sucesso:** a lista de cards (miniatura, título em português, data, centro da NASA).

O diferencial: você pode **digitar em português**. O app traduz "buraco negro" para "black hole", busca na NASA e traduz os títulos de volta.

### 4.5 Detalhes (`detail_screen.dart`)
- Imagem grande no topo, que encolhe ao rolar.
- Tocar na imagem (ou no ícone ⛶) abre a **tela cheia com zoom** de pinça.
- Título, chips (data, centro da NASA, código da NASA) e a **descrição completa** traduzida.
- Botão **"Ver original (inglês)"** para comparar com o texto da NASA.
- Botão **Salvar no Diário**, que muda conforme a situação:
  - visitante: "Entrar para salvar no Diário", que leva ao login;
  - já salvo: "Já está no Diário", o que evita duplicar.

### 4.6 Janelinha Salvar / Editar (`discovery_form_dialog.dart`)
- Pergunta: **"Qual pergunta esta descoberta despertou em você?"**
- O campo é obrigatório, com **mínimo de 5 caracteres** (linhas 105 a 110).
- Interruptor **"Já explorei esta descoberta?"**: desligado é "A explorar"; ligado é "Explorada".

### 4.7 Meu Diário (`diary_screen.dart`)
- **Painel de progresso:** "2 descobertas salvas, 1 de 2 já exploradas" e o percentual.
- **Filtros:** Todas, A explorar e Exploradas.
- **Cada card mostra:**
  - miniatura, título, chip de status e a pergunta anotada;
  - botão rápido **"Marcar como explorada"** (ou "Voltar para A explorar");
  - ✏️ **Editar** e 🗑️ **Excluir** (com confirmação).
- **Visitante** (sem login): tela **"Acesso restrito"** com o botão "Entrar ou cadastrar".

### 4.8 Sobre (`about_screen.dart`)
Logo, versão, tecnologias usadas e créditos à NASA, com o aviso de que o app não é oficial da NASA. Para trocar o nome do autor, edite a constante `developer` na linha 12.

---

## Parte 5: Os critérios da avaliação e como o app cumpre cada um

### A) Interface em Flutter e Dart (6 pontos)

| O que pedem | Onde está no app |
|---|---|
| Material 3, tema escuro, legível | `main.dart`: `SpaceColors` (linha 35) e `buildSpaceTheme()` (linha 44), com fundo azul-noite #0B1020, cards #151C33, ciano e âmbar |
| Navegação entre Explorar e Meu Diário | `NavigationBar` em `home_shell.dart`, linha 225 |
| Formulários com validação (`Form` + `GlobalKey<FormState>`) | Login e cadastro (`auth_screen.dart`), busca (`search_screen.dart`, linha 143) e pergunta do diário (`discovery_form_dialog.dart`, linha 105) |
| SnackBar em todas as ações | Cadastrar, entrar, sair, salvar, editar, excluir e push |
| AlertDialog antes de excluir e de sair | `diary_screen.dart`, `_delete` (linha 95); `home_shell.dart`, `_confirmSignOut` (linha 69) |

**Extras que valorizam:** céu estrelado animado, ícone próprio, splash escura, tela "Sobre" e animação suave entre os estados da busca.

### B) API externa e JSON (10 pontos)

Arquivo `lib/services/nasa_api_service.dart`:

1. **Linha 27:** monta a URL com `Uri.https('images-api.nasa.gov', '/search', {'q': ..., 'media_type': 'image'})`.
2. **Linha 34:** faz o **GET** com **timeout de 15 segundos**.
3. **Linha 37:** se o status **não for 200**, gera um erro com mensagem em português.
4. **Linha 46:** `jsonDecode` transforma o texto da resposta num `Map` (dicionário) do Dart.
5. **Linha 52:** entrega o `Map` para `NasaItem.listFromSearchJson`, que cria a lista de objetos.
6. **Linhas 53 a 62:** tratam **timeout**, **falta de internet** e **JSON inválido**.

Arquivo `lib/models/nasa_item.dart` (**parsing defensivo**, "desconfiado"):

- **Linhas 105 a 120:** lê `json['collection']['items']`. Cada item passa por `fromJson`; se faltar algo, **só aquele item é pulado** e a lista não quebra.
- **Linha 61:** `NasaItem.fromJson` lê um item:
  - **linha 63:** `data` é uma **lista**, e pegamos o primeiro elemento;
  - **linha 70:** `links` também é lista, e `links[0]['href']` é a imagem;
  - **linha 80:** sem `nasa_id`, título ou imagem, o item é descartado;
  - **linhas 86 a 90:** descrição usa `description`, senão `description_508`, senão "Descrição não informada pela NASA.";
  - **linhas 146 a 152:** a data `1969-07-20T00:00:00Z` vira `20/07/1969`, e se não der para converter, mantém o texto.
- `SpaceImage` (`widgets/space_image.dart`, linhas 34 e 48): toda imagem tem **loadingBuilder** (rodinha enquanto baixa) e **errorBuilder** ("Imagem indisponível").

**Extra:** a tradução (`translation_service.dart`) também é **outra API HTTP com JSON**. Se ela falhar, o app mostra o texto original e continua funcionando (é um bônus que nunca quebra o app).

### C) Firebase Authentication e proteção (10 pontos)

- **Cadastro:** `createUserWithEmailAndPassword` (`auth_service.dart`, linha 27).
- **Login:** `signInWithEmailAndPassword` (linha 40).
- **Logout:** `signOut` (linha 51).
- **Erros traduzidos:** `translate` (linha 54) cobre `invalid-email`, `user-disabled`, `user-not-found`, `wrong-password`, `invalid-credential`, `email-already-in-use`, `weak-password`, `too-many-requests` e `network-request-failed`.
- **Monitoramento do login:** `authStateChanges()` em `main.dart`, linha 151. Toda vez que alguém entra ou sai, o app troca de tela sozinho.
- **Proteção:**
  - diário de visitante mostra "Acesso restrito" (`diary_screen.dart`, linha 141);
  - "Salvar no Diário" de visitante leva ao login (`detail_screen.dart`, linha 71);
  - a proteção de verdade está no servidor, em `firestore.rules` (Parte 7).

### D) Cloud Firestore: CRUD, persistência e UID (12 pontos)

Caminho no banco: **`users/{uid}/discoveries/{docId}`**. Cada usuário tem a sua própria "gaveta".

| Operação | Onde | Como |
|---|---|---|
| **Criar** | `firestore_service.dart`, linhas 59 a 80 | Primeiro procura o mesmo `apiId` (linha 66) para **evitar duplicar**; depois grava com `.add()` (linha 73) |
| **Listar** | linhas 32 a 37 | `orderBy('createdAt', descending: true)`, mais recentes primeiro, pelo `StreamBuilder` em tempo real |
| **Editar** | linhas 85 a 111 | `update` da pergunta e do status (o `uid` é reenviado para a regra aceitar) |
| **Excluir** | linha 113 | `delete()` depois do AlertDialog de confirmação |

Campos de cada documento (`discovery_entry.dart`, linhas 70 a 84): `uid`, `apiId`, `title`, `date`, `description`, `imageUrl`, `note`, `explored`, `createdAt` e `updatedAt`. Os dois últimos usam `FieldValue.serverTimestamp()`, a hora do servidor do Google.

**Persistência:** o Firebase guarda a sessão de login no aparelho e os dados na nuvem. Por isso, ao fechar e abrir o app, você continua logado e o diário reaparece.

**Por que os filtros são feitos no app?** Filtrar `explored` e ordenar por `createdAt` ao mesmo tempo exigiria um "índice composto" no Firestore. Filtrando no app, evitamos essa configuração extra.

### E) Desafio: notificação push com FCM (8 pontos)

Arquivo `lib/services/notification_service.dart`:

| Exigência | Linha |
|---|---|
| Handler de segundo plano com `@pragma('vm:entry-point')` | 15, registrado em `main.dart`, linha 26, **antes** do `runApp` (linha 28) |
| Canal Android `radar_orbital_channel` com importância **alta** | 39 e 81 |
| Banner com o app **aberto** (`onMessage`) | 84 |
| Toque com o app **em segundo plano** (`onMessageOpenedApp`) | 87 |
| Toque com o app **fechado** (`getInitialMessage`) | 93 |
| Pedir permissão (Android 13+ POST_NOTIFICATIONS) | 107 |
| Obter o token (`getToken`) e imprimir com `debugPrint` | 137 |
| Token mascarado no diálogo | 181 (`mask`); diálogo em `home_shell.dart`, linha 101 |

**O que acontece ao tocar na notificação:** `home_shell.dart`, linhas 47 a 66, fecha telas abertas, vai para a aba **Meu Diário** (linha 53, se houver login) e mostra o **SnackBar** com a mensagem.

**Por que o token aparece mascarado?** O token é como o "número de telefone" do aparelho para notificações. Quem tiver o token completo pode mandar notificações para ele, por isso não deve aparecer no vídeo. O app mostra só o começo e o fim, e o botão copia o token inteiro.

---

## Parte 6: Os fluxos, passo a passo

### 6.1 O que acontece quando você busca "buraco negro"
1. Você digita e aperta buscar. O `Form` valida que o campo não está vazio.
2. A tela muda para **carregando**.
3. `TranslationService.toEnglish` transforma "buraco negro" em **"black hole"** (`search_screen.dart`, linha 88).
4. `NasaApiService.search` faz o **GET** na NASA (linha 91).
5. A NASA devolve um **JSON** grande; `NasaItem.listFromSearchJson` transforma em uma lista de `NasaItem`.
6. Os ~100 títulos são traduzidos **num pedido só** (linha 98).
7. A tela mostra os cards. Se algo falhou, aparece o estado de **erro** com "Tentar novamente".

### 6.2 O que acontece quando você salva no diário
1. Na tela de detalhes, toque em **Salvar no Diário**.
2. Sem login, o app abre a tela de entrada e, depois do login, volta.
3. O app confere se essa imagem **já está salva** (`isSaved`).
4. Abre a janelinha; você escreve a pergunta (mínimo 5 letras) e escolhe o status.
5. `addDiscovery` grava em `users/SEU_UID/discoveries/...`.
6. As **regras do Firestore** conferem no servidor se o `uid` é mesmo seu.
7. O **SnackBar** "Descoberta salva no seu diário!" aparece, e o diário já mostra o item, porque o `StreamBuilder` atualiza sozinho.

### 6.3 O que acontece quando você sai da conta
1. **Sair** abre "Sair da conta?"; você confirma.
2. `signOut()` desloga.
3. `authStateChanges()` avisa o app: "agora não tem ninguém logado".
4. O app continua aberto como **visitante**: o diário mostra **Acesso restrito** e a aba ganha um cadeado.

### 6.4 Os três cenários do push
| Situação | Quem cuida | O que se vê |
|---|---|---|
| App **aberto** | `onMessage` e notificação local | Banner no topo da tela |
| App **em segundo plano** | O Android mostra; o toque chega por `onMessageOpenedApp` | Abre no Meu Diário com SnackBar |
| App **fechado** | O Android mostra; o toque chega por `getInitialMessage` | Abre no Meu Diário com SnackBar |

---

## Parte 7: A regra de segurança, linha por linha

Arquivo `firestore.rules`:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/discoveries/{docId} {          // linha 4
      allow read, delete: if request.auth != null          // linha 5
        && request.auth.uid == userId;                     // linha 6

      allow create, update: if request.auth != null        // linha 8
        && request.auth.uid == userId                      // linha 9
        && request.resource.data.uid == request.auth.uid;  // linha 10
    }

    match /{document=**} {                                 // linha 13
      allow read, write: if false;                         // linha 14
    }
  }
}
```

Em português:

- **Linha 4:** "Esta regra vale para as descobertas dentro da pasta de um usuário. O `{userId}` é o código que aparece no caminho."
- **Linhas 5 e 6:** "Pode **ler e excluir** quem está logado (`request.auth != null`) **e** cujo UID é o mesmo do caminho." Ou seja, só o dono.
- **Linhas 8 a 10:** "Pode **criar e editar** quem é o dono **e** desde que o campo `uid` gravado no documento seja o seu." Ninguém consegue criar um documento "em nome de outra pessoa".
- **Linhas 13 e 14:** "Qualquer outro lugar do banco: **proibido**." É o "feche tudo por padrão".

**Por que isso é importante?** O código do app pode ser modificado por alguém mal-intencionado, mas as regras rodam **no servidor do Google**. Mesmo um app "hackeado" não consegue ler o diário de outra pessoa.

---

## Parte 8: O que foi além do pedido (vale mencionar no vídeo)

1. **App em português de verdade:** busca digitada em pt-BR, títulos e descrições traduzidos, com "Ver original".
2. **Identidade visual de app publicado:** céu estrelado animado, ícone próprio (radar), ícone na notificação, splash escura e tela "Sobre" com créditos.
3. **Detalhes caprichados:** imagem que encolhe ao rolar, tela cheia com zoom e centro da NASA.
4. **Diário com painel de progresso** e botão "Ir para Explorar" quando vazio.
5. **Proteção contra duplicados:** a mesma imagem não é salva duas vezes.
6. **18 testes automáticos**, todos passando (`flutter test`).
7. **`flutter analyze` sem nenhum aviso** e **build de release** gerado (`app-release.apk`).

---

## Parte 9: Perguntas que o professor pode fazer (e respostas)

**"Como o JSON vira objeto?"**
> "O `jsonDecode` transforma o texto num `Map`. O `NasaItem.fromJson` lê campo por campo, confere o tipo de cada um e cria o objeto. Itens incompletos geram `FormatException` e são pulados, então a lista nunca quebra."

**"E se a internet cair?"**
> "O `http` lança `ClientException`. Eu capturo e mostro 'Sem conexão…' com o botão 'Tentar novamente'. Se a NASA demorar mais de 15 segundos, o timeout faz o mesmo."

**"Como você garante que um usuário não vê o diário do outro?"**
> "Em dois níveis. No app, o diário só aparece com login. No servidor, a regra do Firestore compara `request.auth.uid` com o `userId` do caminho. Mesmo que alguém altere o app, o Firebase recusa."

**"Por que `StreamBuilder` e não um `get` simples?"**
> "O `StreamBuilder` escuta o Firestore em tempo real. Quando eu salvo, edito ou excluo, a lista atualiza sozinha, sem precisar recarregar."

**"O que é o `@pragma('vm:entry-point')`?"**
> "Ele marca a função que trata o push em segundo plano. Sem ele, o compilador poderia remover essa função, porque ela não é chamada diretamente pelo app, e sim pelo Android."

**"Para que serve o canal de notificação?"**
> "Desde o Android 8, toda notificação precisa de um canal. Criei o `radar_orbital_channel` com importância alta, para aparecer como banner."

**"Por que o token aparece mascarado?"**
> "É um dado sensível: com ele qualquer um pode mandar push para o aparelho. Mostro só o início e o fim; o completo vai só para o console de depuração e para o botão de copiar."

**"De onde vem a tradução?"**
> "De um serviço de tradução por HTTP. Se ele falhar, o app mostra o original em inglês e segue funcionando, porque a tradução é um bônus."

**"Como fica salvo depois de fechar o app?"**
> "O Firebase Auth guarda a sessão no aparelho e o Firestore guarda os dados na nuvem. Ao reabrir, o `authStateChanges` já entrega o usuário logado e o `StreamBuilder` baixa o diário."

---

## Parte 10: Como rodar o projeto (para a gravação)

1. Abra o **Android Studio**, em **Device Manager**, e ligue o emulador **Pixel_8**. Ele tem Google Play, que é necessário para o push.
2. Abra um terminal na pasta `C:\projetos\radar_orbital` e rode:
   ```
   flutter run
   ```
3. Espere o app abrir (a primeira vez leva cerca de 1 a 2 minutos).
4. Se algo der errado, rode `flutter clean` e depois `flutter run` de novo.

**Alternativa sem terminal:** instale o arquivo `build\app\outputs\flutter-apk\app-release.apk` arrastando para a janela do emulador. A versão release abre mais rápido.

---

## Parte 11: Cuidados na gravação

- Use uma **conta de teste**. **Nunca** mostre ou diga a senha.
- **Não mostre o token completo.** No Console do Firebase, cole o token com a janela fora da gravação, ou corte esse trecho.
- **Não abra** "Configurações do projeto → Contas de serviço" no Firebase: lá ficam chaves privadas.
- Desligue as notificações do computador (WhatsApp etc.) antes de gravar.
- Publique no YouTube como **"Não listado"** e teste o link numa janela anônima antes de enviar ao Prof. Andrey.
