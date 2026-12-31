#!/bin/bash
# run_test_rdrop_layer_ptr.sh - скрипт сборки и запуска тестбенча rdrop_layer_ptr
# Использование: ./run_test_rdrop_layer_ptr.sh [sim|wave|clean|help]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
BUILD_DIR="$PROJECT_ROOT/build"
LOG_DIR="$PROJECT_ROOT/logs"
SRC_DIR="$PROJECT_ROOT/src/rdrop_layer_ptr"
TEST_DIR="$PROJECT_ROOT/tests/rdrop_layer_ptr"

VVP_FILE="$BUILD_DIR/rdrop_layer_ptr_tb.vvp"
VCD_FILE="$BUILD_DIR/rdrop_layer_ptr_tb.vcd"
LOG_FILE="$LOG_DIR/rdrop_layer_ptr_tb.log"

mkdir -p "$BUILD_DIR" "$LOG_DIR"

usage() {
    cat <<EOF
Usage: $0 [sim|wave|clean|help]

Commands:
  sim   - Собрать и запустить симуляцию (iverilog + vvp)
  wave  - Запустить симуляцию и открыть GTKWave с VCD
  clean - Удалить артефакты сборки (.vvp, .vcd, .log)
  help  - Показать эту справку
EOF
}

cmd_sim() {
    echo "=== Building rdrop_layer_ptr testbench ==="
    iverilog -g2012 -o "$VVP_FILE" \
        "$SRC_DIR/rdrop_layer_ptr.v" \
        "$TEST_DIR/tb_rdrop_layer_ptr.sv" 2>&1 | tee "$LOG_FILE"

    echo "=== Running simulation ==="
    vvp "$VVP_FILE" 2>&1 | tee -a "$LOG_FILE"
    echo "=== Simulation completed successfully ==="
}

cmd_wave() {
    cmd_sim
    echo "=== Opening GTKWave ==="
    gtkwave "$VCD_FILE" &
}

cmd_clean() {
    echo "=== Cleaning build artifacts ==="
    rm -f "$VVP_FILE" "$VCD_FILE" "$LOG_FILE"
    echo "Done."
}

case "${1:-sim}" in
    sim)   cmd_sim ;;
    wave)  cmd_wave ;;
    clean) cmd_clean ;;
    help)  usage ;;
    *)     echo "Unknown command: $1"; usage; exit 1 ;;
esac