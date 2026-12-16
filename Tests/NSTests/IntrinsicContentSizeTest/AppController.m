/*
 * AppController.m
 * IntrinsicContentSizeTest
 *
 * Port of Tests/Manual/Autolayout/IntrinsicContentSizeTest/AppController.j.
 */

#import "AppController.h"

@implementation AppController
{
}

- (void)awakeFromNib
{

}

- (IBAction)showAlignRects:(id)sender
{
    [(ContentView *)[self.theWindow contentView] setShowAlignRects:[sender state] == NSControlStateValueOn];
}

// Shows the intrinsicContentSize rects (see AppController.h).
- (IBAction)showIntrinsicSizes:(id)sender:(id)sender
{
    [(ContentView *)[self.theWindow contentView] setShowIntrinsicSize:[sender state] == NSControlStateValueOn];
}

@end

// ContentView draws the frames of its subviews (below the controls). The lines (alignment rects, intrinsic size rects)
// are drawn by an AlignmentOverlayView, its last subview, so they are drawn over the controls.
@implementation ContentView
{
    AlignmentOverlayView *overlayView;
}

// Flipped, like the views in Cappuccino: the origin is at the top left.
- (BOOL)isFlipped
{
    return YES;
}

- (void)awakeFromNib
{
    overlayView = [[AlignmentOverlayView alloc] initWithFrame:[self bounds]];
    [overlayView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
    [self addSubview:overlayView];
}

- (void)setShowAlignRects:(BOOL)show
{
    _showAlignRects = show;
    [overlayView setNeedsDisplay:YES];
}

- (void)setShowIntrinsicSize:(BOOL)show
{
    _showIntrinsicSize = show;
    [overlayView setNeedsDisplay:YES];
}

- (NSArray<NSView *> *)measuredSubviews
{
    return [[self subviews] filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSView *aView, NSDictionary *bindings) {
        return aView != self->overlayView && [aView tag] != 999;
    }]];
}

- (void)drawRect:(NSRect)aRect
{
    [[NSColor colorWithRed:0.8 green:0.8 blue:1 alpha:0.3] setFill];

    for (NSView *aView in [self measuredSubviews])
        NSRectFillUsingOperation([aView frame], NSCompositingOperationSourceOver);
}

@end

// Transparent view over the controls of the ContentView (its superview). It does not receive the events.
// The subviews of the ContentView and the overlay share the same coordinate system (the overlay fills its superview).
@implementation AlignmentOverlayView

// Same coordinate system as the ContentView.
- (BOOL)isFlipped
{
    return YES;
}

// The events go to the controls below.
- (NSView *)hitTest:(NSPoint)aPoint
{
    return nil;
}

- (void)drawRect:(NSRect)aRect
{
    ContentView *contentView = (ContentView *)[self superview];

    for (NSView *aView in [contentView measuredSubviews])
    {
        NSRect alignmentRectForFrame = [aView alignmentRectForFrame:[aView frame]];

        if (contentView.showAlignRects)
            [self strokeRect:alignmentRectForFrame withColor:[NSColor redColor]];

        if (contentView.showIntrinsicSize)
        {
            NSSize intrinsicSize = [aView intrinsicContentSize];

            if (intrinsicSize.width > 0 || intrinsicSize.height > 0)
            {
                NSRect intrinsicRect = NSMakeRect(NSMinX(alignmentRectForFrame), NSMinY(alignmentRectForFrame), MAX(intrinsicSize.width, 0), MAX(intrinsicSize.height, 0));
                [self strokeRect:intrinsicRect withColor:[NSColor blueColor]];
            }
        }
    }
}

- (void)strokeRect:(NSRect)aRect withColor:(NSColor *)aColor
{
    CGFloat offset = 16,
            lw = 1;

    // Lines on the pixels just outside the rect, as in AppController.j.
    CGFloat minx = NSMinX(aRect) - lw / 2,
            maxx = NSMaxX(aRect) + lw / 2,
            miny = NSMinY(aRect) - lw / 2,
            maxy = NSMaxY(aRect) + lw / 2;

    NSBezierPath *path = [NSBezierPath bezierPath];
    [path setLineWidth:lw];
    [path moveToPoint:NSMakePoint(minx - offset, miny)]; [path lineToPoint:NSMakePoint(maxx + offset, miny)];
    [path moveToPoint:NSMakePoint(minx - offset, maxy)]; [path lineToPoint:NSMakePoint(maxx + offset, maxy)];
    [path moveToPoint:NSMakePoint(minx, miny - offset)]; [path lineToPoint:NSMakePoint(minx, maxy + offset)];
    [path moveToPoint:NSMakePoint(maxx, miny - offset)]; [path lineToPoint:NSMakePoint(maxx, maxy + offset)];
    [aColor setStroke];
    [path stroke];

    NSBezierPath *midLine = [NSBezierPath bezierPath];
    [midLine setLineWidth:lw];
    [midLine moveToPoint:NSMakePoint(minx - offset, NSMidY(aRect))];
    [midLine lineToPoint:NSMakePoint(maxx + offset, NSMidY(aRect))];
    [[NSColor greenColor] setStroke];
    [midLine stroke];
}

@end
