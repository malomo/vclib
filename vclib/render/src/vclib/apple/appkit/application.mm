// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#include <vclib/apple/application.h>

#include "view.h"

#include <vclib/bgfx/context.h>

#import <AppKit/AppKit.h>

@interface VCLApplicationDelegate : NSObject <NSApplicationDelegate>
@end

@implementation VCLApplicationDelegate

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication*)app
{
    return YES;
}

// AppKit would call exit(): return from exec() instead, so that the objects of
// main() are destroyed
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication*)app
{
    [app stop:nil];
    // the loop stops only after an event
    [app postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined
                                      location:NSZeroPoint
                                 modifierFlags:0
                                     timestamp:0
                                  windowNumber:0
                                       context:nil
                                       subtype:0
                                         data1:0
                                         data2:0]
           atStart:YES];
    return NSTerminateCancel;
}

- (BOOL)applicationSupportsSecureRestorableState:(NSApplication*)app
{
    return YES;
}

@end

namespace vcl::apple {

namespace {

bool hasOpenWindow()
{
    for (NSWindow* window in NSApp.windows) {
        if (window.visible || window.miniaturized)
            return true;
    }
    return false;
}

NSMenu* createMenu()
{
    NSMenu* menu = [[NSMenu alloc] init];
    [menu addItemWithTitle:[@"Quit "
                               stringByAppendingString:NSProcessInfo.processInfo
                                                           .processName]
                    action:@selector(terminate:)
             keyEquivalent:@"q"];

    NSMenuItem* item = [[NSMenuItem alloc] init];
    item.submenu     = menu;

    NSMenu* bar = [[NSMenu alloc] init];
    [bar addItem:item];
    return bar;
}

} // namespace

Application::Application(int& /*argc*/, char** /*argv*/)
{
}

Application::~Application()
{
    detail::closeViews();
    Context::shutdown();
}

int Application::exec()
{
    @autoreleasepool {
        if (!hasOpenWindow())
            return 0;

        // the delegate is not retained by the application
        VCLApplicationDelegate* delegate =
            [[VCLApplicationDelegate alloc] init];
        NSApp.delegate = delegate;

        if (NSApp.mainMenu == nil)
            NSApp.mainMenu = createMenu();

        // a program without a bundle is not in the Dock by default
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp activate];
        [NSApp run];

        NSApp.delegate = nil;
    }
    return 0;
}

} // namespace vcl::apple
