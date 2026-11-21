@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

/*
    Autolayout counterpart of CPAutosizePerformance.j: same window, same views, same
    autoresizing masks and same resizes, but the content view translates its autoresizing
    mask into constraints, so the layout is computed by the constraint solver.

    At the end of each run, the frames of the views are compared to those of an autosized
    window resized to the same final size, so that the measured time is the time of a real
    layout.
*/

@implementation CPAutolayoutPerformance : OJTestCase
{
    CPInteger NUMBER_OF_VIEWS;
    CPInteger RESIZES_COUNT;
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    NUMBER_OF_VIEWS = 50;
    RESIZES_COUNT = 250;
}

- (void)testAutolayoutPerf
{
    var dur = 0;

    for (var i = 0; i < 64; i++)
    {
        dur += [self _testAutolayoutPerfWithMask:i];
    }

    CPLog.warn(dur + " ms when autolayouting " + RESIZES_COUNT + " times a window with " + NUMBER_OF_VIEWS + " views, using masks 0 to 63");
}

- (CPInteger)_testAutolayoutPerfWithMask:(CPInteger)aMask
{
    var windowRect = CGRectMake(0, 0, 500, 500),
        autolayoutWindow = [[_CPAutolayoutPerformanceWindow alloc] initWithContentRect:windowRect styleMask:CPResizableWindowMask],
        autosizeWindow = [[CPWindow alloc] initWithContentRect:windowRect styleMask:CPResizableWindowMask],
        autolayoutViews = [self _addViewsWithMask:aMask toWindow:autolayoutWindow],
        autosizeViews = [self _addViewsWithMask:aMask toWindow:autosizeWindow];

    // Engage autolayout in the window.
    [[autolayoutWindow contentView] setTranslatesAutoresizingMaskIntoConstraints:YES];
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
    [autosizeWindow setFrame:CGRectMake(0, 0, finalSize, finalSize)];

    var windowSize = [autolayoutWindow frame].size;
    [self assertTrue:CGSizeEqualToSize(windowSize, CGSizeMake(finalSize, finalSize)) message:@"Mask " + aMask + ": window size should be " + finalSize + " but was " + CPStringFromSize(windowSize)];

    for (var i = 0; i < NUMBER_OF_VIEWS; i++)
    {
        var expected = [autosizeViews[i] frame],
            actual = [autolayoutViews[i] frame];

        [self assertTrue:CGRectEqualToRectWithTolerance(expected, actual, 0.01) message:@"Mask " + aMask + ", view " + i + ": frame should be " + CPStringFromRect(expected) + " but was " + CPStringFromRect(actual)];
    }

    [autolayoutWindow close];

    //CPLog.warn("AutosizingMask " + aMask + " -setFrame: avg=" + (total/ RESIZES_COUNT) + " ms. Total = " + total + " ms.");

    return total;
}

- (CPArray)_addViewsWithMask:(CPInteger)aMask toWindow:(CPWindow)aWindow
{
    var views = [];

    for (var i = 0; i < NUMBER_OF_VIEWS; i++)
    {
        var x = (i % 10) * 50,
            y = FLOOR(i / 10) * 50,
            rect = CGRectMake(x, y, 50, 50);

        var view = [[CPView alloc] initWithFrame:rect];
        [view setAutoresizingMask:aMask];
        [[aWindow contentView] addSubview:view];
        views.push(view);
    }

    return views;
}

@end

/*
    Without DOM, -[CPWindow setFrame:] feeds the new size to the layout engine only during a
    live resize (see -[CPWindow _setFrame:display:animate:constrainWidth:constrainHeight:]).
*/
@implementation _CPAutolayoutPerformanceWindow : CPWindow
{
}

- (BOOL)_inLiveResize
{
    return YES;
}

@end

var CGRectEqualToRectWithTolerance = function(aRect, otherRect, tolerance)
{
    return ABS(aRect.origin.x - otherRect.origin.x) <= tolerance &&
           ABS(aRect.origin.y - otherRect.origin.y) <= tolerance &&
           ABS(aRect.size.width - otherRect.size.width) <= tolerance &&
           ABS(aRect.size.height - otherRect.size.height) <= tolerance;
};
