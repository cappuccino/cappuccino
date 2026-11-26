@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation ResizingWindow : CPWindow
{
}

- (BOOL)_inLiveResize
{
    return YES;
}

@end

@implementation CustomIntrinsicView : CPView

- (CGSize)intrinsicContentSize
{
    return CGSizeMake(50, 50);
}

@end

@implementation AutolayoutCPViewTest : OJTestCase
{
    BOOL _didReceiveKVONotification;
    CPView contentView;
}

- (void)setUp
{
    var theWindow = [[ResizingWindow alloc] initWithContentRect:CGRectMake(0, 0, 200, 200) styleMask:CPResizableWindowMask];
    contentView = [theWindow contentView];
    [contentView setIdentifier:"ContentView"];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];

    [theWindow orderFront:self];

    _didReceiveKVONotification = NO;
}

- (void)testAddConstraint
{
    [contentView addObserver:self forKeyPath:@"constraints" options:CPKeyValueObservingOptionOld | CPKeyValueObservingOptionNew context:@"add"];

    var constraint1 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];
    [contentView addConstraint:constraint1];

    XCTAssertEqual([[contentView constraints] count], 1);

    [contentView layoutSubtreeIfNeeded];

    // Autoresizing constraints have been added after a layout pass. is it cocoa behavior ?
    XCTAssertEqual([[contentView constraints] count], 5);

    var constraint2 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    // Add a new constraint object equal but not identical to an installed constraint.
    [contentView addConstraint:constraint2];

    XCTAssertEqual([[contentView constraints] count], 6);
    XCTAssertTrue(_didReceiveKVONotification);

    [contentView removeObserver:self forKeyPath:@"constraints"];
}

- (void)testRemoveConstraint
{
    var constraint1 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    var constraint2 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    [contentView addConstraints:[constraint1, constraint2]];

    [contentView addObserver:self forKeyPath:@"constraints" options:CPKeyValueObservingOptionOld | CPKeyValueObservingOptionNew context:@"remove"];

    [contentView removeConstraint:constraint2];

    XCTAssertEqual([[contentView constraints] count], 1);
    XCTAssertTrue(_didReceiveKVONotification);

    [contentView removeObserver:self forKeyPath:@"constraints"];
}

- (void)testTranslatesAutoresizingMaskIntoConstraintsDefaultValue
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    XCTAssertTrue([view translatesAutoresizingMaskIntoConstraints]);
}

