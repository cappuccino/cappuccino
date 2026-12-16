@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

/*
    Autolayout counterpart of CPAutosizeDeepPerformance.j: same window, same tree of views, same autoresizing masks
    and same resizes, but the views translate their autoresizing masks into constraints, so the layout is computed by
    the constraint solver.

    A tree of views, SUBVIEWS_COUNT subviews per view on DEPTH levels below the content view (with 3 subviews on
    5 levels, 3 + 9 + 27 + 81 + 243 = 363 views). Each view gets an equal part of its superview (horizontally on even levels, vertically on odd levels), inset by
    INSET points. The views are numbered breadth first and the view i has the autoresizing mask
    (i % 64) | CPViewWidthSizable | CPViewHeightSizable: every view is resized with its superview, so that
    the resizes of the window go down to the leaves.

    At the end of each run, the frames of the views are compared to those of an autosized window resized to the same
    final size, so that the measured time is the time of a real layout.
*/

@implementation CPDeepAutolayoutPerformance : OJTestCase
{
    CPInteger DEPTH;
    CPInteger SUBVIEWS_COUNT;
    CPInteger RUNS_COUNT;
    CPInteger RESIZES_COUNT;
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    DEPTH = 5;
    SUBVIEWS_COUNT = 3;
    RUNS_COUNT = 16;
    RESIZES_COUNT = 250;
}

- (void)testAutolayoutDeepPerf
{
    var dur = 0,
        count = 0;

    for (var i = 0; i < RUNS_COUNT; i++)
    {
        var result = [self _testAutolayoutDeepPerf];
        dur += result.duration;
        count = result.count;
    }

    CPLog.warn(dur + " ms when autolayouting " + RUNS_COUNT + " x " + RESIZES_COUNT + " times a window with " + count + " views (" + SUBVIEWS_COUNT + " subviews per view on " + DEPTH + " levels), using masks (i % 64) | CPViewWidthSizable | CPViewHeightSizable");
}

- (JSObject)_testAutolayoutDeepPerf
{
    var windowRect = CGRectMake(0, 0, 500, 500),
        autolayoutWindow = [[_CPAutolayoutDeepPerformanceWindow alloc] initWithContentRect:windowRect styleMask:CPResizableWindowMask],
        autosizeWindow = [[CPWindow alloc] initWithContentRect:windowRect styleMask:CPResizableWindowMask],
        autolayoutViews = CPDeepPerformanceAddViewTree([autolayoutWindow contentView], DEPTH, SUBVIEWS_COUNT),
        autosizeViews = CPDeepPerformanceAddViewTree([autosizeWindow contentView], DEPTH, SUBVIEWS_COUNT);

    // Engage autolayout in the window.
    [[autolayoutWindow contentView] _engageAutolayout];
    [autolayoutWindow orderFront:self];

    [self assertTrue:[autolayoutWindow isAutolayoutEnabled] message:@"Autolayout should be enabled"];

    [autolayoutWindow setFrame:CGRectMake(0, 0, 600, 600)];
    [[CPRunLoop mainRunLoop] performSelectors];

    var start = new Date();

    for (var k = 1; k <= RESIZES_COUNT; k++)
    {
        var size = 600 + k;
        [autolayoutWindow setFrame:CGRectMake(0, 0, size, size)];
        [[CPRunLoop mainRunLoop] performSelectors];
    }

    var total = new Date() - start;

    // Check that autolayout gives the same result as autoresizing.
    var finalSize = 600 + RESIZES_COUNT;
    [autosizeWindow setFrame:CGRectMake(0, 0, 600, 600)];
    [autosizeWindow setFrame:CGRectMake(0, 0, finalSize, finalSize)];

    var windowSize = [autolayoutWindow frame].size;
    [self assertTrue:CGSizeEqualToSize(windowSize, CGSizeMake(finalSize, finalSize)) message:@"Window size should be " + finalSize + " but was " + CPStringFromSize(windowSize)];

    for (var i = 0; i < autolayoutViews.length; i++)
    {
        var expected = [autosizeViews[i] frame],
            actual = [autolayoutViews[i] frame];

        [self assertTrue:CGRectEqualToRectWithTolerance(expected, actual, 0.01) message:@"View " + i + " (mask " + [autolayoutViews[i] autoresizingMask] + "): frame should be " + CPStringFromRect(expected) + " but was " + CPStringFromRect(actual)];
    }

    [autolayoutWindow close];

    return { duration:total, count:autolayoutViews.length };
}

@end

/*
    Without DOM, -[CPWindow setFrame:] feeds the new size to the layout engine only during a
    live resize (see -[CPWindow _setFrame:display:animate:constrainWidth:constrainHeight:]).
*/
@implementation _CPAutolayoutDeepPerformanceWindow : CPWindow
{
}

- (BOOL)_inLiveResize
{
    return YES;
}

@end

var INSET = 5;

/*
    Adds a tree of views of the given depth below aView, aCount subviews per view, and returns them, numbered breadth
    first: the view i has the autoresizing mask (i % 64) | CPViewWidthSizable | CPViewHeightSizable.
*/
var CPDeepPerformanceAddViewTree = function(aView, aDepth, aCount)
{
    var views = [],
        level = [aView];

    for (var depth = 0; depth < aDepth; depth++)
    {
        var nextLevel = [];

        for (var j = 0; j < level.length; j++)
        {
            var superview = level[j],
                bounds = [superview bounds],
                horizontal = (depth % 2) === 0,
                width = horizontal ? CGRectGetWidth(bounds) / aCount : CGRectGetWidth(bounds),
                height = horizontal ? CGRectGetHeight(bounds) : CGRectGetHeight(bounds) / aCount;

            for (var part = 0; part < aCount; part++)
            {
                var x = horizontal ? part * width : 0,
                    y = horizontal ? 0 : part * height,
                    view = [[CPView alloc] initWithFrame:CGRectMake(x + INSET, y + INSET, width - 2 * INSET, height - 2 * INSET)];

                [view setAutoresizingMask:(views.length % 64) | CPViewWidthSizable | CPViewHeightSizable];
                [superview addSubview:view];

                views.push(view);
                nextLevel.push(view);
            }
        }

        level = nextLevel;
    }

    return views;
};

var CGRectEqualToRectWithTolerance = function(aRect, otherRect, tolerance)
{
    return ABS(aRect.origin.x - otherRect.origin.x) <= tolerance &&
           ABS(aRect.origin.y - otherRect.origin.y) <= tolerance &&
           ABS(aRect.size.width - otherRect.size.width) <= tolerance &&
           ABS(aRect.size.height - otherRect.size.height) <= tolerance;
};
