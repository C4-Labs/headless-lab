"""Testes do createswap: estado do boot, hook e --no-apply (sem root, sem tocar no sistema)."""
import importlib.machinery
import importlib.util
import os
import subprocess
import sys
import tempfile
import time
import unittest

PATH = os.path.abspath(sys.argv.pop(1))
os.environ["HL_LANG"] = "pt"
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("createswap", PATH)
cs = importlib.util.module_from_spec(importlib.util.spec_from_loader("createswap", loader))
sys.modules["createswap"] = cs
loader.exec_module(cs)


class Base(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        adb = os.path.join(self.dir, "adb")
        os.makedirs(os.path.join(adb, "service.d"))
        self.saved = {n: getattr(cs, n) for n in ("BOOT_HOOK", "STRAY_HOOK", "BOOT_LOG", "snapshot")}
        cs.BOOT_HOOK = os.path.join(adb, "service.d", "99-createswap.sh")
        cs.STRAY_HOOK = os.path.join(adb, "stray.sh")
        cs.BOOT_LOG = os.path.join(self.dir, "boot.log")

    def tearDown(self):
        for name, value in self.saved.items():
            setattr(cs, name, value)

    def write(self, path, text, mtime=None):
        with open(path, "w") as f:
            f.write(text)
        if mtime:
            os.utime(path, (mtime, mtime))


class BootState(Base):
    now = time.time()

    def stamp(self, ago):
        return time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(self.now - ago))

    def state(self, log=None, uptime=3600, hook_age=86400):
        self.write(cs.BOOT_HOOK, "#!/system/bin/sh\n", self.now - hook_age)
        if log is not None:
            self.write(cs.BOOT_LOG, log)
        return cs.read_boot_state(uptime=uptime, now=self.now)[0]

    def head(self, ago=3500):
        return "=== %s createswap boot ===\n" % self.stamp(ago)

    def test_ok(self):
        self.assertEqual(self.state(self.head() + "createswap terminou (código 0)\n"), "ok")

    def test_exit_code_error(self):
        self.assertEqual(self.state(self.head() + "createswap terminou (código 1)\n"), "error")

    def test_error_line(self):
        self.assertEqual(self.state(self.head() + "ERRO: sistema não pronto\n"), "error")

    def test_still_running(self):
        self.assertEqual(self.state(self.head()), "waiting")

    def test_last_run_wins(self):
        log = self.head(3590) + "ERRO: x\n" + self.head(3500) + "createswap finished (code 0)\n"
        self.assertEqual(self.state(log), "ok")

    def test_old_log_means_missed(self):
        self.assertEqual(self.state(self.head(90000) + "createswap terminou (código 0)\n"), "missed")

    def test_just_booted(self):
        self.assertEqual(self.state(uptime=60), "waiting")

    def test_installed_after_boot(self):
        self.assertEqual(self.state(hook_age=10), "pending")


class Hook(Base):
    def test_script_is_valid_and_waits_for_unlock(self):
        text = cs.render_hook(["--setup-zram", "50%"])
        self.write(cs.BOOT_HOOK, text)
        self.assertEqual(subprocess.run(["sh", "-n", cs.BOOT_HOOK]).returncode, 0)
        self.assertIn('[ "$j" -lt 150 ]', text)
        self.assertTrue(text.rstrip().endswith("exit 0"))

    def test_args_round_trip(self):
        self.write(cs.BOOT_HOOK, cs.render_hook(["--setup-zram", "100%", "--swappiness", "80"]))
        self.assertEqual(cs.read_hook_args(), "--setup-zram 100% --swappiness 80")


class NoApply(Base):
    def plan(self, *argv):
        zram = cs.Snapshot()
        zram.mem = {"MemTotal": 4 * 1024 * 1024}
        zram.zram.present = True
        zram.zram.algos = ["lzo", "lz4"]
        cs.snapshot = lambda *a, **k: zram
        return cs.build_plan(cs.build_parser().parse_args(list(argv)), True)

    def test_needs_install_boot(self):
        self.assertTrue(self.plan("--no-apply", "--setup-zram", "50%").errors)

    def test_only_installs_the_hook(self):
        p = self.plan("--install-boot", "--no-apply", "--setup-zram", "50%")
        self.assertEqual(p.errors, [])
        self.assertEqual(len(p.steps), 1)
        self.write(cs.STRAY_HOOK, "old\n")
        p.steps[0].run()
        self.assertTrue(os.path.exists(cs.BOOT_HOOK))
        self.assertFalse(os.path.exists(cs.STRAY_HOOK))

    def test_rejects_bad_values(self):
        for argv in (["--setup-zram", "abc"], ["--setup-zram", "900%"],
                     ["--setup-zram", "50%", "--zram-algo", "nope"], ["--setup-swap", "xyz"]):
            p = self.plan("--install-boot", "--no-apply", *argv)
            self.assertTrue(p.errors, argv)
            self.assertEqual(p.steps, [], argv)


if __name__ == "__main__":
    unittest.main()
