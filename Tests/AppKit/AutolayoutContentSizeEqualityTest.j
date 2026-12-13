/*
    The solver constraints of a content size constraint (CPContentSizeLayoutConstraint).

    With equal hugging and compression resistance priorities, the content size constraint has one solver constraint
    'size == constant' instead of 'size <= constant' and 'size >= constant' with the same priority. When the priorities
    become different (or equal) while the constraint is in the engine, its solver constraints are replaced.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation ContentSizeEqualityView : CPView
{
}

- (CGSize)intrinsicContentSize
{
    return CGSizeMake(60, 40);
}

@end

@implementation AutolayoutContentSizeEqualityTest : OJTestCase
{
    CPWindow                theWindow;
    CPView                  contentView;
    ContentSizeEqualityView view;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPBorderlessWindowMask];
    contentView = [theWindow contentView];
    [contentView _engageAutolayout];
    [theWindow orderFront:self];
    [[CPRunLoop mainRunLoop] performSelectors];

    view = [[ContentSizeEqualityView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    [CPLayoutConstraint activateConstraints:@[
        [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor]],
        [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor]]
    ]];
}

#pragma mark Helpers

- (void)setHugging:(CPLayoutPriority)aHugging compression:(CPLayoutPriority)aCompression
{
    [view setContentHuggingPriority:aHugging forOrientation:CPLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:aCompression forOrientation:CPLayoutConstraintOrientationHorizontal];
}

- (void)layout
{
    [contentView layoutSubtreeIfNeeded];
}

// The relations of the solver constraints of the horizontal content size constraint of aView.
- (CPArray)solverRelationsOf:(CPView)aView
{
    var constraint = [aView _contentSizeConstraintsInOrientation:CPLayoutConstraintOrientationHorizontal],
        solverConstraints = [constraint _solverConstraintsInEngine:[contentView _layoutEngine] createIfNeeded:NO];

    if (solverConstraints == nil)
        return nil;

    return solverConstraints.map(function(cst)
    {
        return [CPLayoutConstraintEngine _relationOfSolverConstraint:cst];
    });
}

- (void)assertRelations:(CPArray)relations of:(CPView)aView
{
    var actual = [self solverRelationsOf:aView];

    OJTAssertTrue(actual != nil);
    OJTAssertEqual(actual.join(","), relations.join(","));
}

// A width constraint competing with the content size constraint.
- (void)addWidth:(float)aWidth priority:(CPLayoutPriority)aPriority
{
    var constraint = [[view widthAnchor] constraintEqualToConstant:aWidth];
    [constraint setPriority:aPriority];
    [constraint setActive:YES];
}

#pragma mark Tests

- (void)testEqualPrioritiesGiveOneEquality
{
    [self setHugging:500 compression:500];
    [self layout];

    [self assertRelations:[CPLayoutRelationEqual] of:view];
    OJTAssertEqual(CGRectGetWidth([view frame]), 60);
}

- (void)testDifferentPrioritiesGiveTwoInequalities
{
    [self setHugging:250 compression:750];
    [self layout];

    [self assertRelations:[CPLayoutRelationLessThanOrEqual, CPLayoutRelationGreaterThanOrEqual] of:view];
    OJTAssertEqual(CGRectGetWidth([view frame]), 60);
}

// The equality has the common priority: it wins over a lower priority, and loses against a higher one.
- (void)testTheEqualityHasTheCommonPriority
{
    [self setHugging:500 compression:500];
    [self addWidth:80 priority:400];
    [self layout];
    OJTAssertEqual(CGRectGetWidth([view frame]), 60);

    [self addWidth:20 priority:600];
    [self layout];
    OJTAssertEqual(CGRectGetWidth([view frame]), 20);
}

- (void)testTheEqualityFollowsTheCommonPriority
{
    [self setHugging:500 compression:500];
    [self addWidth:80 priority:400];
    [self layout];
    OJTAssertEqual(CGRectGetWidth([view frame]), 60);

    [self setHugging:300 compression:300];
    [self layout];

    [self assertRelations:[CPLayoutRelationEqual] of:view];
    OJTAssertEqual(CGRectGetWidth([view frame]), 80);
}

// Equal priorities becoming different in the engine: the equality is replaced by two inequalities.
- (void)testEqualPrioritiesBecomingDifferent
{
    [self setHugging:500 compression:500];
    [self addWidth:80 priority:400];
    [self layout];
    OJTAssertEqual(CGRectGetWidth([view frame]), 60);

    // The hugging priority is now lower than the competing constraint: the view grows.
    [view setContentHuggingPriority:250 forOrientation:CPLayoutConstraintOrientationHorizontal];
    [self layout];

    [self assertRelations:[CPLayoutRelationLessThanOrEqual, CPLayoutRelationGreaterThanOrEqual] of:view];
    OJTAssertEqual(CGRectGetWidth([view frame]), 80);
}

// Different priorities becoming equal in the engine: the two inequalities are replaced by an equality.
- (void)testDifferentPrioritiesBecomingEqual
{
    [self setHugging:250 compression:750];
    [self addWidth:80 priority:400];
    [self layout];
    OJTAssertEqual(CGRectGetWidth([view frame]), 80);

    [view setContentHuggingPriority:750 forOrientation:CPLayoutConstraintOrientationHorizontal];
    [self layout];

    [self assertRelations:[CPLayoutRelationEqual] of:view];
    OJTAssertEqual(CGRectGetWidth([view frame]), 60);
}

// The size of the window view: equal priorities (CPLayoutPriorityWindowSizeStayPut).
- (void)testTheWindowViewSizeIsAnEquality
{
    [self layout];

    [self assertRelations:[CPLayoutRelationEqual] of:[theWindow _windowView]];
}

@end
