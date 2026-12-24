"""Testes do createswap: estado do boot, hook e --no-apply (sem root, sem tocar no sistema)."""
import importlib.machinery
import importlib.util
import os
import shlex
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
        self.saved = {n: getattr(cs, n) for n in ("BOOT_HOOK", "STRAY_HOOK", "BOOT_LOG", "BOOT_PENDING", "snapshot", "SYS", "PROC")}
        cs.BOOT_HOOK = os.path.join(adb, "service.d", "99-createswap.sh")
        cs.STRAY_HOOK = os.path.join(adb, "stray.sh")
        cs.BOOT_LOG = os.path.join(self.dir, "boot.log")
        cs.BOOT_PENDING = os.path.join(adb, "createswap.boot-pending")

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


class HookGuard(Base):
    def run_hook(self, cmd):
        fake = os.path.join(self.dir, "fakebin")
        os.makedirs(fake, exist_ok=True)
        self.write(os.path.join(fake, "getprop"), "#!/bin/sh\necho 1\n")
        os.chmod(os.path.join(fake, "getprop"), 0o755)
        lines = cs.render_hook(["--setup-zram", "50%"]).splitlines()
        lines = ["      " + cmd if " --boot " in line else line for line in lines]
        text = "\n".join(lines).replace("sleep 20", "sleep 0").replace("sleep 60", "sleep 0")
        text = text.replace("export PATH=", "export PATH=$PATH:")
        self.write(cs.BOOT_HOOK, text + "\n")
        env = dict(os.environ, PATH=fake + os.pathsep + os.environ["PATH"])
        subprocess.run(["sh", cs.BOOT_HOOK], env=env, capture_output=True, timeout=30, check=True)
        with open(cs.BOOT_LOG) as f:
            return f.read()

    def test_marker_exists_only_while_running(self):
        log = self.run_hook('[ -e %s ] && echo MARCADO' % shlex.quote(cs.BOOT_PENDING))
        self.assertIn("MARCADO", log)
        self.assertIn("(código 0)", log)
        self.assertFalse(os.path.exists(cs.BOOT_PENDING))

    def test_unfinished_run_turns_hook_off(self):
        self.write(cs.BOOT_PENDING, "")
        log = self.run_hook("echo RODOU")
        self.assertNotIn("RODOU", log)
        self.assertIn("ERRO:", log)
        self.assertTrue(os.path.exists(cs.BOOT_PENDING))
        os.utime(cs.BOOT_HOOK, (time.time() - 86400,) * 2)
        self.assertEqual(cs.read_boot_state(uptime=3600)[0], "error")


class Writeback(Base):
    disksize = 3 * 1024 * 1024 * 1024

    def detect(self, backing, thread=None):
        base = os.path.join(self.dir, "zram0")
        os.makedirs(base, exist_ok=True)
        cs.PROC = os.path.join(self.dir, "proc")
        os.makedirs(os.path.join(cs.PROC, "42"), exist_ok=True)
        self.write(os.path.join(cs.PROC, "42", "comm"), (thread or "sh") + "\n")
        if backing is not None:
            self.write(os.path.join(base, "backing_dev"), backing + "\n")
        return cs.zram_writeback(base)

    def test_detection(self):
        self.assertFalse(self.detect(None, "zram0_wbd"))
        self.assertFalse(self.detect("none"))
        self.assertTrue(self.detect("/dev/block/loop33"))
        self.assertTrue(self.detect("none", "zram0_wbd"))

    def plan(self, *argv, active=True, prio=-2, disksize=None):
        s = cs.Snapshot()
        s.mem = {"MemTotal": 2 * 1024 * 1024, "MemAvailable": 1024 * 1024}
        s.swappiness = 60
        z = s.zram
        z.present, z.writeback, z.dev = True, True, "/dev/block/zram0"
        z.disksize = self.disksize if disksize is None else disksize
        z.algo, z.algos = "lzo-rle", ["lzo-rle", "lz4"]
        if active:
            z.swap = cs.SwapDev(z.dev, z.disksize // 1024, 0, prio)
        cs.snapshot = lambda *a, **k: s
        return cs.build_plan(cs.build_parser().parse_args(list(argv)), True)

    def details(self, plan):
        return " | ".join(s.detail for s in plan.steps)

    def assert_no_reset(self, plan):
        text = self.details(plan)
        self.assertNotIn("reset", text)
        self.assertNotIn("mkswap", text)

    def test_resize_and_algo_are_refused(self):
        for argv in (["--setup-zram", "50%"], ["--setup-zram", "3G", "--zram-algo", "lz4"]):
            p = self.plan(*argv)
            self.assertTrue(p.errors, argv)
            self.assertIn("--setup-zram 3072", p.errors[0])
            self.assertEqual(p.steps, [], argv)

    def test_priority_only(self):
        for size in (self.disksize, self.disksize + 4096):
            p = self.plan("--setup-zram", "3G", disksize=size)
            self.assertEqual(p.errors, [])
            self.assertIn("-2 → 100", self.details(p))
            self.assert_no_reset(p)

    def test_inactive_is_only_swapped_on(self):
        p = self.plan("--setup-zram", "3G", active=False)
        self.assertEqual(p.errors, [])
        self.assertIn("swapon -p 100", self.details(p))
        self.assert_no_reset(p)

    def test_never_configured_is_refused(self):
        self.assertTrue(self.plan("--setup-zram", "3G", active=False, disksize=0).errors)

    def test_boot_keeps_going(self):
        p = self.plan("--setup-zram", "50%", "--boot")
        self.assertEqual(p.errors, [])
        self.assertTrue(p.warnings)
        self.assertIn("-2 → 100", self.details(p))
        self.assert_no_reset(p)

    def test_clear_does_not_reset(self):
        p = self.plan("--clear", "zram")
        self.assertIn("swapoff", self.details(p))
        self.assert_no_reset(p)

    def test_force(self):
        p = self.plan("--setup-zram", "1G", "--force-zram-reset")
        self.assertIn("reset", self.details(p))
        self.assertTrue(p.warnings)
        args = cs.build_parser().parse_args(["--setup-zram", "1G", "--force-zram-reset"])
        self.assertIn("--force-zram-reset", cs.boot_args_from(args))


if __name__ == "__main__":
    unittest.main()
