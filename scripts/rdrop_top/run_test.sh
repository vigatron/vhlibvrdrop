#!/bin/bash
# run_test.sh — запуск тестов rdrop_top
# Использование: ./run_test.sh [sim|wave|clean|help]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
BUILD_DIR="$PROJECT_ROOT/build"
LOGS_DIR="$PROJECT_ROOT/logs"
TEST_DIR="$PROJECT_ROOT/tests/rdrop_top"
VISUAL_DIR="$PROJECT_ROOT/visual/rdrop_top"

# Создаём директории
mkdir -p "$BUILD_DIR" "$LOGS_DIR"

# Список тестов (конкретные примеры + block handshake)
TESTS=(
    "tb_rdrop_top_qwen35_08b_1024"
    "tb_rdrop_top_qwen35_2b_2048"
    "tb_rdrop_top_qwen35_4b_2560"
    "tb_rdrop_top_qwen35_9b_4096"
    "tb_rdrop_top_block_handshake"
)

prepare_fixtures() {
    # Базовые example-тестбенчи читают rdrp_tbl.bin напрямую; hex нужен
    # только отладочному tb_rdrop_top_block_handshake.
    local src="examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_tbl.bin"
    local dst="tmp/qwen35_08b_1024_rdrp_tbl.hex"
    mkdir -p "$PROJECT_ROOT/tmp"
    python3 "$PROJECT_ROOT/scripts/bin2hex.py" "$PROJECT_ROOT/$src" "$PROJECT_ROOT/$dst"
}

VVP_FILES=()
VCD_FILES=()

compile_test() {
    local test_name="$1"
    local vvp_file="$BUILD_DIR/${test_name}.vvp"
    local src_files=(
        "$PROJECT_ROOT/src/bram/dport_ram_1024x8.v"
        "$PROJECT_ROOT/src/rdrop_fsm/rdrop_fsm.v"
        "$PROJECT_ROOT/src/rdrop_meta_idxs/rdrop_meta_idxs.v"
        "$PROJECT_ROOT/src/rdrop_meta_tbl/rdrop_meta_tbl.v"
        "$PROJECT_ROOT/src/rdrop_reso/rdrop_reso.v"
        "$PROJECT_ROOT/src/rdrop_reso_chain/rdrop_reso_chain.v"
        "$PROJECT_ROOT/src/rdrop_layer_ptr/rdrop_layer_ptr.v"
        "$PROJECT_ROOT/src/rdrop_dval/rdrop_dval.v"
        "$PROJECT_ROOT/src/rdrop_top/rdrop_top.v"
    )
    local tb_files
    if [ "$test_name" = "tb_rdrop_top_block_handshake" ]; then
        tb_files=("$TEST_DIR/tb_rdrop_top_block_handshake.sv")
    else
        tb_files=("$TEST_DIR/tb_rdrop_top_base.sv" "$TEST_DIR/${test_name}.sv")
    fi
    
    echo "[COMPILE] $test_name"
    iverilog -g2012 -o "$vvp_file" "${src_files[@]}" "${tb_files[@]}" 2>&1 | tee "$LOGS_DIR/${test_name}_compile.log"
    VVP_FILES+=("$vvp_file")
    VCD_FILES+=("$BUILD_DIR/${test_name}.vcd")
}

run_sim() {
    local test_name="$1"
    local vvp_file="$BUILD_DIR/${test_name}.vvp"
    local log_file="$LOGS_DIR/${test_name}.log"
    
    echo "[SIM] $test_name"
    set +e
    vvp "$vvp_file" 2>&1 | tee "$log_file"
    local exit_code=${PIPESTATUS[0]}
    set -e
    if [ $exit_code -ne 0 ]; then
        echo "[FAIL] $test_name exited with code $exit_code"
        return 1
    fi
    echo "[PASS] $test_name"
    return 0
}

run_wave() {
    local test_name="$1"
    local vcd_file="$BUILD_DIR/${test_name}.vcd"
    local gtkw_file="$VISUAL_DIR/${test_name}.gtkw"
    
    if [ ! -f "$vcd_file" ]; then
        echo "[ERROR] VCD file not found: $vcd_file. Run sim first."
        return 1
    fi
    
    if [ -f "$gtkw_file" ]; then
        echo "[WAVE] Opening $test_name with GTKWave session"
        gtkwave "$vcd_file" "$gtkw_file" &
    else
        echo "[WAVE] Opening $test_name (no session file)"
        gtkwave "$vcd_file" &
    fi
}

clean_all() {
    echo "[CLEAN] Removing build artifacts..."
    rm -f "$BUILD_DIR"/tb_rdrop_top_*.vvp
    rm -f "$BUILD_DIR"/tb_rdrop_top_*.vcd
    rm -f "$LOGS_DIR"/tb_rdrop_top_*.log
    rm -f "$LOGS_DIR"/tb_rdrop_top_*_compile.log
    echo "[CLEAN] Done"
}

show_help() {
    cat <<EOF
Usage: $0 [sim|wave|clean|help]

Commands:
  sim     - Компилировать и запустить все тесты (по умолчанию)
  wave    - Открыть GTKWave для всех тестов (требует предварительный sim)
  clean   - Удалить артефакты сборки (build/, logs/)
  help    - Показать эту справку

Examples:
  $0 sim
  $0 wave
  $0 clean
EOF
}

main() {
    local cmd="${1:-sim}"
    
    case "$cmd" in
        sim)
            prepare_fixtures
            for test in "${TESTS[@]}"; do
                compile_test "$test"
            done
            for test in "${TESTS[@]}"; do
                run_sim "$test" || exit 1
            done
            echo "[ALL TESTS PASSED]"
            ;;
        wave)
            for test in "${TESTS[@]}"; do
                run_wave "$test"
            done
            ;;
        clean)
            clean_all
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            echo "[ERROR] Unknown command: $cmd"
            show_help
            exit 1
            ;;
    esac
}

main "$@"