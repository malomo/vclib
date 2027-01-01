// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#ifndef VCL_APPLE_WINDOW_MANAGER_H
#define VCL_APPLE_WINDOW_MANAGER_H

#include "detail/view.h"
#include "detail/view_listener.h"

#include <vclib/bgfx/context.h>
#include <vclib/render/concepts/render_app.h>
#include <vclib/render/window_managers.h>
#include <vclib/space/core/point.h>

#include <string>

namespace vcl::apple {

/**
 * @brief The window manager for the native views of Apple (see
 * WindowManagerConcept). It needs bgfx and macOS 14.
 *
 * It is a view, that can be used in two ways:
 * - Inside a window of the application: give the parent `NSView*` to the
 *   constructor, and the view fills it, or place the view returned by
 *   nativeView() (e.g. in a SwiftUI `NSViewRepresentable`).
 * - Alone: if nobody has placed the view, show() opens a window for it.
 *
 * It paints when it is asked to (by update() or a new size), at the next
 * refresh of the display, and only if the view can be seen.
 *
 * A window closed by the user is only hidden: show() opens it again.
 *
 * All its functions must be called in the main thread.
 */
template<typename DerivedRenderApp>
class WindowManager : public detail::ViewListener
{
    detail::View mView;

public:
    /**
     * @brief The parent is a native view (`NSView*`).
     */
    using ParentType = void;

    static const uint WINDOW_MANAGER_ID = WindowManagerId::APPLE_VIEW;

    // The view and the context are ready when the constructor returns.
    static constexpr bool DEFER_RENDER_INIT = false;

    WindowManager(ParentType* parent = nullptr) :
            WindowManager("", 1024, 768, parent)
    {
    }

    WindowManager(
        const std::string& windowTitle,
        uint               width  = 1024,
        uint               height = 768,
        ParentType*        parent = nullptr) :
            mView(*this, windowTitle, width, height, parent)
    {
        static_assert(
            RenderAppConcept<DerivedRenderApp>,
            "The DerivedRenderApp must satisfy the RenderAppConcept.");

        // Creates the context, if there is none, without a window: the canvas
        // would give it this view, that may be destroyed before the context.
        Context::instance();
    }

    /**
     * @brief Returns the native view (`NSView*`), owned by this object.
     */
    void* nativeView() const { return mView.nativeView(); }

    std::string windowTitle() const { return mView.title(); }

    void setWindowTitle(const std::string& title) { mView.setTitle(title); }

    uint width() const { return mView.width(); }

    uint height() const { return mView.height(); }

    void resize(uint width, uint height) { mView.resize(width, height); }

    void show() { mView.show(); }

    void showMaximized() { mView.showMaximized(); }

    void hide() { mView.hide(); }

    bool isMinimized() const { return mView.isMinimized(); }

    void update() { mView.requestPaint(); }

    void setContinuousRedraw(bool enabled)
    {
        mView.setContinuousRedraw(enabled);
    }

    Point2f dpiScale() const { return Point2f(mView.scale(), mView.scale()); }

    // bgfx takes the Metal layer of the view
    void* winId() const { return mView.nativeView(); }

    static void* displayId() { return nullptr; }

    static NativeWindowHandleType handleType()
    {
        return NativeWindowHandleType::DEFAULT;
    }

    void runInRenderContext(auto&& fn) { fn(); }

private:
    void onViewResize(uint width, uint height) override
    {
        DerivedRenderApp::WM::resize(derived(), width, height);
    }

    void onViewPaint() override { DerivedRenderApp::WM::paint(derived()); }

    auto* derived() { return static_cast<DerivedRenderApp*>(this); }
};

} // namespace vcl::apple

#endif // VCL_APPLE_WINDOW_MANAGER_H
