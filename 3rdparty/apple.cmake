# VCLib - Visual Computing Library
# Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
#
# This Source Code Form is subject to the terms of the Mozilla Public License,
# v. 2.0. If a copy of the MPL was not distributed with this file, You can
# obtain one at https://mozilla.org/MPL/2.0/.

# System frameworks of the native window manager of macOS. It needs macOS 14,
# for the display link of a view.
if(
    CMAKE_OSX_DEPLOYMENT_TARGET
    AND CMAKE_OSX_DEPLOYMENT_TARGET VERSION_LESS 14.0
)
    message(STATUS "- AppKit - deployment target before macOS 14, skipping")
else()
    message(STATUS "- AppKit - using system-provided framework")

    vclib_register_3rdparty_target(
        NAME vclib-3rd-apple
        MODULE RENDER
        LINK_LIBRARIES "-framework AppKit" "-framework QuartzCore"
        COMPILE_DEFINITIONS VCLIB_WITH_APPLE
    )
endif()
