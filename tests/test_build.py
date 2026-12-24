#!/usr/bin/env python3
"""Сборка всех DUT в стандарте Verilog-2005 (iverilog -g2005).

Запуск:
    python3 tests/test_build.py -v
"""

from __future__ import annotations

import re
import shutil
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD_DIR = ROOT / "build" / "test_build"
MODULE_RE = re.compile(r"^\s*module\s+([A-Za-z_][A-Za-z0-9_]*)\b")
TIMEOUT = 60


def find_src_files() -> list[Path]:
    return sorted((ROOT / "src").rglob("*.v"))


def find_dut_modules(src_files: list[Path]) -> list[str]:
    modules: set[str] = set()
    for path in src_files:
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            match = MODULE_RE.match(line)
            if match:
                modules.add(match.group(1))
    return sorted(modules)


class TestBuildDuts(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.src_files = find_src_files()
        cls.modules = find_dut_modules(cls.src_files)

    def test_duts_found(self) -> None:
        self.assertTrue(self.src_files, "В src/ не найдены Verilog-файлы")
        self.assertTrue(self.modules, "В src/ не найдены модули DUT")

    def test_build_all_duts(self) -> None:
        self.assertTrue(shutil.which("iverilog"), "iverilog не найден в PATH")
        self.assertTrue(self.src_files, "В src/ не найдены Verilog-файлы")
        self.assertTrue(self.modules, "В src/ не найдены модули DUT")

        BUILD_DIR.mkdir(parents=True, exist_ok=True)
        src_args = [str(path.relative_to(ROOT)) for path in self.src_files]

        for top in self.modules:
            with self.subTest(dut=top):
                out = BUILD_DIR / f"{top}.vvp"
                cmd = [
                    "iverilog",
                    "-g2005",
                    "-Wall",
                    "-s",
                    top,
                    "-o",
                    str(out.relative_to(ROOT)),
                    *src_args,
                ]
                try:
                    proc = subprocess.run(
                        cmd,
                        cwd=ROOT,
                        capture_output=True,
                        text=True,
                        timeout=TIMEOUT,
                    )
                except subprocess.TimeoutExpired:
                    self.fail(
                        f"{top}: таймаут сборки {TIMEOUT} с\n"
                        f"команда: {' '.join(cmd)}"
                    )

                if proc.returncode != 0:
                    details = "\n".join(
                        part
                        for part in (proc.stdout.strip(), proc.stderr.strip())
                        if part
                    )
                    self.fail(
                        f"{top}: сборка завершилась с кодом {proc.returncode}\n"
                        f"команда: {' '.join(cmd)}\n{details}"
                    )


if __name__ == "__main__":
    unittest.main()
