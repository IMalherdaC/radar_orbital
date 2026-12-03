# Roteiro do vídeo de entrega: Radar Orbital

**Atividade final:** Programação Mobile (IFRO), Prof. Andrey
**Proposta:** Opção A, Radar Orbital (exploração espacial com a API de imagens da NASA)
**Duração alvo:** cerca de 6 minutos (a atividade aceita de 4 a 7)

Este arquivo diz **o que mostrar** e **o que falar**, na ordem. Para entender o que cada coisa significa, estude antes o `GUIA_DE_ESTUDO.md`.

> As falas são sugestões. Não precisa decorar palavra por palavra: entenda a ideia e fale do seu jeito.

---

## 0. Preparação (antes de gravar)

**No computador**
- [ ] Emulador **Pixel_8** ligado e o app aberto (`flutter run` na pasta `C:\projetos\radar_orbital`, ou o `app-release.apk` instalado).
- [ ] No app, esteja **deslogado** (tela de entrada). Se estiver logado, toque em **Sair** e confirme.
- [ ] Separe um **e-mail novo** para o cadastro ao vivo (ex.: `aluno.video@radarorbital.dev`) e uma **senha de teste**. Nunca diga a senha em voz alta.
- [ ] No navegador, abra o Messaging do Firebase:
  `https://console.firebase.google.com/project/radar-orbital-ifro-zowof/messaging`
  Deixe a campanha pronta: **Criar campanha → Mensagens do Firebase Notifications**, com Título `Radar Orbital` e Texto `Radar Orbital: retome uma descoberta da sua lista.`
- [ ] No VS Code, deixe abertos: `nasa_api_service.dart`, `nasa_item.dart` e `firestore.rules`.
- [ ] Desative as notificações do computador e feche WhatsApp e outras abas pessoais.

**Ordem das janelas:** câmera, depois o emulador, depois o navegador (Console) e por último o VS Code.

---

## BLOCO 1: Apresentação e proposta (0:00 a 0:45), em câmera

**Mostrar:** você na câmera. Se puder, o emulador aparece ao lado, na tela de entrada.

**Falar:**
> "Olá, professor Andrey. Meu nome é **[seu nome]** e este é o **Radar Orbital**, a minha atividade final, Opção A.
>
> A ideia é simples: quando a gente vê uma imagem do espaço, surge uma curiosidade, tipo 'quantas luas Saturno tem?', e ela se perde. O Radar Orbital resolve isso. Ele busca imagens reais no acervo oficial da **NASA** e deixa a pessoa guardar, num **diário pessoal**, a **pergunta que aquela descoberta despertou**. Depois dá para marcar o que já foi explorado.
>
> Por baixo: **Flutter** com Material 3, a **API da NASA** em JSON, **Firebase Authentication** para o login, **Cloud Firestore** para o diário, protegido por usuário, e **notificações push** com o Firebase Cloud Messaging. E eu fui além: o app funciona todo em **português**, mesmo a NASA sendo em inglês."

---

## BLOCO 2: Demonstração ao vivo (0:45 a 4:00), tela do emulador

