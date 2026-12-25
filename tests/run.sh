#!/usr/bin/env bash
# Testes de screen-state e screen-toggle contra um Android falso: sem aparelho e sem root.
# Os comandos su, dumpsys, settings, wm e input em tests/fake/bin imitam o sistema.
# Uso: tests/run.sh        (sai 0 se tudo passou)
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
export FAKE_FIX="$HERE/fixtures" NO_COLOR=1 HL_LANG=pt
export PATH="$HERE/fake/bin:$PATH"
ST="$ROOT/bin/screen-state"; TG="$ROOT/bin/screen-toggle"
TMPS=()
cleanup() { [ "${#TMPS[@]}" -eq 0 ] || rm -rf "${TMPS[@]}"; }
trap cleanup EXIT

PASS=0; FAIL=0; OUT=""; RC=0
new() {   # new <Awake|Asleep|Dozing|Dreaming> <kg true|false>
  FAKE_STATE="$(mktemp -d)"; TMPS+=("$FAKE_STATE"); export FAKE_STATE
  echo "${1:-Awake}" > "$FAKE_STATE/wake"; echo "${2:-false}" > "$FAKE_STATE/kg_show"; : > "$FAKE_STATE/calls.log"
  unset FAKE_SECURE FAKE_IGNORE_KEYS FAKE_DISMISS_WORKS FAKE_MENU_WORKS FAKE_SWIPE_WORKS FAKE_POWER_TPL FAKE_SU_FAIL
}
run() { OUT="$("$@" 2>&1)"; RC=$?; }
ok()   { PASS=$((PASS + 1)); printf '  ok    %s\n' "$1"; }
bad()  { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; [ -z "${2:-}" ] || printf '        %s\n' "$2"; }
rc_is() { if [ "$RC" = "$1" ]; then ok "$2"; else bad "$2" "exit $RC, expected $1; output: ${OUT:0:200}"; fi; }
has()   { if printf '%s' "$OUT" | grep -qF -- "$1"; then ok "$2"; else bad "$2" "missing '$1' in: ${OUT:0:200}"; fi; }
lacks() { if printf '%s' "$OUT" | grep -qF -- "$1"; then bad "$2" "unexpected '$1'"; else ok "$2"; fi; }
called()    { if grep -qF -- "$1" "$FAKE_STATE/calls.log"; then ok "$2"; else bad "$2" "call '$1' not made; log: $(tr '\n' ';' < "$FAKE_STATE/calls.log")"; fi; }
not_called(){ if grep -qF -- "$1" "$FAKE_STATE/calls.log"; then bad "$2" "unexpected call '$1'"; else ok "$2"; fi; }
state_is()  { if [ "$(cat "$FAKE_STATE/wake")" = "$1" ]; then ok "$2"; else bad "$2" "state $(cat "$FAKE_STATE/wake"), expected $1"; fi; }
jval() { printf '%s' "$OUT" | python3 -c 'import sys, json; v = json.load(sys.stdin)[sys.argv[1]]; print("null" if v is None else str(v).lower() if isinstance(v, bool) else v)' "$1" 2>/dev/null; }
json_is() { local got; got="$(jval "$1")"; if [ "$got" = "$2" ]; then ok "json $1 = $2"; else bad "json $1" "got '$got', expected '$2'"; fi; }

echo "screen-state"
new Awake; run bash "$ST";                  rc_is 0 "awake -> exit 0";           has "Tela Ligada" "awake text (pt)"
new Awake; run bash "$ST" --lang en;        has "Screen On" "awake text (en)"
new Asleep; run bash "$ST";                 rc_is 1 "asleep -> exit 1";          has "Tela Desligada" "asleep text (pt)"
new Dozing; run bash "$ST" -q;              rc_is 1 "dozing counts as off"
new Dreaming; run bash "$ST" -q;            rc_is 0 "dreaming counts as on"
new Awake; run bash "$ST" -q;               rc_is 0 "quiet: exit code";          [ -z "$OUT" ] && ok "quiet: no output" || bad "quiet: no output" "$OUT"
new Awake; run bash "$ST" --plain;          has "on" "plain on"
new Asleep; run bash "$ST" --plain;         has "off" "plain off"
new Awake; FAKE_POWER_TPL=power-display-only.tpl run bash "$ST" -q; rc_is 0 "fallback: Display Power ON"
new Asleep; FAKE_POWER_TPL=power-display-only.tpl run bash "$ST" -q; rc_is 1 "fallback: Display Power OFF"
new Awake; run bash "$ST" --bogus;          rc_is 64 "unknown option -> 64"
run bash "$ST" --version;                   has "screen-state 2." "--version"
run bash "$ST" --help;                      has "--wait-on" "--help (pt) lists --wait-on"
run bash "$ST" --lang en --help;            has "waits for the screen" "--help (en)"