- (void)testNeedsUpdateConstraintsWithCustomIntrinsicSize
{
    var view = [[CustomIntrinsicView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    XCTAssertTrue([view needsUpdateConstraints]);
}

- (void)testAddViewInstallsAutoresizingConstraints
{
    XCTAssertEqual([[contentView constraints] count], 0);

    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [contentView addSubview:view];

    [contentView layoutSubtreeIfNeeded];

    XCTAssertEqual([[contentView constraints] count], 4);
    XCTAssertEqual([[[contentView constraints] firstObject] class], [CPAutoresizingMaskLayoutConstraint class]);
}

- (void)testAddViewInstallsContentSizeConstraints
{
    XCTAssertEqual([[contentView constraints] count], 0);

    var view = [[CustomIntrinsicView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    [contentView updateConstraintsForSubtreeIfNeeded];

    // No content size constraints installed on the superview
    let content_size_constraints = [[contentView constraints] filteredArrayUsingBlock:function(cst) { [cst isKindOfClass:[CPContentSizeLayoutConstraint class]]; }];
    XCTAssertEqual([content_size_constraints count], 0);

    XCTAssertEqual([[view constraints] count], 2);
    XCTAssertTrue([[[view constraints] firstObject] isKindOfClass:[CPContentSizeLayoutConstraint class]]);
    XCTAssertEqual([[[view constraints] firstObject] constant], 50);
}

// A view added after a first layout pass must still be visited by the next one: it starts with
// needsUpdateConstraints = YES, so its own -setNeedsUpdateConstraints:YES calls cannot light up the path.
- (void)testRequestExtraUpdateConstraints
{
    var view = [[ExtraPassView alloc] initWithFrame:CGRectMakeZero()],
        other = [[ExtraPassView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [other setTranslatesAutoresizingMaskIntoConstraints:NO];
    [view setRequestsExtraPass:YES];
    [contentView addSubview:view];
    [contentView addSubview:other];
    [[CPRunLoop mainRunLoop] performSelectors];

    // The extra pass happens in the same layout: the view is clean afterwards.
    XCTAssertEqual([view updateCount], 2);
    XCTAssertEqual([other updateCount], 1);
    XCTAssertFalse([view needsUpdateConstraints]);
}

- (void)testSetNeedsUpdateConstraintsOnVisitedViewDuringPass
{
    var first = [[ExtraPassView alloc] initWithFrame:CGRectMakeZero()],
        second = [[ExtraPassView alloc] initWithFrame:CGRectMakeZero()];
    [first setTranslatesAutoresizingMaskIntoConstraints:NO];
    [second setTranslatesAutoresizingMaskIntoConstraints:NO];
    // first is updated before second in the pass: second invalidates a view that was already visited.
    [second setViewToInvalidate:first];
    [contentView addSubview:first];
    [contentView addSubview:second];
    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqual([first updateCount], 2);
    XCTAssertEqual([second updateCount], 1);
    XCTAssertFalse([first needsUpdateConstraints]);

    // The path must not stay dark: a later invalidation is honored.
    [first setNeedsUpdateConstraints:YES];
    [[CPRunLoop mainRunLoop] performSelectors];
    XCTAssertEqual([first updateCount], 3);
}

- (void)testSubtreeNeedsUpdateConstraintCount
{
    var windowView = [[contentView window] _windowView],
        container = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)],
        child = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)],
        grandChild = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 5, 5)],
        other = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];

    [child addSubview:grandChild];
    [container addSubview:child];
    [container addSubview:other];
    [contentView addSubview:container];
    [self _assertSubtreeCounts:windowView message:@"after adding"];
    XCTAssertEqual(container._subtreeNeedsUpdateConstraint, 2);

    [[CPRunLoop mainRunLoop] performSelectors];
    [self _assertSubtreeCounts:windowView message:@"after layout"];
    XCTAssertFalse([windowView _needsUpdateConstraintsInSubtree]);
    XCTAssertEqual(container._subtreeNeedsUpdateConstraint, 0);

    // Lighting up the path, twice for the same subview of container: it is counted once.
    [grandChild setNeedsUpdateConstraints:YES];
    [other setNeedsUpdateConstraints:YES];
    [child setNeedsUpdateConstraints:YES];
    [self _assertSubtreeCounts:windowView message:@"after invalidating"];
    XCTAssertEqual(container._subtreeNeedsUpdateConstraint, 2);
    XCTAssertEqual(child._subtreeNeedsUpdateConstraint, 1);
    XCTAssertEqual(contentView._subtreeNeedsUpdateConstraint, 1);

    // Removing and moving views that need to update constraints.
    [other removeFromSuperview];
    [self _assertSubtreeCounts:windowView message:@"after removing"];
    XCTAssertEqual(container._subtreeNeedsUpdateConstraint, 1);
    [contentView addSubview:grandChild];
    [self _assertSubtreeCounts:windowView message:@"after moving"];
    XCTAssertEqual(child._subtreeNeedsUpdateConstraint, 0);

    [[CPRunLoop mainRunLoop] performSelectors];
    [self _assertSubtreeCounts:windowView message:@"after the second layout"];
    XCTAssertFalse([windowView _needsUpdateConstraintsInSubtree]);
    XCTAssertFalse([grandChild needsUpdateConstraints]);
    XCTAssertFalse([child needsUpdateConstraints]);
}

- (void)testSubtreeNeedsUpdateConstraintRefusingView
{
    var windowView = [[contentView window] _windowView],
        refusing = [[CPControl alloc] initWithFrame:CGRectMake(0, 0, 100, 100)],
        inner = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];

    [refusing addSubview:inner];
    [contentView addSubview:refusing];
    [[CPRunLoop mainRunLoop] performSelectors];

    // The subtree of a view refusing constraint based layout is never walked: it does not light up the path.
    XCTAssertTrue([inner needsUpdateConstraints]);
    XCTAssertFalse([refusing needsUpdateConstraints]);
    XCTAssertFalse([windowView _needsUpdateConstraintsInSubtree]);
    [self _assertSubtreeCounts:windowView message:@"refusing"];
}

