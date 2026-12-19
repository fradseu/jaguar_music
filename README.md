# Jaguar Music

Player de música para Android feito em Flutter: escaneia as pastas do aparelho, busca instantânea, favoritos, playlists, notificação de mídia, widget na tela inicial e atualização automática pelo GitHub Releases.

## Funcionalidades

- **Biblioteca**: lê as músicas indexadas pelo Android (MediaStore) por um canal nativo próprio (`MediaStoreHandler.kt`).
- **Escanear pastas**: força o Android a indexar arquivos novos (Music, Download e pastas já conhecidas). Puxe a lista para baixo ou use *Configurações > Escanear pastas agora*.
- **Pastas**: escolha quais pastas aparecem (ex.: esconda áudios do WhatsApp) e ignore áudios curtos.
- **Busca**: por título, artista, álbum ou nome do arquivo, sem diferenciar acentos.
- **Favoritos** e **playlists** salvos localmente (Hive).
- **Player**: fila, aleatório, repetir, ±10s, notificação com controles, tela de bloqueio e widget.
- **Auto update**: ao abrir o app, compara a versão instalada com a última Release do GitHub, baixa o APK e abre o instalador.

## Assinatura fixa do APK

A assinatura do Android **não fica no AndroidManifest**: ela é configurada no Gradle (`android/app/build.gradle.kts`, bloco `signingConfigs`). Usar sempre o mesmo keystore é obrigatório para o auto update, porque o Android só instala uma versão nova por cima se ela tiver a mesma assinatura e o mesmo `applicationId` (`com.fradseu.jaguarmusic`).

### 1. Gerar o keystore (uma única vez)

```bash
keytool -genkeypair -v -keystore jaguar-release.jks -alias jaguar \
  -keyalg RSA -keysize 2048 -validity 10000
```

Guarde o arquivo `.jks` e as senhas em local seguro (gerenciador de senhas). **Se perder o keystore, não será mais possível atualizar o app por cima**; será preciso desinstalar e instalar de novo.

### 2. Criar os secrets no GitHub

Em *Settings > Secrets and variables > Actions > New repository secret*:

| Secret | Valor |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | conteúdo do `.jks` em base64 (veja abaixo) |
| `ANDROID_KEYSTORE_PASSWORD` | senha do keystore |
| `ANDROID_KEY_ALIAS` | alias da chave (ex.: `jaguar`) |
| `ANDROID_KEY_PASSWORD` | senha da chave |

Gerar o base64:

```powershell
# Windows (PowerShell)
[Convert]::ToBase64String([IO.File]::ReadAllBytes("jaguar-release.jks")) | Set-Clipboard
```

```bash
# Linux/macOS
base64 -w0 jaguar-release.jks
```

### 3. Build local assinado (opcional)

Crie `android/key.properties` (já está no `.gitignore`, nunca commite):

```properties
storeFile=C:/caminho/para/jaguar-release.jks
storePassword=...
keyAlias=jaguar
keyPassword=...
```

Sem keystore, o build release usa a chave de debug (serve só para testes).

## Builds e releases (GitHub Actions)

O workflow `.github/workflows/android.yml` roda em todo push na `main`, em pull requests e em tags `v*`:

1. `flutter analyze` e `flutter test`;
2. build do APK release assinado (o `versionCode` é a data/hora UTC no formato yyMMddHH, sempre crescente);
3. APK disponível como *artifact* da execução;
4. em tags `v*`, cria uma **Release** no GitHub com o APK anexado.

### Publicar uma versão nova

```bash
git tag v1.1.0
git push origin v1.1.0
```

### APK de teste (pre-release)

Em *Actions > Android APK > Run workflow*, preencha `tag_teste` (ex.: `v0.0.1-teste`). O APK é publicado como **pre-release** com link direto para baixar no celular. Também funciona com `git tag v0.0.2-teste && git push origin v0.0.2-teste`. Pre-releases podem sair sem o keystore e são ignoradas pelo auto update.

O nome da versão vem da tag (`v1.1.0` → `1.1.0`). Os apps instalados verão a atualização na próxima abertura (ou em *Configurações > Verificar atualizações*).

### Publicar sem GitHub Actions (pelo PC)

Como o repositório é público, o Actions não gasta a cota de minutos. Se mesmo assim ele estiver indisponível, dá para publicar do PC:

```powershell
.\scripts\release.ps1 -Versao 1.0.3
```

O script roda os testes, gera o APK assinado com `android\key.properties`, cria a tag e a Release (via GitHub CLI) e mostra o link direto do APK.

## Gerenciar músicas

- **Playlist:** segure a alça ≡ para reordenar, deslize para a esquerda para remover (com "Desfazer"), lápis no topo para renomear.
- **Arquivos:** no menu ⋮ de uma música: renomear arquivo, mover para pasta (inclusive criar uma nova dentro de Music) e excluir do aparelho.
- **Seleção múltipla:** segure uma música para selecionar várias e mandar para playlist, mover ou excluir de uma vez.
- O Android 11+ mostra uma confirmação do sistema antes de alterar ou apagar arquivos. Por regra do Android, músicas só podem ser movidas para pastas dentro de Music, Podcasts, Audiobooks, Ringtones, Notifications, Alarms e Recordings.

## Desenvolvimento

```bash
flutter pub get
flutter run
flutter test
```

Flutter 3.44.2 (stable, mesma versão do CI), Android apenas. Para subir para Flutter 3.50+, é preciso atualizar o Gradle para 9.3.1+ e o AGP para 9.1.1+.
