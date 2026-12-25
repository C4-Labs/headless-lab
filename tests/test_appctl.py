"""Testes do appctl: catálogos externos, travas do plano e backups (pm falso, sem root)."""
import contextlib
import importlib.machinery
import importlib.util
import io
import json
import os
import sys
import tempfile
import unittest

PATH = os.path.abspath(sys.argv.pop(1))
os.environ["HL_LANG"] = "pt"
sys.dont_write_bytecode = True


def load():
    loader = importlib.machinery.SourceFileLoader("appctl", PATH)
    mod = importlib.util.module_from_spec(importlib.util.spec_from_loader("appctl", loader))
    sys.modules["appctl"] = mod
    loader.exec_module(mod)
    return mod


class Base(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        os.environ["APPCTL_HOME"] = os.path.join(self.dir, "home")
        self.a = load()

    def catalog(self, data, name="meu.json", installed=False):
        folder = self.a.CATALOG_DIR if installed else self.dir
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, name)
        with open(path, "w") as f:
            f.write(data if isinstance(data, str) else json.dumps(dict({"schema": 1}, **data)))
        return path

    def pkgs(self, *names, disabled=()):
        out = {}
        for n in names:
            out[n] = self.a.Pkg(n, system=True, disabled=n in disabled, risk=self.a.risk_of(n))
        return out


class Catalogs(Base):
    def test_adds_packages_categories_and_profiles(self):
        self.catalog({"categories": {"midia": {"pt": "Mídia"}},
                      "packages": {"org.ex.video": {"category": "midia", "risk": "safe", "desc": "Vídeo"},
                                   "org.ex.core": {"category": "midia", "risk": "danger"}},
                      "profiles": {"casa": {"action": "off", "profiles": ["leve"], "categories": ["midia"],
                                            "exclude": ["com.facebook.system"]}}}, installed=True)
        self.a.load_catalogs()
        self.assertEqual(self.a.CATALOG_ERRORS, [])
        names = self.a.PROFILES["casa"][2]
        self.assertIn("org.ex.video", names)
        self.assertIn("com.facebook.services", names)
        self.assertNotIn("org.ex.core", names)          # danger fica fora do padrão
        self.assertNotIn("com.facebook.system", names)
        self.assertEqual(self.a.cat_label("midia"), "Mídia")

    def test_never_loosens_builtin(self):
        self.catalog({"packages": {"com.android.settings": {"risk": "safe"}, "com.android.systemui": {"risk": "safe"}},
                      "profiles": {"x": {"action": "off", "packages": ["com.android.settings"]}}}, installed=True)
        before = self.a.risk_of("com.android.systemui")
        self.a.load_catalogs()
        self.assertEqual(self.a.risk_of("com.android.settings"), "blocked")
        self.assertEqual(self.a.risk_of("com.android.systemui"), before)
        self.assertEqual(self.a.PROFILES["x"][2], [])

    def test_blocked_protects_from_builtin_profiles(self):
        self.catalog({"packages": {"com.facebook.system": {"risk": "blocked"}}}, installed=True)
        self.a.load_catalogs()
        changes = self.a.changes_for_profile(self.pkgs("com.facebook.system", "com.facebook.services"), "off",
                                             self.a.PROFILES["servidor-seguro"][2])
        self.assertEqual([p.name for p, _ in changes], ["com.facebook.services"])

    def test_invalid_catalogs_are_rejected(self):
        bad = ["{", {"schema": 2}, {"packges": {}}, {"packages": {"a;rm -rf /": {}}},
               {"packages": {"org.a": {"risk": "ok"}}}, {"packages": {"org.a": {"category": "nada"}}},
               {"profiles": {"servidor": {"action": "off"}}}, {"profiles": {"p": {"action": "kill"}}},
               {"profiles": {"p": {"action": "off", "profiles": ["q"]}, "q": {"action": "off", "profiles": ["p"]}}}]
        for data in bad:
            a = self.a = load()
            a.load_catalogs([self.catalog(data)])
            self.assertTrue(a.CATALOG_ERRORS, data)
            self.assertNotIn("p", a.PROFILES)

    def test_broken_catalog_blocks_disabling_only(self):
        self.catalog("{", installed=True)
        self.a.load_catalogs()
        pk = self.pkgs("com.facebook.system", "com.facebook.services", disabled=("com.facebook.services",))
        self.assertTrue(self.a.check_plan(pk, [], [(pk["com.facebook.system"], "off")])[0])
        self.assertEqual(self.a.check_plan(pk, [], [(pk["com.facebook.services"], "on")])[0], [])

    def test_text_is_sanitized(self):
        self.catalog({"name": "\u001b[2J[bold]x", "packages": {}}, installed=True)
        self.a.load_catalogs()
        self.assertEqual(self.a.CATALOGS[0]["name"], "(2J(bold)x")

    def test_needs_and_last_launcher(self):
        pk = self.pkgs("vegabobo.dsusideloader", "com.android.dynsystem", "com.sec.android.app.launcher")
        _, warns, danger = self.a.check_plan(pk, [], [(pk["com.android.dynsystem"], "off"),
                                                      (pk["com.sec.android.app.launcher"], "off")])
        self.assertTrue(any("dsusideloader precisa" in w for w in warns))
        self.assertIn("com.sec.android.app.launcher", danger)
        self.a.HOMES.update({"com.sec.android.app.launcher", "org.outro.launcher"})
        pk["org.outro.launcher"] = self.a.Pkg("org.outro.launcher")
        _, warns, _ = self.a.check_plan(pk, [], [(pk["com.sec.android.app.launcher"], "off")])
        self.assertFalse(any("tela inicial" in w for w in warns))


