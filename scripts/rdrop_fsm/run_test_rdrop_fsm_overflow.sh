#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_fsm_overflow.sh — проверка выхода rdrop_fsm за BRAM 1024 байта.
#
# Использование: ./scripts/rdrop_fsm/run_test_rdrop_fsm_overflow.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_fsm
NAME=tb_rdrop_fsm_overflow
GTKW_NAME=tb_rdrop_fsm_overflow
SRC=(src/bram/dport_ram_1024x8.v src/rdrop_meta_idxs/rdrop_meta_idxs.v src/rdrop_meta_tbl/rdrop_meta_tbl.v src/rdrop_layer_ptr/rdrop_layer_ptr.v src/rdrop_fsm/rdrop_fsm.v)
TB=tests/rdrop_fsm/tb_rdrop_fsm_overflow.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
