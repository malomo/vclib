// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#include "window_test.h"

#include <vclib/apple/application.h>
#include <vclib/apple/window_manager.h>
#include <vclib/render/canvas.h>
#include <vclib/render/drawers/event_drawer.h>
#include <vclib/render/render_app.h>

#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <IOKit/hidsystem/IOLLEvent.h>

#include <format>
#include <iostream>
#include <memory>
#include <string>
#include <vector>

using vcl::Key;
using vcl::KeyModifier;
using vcl::KeyModifiers;
using vcl::MouseButton;

/* The events that reach the drawers, as strings */

using Events = std::vector<std::string>;
using Pixels = vcl::Point2<vcl::uint>;

std::string modifiersName(const KeyModifiers& modifiers)
{
    std::string name;
    for (auto [modifier, letter] :
         {std::pair(KeyModifier::SHIFT, 'S'),
          std::pair(KeyModifier::CONTROL, 'C'),
          std::pair(KeyModifier::ALT, 'A'),
          std::pair(KeyModifier::SUPER, 'U'),
          std::pair(KeyModifier::NO_MODIFIER, '-')}) {
        if (modifiers[modifier])
            name += letter;
    }
    return name;
}

const KeyModifiers NO_MODIFIERS = {KeyModifier::NO_MODIFIER};

std::string keyEvent(
    const char*         type,
    Key::Enum           key,
    const KeyModifiers& modifiers = NO_MODIFIERS)
{
    return std::format(
        "key {} {} {}", type, int(key), modifiersName(modifiers));
}

std::string mouseEvent(
    const char*         type,
    MouseButton::Enum   button,
    double              x,
    double              y,
    const KeyModifiers& modifiers = NO_MODIFIERS)
{
    return std::format(
        "{} {} {:.1f},{:.1f} {}",
        type,
        vcl::toString(button),
        x,
        y,
        modifiersName(modifiers));
}

// written by the drawers when they are closed, read after their destruction
unsigned closes      = 0;
bool     closedAlive = true; // the view was alive when they were closed

template<typename App>
class Probe : public vcl::EventDrawer<App>
{
    using Base = vcl::EventDrawer<App>;

protected:
    using Base::derived;

public:
    Probe() = default;

    Probe(vcl::uint w, vcl::uint h) : drawerSize(w, h) {}

    unsigned paints  = 0;
    unsigned resizes = 0;
    Pixels   drawerSize;
    Pixels   paintedSize;
    Events   events;

    // the one of the drawer and the one of the canvas must be the same
    bool hasSize(const Pixels& size) const
    {
        return drawerSize == size && App::DRW::canvasSize(derived()) == size;
    }

    void onResize(vcl::uint w, vcl::uint h) override
    {
        ++resizes;
        drawerSize = {w, h};
    }

    void onDraw(vcl::uint) override
    {
        ++paints;
        paintedSize = App::DRW::canvasSize(derived());
    }

    void onClose() override
    {
        ++closes;
        closedAlive &= derived()->nativeView() != nullptr;
    }

    bool onKeyPress(Key::Enum key, const KeyModifiers& mods) override
    {
        events.push_back(keyEvent("press", key, mods));
        return false;
    }

    bool onKeyRelease(Key::Enum key, const KeyModifiers& mods) override
    {
        events.push_back(keyEvent("release", key, mods));
        return false;
    }

    bool onMouseMove(double x, double y, const KeyModifiers& mods) override
    {
        events.push_back(
            mouseEvent("move", MouseButton::NO_BUTTON, x, y, mods));
        return false;
    }

    bool onMousePress(
        MouseButton::Enum   button,
        double              x,
        double              y,
        const KeyModifiers& mods) override
    {
        events.push_back(mouseEvent("press", button, x, y, mods));
        return false;
    }

    bool onMouseRelease(
        MouseButton::Enum   button,
        double              x,
        double              y,
        const KeyModifiers& mods) override
    {
        events.push_back(mouseEvent("release", button, x, y, mods));
        return false;
    }

    bool onMouseDoubleClick(
        MouseButton::Enum   button,
        double              x,
        double              y,
        const KeyModifiers& mods) override
    {
        events.push_back(mouseEvent("double", button, x, y, mods));
        return false;
    }