class Review(Base):
    def test_blocked_can_still_be_re_enabled(self):
        name = "com.google.android.sdksandbox"
        pk = self.pkgs(name, disabled=(name,))
        for key in ("restaurar-extras", "restaurar-tudo"):
            self.assertTrue(self.a.changes_for_profile(pk, "on", self.a.PROFILES[key][2]), key)
        snap = {"disabled": [], "packages": [name]}
        self.assertEqual([x for _, x in self.a.changes_for_snapshot(pk, snap)], ["on"])
        self.assertEqual(self.a.changes_for_snapshot(self.pkgs(name), {"disabled": [name], "packages": [name]}), [])

    def test_empty_translation_does_not_crash(self):
        self.catalog({"packages": {"org.a": {"desc": {"pt": ""}}}}, installed=True)
        self.a.load_catalogs()
        self.assertEqual(self.a.CATALOG_ERRORS, [])


class Snapshots(Base):
    def test_order_bad_files_and_new_packages(self):
        pk = self.pkgs("org.a", "org.b", disabled=("org.a",))
        ids = [self.a.save_snapshot(pk, str(i)) for i in range(3)]
        with open(os.path.join(self.a.SNAP_DIR, "zzz.json"), "w") as f:
            f.write("[]")
        self.assertEqual([s["id"] for s in self.a.list_snapshots()], ids[::-1])
        snap = self.a.list_snapshots()[0]
        now = self.pkgs("org.a", "org.b", "org.novo", disabled=("org.novo",))
        self.assertEqual([(p.name, x) for p, x in self.a.changes_for_snapshot(now, snap)], [("org.a", "off")])


FAKE_PM = """#!/bin/sh
D="$FAKE_PM_DIR"
case "$*" in
  "list packages"*" -d") sed 's/^/package:/' "$D/off" ;;
  "list packages"*" -s") sed 's/^/package:/' "$D/all" ;;
  "list packages"*) sed 's/^/package:/' "$D/all" ;;
  "disable-user --user 0 "*) echo "$4" >> "$D/off" ;;
  "enable --user 0 "*) grep -vx "$4" "$D/off" > "$D/off.t"; mv "$D/off.t" "$D/off" ;;
esac
"""


