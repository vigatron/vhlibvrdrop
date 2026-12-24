#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_reso_chain_qwen35_08b_1024.sh — тестбенч rdrop_reso_chain
# на реальных данных примера qwen3.5-0.8b-vec-1024.
#
# Использование: ./scripts/rdrop_reso_chain/run_test_rdrop_reso_chain_qwen35_08b_1024.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_reso_chain
NAME=tb_rdrop_reso_chain_qwen35_08b_1024
GTKW_NAME=tb_rdrop_reso_chain_qwen35_08b_1024
SRC=(src/rdrop_reso/rdrop_reso.v src/rdrop_reso_chain/rdrop_reso_chain.v tests/rdrop_reso_chain/tb_rdrop_reso_chain_real_base.sv)
TB=tests/rdrop_reso_chain/tb_rdrop_reso_chain_qwen35_08b_1024.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
