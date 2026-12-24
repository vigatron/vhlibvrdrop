#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_meta_tbl_qwen35_9b_4096.sh — запуск тестбенча
# rdrop_meta_tbl на примере qwen3.5-9b-vec-4096.
#
# Использование: ./scripts/rdrop_meta_tbl/run_test_rdrop_meta_tbl_qwen35_9b_4096.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_meta_tbl
NAME=tb_rdrop_meta_tbl_qwen35_9b_4096
GTKW_NAME=tb_rdrop_meta_tbl_qwen35_9b_4096
SRC=(src/rdrop_meta_tbl/rdrop_meta_tbl.v)
TB=tests/rdrop_meta_tbl/tb_rdrop_meta_tbl_qwen35_9b_4096.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
