# hl-diag

Builds a **device report with no personal data**, to port Headless Lab to a new model
(`appctl` catalog, battery reading, screen state) and to attach to a
[device report](https://github.com/C4-Labs/headless-lab/issues/new/choose).

```bash
hl-diag                      # writes ~/hl-diag-<model>.txt
hl-diag --stdout             # prints instead of writing
hl-diag -o report.txt        # choose the file
hl-diag --with-user-apps     # include the names of apps you installed
hl-diag --no-root            # do not ask for root (partial report)
hl-diag --full               # complete dump with NO filter, for you only
```

!!! warning "`--full`"
    Writes everything (all properties, `dumpsys`, every app) **without** the privacy filter, to `~/hl-diag-full-<model>.txt`. It contains serial, IPs and MACs: keep it to yourself and never paste it in a public issue.

## What goes in

Model, Android and ROM, kernel and RAM, root type and SELinux, Python and Termux
versions; battery (sysfs, `dumpsys battery` and `battery --debug`), thermal zones,
screen state, active launcher and keyboard, and the list of **system packages** with
UID, disabled and uninstalled ones.

## What never goes in

Serial, IMEI, MAC, IP, SSID, e-mail, accounts and **user apps** (count only, unless you
use `--with-user-apps`). The text also passes through a filter that swaps IPs, MACs
and e-mails for `<ip>`, `<mac>`, `<email>`. **Read the file before sharing it.**

Root is asked for **once** (a single `su` call). Exit codes: `0` ok, `2` no root
(partial report), `64` invalid usage.
