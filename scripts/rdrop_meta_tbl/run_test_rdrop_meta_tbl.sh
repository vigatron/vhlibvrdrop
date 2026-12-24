#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_meta_tbl.sh — запуск тестбенча rdrop_meta_tbl.
#
# Использование: ./scripts/rdrop_meta_tbl/run_test_rdrop_meta_tbl.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_meta_tbl
NAME=tb_rdrop_meta_tbl
GTKW_NAME=tb_rdrop_meta_tbl
SRC=(src/rdrop_meta_tbl/rdrop_meta_tbl.v)
TB=tests/rdrop_meta_tbl/tb_rdrop_meta_tbl.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
