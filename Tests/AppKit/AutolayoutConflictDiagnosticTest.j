/*
    Diagnostic of unsatisfiable constraints (-[CPLayoutConstraintEngine addConstraints:]).

    -_getCalculatedConflictingSolverConstraintsForConstraint: handles a required constraint 'x op N' on one variable,
    and returns the required solver constraints 'x op M' incompatible with it: the result is exact.

    -_getPossibleConflictingSolverConstraintsForConstraint: returns the required solver constraints sharing a variable
    with the constraint: the result is empirical.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation AutolayoutConflictDiagnosticTest : OJTestCase
{
    CPWindow                 theWindow;
    CPView                   contentView;
    CPView                   view;
    CPLayoutConstraintEngine engine;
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

    engine = [contentView _layoutEngine];
}

#pragma mark Helpers

- (CPLayoutConstraint)width:(CPLayoutRelation)aRelation constant:(float)aConstant
{
    return [self width:aRelation constant:aConstant priority:CPLayoutPriorityRequired];
}

- (CPLayoutConstraint)width:(CPLayoutRelation)aRelation constant:(float)aConstant priority:(CPLayoutPriority)aPriority
{
    var anchor = [view widthAnchor],
        constraint;

    switch (aRelation)
    {
        case CPLayoutRelationLessThanOrEqual:    constraint = [anchor constraintLessThanOrEqualToConstant:aConstant];
                                                 break;
        case CPLayoutRelationGreaterThanOrEqual: constraint = [anchor constraintGreaterThanOrEqualToConstant:aConstant];
                                                 break;
        default:                                 constraint = [anchor constraintEqualToConstant:aConstant];
    }

    [constraint setPriority:aPriority];

    return constraint;
}

- (void)activate:(CPLayoutConstraint)aConstraint
{
    [aConstraint setActive:YES];
    [contentView layoutSubtreeIfNeeded];
}

// Activates a constraint the engine fails to add.
- (CPLayoutConstraint)activateUnsatisfiable:(CPLayoutConstraint)aConstraint
{
    [self activate:aConstraint];
    XCTAssertFalse([aConstraint isInEngine]);

    return aConstraint;
}

- (CPArray)solverConstraintsOf:(CPLayoutConstraint)aConstraint
{
    return [aConstraint _solverConstraintsInEngine:engine];
}

- (CPArray)calculated:(CPLayoutConstraint)aConstraint
{
    return [engine _getCalculatedConflictingSolverConstraintsForConstraint:aConstraint];
}

- (CPArray)possible:(CPLayoutConstraint)aConstraint
{
    return [engine _getPossibleConflictingSolverConstraintsForConstraint:aConstraint];
}

// The conflicting solver constraints are exactly the solver constraints of the given layout constraints.
- (void)assertSolverConstraints:(CPArray)solverConstraints areThoseOf:(CPArray)layoutConstraints
{
    var expected = [];

    [layoutConstraints enumerateObjectsUsingBlock:function(aConstraint)
    {
        expected = expected.concat([self solverConstraintsOf:aConstraint]);
    }];

    XCTAssertEqual([solverConstraints count], expected.length);

    expected.forEach(function(cst)
    {
        XCTAssertTrue([solverConstraints containsObjectIdenticalTo:cst]);
    });
}

#pragma mark Calculated conflicts: incompatible constraints 'x op N'

- (void)testCalculatedEqualAndEqualWithDifferentConstants
{
    var old = [self width:CPLayoutRelationEqual constant:30];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationEqual constant:50]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

- (void)testCalculatedGreaterThanOrEqualAndEqual
{
    var old = [self width:CPLayoutRelationGreaterThanOrEqual constant:40];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationEqual constant:30]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

- (void)testCalculatedLessThanOrEqualAndEqual
{
    var old = [self width:CPLayoutRelationLessThanOrEqual constant:20];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationEqual constant:30]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

- (void)testCalculatedEqualAndGreaterThanOrEqual
{
    var old = [self width:CPLayoutRelationEqual constant:30];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationGreaterThanOrEqual constant:40]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

- (void)testCalculatedEqualAndLessThanOrEqual
{
    var old = [self width:CPLayoutRelationEqual constant:30];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationLessThanOrEqual constant:20]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

- (void)testCalculatedLessThanOrEqualAndGreaterThanOrEqual
{
    var old = [self width:CPLayoutRelationLessThanOrEqual constant:20];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationGreaterThanOrEqual constant:40]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

- (void)testCalculatedGreaterThanOrEqualAndLessThanOrEqual
{
    var old = [self width:CPLayoutRelationGreaterThanOrEqual constant:40];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationLessThanOrEqual constant:20]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

// Only the incompatible constraints are returned: 'width >= 10' and 'width <= 60' are compatible with 'width == 50'.
- (void)testCalculatedReturnsOnlyTheIncompatibleConstraints
{
    var compatible1 = [self width:CPLayoutRelationGreaterThanOrEqual constant:10],
        compatible2 = [self width:CPLayoutRelationLessThanOrEqual constant:60],
        old = [self width:CPLayoutRelationEqual constant:30];

    [self activate:compatible1];
    [self activate:compatible2];
    [self activate:old];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationEqual constant:50]];

    [self assertSolverConstraints:[self calculated:new_cst] areThoseOf:@[old]];
}

#pragma mark Calculated conflicts: compatible constraints

// The constant of a solver constraint 'width - 30 == 0' is -30: it must not be compared as is with 30.
- (void)testCalculatedEqualAndEqualWithTheSameConstant
{
    [self activate:[self width:CPLayoutRelationEqual constant:30]];

    var new_cst = [self width:CPLayoutRelationEqual constant:30];
    [self activate:new_cst];
    XCTAssertTrue([new_cst isInEngine]);

    XCTAssertEqual([[self calculated:new_cst] count], 0);
}

- (void)testCalculatedCompatibleInequalities
{
    [self activate:[self width:CPLayoutRelationGreaterThanOrEqual constant:20]];
    [self activate:[self width:CPLayoutRelationLessThanOrEqual constant:40]];

    var new_cst = [self width:CPLayoutRelationEqual constant:30];
    [self activate:new_cst];
    XCTAssertTrue([new_cst isInEngine]);

    XCTAssertEqual([[self calculated:new_cst] count], 0);
}

#pragma mark Calculated conflicts: cases not handled

- (void)testCalculatedIgnoresOptionalOldConstraints
{
    [self activate:[self width:CPLayoutRelationEqual constant:30 priority:500]];

    var new_cst = [self width:CPLayoutRelationEqual constant:50];
    [self activate:new_cst];
    XCTAssertTrue([new_cst isInEngine]);

    XCTAssertEqual([[self calculated:new_cst] count], 0);
}

- (void)testCalculatedIgnoresAnOptionalConstraint
{
    [self activate:[self width:CPLayoutRelationEqual constant:30]];

    var new_cst = [self width:CPLayoutRelationEqual constant:50 priority:500];
    [self activate:new_cst];

    XCTAssertEqual([[self calculated:new_cst] count], 0);
}

- (void)testCalculatedIgnoresConstraintsOnAnotherVariable
{
    [self activate:[[view heightAnchor] constraintEqualToConstant:30]];

    var new_cst = [self width:CPLayoutRelationEqual constant:50];
    [self activate:new_cst];
    XCTAssertTrue([new_cst isInEngine]);

    XCTAssertEqual([[self calculated:new_cst] count], 0);
}

// 'leading == contentView.leading + 50' is not 'leading == 50': the calculation does not apply.
- (void)testCalculatedIgnoresAConstraintWithASecondAnchor
{
    var old = [[view leadingAnchor] constraintEqualToConstant:10];
    [self activate:old];

    var new_cst = [[view leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor] constant:50];
    [self activateUnsatisfiable:new_cst];

    XCTAssertEqual([[self calculated:new_cst] count], 0);
}

// A composite anchor (centerX = left + width / 2) has more than one variable.
- (void)testCalculatedIgnoresACompositeAnchor
{
    [self activate:[[view leftAnchor] constraintEqualToConstant:10]];
    [self activate:[self width:CPLayoutRelationEqual constant:20]];

    var new_cst = [self activateUnsatisfiable:[[view centerXAnchor] constraintEqualToConstant:100]];

    XCTAssertEqual([[self calculated:new_cst] count], 0);
}

#pragma mark Possible conflicts: required constraints sharing a variable

- (void)testPossibleReturnsTheConstraintsSharingAVariable
{
    var left = [[view leftAnchor] constraintEqualToConstant:10],
        width = [self width:CPLayoutRelationEqual constant:20],
        height = [[view heightAnchor] constraintEqualToConstant:40];

    [self activate:left];
    [self activate:width];
    [self activate:height];

    // centerX = left + width / 2 = 20.
    var new_cst = [self activateUnsatisfiable:[[view centerXAnchor] constraintEqualToConstant:100]];

    // Not the height constraint, not the optional constraints of the window (no shared variable or not required).
    [self assertSolverConstraints:[self possible:new_cst] areThoseOf:@[left, width]];
}

- (void)testPossibleIncludesTheVariablesOfTheSecondAnchor
{
    var subview = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [subview setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:subview];

    var viewLeft = [[view leftAnchor] constraintEqualToConstant:10],
        subviewLeft = [[subview leftAnchor] constraintEqualToConstant:20];

    [self activate:viewLeft];
    [self activate:subviewLeft];

    var new_cst = [self activateUnsatisfiable:[[view leftAnchor] constraintEqualToAnchor:[subview leftAnchor]]];

    [self assertSolverConstraints:[self possible:new_cst] areThoseOf:@[viewLeft, subviewLeft]];
}

- (void)testPossibleIgnoresOptionalOldConstraints
{
    var required = [self width:CPLayoutRelationGreaterThanOrEqual constant:10];

    [self activate:required];
    [self activate:[self width:CPLayoutRelationEqual constant:30 priority:500]];

    var new_cst = [self activateUnsatisfiable:[self width:CPLayoutRelationLessThanOrEqual constant:5]];

    [self assertSolverConstraints:[self possible:new_cst] areThoseOf:@[required]];
}

- (void)testPossibleIgnoresAnOptionalConstraint
{
    [self activate:[self width:CPLayoutRelationEqual constant:30]];

    var new_cst = [self width:CPLayoutRelationEqual constant:50 priority:500];
    [self activate:new_cst];

    XCTAssertEqual([[self possible:new_cst] count], 0);
}

// The engine falls back on the possible conflicts when the calculation does not apply.
- (void)testPossibleConflictsWhenTheCalculationDoesNotApply
{
    var left = [[view leftAnchor] constraintEqualToConstant:10],
        width = [self width:CPLayoutRelationEqual constant:20];

    [self activate:left];
    [self activate:width];

    var new_cst = [self activateUnsatisfiable:[[view centerXAnchor] constraintEqualToConstant:100]];

    XCTAssertEqual([[self calculated:new_cst] count], 0);
    XCTAssertTrue([[self possible:new_cst] count] > 0);
}

#pragma mark Engine

- (void)testAddConstraintsFailsOnAnUnsatisfiableConstraint
{
    [self activate:[self width:CPLayoutRelationEqual constant:30]];

    var new_cst = [self width:CPLayoutRelationEqual constant:50];
    [new_cst _setContainer:contentView];

    XCTAssertFalse([engine addConstraints:@[new_cst]]);
    XCTAssertTrue([new_cst _solverConstraintsInEngine:engine createIfNeeded:NO] == nil);
}

@end
