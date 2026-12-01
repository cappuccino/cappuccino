/*
    The path to the tracking areas of a view hierarchy.

    Each view counts its direct subviews having tracking areas in their subtree (_subtreeHasTrackingAreasCount). The
    tracking areas updates (-_updateTrackingAreasWithRecursion:) walk only the subviews on this path.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPTrackingArea.j>

[CPApplication sharedApplication];

var visitedViews = [];

// Records the views visited by the tracking areas updates.
@implementation TrackingAreaVisitedView : CPView

- (void)_updateTrackingAreasWithRecursion:(BOOL)shouldCallRecursively withReferencingSuperViewVisibleRect:(CGRect)aRect
{
    visitedViews.push(self);
    [super _updateTrackingAreasWithRecursion:shouldCallRecursively withReferencingSuperViewVisibleRect:aRect];
}

@end

// Creates its tracking area again for its bounds in -updateTrackingAreas, like in Cocoa.
@implementation TrackingAreaRecreatingView : TrackingAreaVisitedView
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

@implementation CPViewTrackingAreaTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
}

- (void)setUp
{
    visitedViews = [];
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 400, 300) styleMask:CPBorderlessWindowMask];
    contentView = [theWindow contentView];
    [theWindow orderFront:self];
}

- (CPView)viewOfClass:(Class)aClass frame:(CGRect)aFrame inView:(CPView)aSuperview
{
    var view = [[aClass alloc] initWithFrame:aFrame];
    [aSuperview addSubview:view];

    return view;
}

- (CPTrackingArea)addVisibleRectAreaToView:(CPView)aView
{
    var area = [[CPTrackingArea alloc] initWithRect:CGRectMakeZero()
                                            options:CPTrackingMouseEnteredAndExited | CPTrackingActiveInKeyWindow | CPTrackingInVisibleRect
                                              owner:aView
                                           userInfo:nil];
    [aView addTrackingArea:area];

    return area;
}

// Checks the count of each view of the hierarchy against its subviews.
- (void)assertCountsInSubtreeOfView:(CPView)aView
{
    var expected = 0,
        subviews = [aView subviews];

    for (var i = 0; i < subviews.length; i++)
    {
        [self assertCountsInSubtreeOfView:subviews[i]];

        if ([subviews[i] trackingAreas].length > 0 || subviews[i]._subtreeHasTrackingAreasCount > 0)
            expected++;
    }

    [self assert:expected equals:aView._subtreeHasTrackingAreasCount message:[aView description] + " counts its subviews having tracking areas"];
}

- (CGRect)windowRectOfVisibleRectOfView:(CPView)aView
{
    return [aView convertRect:[aView visibleRect] toView:[theWindow _windowView]];
}

- (void)testThePathLightsUpWhenADeepViewGainsItsFirstAreaAndTurnsOffWhenItLosesItsLast
{
    var container = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 200, 200) inView:contentView],
        middle = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 100, 100) inView:container],
        leaf = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 50, 50) inView:middle];

    [self assertFalse:[container _hasTrackingAreasInSubtree]];

    var first = [self addVisibleRectAreaToView:leaf],
        second = [self addVisibleRectAreaToView:leaf];

    [self assertTrue:[container _hasTrackingAreasInSubtree]];
    [self assert:1 equals:middle._subtreeHasTrackingAreasCount];
    [self assertCountsInSubtreeOfView:[theWindow _windowView]];

    [leaf removeTrackingArea:first];
    [self assertTrue:[container _hasTrackingAreasInSubtree]];

    [leaf removeTrackingArea:second];
    [self assertFalse:[container _hasTrackingAreasInSubtree]];
    [self assertFalse:[middle _hasTrackingAreasInSubtree]];
    [self assertCountsInSubtreeOfView:[theWindow _windowView]];
}

- (void)testMovingASubtreeWithAreasMovesThePath
{
    var left = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 100, 100) inView:contentView],
        right = [self viewOfClass:[CPView class] frame:CGRectMake(100, 0, 100, 100) inView:contentView],
        moved = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 50, 50) inView:left],
        leaf = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 20, 20) inView:moved];

    [self addVisibleRectAreaToView:leaf];
    [self assertTrue:[left _hasTrackingAreasInSubtree]];

    [right addSubview:moved];
    [self assertFalse:[left _hasTrackingAreasInSubtree]];
    [self assertTrue:[right _hasTrackingAreasInSubtree]];
    [self assertCountsInSubtreeOfView:[theWindow _windowView]];

    // Moving it in the same superview does not count it twice.
    [right addSubview:[self viewOfClass:[CPView class] frame:CGRectMakeZero() inView:right]];
    [right addSubview:moved positioned:CPWindowBelow relativeTo:nil];
    [self assert:1 equals:right._subtreeHasTrackingAreasCount];

    [moved removeFromSuperview];
    [self assertFalse:[right _hasTrackingAreasInSubtree]];
    [self assertTrue:[moved _hasTrackingAreasInSubtree]];
    [self assertCountsInSubtreeOfView:[theWindow _windowView]];
}

- (void)testOnlyTheSubviewsOnThePathAreVisited
{
    // The subtree without area comes first: the walk does not stop before it.
    var container = [self viewOfClass:[TrackingAreaVisitedView class] frame:CGRectMake(0, 0, 300, 200) inView:contentView],
        withoutArea = [self viewOfClass:[TrackingAreaVisitedView class] frame:CGRectMake(100, 0, 100, 100) inView:container],
        withoutAreaLeaf = [self viewOfClass:[TrackingAreaVisitedView class] frame:CGRectMake(0, 0, 50, 50) inView:withoutArea],
        withArea = [self viewOfClass:[TrackingAreaVisitedView class] frame:CGRectMake(0, 0, 100, 100) inView:container],
        leaf = [self viewOfClass:[TrackingAreaVisitedView class] frame:CGRectMake(0, 0, 50, 50) inView:withArea],
        area = [self addVisibleRectAreaToView:leaf];

    visitedViews = [];
    [container setFrameOrigin:CGPointMake(10, 20)];

    [self assert:3 equals:visitedViews.length];
    [self assertTrue:[visitedViews containsObjectIdenticalTo:leaf]];
    [self assertFalse:[visitedViews containsObjectIdenticalTo:withoutArea]];
    [self assertFalse:[visitedViews containsObjectIdenticalTo:withoutAreaLeaf]];
    [self assertTrue:CGRectEqualToRect([area windowRect], [self windowRectOfVisibleRectOfView:leaf]) message:"Rect should be " + CPStringFromRect([self windowRectOfVisibleRectOfView:leaf]) + " but was " + CPStringFromRect([area windowRect])];

    // Without any tracking area in the subtree, nothing is visited.
    visitedViews = [];
    [withoutArea setFrameOrigin:CGPointMake(120, 0)];
    [self assert:0 equals:visitedViews.length];
}

- (void)testTheAreasInTheVisibleRectFollowAScrolledOrMovedAncestor
{
    var container = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 200, 200) inView:contentView],
        clipping = [self viewOfClass:[CPView class] frame:CGRectMake(10, 10, 100, 100) inView:container],
        leaf = [self viewOfClass:[CPView class] frame:CGRectMake(50, 50, 100, 100) inView:clipping],
        area = [self addVisibleRectAreaToView:leaf];

    [self assertTrue:CGRectEqualToRect([area windowRect], CGRectMake(60, 60, 50, 50)) message:"Rect should be " + CPStringFromRect(CGRectMake(60, 60, 50, 50)) + " but was " + CPStringFromRect([area windowRect])];

    [container setFrameOrigin:CGPointMake(30, 40)];
    [self assertTrue:CGRectEqualToRect([area windowRect], CGRectMake(90, 100, 50, 50)) message:"Rect should be " + CPStringFromRect(CGRectMake(90, 100, 50, 50)) + " but was " + CPStringFromRect([area windowRect])];

    [clipping setBoundsOrigin:CGPointMake(25, 25)];
    [self assertTrue:CGRectEqualToRect([area windowRect], [self windowRectOfVisibleRectOfView:leaf]) message:"Rect should be " + CPStringFromRect([self windowRectOfVisibleRectOfView:leaf]) + " but was " + CPStringFromRect([area windowRect])];
    [self assertTrue:CGRectEqualToRect([area windowRect], CGRectMake(65, 75, 75, 75)) message:"Rect should be " + CPStringFromRect(CGRectMake(65, 75, 75, 75)) + " but was " + CPStringFromRect([area windowRect])];
}

// The rect of an area that is not InVisibleRect is fixed in the view: its window rect follows the view, even when the owner does not create it again.
- (void)testTheAreasNotInTheVisibleRectFollowAMovedAncestor
{
    var container = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 200, 200) inView:contentView],
        clipping = [self viewOfClass:[CPView class] frame:CGRectMake(10, 10, 100, 100) inView:container],
        leaf = [self viewOfClass:[CPView class] frame:CGRectMake(50, 50, 100, 100) inView:clipping],
        area = [[CPTrackingArea alloc] initWithRect:CGRectMake(5, 5, 80, 80)
                                            options:CPTrackingMouseEnteredAndExited | CPTrackingActiveInKeyWindow
                                              owner:leaf
                                           userInfo:nil];

    [leaf addTrackingArea:area];
    [self assertTrue:CGRectEqualToRect([area windowRect], CGRectMake(65, 65, 80, 80)) message:"Rect should be " + CPStringFromRect(CGRectMake(65, 65, 80, 80)) + " but was " + CPStringFromRect([area windowRect])];

    [container setFrameOrigin:CGPointMake(30, 40)];
    [self assertTrue:CGRectEqualToRect([area windowRect], CGRectMake(95, 105, 80, 80)) message:"Rect should be " + CPStringFromRect(CGRectMake(95, 105, 80, 80)) + " but was " + CPStringFromRect([area windowRect])];

    // Not clipped by the visible rect.
    [clipping setBoundsOrigin:CGPointMake(25, 25)];
    [self assertTrue:CGRectEqualToRect([area windowRect], CGRectMake(70, 80, 80, 80)) message:"Rect should be " + CPStringFromRect(CGRectMake(70, 80, 80, 80)) + " but was " + CPStringFromRect([area windowRect])];
    [self assertTrue:CGRectEqualToRect([area windowRect], [leaf convertRect:CGRectMake(5, 5, 80, 80) toView:[theWindow _windowView]]) message:"Rect should be " + CPStringFromRect([leaf convertRect:CGRectMake(5, 5, 80, 80) toView:[theWindow _windowView]]) + " but was " + CPStringFromRect([area windowRect])];
}

// An owner removing and adding again its area in -updateTrackingAreas turns the path off and on: the counts stay right.
- (void)testTheOwnersCreatingTheirAreaAgainKeepTheCountsRight
{
    var container = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 300, 200) inView:contentView],
        owners = [0, 1, 2].map(function(anIndex)
        {
            return [self viewOfClass:[TrackingAreaRecreatingView class] frame:CGRectMake(anIndex * 100, 0, 50, 50) inView:container];
        });

    [owners makeObjectsPerformSelector:@selector(setUpdateCount:) withObject:0];
    [container setFrameOrigin:CGPointMake(10, 10)];

    [owners enumerateObjectsUsingBlock:function(anOwner, anIndex)
    {
        [self assert:1 equals:[anOwner updateCount]];
        [self assertTrue:CGRectEqualToRect([[anOwner boundsArea] windowRect], CGRectMake(10 + anIndex * 100, 10, 50, 50)) message:"Rect should be " + CPStringFromRect(CGRectMake(10 + anIndex * 100, 10, 50, 50)) + " but was " + CPStringFromRect([[anOwner boundsArea] windowRect])];
    }];

    [self assert:3 equals:container._subtreeHasTrackingAreasCount];
    [self assertCountsInSubtreeOfView:[theWindow _windowView]];
}

- (void)testTheCountsOfADecodedHierarchyAreComputedFromItsSubviews
{
    var container = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 200, 200)],
        middle = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 100, 100) inView:container],
        leaf = [self viewOfClass:[CPView class] frame:CGRectMake(0, 0, 50, 50) inView:middle];

    // A subview without area: not counted.
    [self viewOfClass:[CPView class] frame:CGRectMake(100, 0, 50, 50) inView:container];
    [self addVisibleRectAreaToView:leaf];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:container]],
        decodedMiddle = [decoded subviews][0];

    [self assertCountsInSubtreeOfView:decoded];
    [self assert:1 equals:decoded._subtreeHasTrackingAreasCount];
    [self assert:1 equals:decodedMiddle._subtreeHasTrackingAreasCount];

    // The path of the decoded hierarchy goes on with the window.
    [contentView addSubview:decoded];
    [self assertCountsInSubtreeOfView:[theWindow _windowView]];
    [self assertTrue:[contentView _hasTrackingAreasInSubtree]];
}

@end
