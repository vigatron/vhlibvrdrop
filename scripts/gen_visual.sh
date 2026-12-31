#!/usr/bin/env bash
# ===========================================================================
# gen_visual.sh — генерация сессий GTKWave (.gtkw) для тестбенчей DUT.
#
# Использование:
#   ./scripts/gen_visual.sh [all|rdrop_fsm|rdrop_reso_chain|rdrop_top] [name]
#   ./scripts/gen_visual.sh [name_rdrop_fsm]
#
#   all               — перегенерировать сессии всех DUT (по умолчанию)
#   rdrop_fsm         — все сессии rdrop_fsm
#   rdrop_reso_chain  — все сессии rdrop_reso_chain (4 реальных примера)
#   rdrop_top         — все сессии rdrop_top (4 примера + block_handshake)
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
VISUAL_TOP_DIR="${VISUAL_DIR}/rdrop_top"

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

# Цветовые константы для FSM
FSM_COLOR_INPUT=3    # жёлтый — входы
FSM_COLOR_OUTPUT=7   # фиолетовый — выходы
FSM_COLOR_DEF=0      # по умолчанию — clk, rst, внутренние

# emit_fsm_trace: вывод трассы с цветом и форматом
# $1=path, $2=bits, $3=fmt, $4=signed, $5=color (in|out|def)
# Использует глобальные LAST_FLAGS, TRACE_PREFIX
emit_fsm_trace() {
    local path="$1"
    local bits="$2"
    local fmt="$3"
    local signed="$4"
    local color="$5"
    local flags trace

    flags="$(fmt_to_flags "${fmt}" "${signed}")"
    if [ "${flags}" != "${LAST_FLAGS}" ]; then
        echo "@${flags}"
        LAST_FLAGS="${flags}"
    fi

    case "${color}" in
        in)  echo "[color] ${FSM_COLOR_INPUT}" ;;
        out) echo "[color] ${FSM_COLOR_OUTPUT}" ;;
        *)   echo "[color] ${FSM_COLOR_DEF}" ;;
    esac

    trace="${TRACE_PREFIX}${path}"
    if [ "${bits}" -gt 1 ]; then
        trace="${trace}[$((bits - 1)):0]"
    fi
    echo "${trace}"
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

        LAST_FLAGS=""
        TRACE_PREFIX="${full}.u_base."

        # §7 Порядок: clk, rst, входы, выходы, внутренние

        # clk/rst — по умолчанию
        emit_fsm_trace "clk" 1 1 0 def
        emit_fsm_trace "rst" 1 1 0 def

        # ВХОДЫ (жёлтый) — сигналы, подаваемые TB в u_base
        emit_fsm_trace "start" 1 1 0 in
        emit_fsm_trace "nxt" 1 1 0 in
        emit_fsm_trace "bramL_rdata_b" 8 4 0 in  # 8 бит → hex

        # ВЫХОДЫ (фиолетовый) — сигналы, выдаваемые u_base
        emit_fsm_trace "busy" 1 1 0 out
        emit_fsm_trace "done" 1 1 0 out
        emit_fsm_trace "err_code" 8 4 0 out      # 8 бит → hex
        emit_fsm_trace "blocknr" 8 4 0 out       # 8 бит → hex
        emit_fsm_trace "bramL_we_a" 1 1 0 out
        emit_fsm_trace "bramL_addr_a" 10 4 0 out # 10 бит → hex
        emit_fsm_trace "bramL_wdata_a" 8 4 0 out # 8 бит → hex
        emit_fsm_trace "bramL_re_b" 1 1 0 out
        emit_fsm_trace "bramL_addr_b" 10 4 0 out # 10 бит → hex
        emit_fsm_trace "valwr" 1 1 0 out
        emit_fsm_trace "layn" 3 4 0 out          # 3 бит → hex
        emit_fsm_trace "val" 8 4 0 out           # 8 бит → hex

        # ВНУТРЕННИЕ сигналы DUT (u_base.uut) — по умолчанию
        TRACE_PREFIX="${full}.u_base.uut."
        emit_fsm_trace "state" 4 4 0 def         # 4 бит → hex
        emit_fsm_trace "sub_state" 3 4 0 def     # 3 бит → hex
        emit_fsm_trace "discovery_mode" 1 1 0 def
        emit_fsm_trace "rd_addr" 11 4 0 def      # 11 бит → hex
        emit_fsm_trace "bcnt" 9 4 0 def          # 9 бит → hex
        emit_fsm_trace "layers" 8 4 0 def        # 8 бит → hex
        emit_fsm_trace "layer_idx" 8 4 0 def     # 8 бит → hex
        emit_fsm_trace "meta_len" 8 4 0 def      # 8 бит → hex
        emit_fsm_trace "vals_len" 9 4 0 def      # 9 бит → hex
        emit_fsm_trace "popcnt_acc" 9 4 0 def    # 9 бит → hex
        emit_fsm_trace "premeta_reg" 32 4 0 def  # 32 бит → hex
        emit_fsm_trace "premeta_byte_cnt" 2 4 0 def # 2 бит → hex
        emit_fsm_trace "block_start_addr" 11 4 0 def # 11 бит → hex
        emit_fsm_trace "re_b_d" 1 1 0 def
        emit_fsm_trace "read_req" 1 1 0 def
        emit_fsm_trace "addr_overflow" 1 1 0 def
        emit_fsm_trace "in_read_vals" 1 1 0 def
        emit_fsm_trace "layer_ptr_inaddr" 10 4 0 def # 10 бит → hex
        emit_fsm_trace "meta_wr_d" 1 1 0 def
        emit_fsm_trace "meta_idx_d" 8 4 0 def    # 8 бит → hex

        # layer_ptr массивы (8 слоёв × 3 адреса)
        local li
        for ((li = 0; li < 8; li = li + 1)); do
            emit_fsm_trace "layer_ptr_addr_pre_${li}" 10 4 0 def
            emit_fsm_trace "layer_ptr_addr_meta_${li}" 10 4 0 def
            emit_fsm_trace "layer_ptr_addr_vals_${li}" 10 4 0 def
        done

        echo "[pattern_trace] 1"
        echo "[pattern_trace] 0"
    } > "${gtkw}"

    echo "[gen_visual] Записан: ${gtkw}"
}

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

