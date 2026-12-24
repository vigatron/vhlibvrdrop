#!/usr/bin/env bash
# ===========================================================================
# run_test_rdrop_meta_idxs.sh — запуск тестбенча rdrop_meta_idxs.
#
# Использование: ./scripts/rdrop_meta_idxs/run_test_rdrop_meta_idxs.sh [sim|wave|clean|help]
# ===========================================================================

DUT=rdrop_meta_idxs
NAME=tb_rdrop_meta_idxs
GTKW_NAME=tb_rdrop_meta_idxs
SRC=(src/rdrop_meta_idxs/rdrop_meta_idxs.v)
TB=tests/rdrop_meta_idxs/tb_rdrop_meta_idxs.sv
RESULT_MODE=passed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${PROJECT_DIR}"

# shellcheck source=./tb_lib.sh
source "${PROJECT_DIR}/scripts/tb_lib.sh"

tb_main "$@"
