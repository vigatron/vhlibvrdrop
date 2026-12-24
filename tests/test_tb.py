#!/usr/bin/env python3
"""Прогон всех тестбенчей через scripts/*/run_test_*.sh sim.

Запуск:
    python3 tests/test_tb.py -v
"""

from __future__ import annotations

import os
import signal
import subprocess
import sys
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TB_TIMEOUT = int(os.environ.get("TB_TIMEOUT", "180"))

HEX_FIXTURES = {
    "tmp/qwen35_08b_1024_rdrp_tbl.hex": "examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_tbl.bin",
    "tmp/qwen35_2b_2048_rdrp_tbl.hex": "examples/qwen3.5-2b-vec-2048/rdrop/rdrp_tbl.bin",
    "tmp/qwen35_4b_2560_rdrp_tbl.hex": "examples/qwen3.5-4b-vec-2560/rdrop/rdrp_tbl.bin",
    "tmp/qwen35_9b_4096_rdrp_tbl.hex": "examples/qwen3.5-9b-vec-4096/rdrop/rdrp_tbl.bin",
    "tmp/rdrp_tbl_08b.hex": "examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_tbl.bin",
}


def discover_tb_scripts() -> list[Path]:
    return sorted(
        path
        for path in ROOT.glob("scripts/*/run_test_*.sh")
        if path.is_file()
    )


def prepare_hex_fixtures() -> None:
    (ROOT / "tmp").mkdir(parents=True, exist_ok=True)
    for dst_rel, src_rel in HEX_FIXTURES.items():
        if not (ROOT / src_rel).is_file():
            raise RuntimeError(f"Не найден исходный файл примера: {src_rel}")
        proc = subprocess.run(
            [sys.executable, "scripts/bin2hex.py", src_rel, dst_rel],
            cwd=ROOT,
            capture_output=True,
            text=True,
            timeout=60,
        )
        if proc.returncode != 0:
            details = "\n".join(
                part
                for part in (proc.stdout.strip(), proc.stderr.strip())
                if part
            )
            raise RuntimeError(
                f"Не удалось создать {dst_rel} из {src_rel}:\n{details}"
            )
        if not (ROOT / dst_rel).is_file():
            raise RuntimeError(f"Файл {dst_rel} не создан")


def run_tb_script(script: Path) -> tuple[int | None, str, float]:
    script_rel = script.relative_to(ROOT)
    started = time.monotonic()
    proc = subprocess.Popen(
        ["bash", str(script_rel), "sim"],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        start_new_session=True,
    )
    try:
        output, _ = proc.communicate(timeout=TB_TIMEOUT)
        returncode: int | None = proc.returncode
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        output, _ = proc.communicate()
        output = (output or "") + f"\n[test_tb] ТАЙМАУТ: превышено {TB_TIMEOUT} с"
        returncode = None
    elapsed = time.monotonic() - started
    return returncode, output or "", elapsed


def check_tb_result(returncode: int | None, output: str) -> list[str]:
    problems: list[str] = []
    if returncode is None:
        problems.append("таймаут")
    elif returncode != 0:
        problems.append(f"код возврата {returncode}")
    if "[FAIL]" in output:
        problems.append("в выводе есть [FAIL]")
    if "[ERROR]" in output:
        problems.append("в выводе есть [ERROR]")
    if "[PASS]" not in output:
        problems.append("в выводе нет [PASS]")
    return problems


class TestTestbenches(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        prepare_hex_fixtures()
        cls.scripts = discover_tb_scripts()

    def test_tb_scripts_found(self) -> None:
        self.assertTrue(
            self.scripts, "Не найдены скрипты scripts/*/run_test_*.sh"
        )

    def test_run_all_testbenches(self) -> None:
        self.assertTrue(
            self.scripts, "Не найдены скрипты scripts/*/run_test_*.sh"
        )
        for script in self.scripts:
            tb_name = f"{script.parent.name}/{script.stem}"
            with self.subTest(tb=tb_name):
                returncode, output, elapsed = run_tb_script(script)
                problems = check_tb_result(returncode, output)
                status = "FAIL" if problems else "PASS"
                print(
                    f"[test_tb] {status} {tb_name} ({elapsed:.2f} с)",
                    flush=True,
                )
                if problems:
                    self.fail(
                        f"{tb_name}: {', '.join(problems)}\n"
                        f"--- вывод {tb_name} ---\n{output}"
                    )


if __name__ == "__main__":
    unittest.main()
