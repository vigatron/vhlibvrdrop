#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_dval.sh — запуск тестбенча rdrop_dval.
#
# Использование: ./scripts/rdrop_dval/run_test_rdrop_dval.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_dval
NAME=tb_rdrop_dval
GTKW_NAME=tb_rdrop_dval
SRC=(src/rdrop_dval/rdrop_dval.v)
TB=tests/rdrop_dval/tb_rdrop_dval.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
