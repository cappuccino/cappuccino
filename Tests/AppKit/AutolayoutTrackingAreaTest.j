/*
    Tracking areas of the views laid out by the layout engine.

    During -[CPView layoutSubtreeIfNeeded], the frames computed by the engine are set with the tracking areas updates
    inhibited (each -setFrameOrigin: and -setFrameSize: would update the tracking areas of the view and of its
    subtree); the tracking areas are updated once at the end of the pass.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
@import <AppKit/CPTrackingArea.j>
#include "macros.h"

[CPApplication sharedApplication];

/*
    A view owning a tracking area that is not in the visible rect: like in Cocoa, it creates the area again for its
    bounds in -updateTrackingAreas.
*/
@implementation TrackingAreaCountingView : CPView
{
    CPInteger      updateCount @accessors;
    CPTrackingArea boundsArea  @accessors;
}

- (void)updateTrackingAreas
{
    updateCount++;

    if (boundsArea)
        [self removeTrackingArea:boundsArea];

    boundsArea = [[CPTrackingArea alloc] initWithRect:[self bounds]
                                              options:CPTrackingMouseEnteredAndExited | CPTrackingActiveInKeyWindow
                                                owner:self
                                             userInfo:nil];
    [self addTrackingArea:boundsArea];

    [super updateTrackingAreas];
}

@end

@implementation AutolayoutTrackingAreaTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 400, 200) styleMask:CPBorderlessWindowMask];
    contentView = [theWindow contentView];
    [contentView _engageAutolayout];
    [theWindow orderFront:self];
    [self layout];
}

- (void)layout
{
    [[CPRunLoop mainRunLoop] performSelectors];
}