class Cli(Base):
    def setUp(self):
        super().setUp()
        self.env = dict(os.environ)
        fake = os.path.join(self.dir, "bin")
        os.makedirs(fake)
        for name, body in (("pm", FAKE_PM), ("ime", "#!/bin/sh\n"), ("cmd", "#!/bin/sh\n"),
                           ("su", '#!/bin/sh\n[ "$1" = -c ] && shift\nexec sh -c "$1"\n')):
            with open(os.path.join(fake, name), "w") as f:
                f.write(body)
            os.chmod(os.path.join(fake, name), 0o755)
        os.environ["PATH"] = fake + os.pathsep + os.environ["PATH"]
        os.environ["FAKE_PM_DIR"] = self.dir
        self.write("all", "com.facebook.system\ncom.facebook.services\norg.ex.app\n")
        self.write("off", "")

    def tearDown(self):
        os.environ.clear()
        os.environ.update(self.env)

    def write(self, name, text):
        with open(os.path.join(self.dir, name), "w") as f:
            f.write(text)

    def run_cli(self, *argv):
        a = self.a = load()
        out = io.StringIO()
        a.console = a.Console(file=out, width=100, highlight=False)
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            code = a.main(list(argv))
        return code, out.getvalue()

    def off(self):
        with open(os.path.join(self.dir, "off")) as f:
            return sorted(f.read().split())

    def test_profile_and_restore(self):
        self.assertEqual(self.run_cli("--profile", "servidor-seguro", "-y")[0], 0)
        self.assertEqual(self.off(), ["com.facebook.services", "com.facebook.system"])
        self.assertEqual(self.run_cli("--restore", "last", "-y")[0], 0)
        self.assertEqual(self.off(), [])

    def test_catalog_commands(self):
        path = self.catalog({"name": "Teste", "packages": {"org.ex.app": {"risk": "safe", "desc": "Exemplo"}},
                             "profiles": {"meu": {"action": "off", "packages": ["org.ex.app"]}}})
        self.assertEqual(self.run_cli("--catalog-check", path)[0], 0)
        self.assertEqual(self.run_cli("--catalog-add", path)[0], 0)
        self.assertEqual(self.run_cli("--catalog-check", path)[0], 0)
        code, out = self.run_cli("--catalogs")
        self.assertEqual(code, 0)
        self.assertIn("Teste", out)
        code, out = self.run_cli("--info", "org.ex.app")
        self.assertIn("Exemplo", out)
        self.assertIn("meu", out)
        self.assertEqual(self.run_cli("--profile", "meu", "-y")[0], 0)
        self.assertEqual(self.off(), ["org.ex.app"])
        self.assertEqual(self.run_cli("--catalog-remove", "meu")[0], 0)
        self.assertEqual(self.run_cli("--catalog-remove", "../meu")[0], 64)

    def test_add_refuses_what_would_fail_to_load(self):
        for data in ({"packages": {"org.a": {"category": "nada"}}}, {"profiles": {"leve": {"action": "off"}}},
                     {"profiles": {"p": {"action": "off", "profiles": ["nope"]}}}):
            self.assertEqual(self.run_cli("--catalog-add", self.catalog(data))[0], 1, data)
            self.assertFalse(os.path.exists(os.path.join(self.a.CATALOG_DIR, "meu.json")))

    def test_scan_lists_only_uncataloged(self):
        code, out = self.run_cli("--catalog-scan")
        self.assertEqual(code, 0)
        self.assertEqual(list(json.loads(out)["packages"]), ["org.ex.app"])

    def test_conflicts(self):
        self.assertEqual(self.run_cli("--list", "--backups")[0], 64)
        self.assertEqual(self.run_cli("--disable", "org.ex.app", "--enable", "org.ex.app")[0], 64)

    def test_empty_package_list_is_an_error(self):
        self.write("all", "")
        self.assertEqual(self.run_cli("--list")[0], 1)


if __name__ == "__main__":
    unittest.main()
