# Automação

Receitas prontas combinando as 9 ferramentas com `cron`, `tmux`, `jq` e SSH.
Todas usam `--json` ou códigos de saída para ficar fáceis de orquestrar.

## Pré-requisitos

```bash
pkg install -y cronie jq openssh tmux
# ative o cron no Termux
sv-enable crond   # ou: crond
```

No Magisk → Superuser → Termux → config, defina **request timeout: 10 minutes**
ou **forever**, para que o `cron` não pendure esperando permissão.
No KernelSU, basta deixar o Termux liberado em **KernelSU Manager → Superusuário**.

---

## 1. Alerta de bateria baixa

Dispara um alerta (áudio + notificação) quando a bateria cai abaixo de 20%.

=== "Script"

    ```bash
    #!/data/data/com.termux/files/usr/bin/bash
    # ~/.local/bin/battery-alert.sh
    set -u

    THRESHOLD=20
    READ="$(battery --json)"
    LEVEL="$(printf '%s' "$READ" | jq -r '.level')"
    STATUS="$(printf '%s' "$READ" | jq -r '.status')"

    if [ "$LEVEL" -lt "$THRESHOLD" ] && [ "$STATUS" = "Discharging" ]; then
        termux-notification --title "Bateria baixa" \
            --content "${LEVEL}% — conecte o carregador" \
            --priority high
        termux-tts-speak "Bateria em ${LEVEL} por cento" 2>/dev/null || true
    fi
    ```

=== "Cron"

    ```cron
    # a cada 15 min
    */15 * * * * /data/data/com.termux/files/usr/bin/bash ~/.local/bin/battery-alert.sh
    ```

Precisa do `termux-api` instalado e do app Termux:API na Play Store/F-Droid.

---

## 2. Tela apaga à noite, liga de manhã

Economiza pixels e bateria em um aparelho que roda 24/7 como servidor.

```cron
# meia-noite: apaga
0 0 * * * screen-toggle --off -q
# 6h da manhã: liga
0 6 * * * screen-toggle --on -q
```

Se você quer só apagar **se estiver acesa** (não tenta ligar se já apagada), o
`--off` já é idempotente — relê o estado antes de agir.

---

## 3. Aplicar perfil "servidor" via SSH em lote

Se você tem vários aparelhos, automatize a aplicação de perfis:

```bash
#!/data/data/com.termux/files/usr/bin/bash
# apply-profile.sh <host> <perfil>
HOST="$1"
PROFILE="${2:-servidor-seguro}"

ssh "$HOST" "appctl --profile $PROFILE -n && appctl --profile $PROFILE"
```

Use:

```bash
for ip in 192.168.1.{10..15}; do
    ssh root@$ip "appctl --profile servidor-seguro --yes"
done
```

> `appctl --yes` (se disponível na sua versão) pula a confirmação interativa.
> Sem ele, redirecione `yes |` ou use `--non-interactive`.

---

## 4. Monitorar RAM e swap (export NDJSON)

Coleta para um arquivo que pode ser ingerido por um dashboard (Grafana,
Datadog, etc.):

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/mem-export.sh
while true; do
    battery --json
    # cria um objeto combinado com swap
    createswap --status --json 2>/dev/null | jq -c --arg ts "$(date -Iseconds)" \
        '. + {timestamp: $ts, source: "headless-lab"}'
    sleep 60
done >> ~/lab-metrics.ndjson
```

Formato NDJSON (uma linha JSON por leitura) é trivial de consumir:

```bash
# últimas 10 leituras de nível de bateria
tail -n 10 ~/lab-metrics.ndjson | jq -c '{ts: .timestamp, level: .level}'
```

---

## 5. Detectar app que está comendo RAM

Combina `user-list --json` + `jq` para detectar picos:

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/ram-watch.sh
THRESHOLD_MB=300

user-list -3 --sort mem --json | jq --argjson thr $((THRESHOLD_MB * 1024)) -r '
    .users[]
    | select(.rss_kb > $thr)
    | "[\(.rss_kb/1024|floor) MB] \(.user) → \(.pkgs[0]) (\(.top_proc))"
' | while IFS= read -r line; do
    termux-notification --title "RAM alta" --content "$line" --priority normal
done
```

