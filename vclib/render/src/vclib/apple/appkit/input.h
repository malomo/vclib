// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#ifndef VCL_APPLE_APPKIT_INPUT_H
#define VCL_APPLE_APPKIT_INPUT_H

#include <vclib/render/input.h>

#import <AppKit/AppKit.h>

namespace vcl::apple::detail {

// The key at a position of the keyboard, for the keys that don't write a
// letter. The two sides of a modifier are the same key.
Key::Enum keyFromKeyCode(unsigned short keyCode);

// The key of a key down or key up event: the letters are the ones of the
// keyboard layout.
Key::Enum keyFromEvent(NSEvent* event);

KeyModifiers modifiersFromEvent(NSEvent* event);

// The button of an event of the "other" buttons, neither left nor right.
MouseButton::Enum otherButton(NSEvent* event);

} // namespace vcl::apple::detail

#endif // VCL_APPLE_APPKIT_INPUT_H
