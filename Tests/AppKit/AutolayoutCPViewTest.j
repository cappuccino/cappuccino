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
    [contentView _engageAutolayout];

    [theWindow orderFront:self];

    _didReceiveKVONotification = NO;
}

- (void)testAddConstraint
{
    [contentView addObserver:self forKeyPath:@"constraints" options:CPKeyValueObservingOptionOld | CPKeyValueObservingOptionNew context:@"add"];

    var constraint1 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];
    [contentView addConstraint:constraint1];

    OJTAssertEqual([[contentView constraints] count], 1);

    [contentView layoutSubtreeIfNeeded];

    // Autoresizing constraints have been added after a layout pass. is it cocoa behavior ?
    OJTAssertEqual([[contentView constraints] count], 5);

    var constraint2 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    // Add a new constraint object equal but not identical to an installed constraint.
    [contentView addConstraint:constraint2];

    OJTAssertEqual([[contentView constraints] count], 6);
    OJTAssertTrue(_didReceiveKVONotification);

    [contentView removeObserver:self forKeyPath:@"constraints"];
}

- (void)testRemoveConstraint
{
    var constraint1 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    var constraint2 = [CPLayoutConstraint constraintWithItem:contentView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    [contentView addConstraints:[constraint1, constraint2]];

    [contentView addObserver:self forKeyPath:@"constraints" options:CPKeyValueObservingOptionOld | CPKeyValueObservingOptionNew context:@"remove"];

    [contentView removeConstraint:constraint2];

    OJTAssertEqual([[contentView constraints] count], 1);
    OJTAssertTrue(_didReceiveKVONotification);

    [contentView removeObserver:self forKeyPath:@"constraints"];
}

- (void)testTranslatesAutoresizingMaskIntoConstraintsDefaultValue
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    OJTAssertTrue([view translatesAutoresizingMaskIntoConstraints]);
}

