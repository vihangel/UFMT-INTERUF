<!-- @format -->

## Variáveis de Ambiente

Crie um arquivo `.env` na raiz do projeto com o seguinte conteúdo:

```env
SUPABASE_URL=https://cipsznaudjkrpzzruhvp.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNpcHN6bmF1ZGprcnB6enJ1aHZwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTU5NjE4ODEsImV4cCI6MjA3MTUzNzg4MX0.4JyOWdbuI4Bf8Fk3DGt71bbWep0OqWhbrlblcIAhC7k
```

## Publicar na Google Play

1. Coloque a chave de envio em `android/app/upload-keystore.jks`.
2. Crie `android/keystore.properties` (os dois arquivos ficam fora do git):

   ```properties
   storeFile=upload-keystore.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```

3. Aumente a versão em `pubspec.yaml`. O número depois do `+` precisa ser maior que o último enviado à Play.
4. Gere o arquivo com `flutter build appbundle --release`. Ele sai em `build/app/outputs/bundle/release/app-release.aab`.

Sem o `keystore.properties` o build funciona, mas é assinado com a chave de debug e a Play recusa o arquivo.

O `targetSdk` fica em `android/app/build.gradle.kts`. A Google Play exige um novo valor todo ano, em geral até 31 de agosto.

## Testes

```bash
flutter analyze
flutter test
```

## Tarefas a Realizar

- **Configurar pacotes para abrir links externos**

  - Adicionar e configurar o pacote `openUrl` para suportar abertura de links externos em Android e iOS.

- **Gerenciar chaves do projeto Supabase**

  - Adicionar as chaves do projeto Supabase, incluindo configurações para autenticação via Google e Apple.

- **Implementar Notifier de Autenticação**

  - Criar um notifier para autenticação, responsável por redirecionar o usuário para a rota de login ou home conforme o status de autenticação.

- **Personalizar nome do projeto, ícone e splash screen**

  - Adicionar e configurar pacotes para alterar o nome do projeto, definir o ícone do app e personalizar a splash screen.
    https://pub.dev/packages/flutter_launcher_icons
    https://pub.dev/packages/flutter_native_splash

- **Gerenciar fontes personalizadas**

  - Verificar o uso do pacote Google Fonts. Caso a fonte desejada não esteja disponível, adicionar os arquivos de fonte diretamente nos assets do projeto e configurar no `pubspec.yaml`.

- **Melhorar handles de repositorios**

  - Adicionar tratativas de erros.

## Banco de dados (Supabase)

O banco inteiro está em `supabase/migrations/20261223120000_schema_inicial.sql`.
Os arquivos em `supabase docs/` e `supabase_docs/` são do banco antigo e não
devem ser executados no novo.

1. Crie um projeto novo no Supabase, abra o **SQL Editor**, cole o arquivo e
   clique em **Run**.
2. Em **Authentication**, mantenha a confirmação de e-mail ligada e adicione às
   URLs de redirecionamento: `interufmt://auth-callback`, `interufmt://reset` e,
   se usar a versão web, `https://<seu-dominio>/auth/callback`.
3. Troque `SUPABASE_URL` e `SUPABASE_ANON_KEY` no `.env` pelos do projeto novo.
4. Cadastre-se no app, confirme o e-mail e rode o comando do final do arquivo
   SQL para virar administrador.
5. Cadastre atléticas, modalidades, locais e jogos pelo painel admin. As tabelas
   `brackets` (chaveamento) e `stat_definitions` (tipos de estatística) não têm
   tela no app: preencha pelo **Table Editor** do Supabase.

A exclusão de conta (Minha conta > Excluir conta) usa a função
`delete_my_account()`, que apaga a pessoa logada com perfil, papel e voto. A
política de privacidade aberta pelo app fica em
<https://www.vihangel.com.br/projetos/interufmt/politica-de-privacidade>.
