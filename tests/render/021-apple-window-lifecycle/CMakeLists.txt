# VCLib - Visual Computing Library
# Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
#
# This Source Code Form is subject to the terms of the Mozilla Public License,
# v. 2.0. If a copy of the MPL was not distributed with this file, You can
# obtain one at https://mozilla.org/MPL/2.0/.

vclib_add_test(
    021-apple-window-lifecycle
    MODULE render
    SOURCES main.mm
)

set_source_files_properties(main.mm PROPERTIES COMPILE_OPTIONS -fobjc-arc)

# This test requires the window server; it skips with code 77 in CI (opt out
# with VCLIB_SKIP_WINDOW_TESTS=1 or `ctest -LE window`).
if(TEST 021-apple-window-lifecycle)
    set_tests_properties(
        021-apple-window-lifecycle
        PROPERTIES SKIP_RETURN_CODE 77 LABELS "window"
    )
endif()
