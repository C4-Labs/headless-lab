# appctl

App management hub and TUI (textual user interface). Disable and re-enable apps
in batches, apply profiles, make automatic backups, and repair Android UI
components (SystemUI, launcher, keyboard, navigation bar).

!!! info "Requires root"
    All operations use `pm disable-user` / `pm enable`, which require root via
    `su -c` (Magisk) or `sudo`.

<div markdown="1" style="text-align:center">
![Apps list in appctl](../img/appctl-apps.en.png){ width="70%" }
</div>

<div markdown="1" style="text-align:center">
![demo](../img/appctl-demo.en.gif){ width="70%" }
</div>

*Real captures from the device.*

## Basic usage

```bash
appctl                  # open the TUI (arrows: ↑↓ move, → mark, - apply)
appctl --list           # catalog and state of each app
appctl --profiles       # available profiles
appctl --repair         # diagnose and fix SystemUI, launcher, keyboard...
appctl --disable youtube        # disable by name substring (if unique)
appctl --restore last           # undo the last batch
```

## The TUI

The interface has **5 tabs**, switched with `TAB`:

| Tab | What |
|---|---|
| **1 Apps** | App list by category (Facebook, Google, Samsung, third-party, interface, keyboard, system and the extended catalog ones), marked with `→` and applied with `-` |
| **2 Profiles** | Apply a whole profile at once (`servidor`, `servidor-seguro`, `minimo`, etc.) |
| **3 Repair** | Diagnose and fix SystemUI, launcher, keyboard, navigation bar, wallpaper |
| **4 Backups** | List snapshots in `~/.appctl/snapshots` and restore button |
| **5 Lab** | Info about the device (model, Android, kernel) and shortcuts |

### Keyboard shortcuts

| Key | Action |
|---|---|
| `↑` `↓` | Move cursor |
| `→` | Mark/unmark the app under the cursor |
| `-` | Apply the marked batch |
| `/` | Search by name |
| `TAB` | Switch tab |
| `HOME` `END` | Go to top / bottom of list |
| `PGUP` `PGDN` | Page up / down |
| `?` | Contextual help |
| `ESC` | Exit |

> Termux provides these extra keys in the top bar — no setup needed. On a
> physical keyboard, they work the same.

## Profiles

| Profile | What it does | When to use |
|---|---|---|
| `servidor` | **Dangerous:** every app category, **including launcher and keyboard** (except SystemUI). The old *ultra-debloat* | Only if you know what you are doing. Without another active keyboard the plan is refused |
| `servidor-seguro` | :material-star:{ .mdx-heart } **recommended** — debloat + conservative profile | General SSH server use |
| `minimo` | Pure headless: debloat + **SystemUI disabled** | 100% remote device, SSH only |
| `leve` | Only the old `desativar-apps` list (Facebook and a few Samsung apps) | Day-to-day with UI |
| `restaurar-leve` | Undo `leve` | Back to normal |
| `restaurar-interface` | Restore SystemUI, launcher, wallpaper, keyboard | Recover from `minimo` |
| `restaurar-tudo` | Re-enable everything disabled by profiles | Full reset |
| `extras-seguros` | Only what the extended catalog marks **safe** (AOSP, telephony, Samsung/Google system, ROM) | Extra cleanup, after `servidor-seguro` |
| `restaurar-extras` | Undo `extras-seguros` | Back to normal |

```bash
appctl --profile servidor-seguro -n   # show what would happen only
appctl --profile servidor-seguro      # apply (asks for confirmation)
appctl --profile minimo               # asks EXTRA confirmation (dangerous)
appctl --profile ui                   # shortcut for restaurar-interface
```

### Blocked packages

`appctl` **never disables** critical packages, among them:

- the framework (`android`), Settings, shell, telephony and Bluetooth;
- Termux (`com.termux*`) and Magisk;
- the package installer, permission controller, WebView and network stack;
- Google Play Services and Services Framework;
- data providers (`com.android.providers.*`), overlays and Knox.

A plan that tries to disable one of them is refused. So is a plan that would
leave the device **without any active keyboard**. Launcher and SystemUI **can**
be disabled, but they are marked **danger** and ask for extra confirmation.

!!! note "Root access and errors"
    `appctl` checks root once (`id -u`) and runs each action **only once**. If the
    script fails or is killed, the message says "Failed as root" (not "No root").
    Restarting SystemUI uses `pidof`/`kill`, never `pkill -f`, which used to kill
    its own command (`su: code -15`).

## Repair (`--repair`)

Diagnose and fix Android UI components:

- **SystemUI** (status bar, notifications, nav bar, wallpaper)
- **Google Play Services** (push notifications)
- **Launcher** (home screen)
- **Keyboard** (IME)
- **Navigation buttons** (gestural or 3-button)
- **Wallpaper**

Each item gets one of: `✔ ok`, `⚠ fixable`, `✖ broken`. `--repair` re-enables
disabled items and tries to restart the process (`am restart` of SystemUI
without rebooting).

