#!/usr/bin/env bash
# ===========================================================================
# gen_visual.sh — генерация сессий GTKWave (.gtkw) для тестбенчей DUT.
#
# Использование:
#   ./scripts/gen_visual.sh [all|rdrop_fsm|rdrop_reso_chain] [name]
#   ./scripts/gen_visual.sh [name_rdrop_fsm]
#
#   all               — перегенерировать сессии всех DUT (по умолчанию)
#   rdrop_fsm         — все сессии rdrop_fsm
#   rdrop_reso_chain  — все сессии rdrop_reso_chain (4 реальных примера)
#   <name>            — одна сессия выбранного DUT (короткое имя без префикса)
#
# Формат .gtkw (GTKWave 3.3.x):
#   * [dumpfile] "../../build/<name>.vcd"  (относительно visual/<dut>/)
#   * иерархия сигналов через "." (например tb_name.u_base.clk)
#   * векторы указываются с диапазоном [msb:lsb] (например state[2:0])
#   * формат трасс задаётся строками @<flags> перед сигналами
#   * сессии лежат в visual/<dut>/ и открываются через scripts/gtkwave.sh
#   * подсветка: входы — жёлтый, выходы — фиолетовый, clk/rst и внутренние —
#     по умолчанию
# ===========================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
VISUAL_DIR="${PROJECT_DIR}/visual"
VISUAL_FSM_DIR="${VISUAL_DIR}/rdrop_fsm"
VISUAL_CHAIN_DIR="${VISUAL_DIR}/rdrop_reso_chain"

# Цветовые индексы GTKWave для подсветки входов/выходов
COLOR_INPUT=3   # жёлтый
COLOR_OUTPUT=7  # фиолетовый

# ---------------------------------------------------------------------------
# rdrop_fsm
# ---------------------------------------------------------------------------

# Список тестбенчей: короткое имя -> полное имя модуля
declare -A TB_MAP=(
    ["qwen35_08b_1024"]="tb_rdrop_fsm_qwen35_08b_1024"
    ["qwen35_2b_2048"]="tb_rdrop_fsm_qwen35_2b_2048"
    ["qwen35_4b_2560"]="tb_rdrop_fsm_qwen35_4b_2560"
    ["qwen35_9b_4096"]="tb_rdrop_fsm_qwen35_9b_4096"
)

# Сигналы базового модуля (уровень u_base): имя, биты, формат, signed
# формат: 1=bin, 2=oct, 3=dec, 4=hex, 5=unsigned
declare -a SIGNALS_BASE=(
    "clk 1 1 0"
    "rst 1 1 0"
    "start 1 1 0"
    "busy 1 1 0"
    "done 1 1 0"
    "err_code 8 4 0"
    "bramL_re_b 1 1 0"
    "bramL_addr_b 10 3 0"
    "bramL_rdata_b 8 4 0"
)

# Сигналы DUT (уровень u_base/uut): имя, биты, формат, signed
declare -a SIGNALS_DUT=(
    "state 3 3 0"
    "bcnt 8 3 0"
    "rd_addr 10 3 0"
    "layers 8 3 0"
    "meta_len 8 3 0"
    "vals_len 8 3 0"
)

# ---------------------------------------------------------------------------
# rdrop_reso_chain (реальные примеры examples/)
# ---------------------------------------------------------------------------

declare -A CHAIN_TB_MAP=(
    ["qwen35_08b_1024"]="tb_rdrop_reso_chain_qwen35_08b_1024"
    ["qwen35_2b_2048"]="tb_rdrop_reso_chain_qwen35_2b_2048"
    ["qwen35_4b_2560"]="tb_rdrop_reso_chain_qwen35_4b_2560"
    ["qwen35_9b_4096"]="tb_rdrop_reso_chain_qwen35_9b_4096"
)

# Число активных слоёв для набора (определяет число входов reso_vaddN)
declare -A CHAIN_LAYERS=(
    ["qwen35_08b_1024"]=4
    ["qwen35_2b_2048"]=8
    ["qwen35_4b_2560"]=4
    ["qwen35_9b_4096"]=8
)

