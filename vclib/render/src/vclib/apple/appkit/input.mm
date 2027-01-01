// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#include "input.h"

#import <Carbon/Carbon.h>

namespace vcl::apple::detail {

Key::Enum keyFromKeyCode(unsigned short keyCode)
{
    switch (keyCode) {
    case kVK_Space: return Key::SPACE;

    case kVK_ANSI_0: return Key::_0;
    case kVK_ANSI_1: return Key::_1;
    case kVK_ANSI_2: return Key::_2;
    case kVK_ANSI_3: return Key::_3;
    case kVK_ANSI_4: return Key::_4;
    case kVK_ANSI_5: return Key::_5;
    case kVK_ANSI_6: return Key::_6;
    case kVK_ANSI_7: return Key::_7;
    case kVK_ANSI_8: return Key::_8;
    case kVK_ANSI_9: return Key::_9;

    case kVK_Escape: return Key::ESCAPE;

    case kVK_LeftArrow: return Key::LEFT;
    case kVK_RightArrow: return Key::RIGHT;
    case kVK_UpArrow: return Key::UP;
    case kVK_DownArrow: return Key::DOWN;

    case kVK_Shift:
    case kVK_RightShift: return Key::SHIFT_KEY;
    // Command has the role that Control has on the other platforms
    case kVK_Command:
    case kVK_RightCommand: return Key::CONTROL_KEY;
    case kVK_Control:
    case kVK_RightControl: return Key::SUPER_KEY;
    case kVK_Option:
    case kVK_RightOption: return Key::ALT_KEY;

    case kVK_CapsLock: return Key::CAPS_LOCK;
    // where the other keyboards have Num Lock
    case kVK_ANSI_KeypadClear: return Key::NUM_LOCK;

    case kVK_F1: return Key::F1;
    case kVK_F2: return Key::F2;
    case kVK_F3: return Key::F3;
    case kVK_F4: return Key::F4;
    case kVK_F5: return Key::F5;
    case kVK_F6: return Key::F6;
    case kVK_F7: return Key::F7;
    case kVK_F8: return Key::F8;
    case kVK_F9: return Key::F9;
    case kVK_F10: return Key::F10;
    case kVK_F11: return Key::F11;
    case kVK_F12: return Key::F12;

    case kVK_ANSI_Keypad0: return Key::NP_0;
    case kVK_ANSI_Keypad1: return Key::NP_1;
    case kVK_ANSI_Keypad2: return Key::NP_2;
    case kVK_ANSI_Keypad3: return Key::NP_3;
    case kVK_ANSI_Keypad4: return Key::NP_4;
    case kVK_ANSI_Keypad5: return Key::NP_5;
    case kVK_ANSI_Keypad6: return Key::NP_6;
    case kVK_ANSI_Keypad7: return Key::NP_7;
    case kVK_ANSI_Keypad8: return Key::NP_8;
    case kVK_ANSI_Keypad9: return Key::NP_9;

    default: return Key::UNKNOWN;
    }
}

Key::Enum keyFromEvent(NSEvent* event)
{
    const Key::Enum key = keyFromKeyCode(event.keyCode);
    if (key != Key::UNKNOWN)
        return key;

    // with Command, the layouts of the other alphabets (e.g. Greek) write
    // Latin letters
    NSString* text =
        [event charactersByApplyingModifiers:NSEventModifierFlagCommand];
    const unichar c = text.length == 1 ? [text characterAtIndex:0] : 0;
    return c >= 'a' && c <= 'z' ? Key::Enum(Key::A + (c - 'a')) : Key::UNKNOWN;
}

KeyModifiers modifiersFromEvent(NSEvent* event)
{
    const NSEventModifierFlags flags = event.modifierFlags;

    KeyModifiers res;
    if (flags & NSEventModifierFlagShift)
        res[KeyModifier::SHIFT] = true;
    if (flags & NSEventModifierFlagCommand)
        res[KeyModifier::CONTROL] = true;
    if (flags & NSEventModifierFlagControl)
        res[KeyModifier::SUPER] = true;
    if (flags & NSEventModifierFlagOption)
        res[KeyModifier::ALT] = true;

    // no modifier must be enabled only when no other modifier is enabled
    if (res.none())
        res[KeyModifier::NO_MODIFIER] = true;

    return res;
}

MouseButton::Enum otherButton(NSEvent* event)
{
    return event.buttonNumber == 2 ? MouseButton::MIDDLE :
                                     MouseButton::NO_BUTTON;
}

} // namespace vcl::apple::detail
