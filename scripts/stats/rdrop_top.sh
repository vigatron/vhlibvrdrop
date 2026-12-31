#!/usr/bin/env bash
# ===========================================================================
# rdrop_top.sh — статистика ресурсов и задержек DUT rdrop_top для XC6SLX9-2.
#
# Использование:
#   ./scripts/stats/rdrop_top.sh [run|clean|help]
#
#   run   — Yosys synth_xilinx (-family xc6s), штатный STA, STA с timing-
#           моделью XC6SLX9-2 (-2) по DS162 и разбор критических путей.
#   clean — удалить артефакты в build/stats/rdrop_top_xc6s и logs/.
#   help  — эта справка.
#
# Артефакты:
#   build/stats/rdrop_top_xc6s/yosys_synth_iopad.log
#   build/stats/rdrop_top_xc6s/yosys_synth_noiopad.log
#   build/stats/rdrop_top_xc6s/yosys_sta_raw.log
#   build/stats/rdrop_top_xc6s/yosys_sta_ds162.log
#   build/stats/rdrop_top_xc6s/rdrop_top_xc6s.json
#   build/stats/rdrop_top_xc6s/rdrop_top_xc6s.v
#   build/stats/rdrop_top_xc6s/sta_analyze.txt
#   logs/rdrop_top_stats.log
# ===========================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

OUT_REL="build/stats/rdrop_top_xc6s"
LOG_REL="logs/rdrop_top_stats.log"
SRC_REL="src/bram/dport_ram_1024x8.v src/rdrop_meta_idxs/rdrop_meta_idxs.v src/rdrop_meta_tbl/rdrop_meta_tbl.v src/rdrop_layer_ptr/rdrop_layer_ptr.v src/rdrop_dval/rdrop_dval.v src/rdrop_reso/rdrop_reso.v src/rdrop_reso_chain/rdrop_reso_chain.v src/rdrop_fsm/rdrop_fsm.v src/rdrop_top/rdrop_top.v"
TIMING_REL="scripts/stats/xc6s_timing_cells.v"
ANALYZE_REL="scripts/stats/sta_analyze.py"

cd "${PROJECT_DIR}"

usage() {
    echo "Использование: $0 [run|clean|help]"
    echo "  run   — синтез Yosys, STA и отчёт для rdrop_top (XC6SLX9-2)"
    echo "  clean — удалить артефакты статистики"
    echo "  help  — эта справка"
}

run_yosys() {
    local log="$1"
    local script="$2"
    if ! yosys -l "${log}" -p "${script}" > /dev/null 2>&1; then
        echo "[stats] ОШИБКА Yosys, см. ${log}" >&2
        tail -n 30 "${log}" >&2 || true
        exit 1
    fi
}

run_stats() {
    command -v yosys >/dev/null 2>&1 || {
        echo "[stats] ОШИБКА: yosys не найден"
        exit 1
    }
    command -v python3 >/dev/null 2>&1 || {
        echo "[stats] ОШИБКА: python3 не найден"
        exit 1
    }

    mkdir -p "${OUT_REL}" "$(dirname "${LOG_REL}")"
    exec > >(tee "${LOG_REL}") 2>&1

    echo "[stats] DUT: rdrop_top (${SRC_REL})"
    echo "[stats] Цель: XC6SLX9-2, Yosys synth_xilinx -family xc6s"
    echo

    echo "[stats] 1/5 Синтез Yosys (с I/O pad)..."
    run_yosys "${OUT_REL}/yosys_synth_iopad.log" \
        "read_verilog ${SRC_REL}; synth_xilinx -family xc6s -top rdrop_top; flatten; stat -tech xilinx"

    echo "[stats] 2/5 Синтез Yosys (ядро, без I/O pad) + JSON/Verilog..."
    run_yosys "${OUT_REL}/yosys_synth_noiopad.log" \
        "read_verilog ${SRC_REL}; synth_xilinx -family xc6s -top rdrop_top -noiopad; flatten; stat -tech xilinx; write_json ${OUT_REL}/rdrop_top_xc6s.json; write_verilog -noattr ${OUT_REL}/rdrop_top_xc6s.v"

    echo "[stats] 3/5 Штатный Yosys STA (для сравнения)..."
    run_yosys "${OUT_REL}/yosys_sta_raw.log" \
        "read_verilog ${SRC_REL}; synth_xilinx -family xc6s -top rdrop_top -noiopad; flatten; sta"

    echo "[stats] 4/5 Yosys STA с timing-моделью XC6SLX9-2 (-2, DS162)..."
    run_yosys "${OUT_REL}/yosys_sta_ds162.log" \
        "read_verilog ${SRC_REL}; synth_xilinx -family xc6s -top rdrop_top -noiopad; flatten; read_verilog -lib -specify -overwrite ${TIMING_REL}; connect -set rst 1'b0; connect -set clear 1'b0; connect -set bsize 4'd7; connect -set datatbl 8'd0; connect -set datatblen 1'b0; connect -set data 8'd0; connect -set dataen 1'b0; sta"

    echo "[stats] 5/5 Разбор критических путей..."
    python3 "${ANALYZE_REL}" "${OUT_REL}/rdrop_top_xc6s.json" rdrop_top \
        | tee "${OUT_REL}/sta_analyze.txt"

    echo
    echo "[stats] Готово."
    echo "[stats] Ресурсы (ядро): ${OUT_REL}/yosys_synth_noiopad.log"
    echo "[stats] Ресурсы (с I/O): ${OUT_REL}/yosys_synth_iopad.log"
    echo "[stats] STA DS162: ${OUT_REL}/yosys_sta_ds162.log"
    echo "[stats] Отчёт STA: ${OUT_REL}/sta_analyze.txt"
    echo "[stats] Лог запуска: ${LOG_REL}"
}

clean_stats() {
    rm -rf "${OUT_REL}"
    rm -f "${LOG_REL}"
    echo "[stats] Очищено: ${OUT_REL}, ${LOG_REL}"
}

cmd="${1:-run}"
case "${cmd}" in
    run) run_stats ;;
    clean) clean_stats ;;
    help|--help|-h) usage ;;
    *)
        echo "[stats] Неизвестная команда: ${cmd}"
        usage
        exit 1
        ;;
esac
