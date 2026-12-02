# Meu Calebe – aplicativo Android (demonstração)

**Baixar o APK:** https://github.com/igorpatrik-IPSistemas/meu-calebe-android/releases/latest/download/MeuCalebe.apk

- Abre a demonstração do Meu Calebe dentro do celular. Os dados são fictícios e ficam salvos só no aparelho.
- Ao instalar, o Android pode pedir para permitir a instalação de apps desta fonte.
- A cada envio para a branch `main`, o GitHub compila um APK novo e publica em **Releases** (o link acima sempre baixa o mais recente).

## Arquivos

| Arquivo | O que é |
|---|---|
| `index.html` | A demonstração do Meu Calebe (a mesma do site) |
| `icone.png` | Ícone do app |
| `MainActivity.java`, `AndroidManifest.xml`, `app.gradle` | O app Android que abre a demonstração |
| `gerar-apk.sh` | Monta o projeto, compila e publica o APK |
| `.github/workflows/apk.yml` | Faz o GitHub rodar o `gerar-apk.sh` a cada envio |

Para atualizar o app, envie um `index.html` novo pela página do GitHub (Add file → Upload files).

A chave que assina o APK é criada na primeira compilação e fica guardada no cache do GitHub, fora do código. Se o repositório passar mais de 7 dias sem compilar, o GitHub apaga esse cache e a versão seguinte sai com outra chave; nesse caso, desinstale o app antigo antes de instalar o novo.

Este APK é só para demonstração e não está na Google Play. O sistema completo funciona no servidor (DirectAdmin) com banco MySQL.

App desenvolvido pela IP Sistemas.