# Коды формата GTKWave (строка @<flags> в .gtkw)
fmt_to_flags() {
    local fmt="$1"
    local signed="${2:-0}"
    case "${fmt}" in
        1) echo 28 ;;  # binary
        2) echo 30 ;;  # octal
        3) if [ "${signed}" = "1" ]; then echo 420; else echo 24; fi ;;  # decimal / signed decimal
        4) echo 22 ;;  # hex
        5) echo 24 ;;  # unsigned decimal
        *) echo 24 ;;
    esac
}

generate_fsm_one() {
    local short="$1"
    local full="${TB_MAP[$short]}"
    local gtkw="${VISUAL_FSM_DIR}/${full}.gtkw"
    local vcd_rel="../../build/${full}.vcd"

    mkdir -p "${VISUAL_FSM_DIR}"

    {
        echo "[*]"
        echo "[*] GTKWave Analyzer v3.3.116 (w)1999-2023 BSI"
        echo "[*]"
        echo "[dumpfile] \"${vcd_rel}\""
        echo "[timestart] 0"
        echo "[size] 1200 800"
        echo "[pos] 100 100"
        echo "[sst_width] 250"
        echo "[signals_width] 150"
        echo "[sst_expanded] 1"
        echo "[sst_vpaned_height] 160"

        local last_flags=""

        # Сигналы базового модуля: <full>.u_base.<sig>
        for sig in "${SIGNALS_BASE[@]}"; do
            read -r path bits fmt signed <<< "${sig}"
            local flags
            flags="$(fmt_to_flags "${fmt}" "${signed}")"
            if [ "${flags}" != "${last_flags}" ]; then
                echo "@${flags}"
                last_flags="${flags}"
            fi
            local trace="${full}.u_base.${path}"
            if [ "${bits}" -gt 1 ]; then
                trace="${trace}[$((bits - 1)):0]"
            fi
            echo "${trace}"
        done

        # Сигналы DUT: <full>.u_base.uut.<sig>
        for sig in "${SIGNALS_DUT[@]}"; do
            read -r path bits fmt signed <<< "${sig}"
            local flags
            flags="$(fmt_to_flags "${fmt}" "${signed}")"
            if [ "${flags}" != "${last_flags}" ]; then
                echo "@${flags}"
                last_flags="${flags}"
            fi
            local trace="${full}.u_base.uut.${path}"
            if [ "${bits}" -gt 1 ]; then
                trace="${trace}[$((bits - 1)):0]"
            fi
            echo "${trace}"
        done

        echo "[pattern_trace] 1"
        echo "[pattern_trace] 0"
    } > "${gtkw}"

    echo "[gen_visual] Записан: ${gtkw}"
}

# ---------------------------------------------------------------------------
# Генерация одной трассы rdrop_reso_chain с учётом формата и цвета
# ---------------------------------------------------------------------------
LAST_FLAGS=""
TRACE_PREFIX=""

emit_chain_trace() {
    local path="$1"
    local bits="$2"
    local fmt="$3"
    local signed="$4"
    local color="$5"
    local flags
    local trace

    flags="$(fmt_to_flags "${fmt}" "${signed}")"
    if [ "${flags}" != "${LAST_FLAGS}" ]; then
        echo "@${flags}"
        LAST_FLAGS="${flags}"
    fi

    if [ "${color}" = "in" ]; then
        echo "[color] ${COLOR_INPUT}"
    elif [ "${color}" = "out" ]; then
        echo "[color] ${COLOR_OUTPUT}"
    fi

    trace="${TRACE_PREFIX}${path}"
    if [ "${bits}" -gt 1 ]; then
        trace="${trace}[$((bits - 1)):0]"
    fi
    echo "${trace}"
}