    bool onMouseScroll(double x, double y, const KeyModifiers& mods) override
    {
        events.push_back(
            mouseEvent("scroll", MouseButton::NO_BUTTON, x, y, mods));
        return false;
    }
};

using Viewer = vcl::RenderApp<vcl::apple::WindowManager, vcl::Canvas, Probe>;

// counts the events of a view
class EventCounter : public vcl::apple::detail::ViewListener
{
    using uint = vcl::uint;
    using Mods = vcl::KeyModifiers;

public:
    unsigned events = 0;

    void onViewResize(uint, uint) override { ++events; }

    void onViewPaint() override { ++events; }

    void onViewClose() override { ++events; }

    void onViewKeyPress(Key::Enum, const Mods&) override { ++events; }

    void onViewKeyRelease(Key::Enum, const Mods&) override { ++events; }

    void onViewMouseMove(double, double, const Mods&) override { ++events; }

    void onViewMousePress(MouseButton::Enum, double, double, const Mods&)
        override
    {
        ++events;
    }

    void onViewMouseRelease(MouseButton::Enum, double, double, const Mods&)
        override
    {
        ++events;
    }

    void onViewMouseDoubleClick(MouseButton::Enum, double, double, const Mods&)
        override
    {
        ++events;
    }

    void onViewMouseScroll(double, double, const Mods&) override { ++events; }
};

/* Helpers */

bool check(bool condition, const std::string& error)
{
    if (!condition)
        std::cerr << error << "\n";
    return condition;
}

// the events received by the viewer since the last call
bool checkEvents(Viewer& viewer, const Events& expected, const char* what)
{
    const Events events = std::exchange(viewer.events, {});
    if (events == expected)
        return true;

    std::cerr << "Wrong events for " << what << ". Received:\n";
    for (const std::string& event : events)
        std::cerr << "  " << event << "\n";
    std::cerr << "Expected:\n";
    for (const std::string& event : expected)
        std::cerr << "  " << event << "\n";
    return false;
}

bool waitFor(auto&& condition, double seconds = 5)
{
    NSDate* end = [NSDate dateWithTimeIntervalSinceNow:seconds];
    while (!condition() && end.timeIntervalSinceNow > 0) {
        @autoreleasepool {
            NSEvent* event = [NSApp
                nextEventMatchingMask:NSEventMaskAny
                            untilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]
                               inMode:NSDefaultRunLoopMode
                              dequeue:YES];
            if (event != nil)
                [NSApp sendEvent:event];
        }
    }
    return condition();
}

void runFor(double seconds)
{
    waitFor([] { return false; }, seconds);
}

NSView* viewOf(Viewer& viewer)
{
    return (__bridge NSView*) viewer.nativeView();
}

// The windows of the test are above the others, in every space, so that they
// are painted whatever the user does, and ignore the mouse of the user. macOS
// may put a new window behind the others if the application is not active.
void prepare(NSWindow* window)
{
    window.level              = NSStatusWindowLevel;
    window.ignoresMouseEvents = YES;
    window.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                                NSWindowCollectionBehaviorFullScreenAuxiliary;
    [window orderFrontRegardless];
}

bool isVisible(NSWindow* window)
{
    return window.occlusionState & NSWindowOcclusionStateVisible;
}

bool showAndPaint(Viewer& viewer)
{
    const unsigned before = viewer.paints;
    viewer.show();
    prepare(viewOf(viewer).window);
    return check(
        waitFor([&] { return viewer.paints > before; }),
        std::format(
            "A shown window was not painted (visible: {})",
            isVisible(viewOf(viewer).window)));
}

// no paint without a request, after the ones already requested
bool checkIdle(Viewer& viewer, const char* when)
{
    runFor(0.2);
    const unsigned before = viewer.paints;
    runFor(0.3);
    return check(
        viewer.paints == before,
        std::format("The window was painted without a request {}", when));
}

// the size of the view in pixels
Pixels pixels(Viewer& viewer)
{
    const float scale = viewer.dpiScale().x();
    return Pixels(viewer.width() * scale, viewer.height() * scale);
}

