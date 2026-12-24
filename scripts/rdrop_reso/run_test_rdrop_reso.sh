#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_reso.sh — запуск базового тестбенча rdrop_reso.
#
# Использование: ./scripts/rdrop_reso/run_test_rdrop_reso.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_reso
NAME=tb_rdrop_reso
GTKW_NAME=tb_rdrop_reso
SRC=(src/rdrop_reso/rdrop_reso.v)
TB=tests/rdrop_reso/tb_rdrop_reso.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
