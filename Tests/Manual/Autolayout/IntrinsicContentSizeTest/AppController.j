/*
 * AppController.j
 * IntrinsicSizes
 *
 * Created by You on November 6, 2016.
 * Copyright 2016, Your Company All rights reserved.
 */

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

@implementation AppController : CPObject
{
    @outlet CPWindow    theWindow;
    CPMutableArray fittingConstraints;
}

- (void)awakeFromCib
{
    // This is called when the cib is done loading.
    // You can implement this method on any object instantiated from a Cib.
    // It's a useful hook for setting up current UI values, and other things.

    // In this case, we want the window from Cib to become our full browser window
    [theWindow setFullPlatformWindow:YES];

    fittingConstraints = @[];
    var contentView = [theWindow contentView];

    [[contentView subviews] enumerateObjectsUsingBlock:function(aView, idx, stop)
    {
        let fittingSize = [aView fittingSize];
        console.log("%c" + [aView _autolayoutId] + " fitting size:" + CPStringFromSize(fittingSize), "color:salmon;font-weight:bolder");
        let wConstraint = [CPLayoutConstraint constraintWithItem:aView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:NULL attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:fittingSize.width];
        [wConstraint setPriority:999];
        let hConstraint = [CPLayoutConstraint constraintWithItem:aView attribute:CPLayoutAttributeHeight relatedBy:CPLayoutRelationEqual toItem:NULL attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:fittingSize.height];
        [hConstraint setPriority:999];
        [fittingConstraints addObjectsFromArray:@[wConstraint, hConstraint]];
    }];
}

- (IBAction)showAlignRects:(id)sender
{
    [[theWindow contentView] setShowAlignRects:[sender state]];
}

- (IBAction)fitAll:(id)sender
{
    [[theWindow contentView] setShowIntrinsicSize:[sender state]];
}

@end

@implementation ContentView : CPView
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
    var context = [[CPGraphicsContext currentContext] graphicsPort];

    [[self subviews] enumerateObjectsUsingBlock:function(aView, idx, stop)
    {
        if ([aView tag] !== 999) {
            const frame = [aView frame];
            CGContextSetFillColor(context, [CPColor colorWithRed:0.8 green:0.8 blue:1 alpha: 0.3]);
            CGContextFillRect(context, frame);

            const alignmentRectForFrame = [aView alignmentRectForFrame:frame];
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
    CGContextSetBlendMode(kCGBlendModeDestinationAtop);
    CGContextSetStrokeColor(aContext, [CPColor greenColor]);
    CGContextStrokePath(aContext);
}

@end