// A window with the scale factor chosen by the test, as the displays have.
@interface ScaledWindow : NSWindow
@property(nonatomic) CGFloat testScale;
@end

@implementation ScaledWindow

- (CGFloat)backingScaleFactor
{
    return self.testScale > 0 ? self.testScale : super.backingScaleFactor;
}

@end

// a window of the application, with a view where a viewer can be placed
ScaledWindow* createHostWindow()
{
    ScaledWindow* window      = [[ScaledWindow alloc]
        initWithContentRect:NSMakeRect(100, 100, 400, 300)
                  styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskResizable
                    backing:NSBackingStoreBuffered
                      defer:NO];
    window.releasedWhenClosed = NO;
    prepare(window);
    return window;
}

/* Tests */

bool testConstruction()
{
    const NSUInteger windows = NSApp.windows.count;

    Viewer viewer("First", 400, 300);
    if (!check(
            viewer.paints == 0 && viewer.resizes == 0,
            "A viewer was painted or resized before it was shown"))
        return false;
    if (!check(
            viewer.width() == 400 && viewer.height() == 300 &&
                viewer.windowTitle() == "First",
            "Wrong size or title of a new viewer"))
        return false;
    if (!check(
            NSApp.windows.count == windows,
            "A viewer opened a window before it was shown"))
        return false;

    viewer.setWindowTitle("Second");
    return showAndPaint(viewer) &&
           check(
               [viewOf(viewer).window.title isEqualToString:@"Second"],
               "Wrong title of the window") &&
           check(
               viewer.width() == 400 && viewer.height() == 300 &&
                   viewer.paintedSize == pixels(viewer),
               "Wrong size of a shown viewer");
}

bool testPaintRequests(Viewer& viewer)
{
    if (!checkIdle(viewer, "after it was shown"))
        return false;

    unsigned before = viewer.paints;
    viewer.update();
    viewer.update();
    if (!check(viewer.paints == before, "update() painted at once") ||
        !check(
            waitFor([&] { return viewer.paints > before; }),
            "update() did not paint the window"))
        return false;
    runFor(0.1);
    if (!check(
            viewer.paints == before + 1,
            "Two requests before a refresh gave more than one paint"))
        return false;

    before = viewer.paints;
    viewer.setContinuousRedraw(true);
    if (!check(
            waitFor([&] { return viewer.paints > before + 10; }),
            "The window was not painted continuously"))
        return false;
    viewer.setContinuousRedraw(false);
    return checkIdle(viewer, "after the continuous redraw");
}

bool testResize(Viewer& viewer)
{
    for (unsigned i = 0; i < 5; ++i) {
        viewer.resize(450 + 10 * i, 350 + 10 * i);
        if (!check(
                viewer.width() == 450 + 10 * i &&
                    viewer.height() == 350 + 10 * i,
                "Wrong size of a resized window") ||
            !check(
                viewer.hasSize(pixels(viewer)),
                "The canvas and the drawers do not have the size of the "
                "window") ||
            !check(
                waitFor([&] { return viewer.paintedSize == pixels(viewer); }),
                "A resized window was not painted with the new size"))
            return false;
    }
    return checkIdle(viewer, "after it was resized");
}

bool testHidden(Viewer& viewer)
{
    NSWindow* window = viewOf(viewer).window;

    // the request made while the window can't be seen is served later
    auto notPainted = [&](const char* when) {
        runFor(0.2);
        const unsigned before = viewer.paints;
        viewer.update();
        runFor(0.3);
        return check(
            viewer.paints == before,
            std::format("The window was painted {}", when));
    };
    auto paintedLater = [&](unsigned before, const char* when) {
        return check(
            waitFor([&] { return viewer.paints > before; }),
            std::format("The window was not painted {}", when));
    };

    viewer.hide();
    if (!check(!window.visible, "hide() did not hide the window") ||
        !notPainted("while hidden"))
        return false;
    unsigned before = viewer.paints;
    viewer.show();
    if (!check(window.visible, "show() did not show the window again") ||
        !paintedLater(before, "when it was shown again"))
        return false;

    [window miniaturize:nil];
    if (!check(
            waitFor([&] { return viewer.isMinimized(); }),
            "The window is not minimized") ||
        !notPainted("while minimized"))
        return false;
    before = viewer.paints;
    [window deminiaturize:nil];
    if (!check(
            waitFor([&] { return !viewer.isMinimized(); }),
            "The window is still minimized") ||
        !paintedLater(before, "when it was not minimized any more"))
        return false;

    NSWindow* cover          = [[NSWindow alloc]
        initWithContentRect:NSInsetRect(window.frame, -50, -50)
                  styleMask:NSWindowStyleMaskBorderless
                    backing:NSBackingStoreBuffered
                      defer:NO];
    cover.releasedWhenClosed = NO;
    prepare(cover);
    cover.level = window.level + 1;
    if (!check(
            waitFor([&] { return !isVisible(window); }),
            "The window is not covered") ||
        !notPainted("while covered"))
        return false;
    before = viewer.paints;
    [cover close];
    return paintedLater(before, "when it was not covered any more");
}

