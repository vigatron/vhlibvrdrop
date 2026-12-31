#!/usr/bin/env python3
# ===========================================================================
# bin2hex.py — конвертация бинарного файла (.bin) в текстовый список байт (.hex)
# для использования в тестбенчах через $readmemh.
#
# Выход: по одному байту на строку, два шестнадцатеричных символа (например "04").
# ===========================================================================

import sys
from pathlib import Path


def bin2hex(bin_path: Path, hex_path: Path) -> int:
    data = bin_path.read_bytes()
    lines = [f"{b:02x}" for b in data]
    hex_path.write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"[bin2hex] {bin_path} ({len(data)} байт) -> {hex_path}")
    return len(data)


def main():
    if len(sys.argv) != 3:
        print("Использование: python3 scripts/bin2hex.py <вход.bin> <выход.hex>")
        sys.exit(1)
    bin_path = Path(sys.argv[1])
    hex_path = Path(sys.argv[2])
    if not bin_path.is_file():
        print(f"[bin2hex] ОШИБКА: входной файл не найден: {bin_path}")
        sys.exit(1)
    n = bin2hex(bin_path, hex_path)
    print(f"[bin2hex] Готово: {n} байт")


if __name__ == "__main__":
    main()