| Tempo | O que MOSTRAR | O que FALAR |
|---|---|---|
| 0:45 | Tela de entrada (céu estrelado, logo do radar). | "Esta é a tela de entrada, com tema espacial escuro, logo próprio e céu estrelado animado." |
| 0:55 | Toque em **Criar conta** e depois em **Criar conta** com os campos vazios. Aparecem as mensagens vermelhas. | "Os formulários têm validação: e-mail em formato válido, senha de no mínimo 6 caracteres e confirmação de senha igual." |
| 1:05 | Preencha o e-mail novo, a senha e a confirmação. Toque em **Criar conta**. | "Crio a conta no Firebase Authentication. O SnackBar confirma, e já entro no app." |
| 1:15 | Aba **Explorar**: mostre os chips. Digite **buraco negro** e busque. | "Aqui eu pesquiso em português. O app traduz 'buraco negro' para 'black hole', faz um GET real na API da NASA e traduz os títulos de volta. Repare no aviso 'buscado na NASA como black hole'." |
| 1:35 | Role um pouco a lista. | "Cada card tem miniatura, título em português, data já formatada e o centro da NASA que produziu a imagem." |
| 1:45 | Abra um card. Role a tela. Toque em **Ver original (inglês)** e depois em **Ver em português**. | "Nos detalhes: imagem grande, título, data, código da NASA e a descrição completa, traduzida automaticamente. Posso comparar com o original em inglês." |
| 2:00 | Toque na imagem: tela cheia com zoom. Faça pinça (no emulador, Ctrl + arrastar). Volte. | "Tocando na imagem, abro em tela cheia com zoom." |
| 2:10 | Toque em **Salvar no Diário**. Toque em **Salvar** vazio (aparece o erro). Escreva uma pergunta e salve como "A explorar". | "Ao salvar, o app pergunta qual dúvida essa descoberta despertou. O campo é obrigatório, com no mínimo 5 caracteres. O registro vai para o Firestore, ligado ao meu UID." |
| 2:30 | O botão muda para **Já está no Diário**. | "O botão muda para 'Já está no Diário': o app impede salvar duplicado." |
| 2:35 | Volte. Toque no chip **Saturno**, abra outro item e salve **ligando** "Já explorei". | "Uma segunda descoberta, já marcada como explorada." |
| 2:50 | Aba **Meu Diário**. Mostre o painel de progresso e toque nos filtros. | "O diário atualiza em tempo real com StreamBuilder, mais recentes primeiro. Em cima, o progresso; embaixo, os filtros 'A explorar' e 'Exploradas'." |
| 3:05 | No card de cima, toque no ✏️ **lápis**, mude a pergunta, ligue o interruptor e salve. | "Editar: mudo a pergunta e o status, e o documento é atualizado no Firestore." |
| 3:15 | No outro card, toque em **Marcar como explorada** e depois em "Voltar para A explorar". | "Também dá para trocar o status com um toque, direto no card." |
| 3:20 | Toque na 🗑️ **lixeira** e depois em **Excluir**. | "Excluir sempre pede confirmação. A remoção no Firestore é definitiva." |
| 3:30 | Feche o app de verdade (botão de apps recentes, arraste o app para cima). Abra de novo pelo ícone do radar. | "Agora fecho o app por completo e reabro. Repare no ícone e na tela de abertura próprios. Continuo logado e o diário voltou do Firestore: isso é a **persistência**." |
| 3:45 | Toque em **Sair** e confirme. Mostre o diário com **Acesso restrito** e o cadeado. | "Ao sair, a coleção fica protegida. O visitante vê 'Acesso restrito', e se tentar salvar nos detalhes, o app manda para o login." |
| 3:55 | Toque em **Entrar ou cadastrar** e entre de novo com a mesma conta. | "Fazendo login de novo, o diário volta exatamente como estava." |

---

## BLOCO 3: Push e explicação do código (4:00 a 6:00)

### Push com o app em segundo plano (4:00 a 4:45)

| O que MOSTRAR | O que FALAR |
|---|---|
| No app, toque no ícone 🛰️ **Diagnóstico Push**. | "Este é o diagnóstico de notificações. A permissão está concedida, e este é o token FCM, o endereço deste aparelho no Firebase. Ele aparece **mascarado** de propósito, porque é um dado sensível." |
| Toque em **Copiar token FCM**. O diálogo fecha. | "Copio o token completo, sem exibir na tela." |
| Aperte **Home** no emulador. | "Coloco o app em segundo plano." |
| Vá ao navegador: **Enviar mensagem de teste**, cole o token (**fora do quadro**, ou corte depois), clique em **+** e em **Testar**. | "No Firebase Console, envio uma mensagem de teste para este aparelho." |
| Volte ao emulador: a notificação chega com o ícone do radar. Abra a barra e toque nela. | "A notificação chegou, com o ícone do app. Ao tocar, o app abre direto no **Meu Diário** e mostra a mensagem recebida." |