bool testClose()
{
    const unsigned   before = closes;
    __weak NSView*   view;
    __weak NSWindow* window;
    @autoreleasepool {
        Viewer viewer("Closed", 300, 200);
        if (!showAndPaint(viewer))
            return false;

        // a closed window is hidden, and can be shown again
        view   = viewOf(viewer);
        window = view.window;
        [window performClose:nil];
        if (!check(
                !window.visible && closes == before,
                "Closing the window did not only hide it") ||
            !showAndPaint(viewer))
            return false;
    }
    return check(
               closes == before + 1 && closedAlive,
               "The drawers were not closed once, with the view alive") &&
           check(
               waitFor([&] { return view == nil && window == nil; }),
               "The view or the window of a destroyed viewer is still alive");
}

bool testEmbedded()
{
    ScaledWindow*    host    = createHostWindow();
    NSView*          parent  = host.contentView;
    const NSUInteger windows = NSApp.windows.count;

    // who listens to the view may not be constructed yet: no events before the
    // constructor has returned, also if the parent gives the view another size
    {
        EventCounter             listener;
        vcl::apple::detail::View view(
            listener, "", 200, 100, (__bridge void*) parent);
        if (!check(
                listener.events == 0,
                "A view sent events while it was constructed"))
            return false;
    }

    // with a parent, it fills it
    {
        Viewer viewer("Child", 200, 100, (__bridge void*) parent);
        if (!check(
                waitFor([&] { return viewer.paints > 0; }),
                "A child viewer was not painted") ||
            !check(
                viewer.width() == 400 && viewer.height() == 300 &&
                    viewer.paintedSize == pixels(viewer),
                "A child viewer does not fill its parent"))
            return false;

        [host setContentSize:NSMakeSize(500, 350)];
        if (!check(
                viewer.width() == 500 && viewer.height() == 350 && waitFor([&] {
                    return viewer.paintedSize == pixels(viewer);
                }),
                "A child viewer does not follow the size of its parent"))
            return false;

        viewer.hide();
        if (!check(
                viewOf(viewer).hidden && host.visible,
                "hide() of a child viewer did not hide only its view"))
            return false;
        const unsigned before = viewer.paints;
        viewer.show();
        if (!check(
                !viewOf(viewer).hidden &&
                    waitFor([&] { return viewer.paints > before; }),
                "A child viewer was not painted when shown again"))
            return false;
    }
    if (!check(
            parent.subviews.count == 0,
            "The view of a destroyed viewer is still in its parent"))
        return false;

    // in a parent without area, as the ones of SwiftUI when they are created
    {
        NSView* empty = [[NSView alloc] initWithFrame:NSZeroRect];
        [parent addSubview:empty];
        Viewer         viewer("Empty", 200, 100, (__bridge void*) empty);
        const unsigned resizes = viewer.resizes;
        runFor(0.2);
        if (!check(
                viewer.paints == 0 && viewer.resizes == resizes,
                "A viewer without area was painted or resized"))
            return false;

        empty.frameSize = NSMakeSize(300, 200);
        if (!check(
                waitFor([&] { return viewer.paints > 0; }) &&
                    viewer.width() == 300 && viewer.height() == 200 &&
                    viewer.hasSize(pixels(viewer)),
                "A viewer was not painted when it got an area"))
            return false;
        [empty removeFromSuperview];
    }

    // without a parent, placed by the application
    {
        Viewer  viewer("Placed", 200, 100);
        NSView* view = viewOf(viewer);
        view.frame   = NSMakeRect(10, 20, 300, 200);
        [parent addSubview:view];
        viewer.show();
        if (!check(
                waitFor([&] { return viewer.paints > 0; }) &&
                    viewer.width() == 300 && viewer.height() == 200 &&
                    viewer.paintedSize == pixels(viewer),
                "A viewer placed by the application was not painted with the "
                "size of its view") ||
            !check(
                view.window == host && NSApp.windows.count == windows,
                "A viewer placed by the application opened a window"))
            return false;
    }
    [host close];
    return true;
}