# ---------------------------------------------------------------------------
# rdrop_top (интеграционные примеры + block handshake)
# ---------------------------------------------------------------------------

declare -A TOP_TB_MAP=(
    ["qwen35_08b_1024"]="tb_rdrop_top_qwen35_08b_1024"
    ["qwen35_2b_2048"]="tb_rdrop_top_qwen35_2b_2048"
    ["qwen35_4b_2560"]="tb_rdrop_top_qwen35_4b_2560"
    ["qwen35_9b_4096"]="tb_rdrop_top_qwen35_9b_4096"
    ["block_handshake"]="tb_rdrop_top_block_handshake"
)

generate_top_one() {
    local short="$1"
    local full="${TOP_TB_MAP[$short]}"
    local gtkw="${VISUAL_TOP_DIR}/${full}.gtkw"
    local vcd_rel="../../build/${full}.vcd"
    local top_prefix
    local uut_prefix
    local li

    # В примерах DUT лежит в параметризованном u_base, в block_handshake — на верхнем уровне.
    if [ "${short}" = "block_handshake" ]; then
        top_prefix="${full}."
    else
        top_prefix="${full}.u_base."
    fi
    uut_prefix="${top_prefix}uut."

    mkdir -p "${VISUAL_TOP_DIR}"

    {
        echo "[*]"
        echo "[*] GTKWave Analyzer v3.3.116 (w)1999-2023 BSI"
        echo "[*]"
        echo "[dumpfile] \"${vcd_rel}\""
        echo "[timestart] 0"
        echo "[size] 1400 900"
        echo "[pos] 100 100"
        echo "[sst_width] 300"
        echo "[signals_width] 150"
        echo "[sst_expanded] 1"
        echo "[sst_vpaned_height] 200"

        LAST_FLAGS=""
        TRACE_PREFIX="${top_prefix}"

        # Порядок §7: clk, rst, входы, выходы, внутренние сигналы

        emit_fsm_trace "clk" 1 1 0 def
        emit_fsm_trace "rst" 1 1 0 def

        # ВХОДЫ (жёлтый)
        emit_fsm_trace "clear" 1 1 0 in
        emit_fsm_trace "bsize" 4 4 0 in
        emit_fsm_trace "datatbl" 8 4 0 in
        emit_fsm_trace "datatblen" 1 1 0 in
        emit_fsm_trace "data" 8 4 0 in
        emit_fsm_trace "dataen" 1 1 0 in

        # ВЫХОДЫ (фиолетовый)
        emit_fsm_trace "dataout" 8 4 0 out
        emit_fsm_trace "datawr" 1 1 0 out
        emit_fsm_trace "ready" 1 1 0 out
        emit_fsm_trace "busy" 1 1 0 out
        emit_fsm_trace "done" 1 1 0 out
        emit_fsm_trace "err_code" 8 4 0 out

        # ВНУТРЕННИЕ (uut) — цвет по умолчанию
        TRACE_PREFIX="${uut_prefix}"

        # Управление и декодирование
        emit_fsm_trace "state" 3 4 0 def
        emit_fsm_trace "next_state" 3 4 0 def
        emit_fsm_trace "dec_state" 2 4 0 def
        emit_fsm_trace "dec_state_next" 2 4 0 def
        emit_fsm_trace "byte_cnt" 11 4 0 def
        emit_fsm_trace "block_size_bytes" 11 4 0 def
        emit_fsm_trace "bsize_reg" 4 4 0 def
        emit_fsm_trace "active_layers_max" 3 4 0 def
        emit_fsm_trace "cell_idx" 8 4 0 def
        emit_fsm_trace "byte_in_cell" 5 4 0 def

        # Движок upval и prefetch
        emit_fsm_trace "pf_state" 2 4 0 def
        emit_fsm_trace "pf_valid" 1 1 0 def
        emit_fsm_trace "cur_valid" 1 1 0 def
        emit_fsm_trace "pf_layer" 3 4 0 def
        emit_fsm_trace "pf_cell" 8 4 0 def
        emit_fsm_trace "pf_bit" 1 1 0 def
        emit_fsm_trace "rd_pending" 1 1 0 def
        emit_fsm_trace "rd_layer" 3 4 0 def
        emit_fsm_trace "up_addr_b" 10 4 0 def
        emit_fsm_trace "up_meta_rd_idx" 5 4 0 def

        # Левая BRAM
        emit_fsm_trace "bramL_addr_a" 10 4 0 def
        emit_fsm_trace "bramL_we_a" 1 1 0 def
        emit_fsm_trace "bramL_wdata_a" 8 4 0 def
        emit_fsm_trace "bramL_re_b" 1 1 0 def
        emit_fsm_trace "bramL_addr_b" 10 4 0 def
        emit_fsm_trace "bramL_rdata_b" 8 4 0 def

        # Конвейер reso
        emit_fsm_trace "reso_en_w" 1 1 0 def
        emit_fsm_trace "reso_byte_w" 8 4 0 def
        emit_fsm_trace "reso_out" 8 4 0 def
        emit_fsm_trace "datawr_pipe" 8 4 0 def

        # rdrop_fsm
        emit_fsm_trace "fsm_start" 1 1 0 def
        emit_fsm_trace "fsm_nxt" 1 1 0 def
        emit_fsm_trace "fsm_busy" 1 1 0 def
        emit_fsm_trace "fsm_done" 1 1 0 def
        emit_fsm_trace "fsm_err_code" 8 4 0 def
        emit_fsm_trace "fsm_valwr" 1 1 0 def
        emit_fsm_trace "fsm_layn" 3 4 0 def
        emit_fsm_trace "fsm_val" 8 4 0 def
        for ((li = 0; li < 8; li = li + 1)); do
            emit_fsm_trace "fsm_meta_rd_data_${li}" 8 4 0 def
        done
        for ((li = 0; li < 8; li = li + 1)); do
            emit_fsm_trace "fsm_addr_vals${li}" 10 4 0 def
        done

        # Загрузка таблицы и dval-мониторинг
        emit_fsm_trace "load_addr" 10 4 0 def
        emit_fsm_trace "clear_d" 1 1 0 def
        emit_fsm_trace "tbl_processing" 1 1 0 def
        emit_fsm_trace "first_block_done" 1 1 0 def
        emit_fsm_trace "tbl_done" 1 1 0 def
        for ((li = 0; li < 8; li = li + 1)); do
            emit_fsm_trace "G_DVAL[${li}].u_dval.outval" 8 4 0 def
        done

        echo "[pattern_trace] 1"
        echo "[pattern_trace] 0"
    } > "${gtkw}"

    echo "[gen_visual] Записан: ${gtkw}"
}

generate_top_all() {
    for short in "${!TOP_TB_MAP[@]}"; do
        generate_top_one "${short}"
    done
}

usage() {
    echo "Использование: $0 [all|rdrop_fsm|rdrop_reso_chain|rdrop_top] [name]"
    echo "  all               — все DUT"
    echo "  rdrop_fsm         — все сессии rdrop_fsm"
    echo "  rdrop_reso_chain  — все сессии rdrop_reso_chain"
    echo "  rdrop_top         — все сессии rdrop_top"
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
        generate_top_all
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
    rdrop_top)
        if [ -n "${sub}" ]; then
            if [ -z "${TOP_TB_MAP[$sub]+x}" ]; then
                echo "[gen_visual] Неизвестное имя rdrop_top: ${sub}"
                echo "Доступные: ${!TOP_TB_MAP[*]}"
                exit 1
            fi
            generate_top_one "${sub}"
        else
            generate_top_all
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
            echo "DUT: all, rdrop_fsm, rdrop_reso_chain, rdrop_top"
            echo "Имена rdrop_fsm: ${!TB_MAP[*]}"
            exit 1
        fi
        ;;
esac
