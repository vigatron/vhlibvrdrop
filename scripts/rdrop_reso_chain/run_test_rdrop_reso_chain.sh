#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_reso_chain.sh — запуск базового тестбенча rdrop_reso_chain.
#
# Использование: ./scripts/rdrop_reso_chain/run_test_rdrop_reso_chain.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_reso_chain
NAME=tb_rdrop_reso_chain
GTKW_NAME=tb_rdrop_reso_chain
SRC=(src/rdrop_reso/rdrop_reso.v src/rdrop_reso_chain/rdrop_reso_chain.v)
TB=tests/rdrop_reso_chain/tb_rdrop_reso_chain.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