bool testScale()
{
    ScaledWindow* host = createHostWindow();
    host.testScale     = 1;
    Viewer viewer("Scaled", 400, 300, (__bridge void*) host.contentView);

    for (unsigned scale : {1u, 2u, 3u, 1u}) {
        // what AppKit does when the window goes to another display
        host.testScale = scale;
        [viewOf(viewer) viewDidChangeBackingProperties];
        const Pixels size(400 * scale, 300 * scale);
        if (!check(
                viewer.dpiScale() == vcl::Point2f(scale, scale) &&
                    viewer.width() == 400 && viewer.height() == 300,
                "Wrong scale of the window") ||
            !check(
                waitFor([&] { return viewer.paintedSize == size; }) &&
                    viewer.hasSize(size),
                "The canvas does not have the size in pixels of the new "
                "scale"))
            return false;
    }
    [host close];
    return true;
}

// the position is from the top left corner of the view, in points
NSEvent* nsMouseEvent(
    Viewer&              viewer,
    NSEventType          type,
    double               x,
    double               y,
    NSInteger            clicks = 1,
    NSEventModifierFlags flags  = 0)
{
    NSWindow* window = viewOf(viewer).window;
    return [NSEvent mouseEventWithType:type
                              location:NSMakePoint(x, viewer.height() - y)
                         modifierFlags:flags
                             timestamp:NSProcessInfo.processInfo.systemUptime
                          windowNumber:window.windowNumber
                               context:nil
                           eventNumber:0
                            clickCount:clicks
                              pressure:1];
}

NSEvent* nsScrollEvent(CGScrollEventUnit unit, int x, int y)
{
    CGEventRef cgEvent = CGEventCreateScrollWheelEvent(nullptr, unit, 2, y, x);
    CGEventSetFlags(cgEvent, 0); // not the keys that the user is pressing
    NSEvent* event = [NSEvent eventWithCGEvent:cgEvent];
    CFRelease(cgEvent);
    return event;
}