> Se perguntarem: o app também trata o push com o app **aberto** (banner no topo, via `onMessage`) e **fechado** (`getInitialMessage`).

### Explicação rápida do código (4:45 a 5:45)

**1) Como o JSON da NASA vira objeto Dart.** Abra `lib/services/nasa_api_service.dart`.

| Mostrar (linha) | Falar |
|---|---|
| **27** | "Aqui monto a URL da API da NASA com o termo de busca." |
| **34** | "Faço o GET com limite de 15 segundos." |
| **37** | "Se o status não for 200, mostro um erro legível." |
| **46** | "O `jsonDecode` transforma o texto da resposta num Map do Dart." |
| **52** | "E entrego para o modelo, que cria a lista de objetos." |
| **53 a 62** | "Timeout, falta de internet e JSON inválido viram mensagens em português." |

Abra `lib/models/nasa_item.dart`.

| Mostrar (linha) | Falar |
|---|---|
| **105 a 120** | "Leio `collection.items`. Cada item passa pelo `fromJson`; se vier incompleto, só ele é pulado e a lista não quebra." |
| **61 a 80** | "`data` e `links` são listas. Pego o primeiro elemento de cada uma. Sem ID, título ou imagem, o item é descartado." |
| **86 a 90** | "A descrição tem plano B: `description`, depois `description_508`, depois um texto padrão." |
| **146 a 152** | "E a data ISO vira o formato brasileiro, dia/mês/ano." |

**2) Como o `firestore.rules` isola cada conta.** Abra `firestore.rules`.

| Mostrar (linha) | Falar |
|---|---|
| **4** | "Cada usuário tem a própria pasta: `users/{userId}/discoveries`." |
| **5 e 6** | "Ler e excluir: só se estiver logado e o `request.auth.uid` for igual ao `userId` do caminho." |
| **8 a 10** | "Criar e editar: além disso, o campo `uid` gravado tem que ser o do próprio usuário. Ninguém grava em nome de outro." |
| **13 e 14** | "Qualquer outro caminho é bloqueado." |
| (fechando) | "Como essas regras rodam no servidor do Google, mesmo um app modificado não consegue ler o diário de outra pessoa." |

### Encerramento (5:45 a 6:00), pode voltar para a câmera

> "Então esse é o Radar Orbital: API da NASA com JSON, app todo em português, login com Firebase, diário com CRUD completo protegido por usuário e notificações push. Também deixei 18 testes automáticos passando e o build de release pronto. Obrigado, professor!"

---

## Plano B (se algo der errado na gravação)

| Problema | Solução rápida |
|---|---|
| A busca mostra "Falha na comunicação" | Confira a internet do emulador e toque em **Tentar novamente**. |
| A tradução não apareceu (títulos em inglês) | Não é erro: o app mostra o original quando o tradutor não responde. Siga em frente. |
| O push não chegou em 1 minuto | Abra o 🛰️, toque em **Atualizar**, copie o token de novo e reenvie. Confirme que o app está em segundo plano. |
| O app não abre | No terminal: `flutter clean` e depois `flutter run`. |
| O cadastro diz "Já existe uma conta com este e-mail" | Use outro e-mail de teste, ou troque para **Entrar**. |

---

## Checklist final de entrega

- [ ] Gravei com **conta de teste**. Nenhuma senha foi dita ou ficou visível.
- [ ] O **token FCM** não aparece no vídeo: só o mascarado no app, e o campo do Console ficou fora do quadro ou foi cortado.
- [ ] Não mostrei **chaves privadas** nem a tela "Contas de serviço" do Firebase.
- [ ] Os **3 blocos** aparecem: apresentação em câmera, demonstração completa, push e código.
- [ ] A duração ficou entre **4 e 7 minutos**.
- [ ] Publiquei no YouTube como **"Não listado"**.
- [ ] Testei o link numa **janela anônima** antes de enviar ao Prof. Andrey.
