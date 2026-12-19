import tempfile
import unittest
from pathlib import Path

import server


class ValidationTests(unittest.TestCase):
    def test_only_github_https_urls_are_accepted(self):
        self.assertEqual(server.valid_repo_url("https://github.com/owner/project"), ("owner", "project"))
        self.assertEqual(server.valid_repo_url("https://github.com/owner/project.git"), ("owner", "project"))
        self.assertIsNone(server.valid_repo_url("http://github.com/owner/project"))
        self.assertIsNone(server.valid_repo_url("https://user:pass@github.com/owner/project"))
        self.assertIsNone(server.valid_repo_url("https://example.com/owner/project"))

    def test_git_ref_rejects_shell_metacharacters(self):
        self.assertEqual(server.valid_ref("release/v1.0"), "release/v1.0")
        with self.assertRaises(ValueError):
            server.valid_ref("main; id")
        with self.assertRaises(ValueError):
            server.valid_ref("../main")

    def test_entrypoint_must_be_relative_and_confined(self):
        self.assertEqual(server.safe_relative_path("bin/my-app"), "bin/my-app")
        for value in ("../escape", "/bin/sh", "bin/../../etc/passwd", "bin/my app"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                server.safe_relative_path(value)

    def test_build_systems_are_detected_without_running_project_code(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "CMakeLists.txt").write_text("project(test)")
            (root / "Cargo.toml").write_text("[package]")
            (root / "Cargo.lock").write_text("")
            (root / "vendor").mkdir()
            (root / ".cargo").mkdir()
            (root / ".cargo" / "config.toml").write_text('[source.crates-io]\\nreplace-with = "vendored-sources"')
            self.assertEqual(server.detect_build_system(root), ["cmake", "cargo"])

    def test_go_requires_vendored_modules(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "go.mod").write_text("module example.test/app")
            (root / "go.sum").write_text("")
            self.assertEqual(server.detect_build_system(root), [])
            (root / "vendor").mkdir()
            self.assertEqual(server.detect_build_system(root), ["go"])

    def test_local_stats_have_expected_fields(self):
        stats = server.get_sys_stats()
        self.assertTrue({"cpu", "ram", "disk", "temp", "audio", "wifi"}.issubset(stats))
        self.assertTrue({"vol", "muted"}.issubset(stats["audio"]))
        self.assertTrue({"ssid", "signal"}.issubset(stats["wifi"]))

    def test_output_rejects_symlinks_and_setuid(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "bin").mkdir()
            binary = root / "bin" / "app"
            binary.write_bytes(b"\x7fELF" + b"\0" * 8)
            binary.chmod(0o755)
            size, executables = server.inspect_output(root)
            self.assertEqual(executables, ["bin/app"])
            binary.chmod(0o4755)
            with self.assertRaises(RuntimeError):
                server.inspect_output(root)
            binary.chmod(0o755)
            (root / "escape").symlink_to("/etc/passwd")
            with self.assertRaises(RuntimeError):
                server.inspect_output(root)


if __name__ == "__main__":
    unittest.main()
