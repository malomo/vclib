// VCLib - Visual Computing Library
// Copyright (C) 2021-2026 Visual Computing Lab, ISTI - CNR.
//
// This Source Code Form is subject to the terms of the Mozilla Public License,
// v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.

#include <vclib/apple/detail/view.h>

#include <vclib/space/core/point.h>

#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

#include <cmath>

using namespace vcl;
using namespace vcl::apple::detail;

@interface VCLRenderView : NSView

// Null while the View is constructed and destroyed: the events are ignored.
@property(nonatomic) ViewListener* listener;

// The size that the listener knows.
@property(nonatomic) Point2<uint> pixelSize;

@property(nonatomic) BOOL continuousRedraw;

- (CGFloat)scale;
- (void)requestPaint;
- (void)invalidate;

@end

@implementation VCLRenderView {
    CADisplayLink* _displayLink;
    BOOL           _paintRequested;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self == nil)
        return nil;

    self.wantsLayer                = YES;
    self.layerContentsRedrawPolicy = NSViewLayerContentsRedrawNever;

    _displayLink = [self displayLinkWithTarget:self
                                      selector:@selector(refresh)];
    [_displayLink addToRunLoop:NSRunLoop.mainRunLoop
                       forMode:NSRunLoopCommonModes];

    [NSNotificationCenter.defaultCenter
        addObserver:self
           selector:@selector(windowDidChangeOcclusionState:)
               name:NSWindowDidChangeOcclusionStateNotification
             object:nil];
    return self;
}

// The display link retains the view: it must be stopped to release it.
- (void)invalidate
{
    _listener = nullptr;
    [_displayLink invalidate];
}

- (CALayer*)makeBackingLayer
{
    return [CAMetalLayer layer];
}

- (BOOL)isOpaque
{
    return YES;
}

/* Size */

- (CGFloat)scale
{
    return self.window != nil ? self.window.backingScaleFactor :
                                NSScreen.mainScreen.backingScaleFactor;
}

- (void)updatePixelSize
{
    // without area there is nothing to draw on
    if (_listener == nullptr || NSIsEmptyRect(self.bounds))
        return;

    const CGFloat      scale = self.scale;
    const Point2<uint> size(
        std::lround(self.bounds.size.width * scale),
        std::lround(self.bounds.size.height * scale));
    if (size == _pixelSize)
        return;

    _pixelSize = size;
    _listener->onViewResize(size.x(), size.y());
    [self requestPaint];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self updatePixelSize];
    // AppKit shows the new size when this function returns
    if (self.inLiveResize)
        [self paint];
}

- (void)viewDidChangeBackingProperties
{
    [super viewDidChangeBackingProperties];
    [self updatePixelSize];
}

- (void)viewDidMoveToWindow
{
    [super viewDidMoveToWindow];
    if (self.window != nil) {
        [self updatePixelSize];
        _displayLink.paused = NO;
    }
}

/* Painting */

- (void)requestPaint
{
    _paintRequested     = YES;
    _displayLink.paused = NO;
}

- (void)setContinuousRedraw:(BOOL)enabled
{
    _continuousRedraw   = enabled;
    _displayLink.paused = NO;
}

// Called at each refresh of the display, also if other windows cover the one of
// the view: a request waits until it can be seen.
- (void)refresh
{
    const bool visible =
        self.window.occlusionState & NSWindowOcclusionStateVisible;
    if (visible && (_paintRequested || _continuousRedraw))
        [self paint];
    else
        _displayLink.paused = YES;
}

- (void)windowDidChangeOcclusionState:(NSNotification*)notification
{
    if (notification.object == self.window)
        _displayLink.paused = NO;
}

- (void)paint
{
    // the parent may have another size than the one given at the construction
    [self updatePixelSize];
    if (_listener == nullptr || NSIsEmptyRect(self.bounds))
        return;

    _paintRequested = NO;
    _listener->onViewPaint();
}

@end

namespace vcl::apple::detail {

struct View::Native
{
    VCLRenderView* view;
    NSWindow*      window; // only if opened for the view
    std::string    title;

    // the view may have been placed elsewhere after the window was opened
    NSWindow* ownWindow() const { return view.window == window ? window : nil; }
};

View::View(
    ViewListener&      listener,
    const std::string& title,
    uint               width,
    uint               height,
    void*              parent) : mNative(std::make_unique<Native>())
{
    [NSApplication sharedApplication];

    mNative->view =
        [[VCLRenderView alloc] initWithFrame:NSMakeRect(0, 0, width, height)];
    setTitle(title);

    if (parent != nullptr) {
        NSView* parentView  = (__bridge NSView*) parent;
        mNative->view.frame = parentView.bounds;
        mNative->view.autoresizingMask =
            NSViewWidthSizable | NSViewHeightSizable;
        [parentView addSubview:mNative->view];
    }

    // the listener was constructed with this size
    const CGFloat pixels    = mNative->view.scale;
    mNative->view.pixelSize = Point2<uint>(width * pixels, height * pixels);
    mNative->view.listener  = &listener;
    [mNative->view requestPaint];
}

View::~View()
{
    [mNative->view invalidate];
    [mNative->view removeFromSuperview];
    [mNative->window close];
}

void* View::nativeView() const
{
    return (__bridge void*) mNative->view;
}

std::string View::title() const
{
    return mNative->title;
}

void View::setTitle(const std::string& title)
{
    mNative->title        = title;
    mNative->window.title = @(title.c_str()) ?: @"";
}

uint View::width() const
{
    return std::lround(mNative->view.bounds.size.width);
}

uint View::height() const
{
    return std::lround(mNative->view.bounds.size.height);
}

void View::resize(uint width, uint height)
{
    const NSSize size = NSMakeSize(width, height);
    if (NSWindow* window = mNative->ownWindow())
        [window setContentSize:size];
    else
        [mNative->view setFrameSize:size];
}

float View::scale() const
{
    return mNative->view.scale;
}

void View::show()
{
    VCLRenderView* view = mNative->view;
    if (view.superview == nil) {
        if (mNative->window == nil) {
            mNative->window = [[NSWindow alloc]
                initWithContentRect:view.frame
                          styleMask:NSWindowStyleMaskTitled |
                                    NSWindowStyleMaskClosable |
                                    NSWindowStyleMaskMiniaturizable |
                                    NSWindowStyleMaskResizable
                            backing:NSBackingStoreBuffered
                              defer:NO];
            // closed by the user, it can be shown again
            mNative->window.releasedWhenClosed = NO;
            setTitle(mNative->title);

            // each new window a bit below the previous one
            static NSPoint position = NSZeroPoint;
            [mNative->window center];
            position = [mNative->window cascadeTopLeftFromPoint:position];
        }
        mNative->window.contentView = view;
    }

    view.hidden = NO;
    [mNative->ownWindow() makeKeyAndOrderFront:nil];
    requestPaint();
}

void View::showMaximized()
{
    show();
    NSWindow* window = mNative->ownWindow();
    if (!window.zoomed)
        [window zoom:nil];
}

void View::hide()
{
    if (NSWindow* window = mNative->ownWindow())
        [window orderOut:nil];
    else
        mNative->view.hidden = YES;
}

bool View::isMinimized() const
{
    return mNative->view.window.miniaturized;
}

void View::requestPaint()
{
    [mNative->view requestPaint];
}

void View::setContinuousRedraw(bool enabled)
{
    mNative->view.continuousRedraw = enabled;
}

} // namespace vcl::apple::detail
