#!/usr/bin/env bash
# ===========================================================================
# gtkwave.sh — открытие сохранённой сессии GTKWave visual/<dut>/<name>.gtkw
#
# Использование: ./scripts/gtkwave.sh <name>
#   <name> — полное имя тестбенча (tb_...), например:
#            tb_rdrop_fsm_qwen35_08b_1024
#            tb_rdrop_meta_idxs
#            или однозначное короткое имя (например qwen35_2b_2048).
# ===========================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
VISUAL_DIR="${PROJECT_DIR}/visual"

name="${1:-}"
if [ -z "${name}" ]; then
    echo "Использование: $0 <name>"
    echo "  Например: $0 tb_rdrop_fsm_qwen35_08b_1024"
    echo "            $0 tb_rdrop_meta_idxs"
    exit 1
fi

if [[ "${name}" == *.gtkw ]]; then
    name="${name%.gtkw}"
fi

mapfile -t matches < <(find "${VISUAL_DIR}" -type f -name "${name}.gtkw" | sort)

# Поддержка коротких имён без префикса tb_<dut>_
if [ "${#matches[@]}" -eq 0 ] && [[ "${name}" != tb_* ]]; then
    mapfile -t matches < <(find "${VISUAL_DIR}" -type f -name "tb_*_${name}.gtkw" | sort)
fi

if [ "${#matches[@]}" -eq 0 ]; then
    echo "[gtkwave] Сессия не найдена: ${name}"
    echo "[gtkwave] Доступные сессии:"
    while IFS= read -r f; do
        echo "  ${f#${VISUAL_DIR}/}"
    done < <(find "${VISUAL_DIR}" -type f -name '*.gtkw' | sort)
    exit 1
fi

if [ "${#matches[@]}" -gt 1 ]; then
    echo "[gtkwave] Неоднозначное имя сессии: ${name}"
    for f in "${matches[@]}"; do
        echo "  ${f#${VISUAL_DIR}/}"
    done
    echo "[gtkwave] Укажите полное имя тестбенча."
    exit 1
fi

gtkw="${matches[0]}"
gtkw_dir="$(dirname "${gtkw}")"
session="$(basename "${gtkw}")"
base="${session%.gtkw}"
dut="$(basename "${gtkw_dir}")"
vcd="${PROJECT_DIR}/build/${base}.vcd"

if [ ! -f "${vcd}" ]; then
    echo "[gtkwave] VCD файл не найден: ${vcd}"
    echo "[gtkwave] Сначала запустите симуляцию: ./scripts/${dut}/run_test_${base}.sh sim"
    exit 1
fi

cd "${gtkw_dir}"

echo "[gtkwave] Открытие сессии: ${gtkw}"
if command -v gtkwave >/dev/null 2>&1; then
    gtkwave "${session}" &
else
    echo "[gtkwave] gtkwave не установлен. Сессия: ${gtkw}; VCD: ${vcd}"
fi