Cron:

```cron
*/10 * * * * /data/data/com.termux/files/usr/bin/bash ~/.local/bin/ram-watch.sh
```

---

## 6. Tela + touch em modo "exibição remota"

Cenário: o aparelho está em uma estante, mostrando um dashboard mas sem interação
física (touch desligado para ninguém mexer). Tela acesa de manhã até a noite,
touch sempre off, com auto-recuperação.

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/kiosk-mode.sh
set -u

# garante que o touch está off (recupera de reboot)
touch-ctl status >/dev/null && touch-ctl off   # status sai 0 se o touch está ativo

# liga a tela se estiver apagada
screen-state -q || screen-toggle --on -q

# agenda para apagar às 22h e ligar às 8h
( crontab -l 2>/dev/null; echo "0 22 * * * screen-toggle --off -q" ) | crontab -
( crontab -l 2>/dev/null; echo "0 8 * * * screen-toggle --on -q" )  | crontab -
```

Rode uma vez no boot:

```bash
# adiciona ao ~/.bashrc (roda quando o Termux abre)
~/.local/bin/kiosk-mode.sh
```

Ou agende via `service.d` (Magisk e KernelSU):

```bash
su -c 'cat > /data/adb/service.d/kiosk.sh <<EOF
#!/system/bin/sh
sleep 30  # espera o boot
su -c "touch-ctl off"
su -c "screen-toggle --on -q"
EOF
chmod +x /data/adb/service.d/kiosk.sh'
```

---

## 7. Backup automático do estado do `appctl`

Antes de uma mudança grande, snapshot; após, verifique.

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/appctl-snap.sh
SNAP_DIR=~/.appctl/manual-snapshots
mkdir -p "$SNAP_DIR"
TS="$(date +%Y%m%d-%H%M%S)"
appctl --list > "$SNAP_DIR/list-$TS.txt"
user-list --json > "$SNAP_DIR/users-$TS.json"
echo "snapshot em $SNAP_DIR/$TS"
```

Cron semanal:

```cron
0 3 * * 0 /data/data/com.termux/files/usr/bin/bash ~/.local/bin/appctl-snap.sh
```

---

## 8. Desligamento limpo em baixa bateria

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ~/.local/bin/graceful-shutdown.sh
set -u

LEVEL=$(battery --json | jq -r '.level')

if [ "$LEVEL" -lt 5 ]; then
    # desligar ZRAM e swapfile sem perda (se RAM aguentar)
    createswap --clear all 2>/dev/null || true

    # notificação final
    termux-notification --title "Desligando" --content "Bateria em ${LEVEL}%"

    # desligar (requer permissão adicional)
    su -c 'setprop sys.powerctl shutdown'
fi
```

!!! danger "Cuidado"
    O `setprop sys.powerctl shutdown` desliga o aparelho imediatamente. Use só
    em cenário de servidor onde você tem acesso físico/ADB para ligar de novo.

---

## Template para systemd-like com Magisk ou KernelSU

Para um serviço que roda em background mesmo com a tela apagada, crie um script
em `/data/adb/service.d/`:

```bash
su -c 'cat > /data/adb/service.d/lab-monitor.sh <<EOF
#!/system/bin/sh
# roda em background, fora do Termux
while true; do
    /data/data/com.termux/files/usr/bin/battery --json >> /data/local/tmp/lab.log
    sleep 60
done
EOF
chmod +x /data/adb/service.d/lab-monitor.sh'
```

O Magisk e o KernelSU rodam tudo em `service.d/` depois do boot. O script sobrevive a fechar o
Termux — só para se o aparelho reiniciar (e reinicia sozinho no próximo boot).

---

## Veja também

- [Ferramentas](ferramentas/index.md) — referência completa de cada comando.
- [Troubleshooting](troubleshooting.md) — quando o `cron` pendura esperando o app de root.
- [Segurança](seguranca.md) — permissões de root em automação.