- (void)testNeedsUpdateConstraintsWithCustomIntrinsicSize
{
    var view = [[CustomIntrinsicView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    OJTAssertTrue([view needsUpdateConstraints]);
}

- (void)testAddViewInstallsAutoresizingConstraints
{
    OJTAssertEqual([[contentView constraints] count], 0);

    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [contentView addSubview:view];

    [contentView layoutSubtreeIfNeeded];

    OJTAssertEqual([[contentView constraints] count], 4);
    OJTAssertEqual([[[contentView constraints] firstObject] class], [CPAutoresizingMaskLayoutConstraint class]);
}

- (void)testAddViewInstallsContentSizeConstraints
{
    OJTAssertEqual([[contentView constraints] count], 0);

    var view = [[CustomIntrinsicView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    [contentView updateConstraintsForSubtreeIfNeeded];

    // No content size constraints installed on the superview
    let content_size_constraints = [[contentView constraints] filteredArrayUsingBlock:function(cst) { [cst isKindOfClass:[CPContentSizeLayoutConstraint class]]; }];
    OJTAssertEqual([content_size_constraints count], 0);

    OJTAssertEqual([[view constraints] count], 2);
    OJTAssertTrue([[[view constraints] firstObject] isKindOfClass:[CPContentSizeLayoutConstraint class]]);
    OJTAssertEqual([[[view constraints] firstObject] constant], 50);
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
    OJTAssertEqual([view updateCount], 2);
    OJTAssertEqual([other updateCount], 1);
    OJTAssertFalse([view needsUpdateConstraints]);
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

    OJTAssertEqual([first updateCount], 2);
    OJTAssertEqual([second updateCount], 1);
    OJTAssertFalse([first needsUpdateConstraints]);

    // The path must not stay dark: a later invalidation is honored.
    [first setNeedsUpdateConstraints:YES];
    [[CPRunLoop mainRunLoop] performSelectors];
    OJTAssertEqual([first updateCount], 3);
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
    OJTAssertEqual(container._subtreeNeedsUpdateConstraint, 2);

    [[CPRunLoop mainRunLoop] performSelectors];
    [self _assertSubtreeCounts:windowView message:@"after layout"];
    OJTAssertFalse([windowView _needsUpdateConstraintsInSubtree]);
    OJTAssertEqual(container._subtreeNeedsUpdateConstraint, 0);

    // Lighting up the path, twice for the same subview of container: it is counted once.
    [grandChild setNeedsUpdateConstraints:YES];
    [other setNeedsUpdateConstraints:YES];
    [child setNeedsUpdateConstraints:YES];
    [self _assertSubtreeCounts:windowView message:@"after invalidating"];
    OJTAssertEqual(container._subtreeNeedsUpdateConstraint, 2);
    OJTAssertEqual(child._subtreeNeedsUpdateConstraint, 1);
    OJTAssertEqual(contentView._subtreeNeedsUpdateConstraint, 1);

    // Removing and moving views that need to update constraints.
    [other removeFromSuperview];
    [self _assertSubtreeCounts:windowView message:@"after removing"];
    OJTAssertEqual(container._subtreeNeedsUpdateConstraint, 1);
    [contentView addSubview:grandChild];
    [self _assertSubtreeCounts:windowView message:@"after moving"];
    OJTAssertEqual(child._subtreeNeedsUpdateConstraint, 0);

    [[CPRunLoop mainRunLoop] performSelectors];
    [self _assertSubtreeCounts:windowView message:@"after the second layout"];
    OJTAssertFalse([windowView _needsUpdateConstraintsInSubtree]);
    OJTAssertFalse([grandChild needsUpdateConstraints]);
    OJTAssertFalse([child needsUpdateConstraints]);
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
    OJTAssertTrue([inner needsUpdateConstraints]);
    OJTAssertFalse([refusing needsUpdateConstraints]);
    OJTAssertFalse([windowView _needsUpdateConstraintsInSubtree]);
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

    OJTAssertEqual(aView._subtreeNeedsUpdateConstraint, expected, aMessage + ": " + [aView className] + " " + [aView _autolayoutId]);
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
    OJTAssertEqual([view frame].size.width, 300);

    // The getters return the new priorities.
    [view setContentHuggingPriority:800 forOrientation:CPLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:900 forOrientation:CPLayoutConstraintOrientationVertical];
    OJTAssertEqual([view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], 800);
    OJTAssertEqual([view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical], CPLayoutPriorityDefaultLow);
    OJTAssertEqual([view contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], 900);
    OJTAssertEqual([view contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationHorizontal], CPLayoutPriorityDefaultHigh);
    [[CPRunLoop mainRunLoop] performSelectors];
    OJTAssertEqual([view frame].size.width, 50);

    // Going back to the default value must not be ignored.
    [view setContentHuggingPriority:CPLayoutPriorityDefaultLow forOrientation:CPLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:CPLayoutPriorityDefaultHigh forOrientation:CPLayoutConstraintOrientationVertical];
    OJTAssertEqual([view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], CPLayoutPriorityDefaultLow);
    OJTAssertEqual([view contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], CPLayoutPriorityDefaultHigh);
    [[CPRunLoop mainRunLoop] performSelectors];
    OJTAssertEqual([view frame].size.width, 300);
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

    OJTAssertTrue([[[view constraints] firstObject] isActive]);
    OJTAssertEqualRect([view frame], CGRectMake(10, 20, 50, 50));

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

    OJTAssertEqualRect([container frame], CGRectMake(100, 100, 50, 50));
    OJTAssertEqualRect([inner frame], CGRectMake(0, 0, 50, 50));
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

    OJTAssertEqual([[constraintView constraints] count], 4);

    // Without window, the view has no engine and -layoutSubtreeIfNeeded does nothing.
    [constraintView layoutSubtreeIfNeeded];
    OJTAssertTrue([constraintView _layoutEngineIfExists] == nil);
    OJTAssertTrue([constraintView _layoutEngine] == nil);
    OJTAssertEqualRect([constraintView frame], CGRectMakeZero());

    // Added to a window, the constraints are solved in the engine of the window.
    [contentView addSubview:constraintView];
    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertTrue([constraintView _layoutEngine] == [[contentView window] _layoutEngineIfExists]);
    OJTAssertEqualRect([constraintView frame], CGRectMake(10, 20, 30, 40));
}

- (void)testLayoutSubtreeIfNeededWithoutWindow
{
    var topView = [[CPView alloc] initWithFrame:CGRectMake(30,30,300,300)];
    [topView setIdentifier:@"topView"];

    var subView = [[CPView alloc] initWithFrame:CGRectMake(20,20,200,200)];
    [subView setIdentifier:@"subView"];

    var subsubView = [[CPView alloc] initWithFrame:CGRectMake(10,10,100,100)];
    [subsubView setIdentifier:@"subsubView"];

    [subView addSubview:subsubView];
    [topView addSubview:subView];

    [[[subView widthAnchor] constraintGreaterThanOrEqualToConstant:250] setActive:YES];
    [topView layoutSubtreeIfNeeded];

    // There is no engine: nothing was laid out.
    OJTAssertTrue([topView _layoutEngineIfExists] == nil);
    OJTAssertTrue([subView _layoutEngineIfExists] == nil);
    OJTAssertTrue([subsubView _layoutEngineIfExists] == nil);
    OJTAssertEqualRect([subView frame], CGRectMake(20, 20, 200, 200));
    OJTAssertEqualRect([subsubView frame], CGRectMake(10, 10, 100, 100));
}

- (void)testDetachedSubtreeIsLaidOutInTheWindow
{
    var topView = [[CPView alloc] initWithFrame:CGRectMake(30,30,150,150)];
    var subView = [[CPView alloc] initWithFrame:CGRectMake(20,20,100,100)];
    var subsubView = [[CPView alloc] initWithFrame:CGRectMake(10,10,50,50)];

    [subView addSubview:subsubView];
    [topView addSubview:subView];

    [subView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[[subView leftAnchor] constraintEqualToAnchor:[topView leftAnchor] constant:5] setActive:YES];
    [[[subView topAnchor] constraintEqualToAnchor:[topView topAnchor] constant:6] setActive:YES];
    [[[subView widthAnchor] constraintEqualToConstant:110] setActive:YES];
    [[[subView heightAnchor] constraintEqualToConstant:120] setActive:YES];
    [topView layoutSubtreeIfNeeded];
    OJTAssertEqualRect([subView frame], CGRectMake(20, 20, 100, 100));

    [contentView addSubview:topView];
    [[CPRunLoop mainRunLoop] performSelectors];

    // One engine, the engine of the window.
    var engine = [[contentView window] _layoutEngineIfExists];
    OJTAssertTrue(engine != nil);
    OJTAssertTrue([topView _layoutEngine] == engine);
    OJTAssertTrue([subsubView _layoutEngine] == engine);

    OJTAssertEqualRect([topView frame], CGRectMake(30, 30, 150, 150));
    OJTAssertEqualRect([subView frame], CGRectMake(5, 6, 110, 120));
    OJTAssertEqualRect([subsubView frame], CGRectMake(10, 10, 50, 50));
}

- (void)observeValueForKeyPath:(CPString)keyPath ofObject:(id)object change:(CPDictionary)change                        context:(void)context
{
    _didReceiveKVONotification = YES;
}

// Subtree flags (bits 4 to 7 of _viewClassFlags): a view of the subtree has a custom drawing, layoutSubviews,
// viewWillLayout, or refuses autolayout.
- (void)testTheSubtreeFlagsTakeTheWholeSubtreeIntoAccount
{
    var a = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        b = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        c = [[FlagsDrawingView alloc] initWithFrame:CGRectMakeZero()];

    [b addSubview:c];
    [a addSubview:b];
    [contentView addSubview:a];

    [@[b, a, contentView] enumerateObjectsUsingBlock:function(aView)
    {
        OJTAssertEqual([aView _viewClassFlags] & FlagsSubtreeMask, FlagsSubtreeHasCustomDrawRect);
    }];
}

// The subtree flags of a subview do not change the flags of the class of its superview.
- (void)testTheSubtreeFlagsOfASubviewDoNotChangeTheClassFlagsOfItsSuperview
{
    var a = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        b = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        c = [[FlagsViewWillLayoutView alloc] initWithFrame:CGRectMakeZero()];

    [b addSubview:c];
    [a addSubview:b];
    [contentView addSubview:a];

    OJTAssertEqual([a _viewClassFlags], FlagsSubtreeHasCustomViewWillLayout);
    OJTAssertFalse([a _hasEngineDelegate]);
}

// CPViewSubtreeRefusesConstraintBasedLayout, at least one view in the subtree refuses autolayout.
- (void)testTheAncestorsOfAViewRefusingAutolayoutKnowThatTheirSubtreeRefusesAutolayout
{
    var a = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        b = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        c = [[FlagsRefusingView alloc] initWithFrame:CGRectMakeZero()];

    [b addSubview:c];
    [a addSubview:b];
    [contentView addSubview:a];

    OJTAssertTrue(([c _viewClassFlags] & FlagsRefusesConstraintBasedLayout) !== 0);
    OJTAssertEqual([c _viewClassFlags] & FlagsSubtreeRefusesConstraintBasedLayout, 0);

    [@[b, a, contentView] enumerateObjectsUsingBlock:function(aView)
    {
        OJTAssertTrue(([aView _viewClassFlags] & FlagsSubtreeRefusesConstraintBasedLayout) !== 0);
    }];

    // Added later.
    var d = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [contentView addSubview:d];
    OJTAssertEqual([d _viewClassFlags] & FlagsSubtreeRefusesConstraintBasedLayout, 0);

    [d addSubview:[[FlagsRefusingView alloc] initWithFrame:CGRectMakeZero()]];
    OJTAssertTrue(([d _viewClassFlags] & FlagsSubtreeRefusesConstraintBasedLayout) !== 0);
}

// The flags of a view added to a view already in the window reach all its ancestors.
- (void)testTheFlagsOfAViewAddedLaterReachItsAncestors
{
    var a = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        b = [[CPView alloc] initWithFrame:CGRectMakeZero()];

    [a addSubview:b];
    [contentView addSubview:a];
    OJTAssertEqual([a _viewClassFlags] & FlagsSubtreeMask, 0);

    [b addSubview:[[FlagsDrawingView alloc] initWithFrame:CGRectMakeZero()]];

    [@[b, a, contentView] enumerateObjectsUsingBlock:function(aView)
    {
        OJTAssertTrue(([aView _viewClassFlags] & FlagsSubtreeHasCustomDrawRect) !== 0);
    }];
}

@end

// The flags of CPView.j.
var FlagsRefusesConstraintBasedLayout        = 1 << 3,
    FlagsSubtreeHasCustomDrawRect            = 1 << 4,
    FlagsSubtreeHasCustomViewWillLayout      = 1 << 6,
    FlagsSubtreeRefusesConstraintBasedLayout = 1 << 7,
    FlagsSubtreeMask                         = 0x0F << 4;

@implementation FlagsRefusingView : CPView

+ (BOOL)refusesConstraintBasedLayout
{
    return YES;
}

@end

@implementation FlagsDrawingView : CPView

- (void)drawRect:(CGRect)aRect
{
}

@end

@implementation FlagsViewWillLayoutView : CPView

- (void)viewWillLayout
{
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
