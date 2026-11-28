/*
 * AppController.j
 * IntrinsicSizes
 *
 * Created by You on November 6, 2016.
 * Copyright 2016, Your Company All rights reserved.
 */

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

@class AlignmentOverlayView

@implementation AppController : CPObject
{
    @outlet CPWindow    theWindow;
}

- (void)awakeFromCib
{

}

- (IBAction)showAlignRects:(id)sender
{
    [[theWindow contentView] setShowAlignRects:[sender state]];
}

- (IBAction)showIntrinsicSizes:(id)sender
{
    [[theWindow contentView] setShowIntrinsicSize:[sender state]];
}

@end

/*
    ContentView draws the frames of its subviews (below the controls). The lines (alignment rects, intrinsic size rects)
    are drawn by an AlignmentOverlayView, its last subview, so they are drawn over the controls.
*/
@implementation ContentView : CPView
{
    AlignmentOverlayView overlayView;
}

- (void)awakeFromCib
{
    overlayView = [[AlignmentOverlayView alloc] initWithFrame:[self bounds]];
    [overlayView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [overlayView setHitTests:NO];
    [self addSubview:overlayView];
}

- (void)setShowAlignRects:(BOOL)show
{
    [overlayView setShowAlignRects:show];
}

- (void)setShowIntrinsicSize:(BOOL)show
{
    [overlayView setShowIntrinsicSize:show];
}

// The views that are measured: not the checkboxes (tag 999) nor the overlay.
- (CPArray)measuredSubviews
{
    return [[self subviews] filteredArrayUsingBlock:function(aView)
    {
        return aView !== overlayView && [aView tag] !== 999;
    }];
}

- (void)drawRect:(CGRect)aRect
{
    var context = [[CPGraphicsContext currentContext] graphicsPort];

    CGContextSetFillColor(context, [CPColor colorWithRed:0.8 green:0.8 blue:1 alpha: 0.3]);

    [[self measuredSubviews] enumerateObjectsUsingBlock:function(aView, idx, stop)
    {
        CGContextFillRect(context, [aView frame]);
    }];
}

@end

/*
    Transparent view over the controls of the ContentView (its superview). It does not receive the events.
    The subviews of the ContentView and the overlay share the same coordinate system (the overlay fills its superview).
*/
@implementation AlignmentOverlayView : CPView
{
    BOOL showAlignRects;
    BOOL showIntrinsicSize;
}

- (id)initWithFrame:(CGRect)aRect
{
    self = [super initWithFrame:aRect];

    showAlignRects = NO;
    showIntrinsicSize = NO;

    return self;
}

- (void)setShowAlignRects:(BOOL)show
{
    showAlignRects = show;
    [self setNeedsDisplay:YES];
}

- (void)setShowIntrinsicSize:(BOOL)show
{
    showIntrinsicSize = show;
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(CGRect)aRect
{
    if (!showAlignRects && !showIntrinsicSize)
        return;

    var context = [[CPGraphicsContext currentContext] graphicsPort];

    [[[self superview] measuredSubviews] enumerateObjectsUsingBlock:function(aView, idx, stop)
    {
        const alignmentRectForFrame = [aView alignmentRectForFrame:[aView frame]];
        if (showAlignRects) {
            [self strokeRect:alignmentRectForFrame withColor:[CPColor redColor] inContext:context];
        }
        if (showIntrinsicSize) {
            const intrinsicSize = [aView intrinsicContentSize];
            if (intrinsicSize.width > 0 || intrinsicSize.height > 0) {
                const intrinsicRect = CGRectMake(CGRectGetMinX(alignmentRectForFrame), CGRectGetMinY(alignmentRectForFrame), MAX(intrinsicSize.width, 0), MAX(intrinsicSize.height, 0));
                [self strokeRect:intrinsicRect withColor:[CPColor blueColor] inContext:context];
            }
        }
    }];
}

- (void)strokeRect:(CGRect)aRect withColor:(CPColor)aColor inContext:(CPGraphicsContext)aContext
{
    var offset = 16,
        lw = aContext.lineWidth;

    var minx = CGRectGetMinX(aRect),
        maxx = CGRectGetMaxX(aRect),
        miny = CGRectGetMinY(aRect),
        maxy = CGRectGetMaxY(aRect);

    CGContextSetStrokeColor(aContext, aColor);
    CGContextStrokeLineSegments(aContext, [CGPointMake(minx - offset, miny - lw), CGPointMake(maxx + offset, miny - lw),
                                           CGPointMake(minx - offset, maxy), CGPointMake(maxx + offset, maxy),
                                           CGPointMake(minx - lw, miny - offset), CGPointMake(minx - lw, maxy + offset),
                                           CGPointMake(maxx, miny - offset), CGPointMake(maxx, maxy + offset)], 8);

    CGContextBeginPath(aContext);
    CGContextMoveToPoint(aContext, minx - offset, (miny + maxy) / 2);
    CGContextAddLineToPoint(aContext, maxx + offset, (miny + maxy) / 2);
    CGContextClosePath(aContext);
    CGContextSetStrokeColor(aContext, [CPColor greenColor]);
    CGContextStrokePath(aContext);
}

@end
