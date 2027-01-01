// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#ifndef VCL_APPLE_DETAIL_VIEW_H
#define VCL_APPLE_DETAIL_VIEW_H

#include "view_listener.h"

#include <vclib/base.h>

#include <memory>
#include <string>

namespace vcl::apple::detail {

/**
 * @brief A native view where Metal can draw, and the window opened for it when
 * the application has not placed it in one of its own.
 *
 * It hides the native types from who uses it: they are in the sources of the
 * platform. The sizes of its functions are in points.
 */
class View
{
    struct Native;
    std::unique_ptr<Native> mNative;

public:
    /**
     * @brief Creates the view.
     *
     * @param[in] listener: receives the events of the view, and must outlive
     * it.
     * @param[in] title: the title of the window.
     * @param[in] width: the width of the view.
     * @param[in] height: the height of the view.
     * @param[in] parent: the native view where this one is placed, that it
     * fills; if null, the view is not placed.
     */
    View(
        ViewListener&      listener,
        const std::string& title,
        uint               width,
        uint               height,
        void*              parent);

    ~View();

    void* nativeView() const;

    std::string title() const;

    void setTitle(const std::string& title);

    uint width() const;

    uint height() const;

    void resize(uint width, uint height);

    /**
     * @brief Returns the number of pixels for each point.
     */
    float scale() const;

    /**
     * @brief Shows the view: if it is not placed, in a window of its own.
     */
    void show();

    void showMaximized();

    void hide();

    bool isMinimized() const;

    /**
     * @brief Asks for a paint at the next refresh of the display where the
     * view can be seen.
     */
    void requestPaint();

    /**
     * @brief Paints at every refresh of the display, without requests.
     */
    void setContinuousRedraw(bool enabled);
};

} // namespace vcl::apple::detail

#endif // VCL_APPLE_DETAIL_VIEW_H