```bash
appctl --repair           # interactive diagnosis + fix
appctl --repair -y        # fixes without asking
```

## Backups and restore

Before each batch of changes (profiles, `--disable`, `--enable`, `--repair`),
`appctl` writes a backup to `~/.appctl/snapshots/<date-time>.json` with:

- the list of packages that were disabled;
- the batch label and the changes it made.

The 40 most recent ones are kept.

```bash
appctl --backups             # lists the backups
appctl --restore last        # undoes the last batch
appctl --restore <id>        # goes back to the state of one backup
```

## `--disable` by name

```bash
appctl --disable youtube            # unique match: disables
appctl --disable maps -n            # shows what would change (doesn't apply)
appctl --disable "google.android"   # multiple matches: aborts and lists
```

If the substring matches more than one package, `appctl` lists the options and
asks you to refine. Blocked packages are refused even with exact match.

## Extended catalog

Beyond the categories used by the old profiles, the catalog classifies about **250
system packages** from the A03 Core (Android 13 Go, One UI Core) and from AOSP/Lineage/Havoc
ROMs (Galaxy J7 Prime, Android 8.1) in four levels:

| Risk | Meaning |
|---|---|
| **safe** | optional; disabling does not affect boot, network, calls or app installs |
| **caution** | has a function you may use (SMS, camera, alerts, MTP...) |
| **danger** | may break the UI, network, telephony or installs (asks for extra confirmation) |
| **blocked** | `appctl` never touches it (framework, Settings, telephony, Magisk, Termux, providers, overlays) |

The new categories (Android, Telephony/SIM, System services, Samsung/Google system, ROM,
Themes, Installed by you) **are not part of the old profiles**; only the
`extras-seguros` profile uses them, and only the "safe" items. Packages still unclassified
show as `?` under "Other" (the function of a few Samsung names was not confirmed: they
are marked caution with a "function not confirmed" note). To list what is missing on your device:

```bash
appctl --list --all --filter "" | grep ' ?'
appctl --list --all --json > ~/apps.json     # catalog + state, to attach to a report
```

## Your own catalogs

Besides the built-in catalog, `appctl` reads JSON files from `~/.appctl/catalogs/` (or from
`--catalog FILE`, for that run only). They add packages, categories and profiles. Your profiles
show up with ★ in the **Profiles** tab.

```bash
appctl --catalog-scan > meu.json    # template with uncataloged apps
appctl --catalog-check meu.json     # validate
appctl --catalog-add meu.json       # install
appctl --catalogs                   # list
appctl --info org.videolan.vlc      # what is known about an app
appctl --profile my-server -n     # dry-run your profile
appctl --catalog-remove meu         # remove
```

```json
{
  "schema": 1,
  "name": "My server",
  "categories": { "Midia": { "pt": "Mídia", "en": "Media" } },
  "packages": {
    "com.anydesk.anydeskandroid": { "risk": "blocked" },
    "org.videolan.vlc": { "category": "Midia", "risk": "safe", "desc": "VLC" }
  },
  "profiles": {
    "my-server": {
      "title": "My server",
      "action": "off",
      "profiles": ["servidor-seguro"],
      "categories": ["Midia"],
      "exclude": ["com.google.android.gm"]
    }
  }
}
```

| Field | Values |
|---|---|
| `risk` (package) | `safe`, `caution`, `danger`, `blocked` (protects it: `appctl` will not disable it) |
| `needs` | packages the app depends on; the plan warns before disabling them |
| `action` (profile) | `off` or `on` |
| `profiles`, `categories`, `packages`, `exclude` | what goes in and out of the profile |
| `risk` (profile) | risks accepted when picking by category (default: `safe` for `off`) |

Safety locks:

- a catalog can only **raise** a risk; nothing blocked gets unblocked;
- if any catalog has an error, nothing is disabled until you fix it (its protections could be
  missing). Re-enabling still works;
- disabling the last home screen (launcher) is now treated as dangerous.

## App state (`--list`)

Shows the catalog as a table, with the state of every installed package:

```bash
appctl --list                      # only what is in the catalog
appctl --list --all                # includes packages outside the catalog
appctl --list --filter google      # filters by name or description
appctl --list --json               # output for scripts
```

Symbols: `●` active, `○` disabled. The risk column says `safe`, `caution`,
`DANGER` or `blocked` (with `--lang en`).

## Files and directories

| Path | What |
|---|---|
| `~/.appctl/snapshots/*.json` | Automatic backups (`APPCTL_HOME` changes the folder) |

## Security

- **Never uninstalls** — only `pm disable-user` (reversible with `pm enable`).
- **Shows plan before applying** and asks for confirmation; extra confirmation
  for items flagged "caution" (Play Store, Play Services, etc.).
- **Refuses dangerous plans** — no keyboard, no launcher, with blocked packages.
- **Always backs up** before applying.

## See also

- [Security](../seguranca.md) — full reversibility rationale.
- [Troubleshooting](../troubleshooting.md) — what to do if UI disappears.
- [Automation](../automacao.md) — apply profiles via SSH in bulk.