bool testMouse(Viewer& viewer)
{
    using enum MouseButton::Enum;

    NSView*      view   = viewOf(viewer);
    NSWindow*    window = view.window;
    const double s      = viewer.dpiScale().x();

    auto send = [&](NSEventType          type,
                    double               x,
                    double               y,
                    NSInteger            clicks = 1,
                    NSEventModifierFlags flags  = 0) {
        [window sendEvent:nsMouseEvent(viewer, type, x, y, clicks, flags)];
    };

    viewer.events.clear();
    send(NSEventTypeLeftMouseDown, 10, 20);
    send(NSEventTypeLeftMouseDragged, 30, 50);
    send(NSEventTypeLeftMouseUp, 30, 50);
    if (!checkEvents(
            viewer,
            {mouseEvent("press", LEFT, 10 * s, 20 * s),
             mouseEvent("move", NO_BUTTON, 30 * s, 50 * s),
             mouseEvent("release", LEFT, 30 * s, 50 * s)},
            "a drag"))
        return false;

    send(NSEventTypeRightMouseDown, 10, 20, 1, NSEventModifierFlagCommand);
    send(NSEventTypeRightMouseDragged, 11, 20, 1, NSEventModifierFlagControl);
    send(NSEventTypeRightMouseUp, 11, 20, 1, NSEventModifierFlagShift);
    if (!checkEvents(
            viewer,
            {mouseEvent("press", RIGHT, 10 * s, 20 * s, {KeyModifier::CONTROL}),
             mouseEvent(
                 "move", NO_BUTTON, 11 * s, 20 * s, {KeyModifier::SUPER}),
             mouseEvent(
                 "release", RIGHT, 11 * s, 20 * s, {KeyModifier::SHIFT})},
            "the right button with modifiers"))
        return false;

    // AppKit counts the clicks: each second one is a double click
    for (NSInteger clicks : {1, 2, 3, 4}) {
        send(NSEventTypeLeftMouseDown, 50, 60, clicks);
        send(NSEventTypeLeftMouseUp, 50, 60, clicks);
    }
    const std::string release = mouseEvent("release", LEFT, 50 * s, 60 * s);
    if (!checkEvents(
            viewer,
            {mouseEvent("press", LEFT, 50 * s, 60 * s),
             release,
             mouseEvent("double", LEFT, 50 * s, 60 * s),
             release,
             mouseEvent("press", LEFT, 50 * s, 60 * s),
             release,
             mouseEvent("double", LEFT, 50 * s, 60 * s),
             release},
            "a double click"))
        return false;

    [view mouseMoved:nsMouseEvent(viewer, NSEventTypeMouseMoved, 7, 8, 0)];
    if (!checkEvents(
            viewer,
            {mouseEvent("move", NO_BUTTON, 7 * s, 8 * s)},
            "a move of the mouse"))
        return false;

    // a mouse wheel gives lines, a trackpad gives points
    [view scrollWheel:nsScrollEvent(kCGScrollEventUnitPixel, 3, -7)];
    [view scrollWheel:nsScrollEvent(kCGScrollEventUnitLine, 0, 1)];
    [view scrollWheel:nsScrollEvent(kCGScrollEventUnitPixel, 0, 0)];
    if (!checkEvents(
            viewer,
            {mouseEvent("scroll", NO_BUTTON, 3, -7),
             mouseEvent("scroll", NO_BUTTON, 0, 10)},
            "the scroll of a trackpad and of a wheel"))
        return false;

    // the middle button
    CGEventRef cgEvent = CGEventCreateMouseEvent(
        nullptr, kCGEventOtherMouseDown, CGPointZero, kCGMouseButtonCenter);
    [view otherMouseDown:[NSEvent eventWithCGEvent:cgEvent]];
    CFRelease(cgEvent);
    return check(
        viewer.events.size() == 1 &&
            viewer.events[0].starts_with("press Middle Click"),
        "Wrong event for the middle button");
}

NSEvent* nsKeyEvent(
    Viewer&              viewer,
    NSEventType          type,
    unsigned short       keyCode,
    NSEventModifierFlags flags  = 0,
    bool                 repeat = false)
{
    return [NSEvent keyEventWithType:type
                            location:NSZeroPoint
                       modifierFlags:flags
                           timestamp:NSProcessInfo.processInfo.systemUptime
                        windowNumber:viewOf(viewer).window.windowNumber
                             context:nil
                          characters:@""
         charactersIgnoringModifiers:@""
                           isARepeat:repeat
                             keyCode:keyCode];
}

