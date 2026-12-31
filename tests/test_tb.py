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
    scripts = list(ROOT.glob("scripts/*/run_test_*.sh"))
    scripts += list(ROOT.glob("scripts/*/run_test.sh"))
    return sorted({path for path in scripts if path.is_file()})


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


def discover_example_dirs() -> list[Path]:
    return sorted(
        path
        for path in (ROOT / "examples").glob("*/rdrop")
        if path.is_dir()
    )


def discover_rdrop_top_wrappers() -> list[Path]:
    excluded = {"tb_rdrop_top_base.sv", "tb_rdrop_top_block_handshake.sv"}
    return sorted(
        path
        for path in (ROOT / "tests" / "rdrop_top").glob("tb_rdrop_top_*.sv")
        if path.name not in excluded
    )


class TestTestbenches(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        prepare_hex_fixtures()
        cls.scripts = discover_tb_scripts()

    def test_tb_scripts_found(self) -> None:
        self.assertTrue(
            self.scripts, "Не найдены скрипты scripts/*/run_test_*.sh"
        )

    def test_rdrop_top_examples_covered(self) -> None:
        """Каждый examples/*/rdrop должен иметь полноценный rdrop_top-тест."""
        examples = discover_example_dirs()
        self.assertTrue(examples, "Не найдены каталоги examples/*/rdrop")
        wrappers = discover_rdrop_top_wrappers()
        runner_path = ROOT / "scripts" / "rdrop_top" / "run_test.sh"
        runner_text = runner_path.read_text(encoding="utf-8")
        problems: list[str] = []

        for example in examples:
            required = ("rdrp_tbl.bin", "rdrp_out.bin", "rdrp_src.bin")
            missing_files = [name for name in required if not (example / name).is_file()]
            if missing_files:
                problems.append(
                    f"{example.relative_to(ROOT)}: нет файлов {', '.join(missing_files)}"
                )
                continue

            rel_tbl = (example / "rdrp_tbl.bin").relative_to(ROOT).as_posix()
            rel_out = (example / "rdrp_out.bin").relative_to(ROOT).as_posix()
            rel_src = (example / "rdrp_src.bin").relative_to(ROOT).as_posix()
            matching = []
            for wrapper in wrappers:
                text = wrapper.read_text(encoding="utf-8")
                if rel_tbl in text and rel_out in text and rel_src in text:
                    matching.append(wrapper)

            if not matching:
                problems.append(
                    f"{example.relative_to(ROOT)}: нет тестбенча rdrop_top"
                )
                continue
            if not any(wrapper.stem in runner_text for wrapper in matching):
                problems.append(
                    f"{example.relative_to(ROOT)}: тестбенч "
                    f"{matching[0].stem} не указан в {runner_path.relative_to(ROOT)}"
                )

        self.assertFalse(
            problems,
            "Не покрыты example-тестами rdrop_top:\n" + "\n".join(problems),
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
