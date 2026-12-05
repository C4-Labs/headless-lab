# hl-diag

Gera um **relatório do aparelho sem dados pessoais**, para portar o Headless Lab a
um modelo novo (catálogo do `appctl`, leitura da bateria, estado da tela) e para
anexar a um [relato de aparelho](https://github.com/C4-Labs/headless-lab/issues/new/choose).

```bash
hl-diag                      # grava ~/hl-diag-<modelo>.txt
hl-diag --stdout             # imprime em vez de gravar
hl-diag -o relatorio.txt     # escolhe o arquivo
hl-diag --with-user-apps     # inclui os nomes dos apps que você instalou
hl-diag --no-root            # não pede root (relatório parcial)
hl-diag --full               # despejo completo SEM filtro, só para você
```

!!! warning "`--full`"
    Grava tudo (propriedades inteiras, `dumpsys`, todos os apps) **sem** o filtro de privacidade, em `~/hl-diag-full-<modelo>.txt`. Contém serial, IPs e MACs: guarde para você e nunca cole em issue pública.

## O que entra

Modelo, Android e ROM, kernel e RAM, tipo de root e SELinux, versões do Python e do
Termux; bateria (sysfs, `dumpsys battery` e `battery --debug`), zonas térmicas, estado
da tela, launcher e teclado ativos, e a lista de **pacotes de sistema** com UID,
desativados e desinstalados.

## O que nunca entra

Serial, IMEI, MAC, IP, SSID, e-mail, contas e **apps de usuário** (só a contagem,
a menos que você use `--with-user-apps`). O texto ainda passa por um filtro que troca
IPs, MACs e e-mails por `<ip>`, `<mac>`, `<email>`. **Leia o arquivo antes de compartilhar.**

O root é pedido **uma vez** (uma única chamada `su`). Códigos de saída: `0` ok, `2` sem
root (relatório parcial), `64` uso inválido.
