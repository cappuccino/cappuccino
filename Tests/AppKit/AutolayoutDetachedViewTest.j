/*
    Constraints of the views without window.

    Like Apple, a view without window has no engine: -[NSView _layoutEngine] only reads the engine of the view (it
    never creates one), -[NSView _engageAutolayout] stops without superview and window, and
    -[NSLayoutConstraint _addToEngine:mutuallyExclusiveConstraints:] succeeds without doing anything when the engine is
    nil. The constraints are held by the views and added to the engine of the window when the views are in a window.
    -systemLayoutSizeFittingSize: (-fittingSize) solves the constraints of the subtree in a disposable engine.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation AutolayoutDetachedViewTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPBorderlessWindowMask];
    contentView = [theWindow contentView];
    [contentView _engageAutolayout];
    [theWindow orderFront:self];
    [self layout];
}

- (void)layout
{
    [[CPRunLoop mainRunLoop] performSelectors];
}

// A container (not translating its autoresizing mask) sized by an inner view of fixed size and margins.
- (CPView)makeContainer
{
    var container = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        inner = [[CPView alloc] initWithFrame:CGRectMakeZero()];

    [container setTranslatesAutoresizingMaskIntoConstraints:NO];
    [inner setTranslatesAutoresizingMaskIntoConstraints:NO];
    [container addSubview:inner];

    [[[inner leftAnchor] constraintEqualToAnchor:[container leftAnchor] constant:10] setActive:YES];
    [[[inner topAnchor] constraintEqualToAnchor:[container topAnchor] constant:5] setActive:YES];
    [[[container rightAnchor] constraintEqualToAnchor:[inner rightAnchor] constant:10] setActive:YES];
    [[[container bottomAnchor] constraintEqualToAnchor:[inner bottomAnchor] constant:5] setActive:YES];
    [[[inner widthAnchor] constraintEqualToConstant:80] setActive:YES];
    [[[inner heightAnchor] constraintEqualToConstant:30] setActive:YES];

    return container;
}

- (CPArray)subtreeConstraintsOf:(CPView)aView
{
    var result = [[aView constraints] mutableCopy];

    [[aView subviews] enumerateObjectsUsingBlock:function(aSubview)
    {
        [result addObjectsFromArray:[self subtreeConstraintsOf:aSubview]];
    }];

    return result;
}

- (void)assertNoConstraintInAnEngineInSubtreeOf:(CPView)aView
{
    [[self subtreeConstraintsOf:aView] enumerateObjectsUsingBlock:function(aConstraint)
    {
        OJTAssertFalse([aConstraint isInEngine]);
    }];
}

- (void)testFittingSizeOfADetachedViewCreatesNoEngine
{
    var container = [self makeContainer];

    OJTAssertEqualSize([container fittingSize], CGSizeMake(100, 40));

    OJTAssertTrue([container _layoutEngineIfExists] == nil);
    OJTAssertTrue([[[container subviews] firstObject] _layoutEngineIfExists] == nil);
    // The disposable engine was forgotten by the constraints, which are still held.
    [self assertNoConstraintInAnEngineInSubtreeOf:container];
    OJTAssertEqual([[container constraints] count], 4);
    OJTAssertEqualRect([container frame], CGRectMakeZero());
}

- (void)testFittingSizeDoesNotChangeTheFrames
{
    var container = [self makeContainer],
        inner = [[container subviews] firstObject];

    [container setFrame:CGRectMake(1, 2, 3, 4)];
    [inner setFrame:CGRectMake(5, 6, 7, 8)];

    OJTAssertEqualSize([container fittingSize], CGSizeMake(100, 40));

    OJTAssertEqualRect([container frame], CGRectMake(1, 2, 3, 4));
    OJTAssertEqualRect([inner frame], CGRectMake(5, 6, 7, 8));
}

- (void)testDetachedViewIsLaidOutInTheWindowAfterFittingSize
{
    var container = [self makeContainer],
        inner = [[container subviews] firstObject];

    [container fittingSize];

    [contentView addSubview:container];
    [[[container leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20] setActive:YES];
    [[[container topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:30] setActive:YES];
    [self layout];

    OJTAssertEqualRect([container frame], CGRectMake(20, 30, 100, 40));
    OJTAssertEqualRect([inner frame], CGRectMake(10, 5, 80, 30));
}

- (void)testConstraintRemovedFromADetachedViewAfterFittingSizeIsRemovedNow
{
    var container = [self makeContainer],
        inner = [[container subviews] firstObject],
        width = [[inner constraints] firstObject];

    [container fittingSize];
    [inner removeConstraint:width];

    // Not in an engine: not held anymore, no pending removal.
    OJTAssertFalse([width isActive]);
    OJTAssertEqual([[inner constraints] count], 1);

    [[[inner widthAnchor] constraintEqualToConstant:50] setActive:YES];
    OJTAssertEqualSize([container fittingSize], CGSizeMake(70, 40));

    [contentView addSubview:container];
    [self layout];

    OJTAssertEqual(CGRectGetWidth([inner frame]), 50);
}

- (void)testAutoresizingConstraintsCreatedWithoutSuperviewAreCreatedAgainInTheWindow
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(10, 20, 50, 60)];

    // -fittingSize updates the constraints of the view: its autoresizing mask constraints are created without superview.
    [view fittingSize];

    [contentView addSubview:view];
    [self layout];

    OJTAssertEqualRect([view frame], CGRectMake(10, 20, 50, 60));

    var autoresizingConstraints = [[view constraints] filteredArrayUsingBlock:function(aConstraint)
    {
        return [aConstraint isKindOfClass:[CPAutoresizingMaskLayoutConstraint class]];
    }];

    OJTAssertTrue([autoresizingConstraints count] > 0);
    [autoresizingConstraints enumerateObjectsUsingBlock:function(aConstraint)
    {
        OJTAssertTrue([aConstraint isInEngine:[theWindow _layoutEngineIfExists]]);
    }];
}

- (void)testConstraintsOfADetachedViewUpdatedForSubtreeAreAddedInTheWindow
{
    var container = [self makeContainer],
        inner = [[container subviews] firstObject];

    // The constraints are updated, but there is no engine: the additions stay pending.
    [container updateConstraintsForSubtreeIfNeeded];
    OJTAssertFalse([container needsUpdateConstraints]);
    [self assertNoConstraintInAnEngineInSubtreeOf:container];

    [contentView addSubview:container];
    [[[container leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20] setActive:YES];
    [[[container topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:30] setActive:YES];
    [self layout];

    OJTAssertEqualRect([container frame], CGRectMake(20, 30, 100, 40));
    OJTAssertEqualRect([inner frame], CGRectMake(10, 5, 80, 30));
}

- (void)testViewMovedToADetachedViewAndBackToTheWindow
{
    var container = [self makeContainer],
        inner = [[container subviews] firstObject];

    [contentView addSubview:container];
    [self layout];
    OJTAssertEqualRect([inner frame], CGRectMake(10, 5, 80, 30));

    // Removed from the window: the constraints of the subtree leave the engine of the window.
    var detached = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)];
    [detached addSubview:container];
    [self assertNoConstraintInAnEngineInSubtreeOf:detached];
    OJTAssertTrue([container _layoutEngineIfExists] == nil);

    // Changed while detached.
    [[[inner constraints] firstObject] setConstant:60];
    [detached layoutSubtreeIfNeeded];
    OJTAssertEqualRect([inner frame], CGRectMake(10, 5, 80, 30));

    [contentView addSubview:detached];
    [self layout];

    OJTAssertEqualRect([detached frame], CGRectMake(0, 0, 200, 100));
    OJTAssertEqual(CGRectGetWidth([container frame]), 80);
    OJTAssertEqual(CGRectGetWidth([inner frame]), 60);
}

@end
