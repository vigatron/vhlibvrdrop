#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_meta_tbl_qwen35_2b_2048.sh — запуск тестбенча
# rdrop_meta_tbl на примере qwen3.5-2b-vec-2048.
#
# Использование: ./scripts/rdrop_meta_tbl/run_test_rdrop_meta_tbl_qwen35_2b_2048.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_meta_tbl
NAME=tb_rdrop_meta_tbl_qwen35_2b_2048
GTKW_NAME=tb_rdrop_meta_tbl_qwen35_2b_2048
SRC=(src/rdrop_meta_tbl/rdrop_meta_tbl.v)
TB=tests/rdrop_meta_tbl/tb_rdrop_meta_tbl_qwen35_2b_2048.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