// Checks that each count is the number of direct subviews needing to update constraints in their subtree.
- (void)_assertSubtreeCounts:(CPView)aView message:(CPString)aMessage
{
    var expected = 0;

    [[aView subviews] enumerateObjectsUsingBlock:function(aSubview)
    {
        if ([aSubview _needsUpdateConstraintsInSubtree])
            expected++;

        [self _assertSubtreeCounts:aSubview message:aMessage];
    }];

    XCTAssertEqual(aView._subtreeNeedsUpdateConstraint, expected, aMessage + ": " + [aView className] + " " + [aView _autolayoutId]);
}

- (void)testContentPrioritiesBackToDefault
{
    var view = [[CustomIntrinsicView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    var width = [[view widthAnchor] constraintEqualToConstant:300];
    [width setPriority:700];
    [width setActive:YES];
    [[[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor]] setActive:YES];
    [[[view topAnchor] constraintEqualToAnchor:[contentView topAnchor]] setActive:YES];
    [[CPRunLoop mainRunLoop] performSelectors];
    XCTAssertEqual([view frame].size.width, 300);

    // The getters return the new priorities.
    [view setContentHuggingPriority:800 forOrientation:CPLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:900 forOrientation:CPLayoutConstraintOrientationVertical];
    XCTAssertEqual([view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], 800);
    XCTAssertEqual([view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical], CPLayoutPriorityDefaultLow);
    XCTAssertEqual([view contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], 900);
    XCTAssertEqual([view contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationHorizontal], CPLayoutPriorityDefaultHigh);
    [[CPRunLoop mainRunLoop] performSelectors];
    XCTAssertEqual([view frame].size.width, 50);

    // Going back to the default value must not be ignored.
    [view setContentHuggingPriority:CPLayoutPriorityDefaultLow forOrientation:CPLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:CPLayoutPriorityDefaultHigh forOrientation:CPLayoutConstraintOrientationVertical];
    XCTAssertEqual([view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], CPLayoutPriorityDefaultLow);
    XCTAssertEqual([view contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], CPLayoutPriorityDefaultHigh);
    [[CPRunLoop mainRunLoop] performSelectors];
    XCTAssertEqual([view frame].size.width, 300);
}

- (void)testAddViewAfterFirstLayoutPass
{
    [[CPRunLoop mainRunLoop] performSelectors];

    var view = [[CustomIntrinsicView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    [[[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10] setActive:YES];
    [[[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20] setActive:YES];

    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertTrue([[[view constraints] firstObject] isActive]);
    XCTAssertEqualRect([view frame], CGRectMake(10, 20, 50, 50));

    // Same thing for a subtree added in one go: the inner view must be visited too.
    var container = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        inner = [[CustomIntrinsicView alloc] initWithFrame:CGRectMakeZero()];
    [container setTranslatesAutoresizingMaskIntoConstraints:NO];
    [inner setTranslatesAutoresizingMaskIntoConstraints:NO];
    [container addSubview:inner];
    [[[inner leftAnchor] constraintEqualToAnchor:[container leftAnchor]] setActive:YES];
    [[[inner topAnchor] constraintEqualToAnchor:[container topAnchor]] setActive:YES];
    [[[inner rightAnchor] constraintEqualToAnchor:[container rightAnchor]] setActive:YES];
    [[[inner bottomAnchor] constraintEqualToAnchor:[container bottomAnchor]] setActive:YES];

    [contentView addSubview:container];
    [[[container leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:100] setActive:YES];
    [[[container topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:100] setActive:YES];

    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqualRect([container frame], CGRectMake(100, 100, 50, 50));
    XCTAssertEqualRect([inner frame], CGRectMake(0, 0, 50, 50));
}

- (void)testAddConstraintInDetachedView
{
    var constraintView = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [constraintView setIdentifier:@"constraintView"];
    [constraintView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[[constraintView leftAnchor] constraintEqualToConstant:10] setActive:YES];
    [[[constraintView topAnchor] constraintEqualToConstant:20] setActive:YES];
    [[[constraintView widthAnchor] constraintEqualToConstant:30] setActive:YES];
    [[[constraintView heightAnchor] constraintEqualToConstant:40] setActive:YES];

    XCTAssertEqual([[constraintView constraints] count], 4);
    // The view has no window and no local engine for the moment
    var localEngine = [constraintView _localEngineIfExists];
    XCTAssertTrue(localEngine == nil);

    // Layout the view
    [constraintView layoutSubtreeIfNeeded];

    // The view has no window and now has a local engine
    var localEngine = [constraintView _localEngineIfExists];
    XCTAssertTrue(localEngine !== nil);

    // The frame have been constrained.
    XCTAssertTrue(CGRectEqualToRect([constraintView frame], CGRectMake(10, 20, 30, 40)));

    // The window does not have any engine yet.
    XCTAssertTrue([contentView _layoutEngineIfExists] == nil);

    // Now we add the view to a window.
    [contentView addSubview:constraintView];

    //The previous local engine have been nulled.
    XCTAssertTrue([constraintView _localEngineIfExists] == nil);
}

- (void)testLayoutSubtreeIfNeededWithoutWindow
{
    var topView = [[CPView alloc] initWithFrame:CGRectMake(30,30,300,300)];
    //[[[topView widthAnchor] constraintEqualToConstant:300] setActive:YES];
    [topView setIdentifier:@"topView"];

    var subView = [[CPView alloc] initWithFrame:CGRectMake(20,20,200,200)];
    [subView setIdentifier:@"subView"];

    var subsubView = [[CPView alloc] initWithFrame:CGRectMake(10,10,100,100)];
    [subsubView setIdentifier:@"subsubView"];

    [subView addSubview:subsubView];
    [topView addSubview:subView];

    [[[subView widthAnchor] constraintGreaterThanOrEqualToConstant:10] setActive:YES];
    [topView layoutSubtreeIfNeeded];

    // there is one layout engine and it is hosted by the top level view.
    XCTAssertTrue([subView _layoutEngine] == [topView _layoutEngineIfExists]);
    XCTAssertTrue([subsubView _layoutEngine] == [topView _layoutEngineIfExists]);

    // The subviews frames have been constrained.
    XCTAssertTrue(CGRectEqualToRect([topView frame], CGRectMake(30, 30, 300, 300)));
//    XCTAssertTrue(CGRectEqualToRect([subView frame], CGRectMake(20, 20, 200, 200)));
    XCTAssertTrue(CGRectEqualToRect([subsubView frame], CGRectMake(10, 10, 100, 100)));
}

- (void)testLocalEngine
{
    var topView = [[CPView alloc] initWithFrame:CGRectMake(30,30,300,300)];
    [[[topView widthAnchor] constraintEqualToConstant:300] setActive:YES];
    [topView setIdentifier:@"topView"];

    var subView = [[CPView alloc] initWithFrame:CGRectMake(20,20,200,200)];
    [subView setIdentifier:@"subView"];

    var subsubView = [[CPView alloc] initWithFrame:CGRectMake(10,10,100,100)];
    [subsubView setIdentifier:@"subsubView"];

    [subView addSubview:subsubView];
    [topView addSubview:subView];

    [[[subView widthAnchor] constraintGreaterThanOrEqualToConstant:10] setActive:YES];
    [topView layoutSubtreeIfNeeded];

    // there is one layout engine and it is hosted by he topmost view.
    XCTAssertTrue([subView _layoutEngine] == [topView _layoutEngineIfExists]);
    XCTAssertTrue([subsubView _layoutEngine] == [topView _layoutEngineIfExists]);
    // The subviews frames have been constrained.
    // TODO: the top view autoresizing constraints are not in the engine. They are normally added to the superview.
//    XCTAssertTrue(CGRectEqualToRect([subView frame], CGRectMake(20, 20, 200, 200)));
//    XCTAssertTrue(CGRectEqualToRect([subsubView frame], CGRectMake(10, 10, 100, 100)));
}

- (void)observeValueForKeyPath:(CPString)keyPath ofObject:(id)object change:(CPDictionary)change                        context:(void)context
{
    _didReceiveKVONotification = YES;
}

@end

// Requests an extra update constraints pass in its first -updateConstraints.
@implementation ExtraPassView : CPView
{
    BOOL      requestsExtraPass @accessors;
    CPInteger updateCount       @accessors;
    CPView    viewToInvalidate  @accessors;
}

- (BOOL)updateConstraints
{
    updateCount++;

    if (requestsExtraPass && updateCount === 1)
        [self _requestExtraUpdateConstraints];

    if (viewToInvalidate && updateCount === 1)
        [viewToInvalidate setNeedsUpdateConstraints:YES];

    return [super updateConstraints];
}

@end
