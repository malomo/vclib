// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#ifndef VCL_APPLE_APPKIT_VIEW_H
#define VCL_APPLE_APPKIT_VIEW_H

namespace vcl::apple::detail {

// Tells to the listeners of all the views that the render context is going to
// be destroyed.
void closeViews();

} // namespace vcl::apple::detail

#endif // VCL_APPLE_APPKIT_VIEW_H
