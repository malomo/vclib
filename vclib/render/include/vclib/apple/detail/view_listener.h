// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#ifndef VCL_APPLE_DETAIL_VIEW_LISTENER_H
#define VCL_APPLE_DETAIL_VIEW_LISTENER_H

#include <vclib/base.h>

namespace vcl::apple::detail {

/**
 * @brief Receives the events of a View.
 *
 * The sizes are in pixels. The functions are called in the main thread, never
 * before the constructor of the View has returned.
 */
class ViewListener
{
public:
    virtual ~ViewListener() = default;

    virtual void onViewResize(uint width, uint height) = 0;

    virtual void onViewPaint() = 0;
};

} // namespace vcl::apple::detail

#endif // VCL_APPLE_DETAIL_VIEW_LISTENER_H
