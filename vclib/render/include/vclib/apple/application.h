// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#ifndef VCL_APPLE_APPLICATION_H
#define VCL_APPLE_APPLICATION_H

namespace vcl::apple {

/**
 * @brief Runs the event loop of a macOS program that doesn't have one of its
 * own (e.g. a C++ `main`). An AppKit or SwiftUI application must not use it.
 *
 * @code{.cpp}
 * int main(int argc, char** argv)
 * {
 *     vcl::apple::Application app(argc, argv);
 *     MyViewer viewer;
 *     viewer.show();
 *     return app.exec();
 * }
 * @endcode
 *
 * Destroying it closes the canvas and the drawers of the viewers that are still
 * alive, then shuts down the render context: the viewers and the drawable
 * objects may be destroyed before or after it (see DrawableObjectConcept).
 */
class Application
{
public:
    Application(int& argc, char** argv);
    Application(const Application&)            = delete;
    Application& operator=(const Application&) = delete;
    ~Application();

    /**
     * @brief Runs until the last window is closed, or the user quits. It
     * returns at once if no window is open.
     *
     * It gives the program a menu, if it has none, with the command to quit.
     *
     * @return 0.
     */
    int exec();
};

} // namespace vcl::apple

#endif // VCL_APPLE_APPLICATION_H