bool testKeyboard(Viewer& viewer)
{
    NSView*   view   = viewOf(viewer);
    NSWindow* window = view.window;

    auto send = [&](NSEventType          type,
                    unsigned short       keyCode,
                    NSEventModifierFlags flags  = 0,
                    bool                 repeat = false) {
        [window sendEvent:nsKeyEvent(viewer, type, keyCode, flags, repeat)];
    };

    if (!check(
            window.firstResponder == view,
            "The viewer does not receive the keys of its window"))
        return false;

    viewer.events.clear();
    send(NSEventTypeKeyDown, kVK_Space);
    send(NSEventTypeKeyDown, kVK_Space, 0, true);
    send(NSEventTypeKeyUp, kVK_Space);
    if (!checkEvents(
            viewer,
            {keyEvent("press", Key::SPACE),
             keyEvent("press", Key::SPACE),
             keyEvent("release", Key::SPACE)},
            "a key that repeats"))
        return false;

    const std::pair<int, Key::Enum> keys[] = {
        {kVK_Escape,       Key::ESCAPE},
        {kVK_LeftArrow,    Key::LEFT  },
        {kVK_UpArrow,      Key::UP    },
        {kVK_F5,           Key::F5    },
        {kVK_F12,          Key::F12   },
        {kVK_ANSI_Keypad4, Key::NP_4  },
        {kVK_ANSI_Keypad9, Key::NP_9  },
        // the digits, also where they need shift (e.g. French)
        {kVK_ANSI_1,       Key::_1    },
        {kVK_ANSI_0,       Key::_0    },
    };
    for (auto [keyCode, key] : keys) {
        send(NSEventTypeKeyDown, keyCode);
        send(NSEventTypeKeyUp, keyCode);
        if (!checkEvents(
                viewer,
                {keyEvent("press", key), keyEvent("release", key)},
                "a key without a letter"))
            return false;
    }

    // the letter of the layout of the user, not the one of the position
    NSEvent*  letter = nsKeyEvent(viewer, NSEventTypeKeyDown, kVK_ANSI_Q);
    NSString* written =
        [letter charactersByApplyingModifiers:NSEventModifierFlagCommand];
    const unichar   c = [written characterAtIndex:0];
    const Key::Enum letterKey =
        c >= 'a' && c <= 'z' ? Key::Enum(Key::A + (c - 'a')) : Key::UNKNOWN;

    // Command is Control, as in the other window managers of macOS. AppKit
    // does not send the release of a key to the window while Command is down.
    send(NSEventTypeKeyDown, kVK_ANSI_Q, NSEventModifierFlagCommand);
    [NSApp postEvent:nsKeyEvent(
                         viewer,
                         NSEventTypeKeyUp,
                         kVK_ANSI_Q,
                         NSEventModifierFlagCommand)
             atStart:YES];
    waitFor([&] { return viewer.events.size() > 1; }, 1);
    if (!checkEvents(
            viewer,
            {keyEvent("press", letterKey, {KeyModifier::CONTROL}),
             keyEvent("release", letterKey, {KeyModifier::CONTROL})},
            "a letter with Command"))
        return false;

    // both sides of a modifier: it is down until the last one is released
    const NSEventModifierFlags shift = NSEventModifierFlagShift;
    const NSEventModifierFlags left  = NX_DEVICELSHIFTKEYMASK;
    const NSEventModifierFlags right = NX_DEVICERSHIFTKEYMASK;
    send(NSEventTypeFlagsChanged, kVK_Shift, shift | left);
    send(NSEventTypeFlagsChanged, kVK_RightShift, shift | left | right);
    send(NSEventTypeFlagsChanged, kVK_Shift, shift | right);
    send(NSEventTypeFlagsChanged, kVK_RightShift, 0);
    if (!checkEvents(
            viewer,
            {keyEvent("press", Key::SHIFT_KEY, {KeyModifier::SHIFT}),
             keyEvent("release", Key::SHIFT_KEY)},
            "both sides of shift"))
        return false;

    send(NSEventTypeFlagsChanged, kVK_RightCommand, NSEventModifierFlagCommand);
    send(NSEventTypeFlagsChanged, kVK_RightCommand, 0);
    send(NSEventTypeFlagsChanged, kVK_Control, NSEventModifierFlagControl);
    send(NSEventTypeFlagsChanged, kVK_Control, 0);
    send(NSEventTypeFlagsChanged, kVK_Option, NSEventModifierFlagOption);
    send(NSEventTypeFlagsChanged, kVK_Option, 0);
    if (!checkEvents(
            viewer,
            {keyEvent("press", Key::CONTROL_KEY, {KeyModifier::CONTROL}),
             keyEvent("release", Key::CONTROL_KEY),
             keyEvent("press", Key::SUPER_KEY, {KeyModifier::SUPER}),
             keyEvent("release", Key::SUPER_KEY),
             keyEvent("press", Key::ALT_KEY, {KeyModifier::ALT}),
             keyEvent("release", Key::ALT_KEY)},
            "the modifiers"))
        return false;

    // the release of a key that is still down goes to who has the focus now
    for (bool sameWindow : {true, false}) {
        send(NSEventTypeKeyDown, kVK_Space);
        send(NSEventTypeFlagsChanged, kVK_Command, NSEventModifierFlagCommand);
        viewer.events.clear();
        if (sameWindow)
            [window makeFirstResponder:nil];
        else
            [window resignKeyWindow];
        if (!checkEvents(
                viewer,
                {keyEvent("release", Key::SPACE),
                 keyEvent("release", Key::CONTROL_KEY)},
                "the keys down when the focus is lost"))
            return false;
        [window makeFirstResponder:view];
    }
    return true;
}