new Awake; run bash "$ST" -j;               rc_is 0 "json: exit code"
json_is screen_on true; json_is wakefulness Awake; json_is foreground com.termux/com.termux.app.TermuxActivity
json_is rotation_deg 90; json_is battery_pct 87; json_is powered true; json_is state_since_ms 45000; json_is keyguard_showing false
new Asleep true; run bash "$ST" -j;         rc_is 1 "json asleep: exit 1"
json_is screen_on false; json_is keyguard_showing true; json_is state_since_ms 125000

new Awake; run bash "$ST" --all
has "Janela em foco" "--all: focused window";  has "com.termux/com.termux.app.TermuxActivity" "--all: app name"
has "Orientação atual" "--all: orientation";   has "Bateria" "--all: battery"; has "87%" "--all: battery level"; has "carregando" "--all: charging"
has "termux-wake-lock" "--all: wake lock tags"; has "Bloqueio com senha/PIN" "--all: secure line (policy filter)"
new Awake; run bash "$ST" --all --lang en;  has "Focused window" "--all (en)"
new Awake; run bash "$ST" -v --lang en;    has "Awake (screen and system active)" "-v (en)"
new Awake; run bash "$ST" -v;               has "Acordado" "-v (pt)"

new Awake; run bash "$ST" --wait-on -t 3;   rc_is 0 "wait-on: already on"
new Awake; run bash "$ST" --wait-off -t 1 -q; rc_is 3 "wait-off: timeout -> 3"
new Asleep; ( sleep 1; echo Awake > "$FAKE_STATE/wake" ) & run bash "$ST" --wait-on -t 6 -q; rc_is 0 "wait-on: wakes up meanwhile"; wait
new Awake; run bash "$ST" -t abc;           rc_is 64 "bad --timeout value -> 64"
new Awake; run bash "$ST" --watch --wait-on; rc_is 64 "watch + wait cannot be combined"
new Awake
( timeout 4 bash "$ST" --watch -n 1 > "$FAKE_STATE/watch.out" 2>&1 ) &
sleep 1.4; echo Asleep > "$FAKE_STATE/wake"; wait
OUT="$(cat "$FAKE_STATE/watch.out")"
has "Tela Ligada" "watch: first state"; has "Tela Desligada" "watch: change reported"; has "depois de" "watch: shows duration"
if [ "$(id -u)" != 0 ]; then
  new Awake; FAKE_SU_FAIL=1 run bash "$ST";  rc_is 2 "no root -> exit 2"
else echo "  skip  no-root test (running as root)"; fi

echo "screen-toggle"
new Asleep; run bash "$TG" --on;            rc_is 0 "on: exit 0"; called "keyevent 224" "on: sends WAKEUP"; state_is Awake "on: screen is awake"
new Awake;  run bash "$TG" --on;            rc_is 0 "on when on: exit 0"; has "já está ligada" "on when on: says so"; not_called "keyevent" "on when on: sends nothing"
new Awake;  run bash "$TG" --off;           rc_is 0 "off: exit 0"; called "keyevent 223" "off: sends SLEEP"; state_is Asleep "off: screen is asleep"
new Asleep; run bash "$TG" --off;           has "já está desligada" "off when off: says so"; not_called "keyevent" "off when off: sends nothing"
new Awake;  run bash "$TG";                 state_is Asleep "toggle: on -> off"
new Asleep; run bash "$TG";                 state_is Awake  "toggle: off -> on"
new Asleep; run bash "$TG" --lang en --on;  has "Screen on" "english message"
new Asleep; FAKE_IGNORE_KEYS=1 run bash "$TG" --on --wait 1 -j; rc_is 0 "keys ignored: falls back to power"; json_is method POWER; called "keyevent 26" "power key used"
new Asleep; run bash "$TG" --on -j;         json_is before off; json_is after on; json_is changed true; json_is method WAKEUP; json_is dry_run false
new Awake;  run bash "$TG" --on -j;         json_is changed false
new Asleep; run bash "$TG" --on --dry-run -j; json_is dry_run true; state_is Asleep "dry-run does not touch the device"; not_called "keyevent" "dry-run: no keys"

