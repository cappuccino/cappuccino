@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

/*
    Deep counterpart of CPAutosizePerformance.j: instead of 50 subviews of the content view, a tree of views,
    SUBVIEWS_COUNT subviews per view on DEPTH levels below the content view (with 3 subviews on 5 levels,
    3 + 9 + 27 + 81 + 243 = 363 views).

    Each view gets an equal part of its superview (horizontally on even levels, vertically on odd levels), inset by
    INSET points. The views are numbered breadth first and the view i has the autoresizing mask
    (i % 64) | CPViewWidthSizable | CPViewHeightSizable: every view is resized with its superview, so that
    the resizes of the window go down to the leaves.
*/

@implementation CPDeepAutosizePerformance : OJTestCase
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

- (void)testAutosizeDeepPerf
{
    var dur = 0,
        count = 0;

    for (var i = 0; i < RUNS_COUNT; i++)
    {
        var result = [self _testAutosizeDeepPerf];
        dur += result.duration;
        count = result.count;
    }

    CPLog.warn(dur + " ms when autosizing " + RUNS_COUNT + " x " + RESIZES_COUNT + " times a window with " + count + " views (" + SUBVIEWS_COUNT + " subviews per view on " + DEPTH + " levels), using masks (i % 64) | CPViewWidthSizable | CPViewHeightSizable");
}

- (JSObject)_testAutosizeDeepPerf
{
    var windowRect = CGRectMake(0, 0, 500, 500),
        autosizeWindow = [[CPWindow alloc] initWithContentRect:windowRect styleMask:CPResizableWindowMask],
        views = CPDeepPerformanceAddViewTree([autosizeWindow contentView], DEPTH, SUBVIEWS_COUNT);

    [autosizeWindow setFrame:CGRectMake(0, 0, 600, 600)];

    var start = new Date();

    for (var k = 1; k <= RESIZES_COUNT; k++)
    {
        var size = 600 + k;
        [autosizeWindow setFrame:CGRectMake(0, 0, size, size)];
        [[CPRunLoop mainRunLoop] performSelectors];
    }

    var total = new Date() - start;

    [autosizeWindow close];

    return { duration:total, count:views.length };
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