bool testSeveralWindows(Viewer& first)
{
    Viewer second("Second", 300, 200);
    if (!showAndPaint(second) || !checkIdle(first, "after another one"))
        return false;

    const unsigned firstPaints  = first.paints;
    const unsigned secondPaints = second.paints;
    first.events.clear();
    second.events.clear();
    [viewOf(second).window
        sendEvent:nsMouseEvent(second, NSEventTypeLeftMouseDown, 50, 50)];
    [viewOf(second).window
        sendEvent:nsMouseEvent(second, NSEventTypeLeftMouseUp, 50, 50)];
    return check(
               waitFor([&] { return second.paints > secondPaints; }),
               "An input did not paint its window") &&
           check(
               first.paints == firstPaints && first.events.empty() &&
                   second.events.size() == 2,
               "An input reached another window");
}

bool testApplication()
{
    int  argc  = 0;
    auto app   = std::make_unique<vcl::apple::Application>(argc, nullptr);
    auto later = [](void (^block)()) {
        dispatch_after(
            dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 5),
            dispatch_get_main_queue(),
            block);
    };

    if (!check(app->exec() == 0, "exec() failed without windows"))
        return false;

    // Command Q, for the menu
    NSEvent* quitKey = [NSEvent keyEventWithType:NSEventTypeKeyDown
                                        location:NSZeroPoint
                                   modifierFlags:NSEventModifierFlagCommand
                                       timestamp:0
                                    windowNumber:0
                                         context:nil
                                      characters:@"q"
                     charactersIgnoringModifiers:@"q"
                                       isARepeat:NO
                                         keyCode:kVK_ANSI_Q];

    // the last window closed, then the user that quits
    auto viewer = std::make_unique<Viewer>("Application", 300, 200);
    for (bool quit : {false, true}) {
        viewer->show();
        NSWindow* window = viewOf(*viewer).window;
        prepare(window);
        const unsigned before = viewer->paints;
        later(^{
          if (quit)
              [NSApp postEvent:quitKey atStart:NO];
          else
              [window performClose:nil];
        });
        if (!check(app->exec() == 0, "exec() failed with a window") ||
            !check(viewer->paints > before, "exec() did not paint the window"))
            return false;
    }

    // a viewer may outlive the application
    const unsigned before = closes;
    app.reset();
    const bool closed = closes == before + 1;
    viewer.reset();
    return check(
        closed && closes == before + 1 && closedAlive,
        "The drawers of a viewer that outlives its application were not "
        "closed once, by the application");
}

/**
 * @brief Test the native window manager of macOS, with real windows: when it
 * paints, its size in pixels on displays with different scales, its view inside
 * a window of the application, its input, and its application. The input is
 * sent to the window by the test: the one of the user is ignored.
 */
int main()
{
    if (shouldSkipAppleWindowTest())
        return WINDOW_TEST_SKIP_CODE;
    // AppKit refreshes only the windows that can be seen
    if (CGDisplayIsAsleep(CGMainDisplayID())) {
        std::cerr << "Skipped: the display is asleep\n";
        return WINDOW_TEST_SKIP_CODE;
    }

    @autoreleasepool {
        // without taking the focus from the user
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [NSApp finishLaunching];

        if (!testConstruction())
            return 1;
        {
            Viewer viewer("Viewer", 400, 300);
            if (!showAndPaint(viewer) || !testPaintRequests(viewer) ||
                !testResize(viewer) || !testHidden(viewer) ||
                !testMouse(viewer) || !testKeyboard(viewer) ||
                !testSeveralWindows(viewer))
                return 1;
        }
        if (!testClose() || !testEmbedded() || !testScale() ||
            !testApplication())
            return 1;
    }
    return 0;
}