generate_chain_one() {
    local short="$1"
    local full="${CHAIN_TB_MAP[$short]}"
    local layers="${CHAIN_LAYERS[$short]}"
    local gtkw="${VISUAL_CHAIN_DIR}/${full}.gtkw"
    local vcd_rel="../../build/${full}.vcd"
    local i

    mkdir -p "${VISUAL_CHAIN_DIR}"

    {
        echo "[*]"
        echo "[*] GTKWave Analyzer v3.3.116 (w)1999-2023 BSI"
        echo "[*]"
        echo "[dumpfile] \"${vcd_rel}\""
        echo "[timestart] 0"
        echo "[size] 1200 800"
        echo "[pos] 100 100"
        echo "[sst_width] 250"
        echo "[signals_width] 150"
        echo "[sst_expanded] 1"
        echo "[sst_vpaned_height] 160"

        LAST_FLAGS=""
        TRACE_PREFIX="${full}.u_base."

        # Порядок §7: clk, rst, входы, выходы, затем внутренние сигналы

        # clk/rst — по умолчанию
        emit_chain_trace "clk" 1 1 0 def
        emit_chain_trace "rst" 1 1 0 def

        # Входы (жёлтый): reso_en, reso_byte, активные reso_vaddN
        emit_chain_trace "reso_en" 1 1 0 in
        emit_chain_trace "reso_byte" 8 4 0 in
        for ((i = 0; i < layers; i = i + 1)); do
            emit_chain_trace "reso_vadd${i}" 8 4 0 in
        done

        # Выход (фиолетовый)
        emit_chain_trace "reso_out" 8 4 0 out

        # Внутренние выходы стадий — цвет по умолчанию
        emit_chain_trace "uut.out_lay7" 8 4 0 def
        emit_chain_trace "uut.out_lay6" 8 4 0 def
        emit_chain_trace "uut.out_lay5" 8 4 0 def
        emit_chain_trace "uut.out_lay4" 8 4 0 def
        emit_chain_trace "uut.out_lay3" 8 4 0 def
        emit_chain_trace "uut.out_lay2" 8 4 0 def
        emit_chain_trace "uut.out_lay1" 8 4 0 def

        echo "[pattern_trace] 1"
        echo "[pattern_trace] 0"
    } > "${gtkw}"

    echo "[gen_visual] Записан: ${gtkw}"
}

generate_fsm_all() {
    for short in "${!TB_MAP[@]}"; do
        generate_fsm_one "${short}"
    done
}

generate_chain_all() {
    for short in "${!CHAIN_TB_MAP[@]}"; do
        generate_chain_one "${short}"
    done
}

usage() {
    echo "Использование: $0 [all|rdrop_fsm|rdrop_reso_chain] [name]"
    echo "  all               — все DUT"
    echo "  rdrop_fsm         — все сессии rdrop_fsm"
    echo "  rdrop_reso_chain  — все сессии rdrop_reso_chain"
    echo "  <name>            — одна сессия выбранного DUT"
}

cmd="${1:-all}"
sub="${2:-}"
case "${cmd}" in
    help|--help|-h)
        usage
        ;;
    all)
        if [ -n "${sub}" ]; then
            echo "[gen_visual] Для all имя сессии не задаётся: ${sub}"
            usage
            exit 1
        fi
        generate_fsm_all
        generate_chain_all
        ;;
    rdrop_fsm)
        if [ -n "${sub}" ]; then
            if [ -z "${TB_MAP[$sub]+x}" ]; then
                echo "[gen_visual] Неизвестное имя rdrop_fsm: ${sub}"
                echo "Доступные: ${!TB_MAP[*]}"
                exit 1
            fi
            generate_fsm_one "${sub}"
        else
            generate_fsm_all
        fi
        ;;
    rdrop_reso_chain)
        if [ -n "${sub}" ]; then
            if [ -z "${CHAIN_TB_MAP[$sub]+x}" ]; then
                echo "[gen_visual] Неизвестное имя rdrop_reso_chain: ${sub}"
                echo "Доступные: ${!CHAIN_TB_MAP[*]}"
                exit 1
            fi
            generate_chain_one "${sub}"
        else
            generate_chain_all
        fi
        ;;
    *)
        if [ -n "${sub}" ]; then
            echo "[gen_visual] Неизвестный DUT: ${cmd}"
            usage
            exit 1
        fi
        # Обратная совместимость: короткое имя rdrop_fsm без DUT
        if [ -n "${TB_MAP[$cmd]+x}" ]; then
            generate_fsm_one "${cmd}"
        else
            echo "[gen_visual] Неизвестное имя: ${cmd}"
            echo "DUT: all, rdrop_fsm, rdrop_reso_chain"
            echo "Имена rdrop_fsm: ${!TB_MAP[*]}"
            exit 1
        fi
        ;;
esac
