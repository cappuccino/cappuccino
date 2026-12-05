/*
    Adding a constraint matching a constraint held by the view (-[CPView _addConstraint:]).

    A new constraint equal to a held constraint except for its constant and/or its priority, with the same non null
    identifier, and a priority not switching to or from required (_CPLayoutConstraintMatchUpdateAllowed), replaces the
    held constraint: it takes over its solver constraints, which are updated in place.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation AutolayoutAddMatchingConstraintTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
    CPView   view;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPBorderlessWindowMask];
    contentView = [theWindow contentView];
    [contentView _engageAutolayout];
    [theWindow orderFront:self];
    [[CPRunLoop mainRunLoop] performSelectors];

    view = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    [CPLayoutConstraint activateConstraints:@[
        [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        [[view widthAnchor] constraintEqualToConstant:30],
        [[view heightAnchor] constraintEqualToConstant:40]
    ]];
}

- (CPLayoutConstraint)leading:(float)aConstant identifier:(CPString)anIdentifier priority:(CPLayoutPriority)aPriority
{
    var constraint = [[view leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor] constant:aConstant];
    [constraint setIdentifier:anIdentifier];
    [constraint setPriority:aPriority];

    return constraint;
}

- (CPArray)leadingConstraintsOfContentView
{
    return [[contentView constraints] filteredArrayUsingBlock:function(aConstraint)
    {
        return [aConstraint firstAnchor] === [view leadingAnchor] || [[aConstraint firstAnchor] isEqual:[view leadingAnchor]];
    }];
}

- (void)assertTheOnlyLeadingConstraintIs:(CPLayoutConstraint)aConstraint
{
    var constraints = [self leadingConstraintsOfContentView];

    XCTAssertEqual([constraints count], 1);
    XCTAssertTrue([constraints firstObject] === aConstraint);
}

- (void)layout
{
    [contentView layoutSubtreeIfNeeded];
}

- (void)testAMatchingConstraintReplacesTheConstraintInTheEngine
{
    var old = [self leading:10 identifier:@"lead" priority:CPLayoutPriorityRequired];
    [old setActive:YES];
    [self layout];
    XCTAssertEqual(CGRectGetMinX([view frame]), 10);

    var replacing = [self leading:50 identifier:@"lead" priority:CPLayoutPriorityRequired];
    [replacing setActive:YES];
    [self layout];

    // Both required: kept side by side, the two constraints would conflict.
    XCTAssertEqual(CGRectGetMinX([view frame]), 50);
    [self assertTheOnlyLeadingConstraintIs:replacing];

    XCTAssertTrue([replacing container] === contentView);
    XCTAssertTrue([replacing isActive]);
    XCTAssertTrue([replacing isInEngine]);
    XCTAssertFalse([old isActive]);
    XCTAssertFalse([old isInEngine]);
}

- (void)testTheReplacingConstraintCanBeUpdated
{
    [[self leading:10 identifier:@"lead" priority:CPLayoutPriorityRequired] setActive:YES];
    [self layout];

    var replacing = [self leading:50 identifier:@"lead" priority:CPLayoutPriorityRequired];
    [replacing setActive:YES];
    [self layout];

    [replacing setConstant:70];
    [self layout];
    XCTAssertEqual(CGRectGetMinX([view frame]), 70);

    [replacing setActive:NO];
    [[self leading:5 identifier:nil priority:CPLayoutPriorityRequired] setActive:YES];
    [self layout];
    XCTAssertEqual(CGRectGetMinX([view frame]), 5);
}

- (void)testAMatchingConstraintUpdatesAnOptionalPriority
{
    // Two optional constraints on the same variable: the highest priority wins.
    var competing = [[view leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor] constant:100];
    [competing setPriority:600];
    [competing setActive:YES];

    var old = [self leading:10 identifier:@"lead" priority:500];
    [old setActive:YES];
    [self layout];
    XCTAssertEqual(CGRectGetMinX([view frame]), 100);

    var replacing = [self leading:10 identifier:@"lead" priority:700];
    [replacing setActive:YES];
    [self layout];

    XCTAssertEqual(CGRectGetMinX([view frame]), 10);
    XCTAssertFalse([[contentView constraints] containsObjectIdenticalTo:old]);
    XCTAssertTrue([[contentView constraints] containsObjectIdenticalTo:replacing]);
}

// The held constraint is not in the engine yet: the new constraint is added in its place.
- (void)testAMatchingConstraintAddedBeforeTheEngineUpdateReplacesThePendingConstraint
{
    var old = [self leading:10 identifier:@"lead" priority:CPLayoutPriorityRequired],
        replacing = [self leading:50 identifier:@"lead" priority:CPLayoutPriorityRequired];

    [old setActive:YES];
    [replacing setActive:YES];
    [self layout];

    XCTAssertEqual(CGRectGetMinX([view frame]), 50);
    [self assertTheOnlyLeadingConstraintIs:replacing];
    XCTAssertTrue([replacing isActive]);
    XCTAssertFalse([old isActive]);
}

// Without identifier, or with another identifier, the two constraints are held (like Apple).
- (void)testAConstraintWithoutTheSameIdentifierIsAdded
{
    var old = [self leading:10 identifier:nil priority:500],
        replacing = [self leading:50 identifier:nil priority:400],
        other = [self leading:60 identifier:@"other" priority:300];

    [old setActive:YES];
    [self layout];
    [replacing setActive:YES];
    [other setActive:YES];
    [self layout];

    XCTAssertEqual([[self leadingConstraintsOfContentView] count], 3);
    XCTAssertTrue([old isActive] && [replacing isActive] && [other isActive]);
    XCTAssertEqual(CGRectGetMinX([view frame]), 10);
}

// A required priority cannot be set on a constraint in the engine (-setPriority:): the two constraints are held.
- (void)testAConstraintSwitchingToOrFromTheRequiredPriorityIsAdded
{
    var old = [self leading:10 identifier:@"lead" priority:500],
        replacing = [self leading:50 identifier:@"lead" priority:CPLayoutPriorityRequired];

    [old setActive:YES];
    [self layout];
    [replacing setActive:YES];
    [self layout];

    XCTAssertEqual([[self leadingConstraintsOfContentView] count], 2);
    XCTAssertTrue([old isActive] && [replacing isActive]);
    XCTAssertEqual(CGRectGetMinX([view frame]), 50);
}

// A constraint removed, then added again before the engine update: the removal is cancelled.
- (void)testAConstraintAddedAgainBeforeItsRemovalIsKept
{
    var old = [self leading:10 identifier:@"lead" priority:CPLayoutPriorityRequired];
    [old setActive:YES];
    [self layout];

    [old setActive:NO];
    XCTAssertFalse([old isActive]);
    [old setActive:YES];
    [self layout];

    XCTAssertTrue([old isActive]);
    XCTAssertTrue([old isInEngine]);
    [self assertTheOnlyLeadingConstraintIs:old];
    XCTAssertEqual(CGRectGetMinX([view frame]), 10);
}

@end
