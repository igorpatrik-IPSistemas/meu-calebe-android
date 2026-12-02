# Meu Calebe – aplicativo Android

**Baixar o APK:** https://github.com/igorpatrik-IPSistemas/meu-calebe-android/releases/latest/download/MeuCalebe.apk

O app abre o sistema Meu Calebe que está no servidor (PHP + MySQL), em tela cheia, pelo Chrome do celular. É a mesma conta e são os mesmos dados do site. O login com Google e o Google Agenda funcionam como no navegador.

- Ao instalar, o Android pode pedir para permitir a instalação de apps desta fonte.
- A cada envio para a branch `main`, o GitHub compila um APK novo e publica em **Releases** (o link acima sempre baixa o mais recente).
- Como o app mostra o sistema do servidor, as mudanças feitas no site aparecem no app sem precisar instalar de novo.

## Arquivos

| Arquivo | O que é |
|---|---|
| `endereco.txt` | Endereço do sistema no servidor (começando com `https://`) |
| `icone.png` | Ícone do app |
| `app.gradle` | Configuração do app (versão, assinatura) |
| `gerar-apk.sh` | Monta o projeto, compila e publica o APK |
| `.github/workflows/apk.yml` | Faz o GitHub rodar o `gerar-apk.sh` a cada envio |
| `index.html`, `MainActivity.java`, `AndroidManifest.xml` | Demonstração com dados fictícios (usada só quando não existe o `endereco.txt`) |

## Chave de assinatura

O app é assinado com uma chave fixa guardada no segredo `MC_CHAVE` do repositório (Settings → Secrets and variables → Actions). Ela nunca fica no código. Guarde também a cópia do arquivo da chave em lugar seguro: sem ela, uma versão nova não instala por cima da antiga.

## Tela cheia (sem barra de endereço)

O servidor precisa ter o arquivo `public_html/.well-known/assetlinks.json` com a impressão digital da chave (cada versão em Releases traz esse arquivo pronto). Sem ele, o app funciona, mas mostra a barra de endereço no topo.

Este APK não está na Google Play.

App desenvolvido pela IP Sistemas.