- (CPView)addViewOfClass:(Class)aClass toView:(CPView)aSuperview
{
    var view = [[aClass alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [aSuperview addSubview:view];

    return view;
}

- (CGRect)windowRectOfView:(CPView)aView
{
    return [aView convertRect:[aView bounds] toView:[theWindow _windowView]];
}

/*
    Three views in a row, of the same width, and a subview filling the first one. Returns the leading and width
    constraints: changing them changes the origin and the size of the views.
*/
- (CPArray)activateRowOfViews:(CPArray)views child:(CPView)aChild
{
    var first = views[0],
        leading = [[first leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10],
        width = [[first widthAnchor] constraintEqualToConstant:50],
        constraints = [leading, width];

    [views enumerateObjectsUsingBlock:function(aView, anIndex)
    {
        [constraints addObject:[[aView topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:10]];
        [constraints addObject:[[aView heightAnchor] constraintEqualToConstant:40]];

        if (anIndex > 0)
        {
            [constraints addObject:[[aView leftAnchor] constraintEqualToAnchor:[views[anIndex - 1] rightAnchor] constant:10]];
            [constraints addObject:[[aView widthAnchor] constraintEqualToAnchor:[first widthAnchor]]];
        }
    }];

    [constraints addObjectsFromArray:@[
        [[aChild leftAnchor] constraintEqualToAnchor:[first leftAnchor]],
        [[aChild topAnchor] constraintEqualToAnchor:[first topAnchor]],
        [[aChild rightAnchor] constraintEqualToAnchor:[first rightAnchor]],
        [[aChild bottomAnchor] constraintEqualToAnchor:[first bottomAnchor]]
    ]];

    [CPLayoutConstraint activateConstraints:constraints];

    return @[leading, width];
}

- (void)testEachOwnerUpdatesItsTrackingAreasOnceByLayoutPass
{
    var views = [0, 1, 2].map(function() { return [self addViewOfClass:[TrackingAreaCountingView class] toView:contentView]; }),
        child = [self addViewOfClass:[TrackingAreaCountingView class] toView:views[0]],
        changed = [child].concat(views),
        leadingAndWidth = [self activateRowOfViews:views child:child];

    [self layout];
    XCTAssertEqualRect([views[2] frame], CGRectMake(130, 10, 50, 40));

    [changed makeObjectsPerformSelector:@selector(setUpdateCount:) withObject:0];

    [leadingAndWidth[0] setConstant:20];
    [leadingAndWidth[1] setConstant:60];
    [self layout];

    XCTAssertEqualRect([views[2] frame], CGRectMake(160, 10, 60, 40));
    XCTAssertEqualRect([child frame], CGRectMake(0, 0, 60, 40));

    [changed enumerateObjectsUsingBlock:function(aView)
    {
        // The origin and the size of the view changed, and its superview or subview too: one update.
        XCTAssertEqual([aView updateCount], 1);
        // The area created again in -updateTrackingAreas is in the new frame.
        XCTAssertEqualRect([[aView boundsArea] windowRect], [self windowRectOfView:aView]);
    }];
}

- (void)testTheTrackingAreasInTheVisibleRectFollowTheNewFrames
{
    var views = [0, 1, 2].map(function() { return [self addViewOfClass:[CPView class] toView:contentView]; }),
        child = [self addViewOfClass:[CPView class] toView:views[0]],
        changed = [child].concat(views),
        leadingAndWidth = [self activateRowOfViews:views child:child],
        areas = changed.map(function(aView)
        {
            var area = [[CPTrackingArea alloc] initWithRect:CGRectMakeZero()
                                                    options:CPTrackingMouseEnteredAndExited | CPTrackingActiveInKeyWindow | CPTrackingInVisibleRect
                                                      owner:aView
                                                   userInfo:nil];
            [aView addTrackingArea:area];

            return area;
        });

    [self layout];

    [leadingAndWidth[0] setConstant:20];
    [leadingAndWidth[1] setConstant:60];
    [self layout];

    XCTAssertEqualRect([views[2] frame], CGRectMake(160, 10, 60, 40));

    [changed enumerateObjectsUsingBlock:function(aView, anIndex)
    {
        XCTAssertEqualRect([areas[anIndex] windowRect], [self windowRectOfView:aView]);
    }];
}

// The updates already inhibited (by an ancestor in -setFrame:) are left to the one that inhibited them.
- (void)testTheTrackingAreasUpdatesAlreadyInhibitedStayInhibited
{
    var views = [0, 1, 2].map(function() { return [self addViewOfClass:[TrackingAreaCountingView class] toView:contentView]; }),
        child = [self addViewOfClass:[TrackingAreaCountingView class] toView:views[0]],
        changed = [child].concat(views),
        leadingAndWidth = [self activateRowOfViews:views child:child];

    [self layout];
    [changed makeObjectsPerformSelector:@selector(setUpdateCount:) withObject:0];

    [theWindow _setInhibitUpdateTrackingAreas:YES];
    [leadingAndWidth[1] setConstant:60];
    [[theWindow _windowView] layoutSubtreeIfNeeded];

    XCTAssertEqualRect([views[2] frame], CGRectMake(150, 10, 60, 40));
    XCTAssertTrue(theWindow._inhibitUpdateTrackingAreas);
    [changed enumerateObjectsUsingBlock:function(aView)
    {
        XCTAssertEqual([aView updateCount], 0);
    }];

    [theWindow _setInhibitUpdateTrackingAreas:NO];
}

/*
    Not a priority: -layoutSubtreeIfNeeded sent explicitly to a view other than the window view. The final update of
    the tracking areas is limited to the subtree of the view, while the engine of the window may change the frames of
    views outside of it: their tracking areas keep their previous rects.

- (void)testTheTrackingAreasOfAViewMovedOutsideOfTheLaidOutSubtreeFollowItsNewFrame
{
    var views = [0, 1, 2].map(function() { return [self addViewOfClass:[CPView class] toView:contentView]; }),
        child = [self addViewOfClass:[CPView class] toView:views[0]],
        last = views[2],
        area = [[CPTrackingArea alloc] initWithRect:CGRectMakeZero()
                                            options:CPTrackingMouseEnteredAndExited | CPTrackingActiveInKeyWindow | CPTrackingInVisibleRect
                                              owner:last
                                           userInfo:nil];

    [last addTrackingArea:area];
    [self activateRowOfViews:views child:child];
    [self layout];

    // A constraint held by the first view: its subtree needs a constraints update, the last view moves.
    var firstWidth = [[[views[0] constraints] filteredArrayUsingBlock:function(aConstraint)
    {
        return [aConstraint firstAttribute] === CPLayoutAttributeWidth && [aConstraint secondItem] == nil;
    }] firstObject];

    [firstWidth setConstant:60];
    [views[0] layoutSubtreeIfNeeded];

    XCTAssertEqualRect([last frame], CGRectMake(150, 10, 60, 40));
    XCTAssertEqualRect([area windowRect], [self windowRectOfView:last]);
}
*/

@end