new Asleep true; FAKE_SECURE=false run bash "$TG" --unlock -j
rc_is 0 "unlock (no PIN): exit 0"; called "wm dismiss-keyguard" "unlock: dismiss-keyguard"; json_is unlocked yes; state_is Awake "unlock wakes the screen"
new Asleep true; FAKE_SECURE=true run bash "$TG" --unlock
rc_is 4 "unlock with PIN: exit 4"; not_called "wm dismiss-keyguard" "unlock with PIN: does not try"; state_is Awake "unlock with PIN: screen stays on"
new Awake true; FAKE_DISMISS_WORKS=0 FAKE_MENU_WORKS=1 run bash "$TG" --unlock
rc_is 0 "unlock fallback: MENU key"; called "keyevent 82" "unlock fallback: sends MENU"
new Awake true; FAKE_DISMISS_WORKS=0 FAKE_SWIPE_WORKS=1 run bash "$TG" --unlock
rc_is 0 "unlock fallback: swipe"; called "input swipe 360 1360 360 320 250" "unlock fallback: swipe up from the screen size"
new Awake true; FAKE_DISMISS_WORKS=0 run bash "$TG" --unlock
rc_is 1 "unlock impossible: exit 1"
new Awake false; run bash "$TG" --unlock;   has "Sem tela de bloqueio" "unlock: nothing to dismiss"

new Asleep; run bash "$TG" --for 1 --wait 2; rc_is 0 "--for: exit 0"; called "keyevent 224" "--for: wakes"; called "keyevent 223" "--for: sleeps again"; state_is Asleep "--for: ends asleep"

new Awake; run bash "$TG" --brightness 128;  rc_is 0 "brightness 128"; called "screen_brightness_mode 0" "brightness: manual mode"; called "screen_brightness 128" "brightness: value"
new Awake; run bash "$TG" --brightness auto; called "screen_brightness_mode 1" "brightness auto"
new Awake; run bash "$TG" --brightness max;  called "screen_brightness 255" "brightness max"
new Awake; run bash "$TG" --brightness min;  called "screen_brightness 1" "brightness min"
new Awake; run bash "$TG" --brightness 300;  rc_is 64 "brightness out of range -> 64"
new Awake; run bash "$TG" --brightness abc;  rc_is 64 "brightness not a number -> 64"
new Awake; run bash "$TG" --brightness 100;  not_called "keyevent" "brightness alone does not toggle the screen"
new Awake; run bash "$TG" --timeout 30;      rc_is 0 "timeout 30"; called "screen_off_timeout 30000" "timeout in ms"
new Awake; run bash "$TG" --timeout never;   called "screen_off_timeout 2147483647" "timeout never"
new Awake; run bash "$TG" --timeout 0;       rc_is 64 "timeout 0 -> 64"
new Asleep; run bash "$TG" --on --brightness 10 --timeout 60; rc_is 0 "combined options"; called "keyevent 224" "combined: wakes"; called "screen_brightness 10" "combined: brightness"; called "screen_off_timeout 60000" "combined: timeout"
new Awake; run bash "$TG" --unlock --off;    rc_is 64 "--unlock with --off -> 64"
new Awake; run bash "$TG" --off --for 5;     rc_is 64 "--for with --off -> 64"
new Awake; run bash "$TG" --bogus;           rc_is 64 "unknown option -> 64"
run bash "$TG" --version;                    has "screen-toggle 2." "--version"
run bash "$TG" --help;                       has "--unlock" "--help (pt)"
run bash "$TG" --lang en --help;             has "dismisses the lock screen" "--help (en)"
for tool in appctl battery createswap fk-ctl hl-diag hl-env touch-ctl user-list labpulse screen-state screen-toggle; do
  f="$(dirname "$TG")/$tool"
  case "$(head -n1 "$f")" in *python*) it=python3 ;; *) it=bash ;; esac
  run "$it" "$f" --version; rc_is 0 "$tool --version -> 0"; has "$tool" "$tool --version names the tool"
done

if [ "$(id -u)" != 0 ]; then
  new Awake; FAKE_SU_FAIL=1 run bash "$TG" --off; rc_is 2 "no root -> exit 2"
else echo "  skip  no-root test (running as root)"; fi

if python3 -c "import rich" 2>/dev/null; then
  run python3 "$(dirname "$0")/test_createswap.py" "$(dirname "$TG")/createswap"
  rc_is 0 "createswap: boot hook, boot state and --no-apply"
  [ "$RC" = 0 ] || printf '%s\n' "$OUT" | tail -30
  run python3 "$(dirname "$0")/test_appctl.py" "$(dirname "$TG")/appctl"
  rc_is 0 "appctl: catalogs, plan locks and backups"
  [ "$RC" = 0 ] || printf '%s\n' "$OUT" | tail -30
else echo "  skip  createswap/appctl unit tests (rich not installed)"; fi

echo
echo "passed: $PASS   failed: $FAIL"
[ "$FAIL" -eq 0 ]
