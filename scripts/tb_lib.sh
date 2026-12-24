#!/usr/bin/env bash
# ===========================================================================
# tb_lib.sh — общая библиотека сборки и запуска тестбенчей.
#
# Использование (в scripts/<dut>/run_test_XXX.sh):
#   DUT=rdrop_fsm
#   NAME=module_name
#   GTKW_NAME=tb_name
#   SRC=(src/dep1.v src/dep2.v ...)
#   TB=tests/<dut>/tb_name.sv
#   RESULT_MODE=passed
#   source scripts/tb_lib.sh
#   tb_main "$@"
#
# Запуск: ./scripts/<dut>/run_test_XXX.sh [sim|wave|clean]
# ===========================================================================

set -euo pipefail

# --- Переменные по умолчанию (переопределяются в run_test_XXX.sh) ---
if [ -z "${DUT:-}" ]; then
    DUT=""
fi
: "${NAME:=tb}"
: "${GTKW_NAME:=${NAME}}"
if [ -z "${SRC+x}" ]; then
    SRC=()
fi
if [ -z "${TB:-}" ]; then
    if [ -n "${DUT}" ]; then
        TB="tests/${DUT}/${NAME}.sv"
    else
        TB="tests/${NAME}.sv"
    fi
fi
: "${RESULT_MODE:=passed}"
: "${BUILD_DIR:=build}"
: "${VCD_FILE:=${BUILD_DIR}/${GTKW_NAME}.vcd}"

TB_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${PROJECT_DIR:-}" ]; then
    PROJECT_DIR="$(cd "${TB_LIB_DIR}/.." && pwd)"
fi

tb_main() {
    local cmd="${1:-sim}"
    case "$cmd" in
        sim)   tb_sim   ;;
        wave)  tb_wave  ;;
        clean) tb_clean ;;
        help|--help|-h) tb_help ;;
        *)     echo "Неизвестная команда: $cmd"; tb_help; exit 1 ;;
    esac
}

tb_sim() {
    echo "[tb_lib] Сборка тестбенча: ${NAME}"
    echo "[tb_lib] DUT: ${DUT:-<не задан>}"
    echo "[tb_lib] SRC: ${SRC[*]}"
    echo "[tb_lib] TB : ${TB}"

    mkdir -p "${BUILD_DIR}"

    local vvp="${BUILD_DIR}/${NAME}.vvp"

    # Компиляция (SystemVerilog-2012)
    iverilog -g2012 -o "${vvp}" ${SRC[@]} "${TB}" 2>&1 || {
        echo "[tb_lib] ОШИБКА компиляции!"
        exit 1
    }

    echo "[tb_lib] Запуск симуляции: ${vvp}"
    vvp "${vvp}" 2>&1 || {
        echo "[tb_lib] ОШИБКА симуляции!"
        exit 1
    }

    echo "[tb_lib] Готово."
}

tb_wave() {
    local run_script="./scripts/${DUT:+${DUT}/}run_test_${NAME}.sh"

    if [ ! -f "${VCD_FILE}" ]; then
        echo "[tb_lib] VCD файл не найден: ${VCD_FILE}"
        echo "[tb_lib] Сначала выполните: ${run_script} sim"
        exit 1
    fi

    local session="${PROJECT_DIR}/visual/${DUT}/${NAME}.gtkw"
    if [ -n "${DUT}" ] && [ -f "${session}" ]; then
        if command -v gtkwave >/dev/null 2>&1; then
            echo "[tb_lib] Открытие сессии gtkwave: visual/${DUT}/${NAME}.gtkw"
            "${PROJECT_DIR}/scripts/gtkwave.sh" "${NAME}"
        else
            echo "[tb_lib] gtkwave не установлен. Сессия: ${session}"
            echo "[tb_lib] VCD: ${VCD_FILE}"
        fi
        return
    fi

    if command -v gtkwave >/dev/null 2>&1; then
        echo "[tb_lib] Открытие gtkwave: ${VCD_FILE}"
        gtkwave "${VCD_FILE}" &
    else
        echo "[tb_lib] gtkwave не установлен. VCD: ${VCD_FILE}"
    fi
}

tb_clean() {
    echo "[tb_lib] Очистка: ${BUILD_DIR}/${NAME}.*"
    rm -f "${BUILD_DIR}/${NAME}.vvp" "${BUILD_DIR}/${NAME}.vcd"
    echo "[tb_lib] Готово."
}

tb_help() {
    echo "Использование: $0 [sim|wave|clean|help]"
    echo "  sim   — скомпилировать и запустить симуляцию"
    echo "  wave  — открыть сессию/VCD в gtkwave"
    echo "  clean — удалить артефакты сборки"
    echo "  help  — эта справка"
}
