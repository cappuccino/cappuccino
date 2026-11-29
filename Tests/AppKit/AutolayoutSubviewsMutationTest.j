/*
    -addSubview:, -removeFromSuperview, -replaceSubview:with: and -setSubviews: in a window using constraint based layout.

    Apple: "Removing the view also removes all constraints that refer to the view or to any view in its subtree"
    (constraints held by the ancestors of the view). The constraints held by the view and by its subviews, that only
    refer to views of the subtree, are kept: they are used again when the view is added to a window.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation MutationIntrinsicView : CPView
{
    CGSize _size;
}

+ (id)viewWithIntrinsicSize:(CGSize)aSize
{
    var view = [[self alloc] initWithFrame:CGRectMakeZero()];
    view._size = aSize;
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];

    return view;
}

- (CGSize)intrinsicContentSize
{
    return _size;
}

@end

@implementation AutolayoutSubviewsMutationTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 400, 300) styleMask:CPResizableWindowMask];
    contentView = [theWindow contentView];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];
    [theWindow orderFront:self];
}

- (void)layout
{
    [[CPRunLoop mainRunLoop] performSelectors];
}

- (CPLayoutConstraint)activate:(CPLayoutConstraint)aConstraint
{
    [aConstraint setActive:YES];

    return aConstraint;
}

- (CPLayoutConstraintEngine)engine
{
    return [contentView _layoutEngine];
}

// YES if all the solver constraints of aConstraint are in the solver of the window engine.
// (-[CPLayoutConstraintEngine hasConstraintInSolver:] is commented out.)
- (BOOL)engineHasConstraint:(CPLayoutConstraint)aConstraint
{
    var engine = [self engine],
        solverConstraints = [aConstraint _solverConstraintsInEngine:engine createIfNeeded:NO];

    if (!solverConstraints || solverConstraints.length === 0)
        return NO;

    var inSolver = [engine getSolverConstraints];

    return solverConstraints.every(function(aSolverConstraint)
    {
        return inSolver.indexOf(aSolverConstraint) !== -1;
    });
}

// A view at (x, y) in contentView, sized by its intrinsic size. Returns the position constraints.
- (CPArray)placeView:(CPView)aView x:(float)x y:(float)y
{
    return @[[self activate:[[aView leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:x]],
             [self activate:[[aView topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:y]]];
}

// MARK: - removeFromSuperview

- (void)testRemoveFromSuperviewRemovesConstraintsReferencingTheView
{
    var view = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(50, 20)];
    [contentView addSubview:view];
    var position = [self placeView:view x:10 y:20],
        width = [self activate:[[view widthAnchor] constraintEqualToConstant:80]];
    [self layout];

    XCTAssertEqualRect([view frame], CGRectMake(10, 20, 80, 20));
    XCTAssertTrue([[contentView constraints] containsObjectIdenticalTo:position[0]]);
    XCTAssertTrue([self engineHasConstraint:position[0]]);

    [view removeFromSuperview];

    // The constraints of the superview referring to the view are removed and deactivated.
    XCTAssertFalse([[contentView constraints] containsObjectIdenticalTo:position[0]]);
    XCTAssertFalse([[contentView constraints] containsObjectIdenticalTo:position[1]]);
    XCTAssertFalse([position[0] isActive]);
    XCTAssertFalse([position[1] isActive]);

    // The constraint held by the view is kept.
    XCTAssertTrue([[view constraints] containsObjectIdenticalTo:width]);

    [self layout];

    XCTAssertFalse([self engineHasConstraint:position[0]]);
    XCTAssertFalse([self engineHasConstraint:position[1]]);
    XCTAssertFalse([self engineHasConstraint:width]);
}

- (void)testRemoveFromSuperviewRemovesConstraintsReferencingTheSubtree
{
    var container = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        inner = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        sibling = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(40, 10)];

    [container setTranslatesAutoresizingMaskIntoConstraints:NO];
    [container addSubview:inner];
    [contentView addSubview:container];
    [contentView addSubview:sibling];

    // Held by the container, only refers to the subtree: kept.
    var innerEdges = @[[self activate:[[inner leftAnchor] constraintEqualToAnchor:[container leftAnchor]]],
                       [self activate:[[inner topAnchor] constraintEqualToAnchor:[container topAnchor]]],
                       [self activate:[[inner rightAnchor] constraintEqualToAnchor:[container rightAnchor]]],
                       [self activate:[[inner bottomAnchor] constraintEqualToAnchor:[container bottomAnchor]]]];
    [self placeView:container x:10 y:10];

    // Held by contentView, refers to a view of the removed subtree: removed.
    var siblingToInner = [self activate:[[sibling leftAnchor] constraintEqualToAnchor:[inner rightAnchor] constant:5]];
    [self activate:[[sibling topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:50]];
    [self layout];

    XCTAssertTrue([siblingToInner isActive]);

    [container removeFromSuperview];

    XCTAssertFalse([siblingToInner isActive]);
    XCTAssertFalse([[contentView constraints] containsObjectIdenticalTo:siblingToInner]);

    // Kept by the container: they stay active (as in Apple), but are no longer in the engine until the container is
    // added again and laid out.
    [innerEdges enumerateObjectsUsingBlock:function(aConstraint)
    {
        XCTAssertTrue([[container constraints] containsObjectIdenticalTo:aConstraint]);
        XCTAssertTrue([aConstraint isActive]);
        XCTAssertFalse([aConstraint isInEngine]);
        XCTAssertFalse([self engineHasConstraint:aConstraint]);
    }];

    [contentView addSubview:container];
    [self placeView:container x:100 y:100];
    [self layout];

    [innerEdges enumerateObjectsUsingBlock:function(aConstraint)
    {
        XCTAssertTrue([aConstraint isActive]);
        XCTAssertTrue([aConstraint isInEngine]);
        XCTAssertTrue([self engineHasConstraint:aConstraint]);
    }];

    XCTAssertEqualRect([container frame], CGRectMake(100, 100, 30, 10));
    XCTAssertEqualRect([inner frame], CGRectMake(0, 0, 30, 10));
}

- (void)testRemovedViewDoesNotConstrainItsSiblings
{
    var removed = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(100, 20)],
        sibling = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(40, 20)];

    [contentView addSubview:removed];
    [contentView addSubview:sibling];
    [self placeView:removed x:0 y:0];
    var siblingToRemoved = [self activate:[[sibling leftAnchor] constraintEqualToAnchor:[removed rightAnchor] constant:10]];
    [self activate:[[sibling topAnchor] constraintEqualToAnchor:[contentView topAnchor]]];
    [self layout];

    XCTAssertEqual(CGRectGetMinX([sibling frame]), 110);

    [removed removeFromSuperview];

    XCTAssertFalse([self engineHasConstraint:siblingToRemoved]);

    // Would conflict with sibling.left == removed.right + 10 if it were still in the engine.
    [self activate:[[sibling leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:5]];
    [self layout];

    XCTAssertEqualRect([sibling frame], CGRectMake(5, 0, 40, 20));
}

- (void)testReAddedViewIsLaidOutAgain
{
    var view = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(50, 20)];
    [contentView addSubview:view];
    [self placeView:view x:10 y:20];
    var height = [self activate:[[view heightAnchor] constraintEqualToConstant:30]];
    [self layout];

    [view removeFromSuperview];
    [self layout];

    [contentView addSubview:view];
    [self placeView:view x:100 y:200];
    [self layout];

    // The constraint of the view and its intrinsic size are used again.
    XCTAssertTrue([height isActive]);
    XCTAssertTrue([self engineHasConstraint:height]);
    XCTAssertEqualRect([view frame], CGRectMake(100, 200, 50, 30));
}

- (void)testMoveViewToAnotherSuperview
{
    var box1 = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        box2 = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        view = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(20, 10)];

    [box1 setTranslatesAutoresizingMaskIntoConstraints:NO];
    [box2 setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:box1];
    [contentView addSubview:box2];
    [self placeView:box1 x:0 y:0];
    [self placeView:box2 x:200 y:100];
    [self activate:[[box1 widthAnchor] constraintEqualToConstant:100]];
    [self activate:[[box1 heightAnchor] constraintEqualToConstant:100]];
    [self activate:[[box2 widthAnchor] constraintEqualToConstant:100]];
    [self activate:[[box2 heightAnchor] constraintEqualToConstant:100]];

    [box1 addSubview:view];
    var inBox1 = @[[self activate:[[view leftAnchor] constraintEqualToAnchor:[box1 leftAnchor] constant:10]],
                   [self activate:[[view topAnchor] constraintEqualToAnchor:[box1 topAnchor] constant:10]]];
    [self layout];

    XCTAssertEqualRect([view frame], CGRectMake(10, 10, 20, 10));

    [box2 addSubview:view];

    XCTAssertFalse([inBox1[0] isActive]);
    XCTAssertFalse([inBox1[1] isActive]);
    XCTAssertFalse([[box1 constraints] containsObjectIdenticalTo:inBox1[0]]);

    [self activate:[[view rightAnchor] constraintEqualToAnchor:[box2 rightAnchor] constant:-5]];
    [self activate:[[view bottomAnchor] constraintEqualToAnchor:[box2 bottomAnchor] constant:-5]];
    [self layout];

    XCTAssertEqualRect([view frame], CGRectMake(75, 85, 20, 10));
}

// Not a mutation test, found while writing testRemoveFromSuperviewRemovesConstraintsReferencingTheSubtree: a constraint
// between views that do not have the same superview must be solved in the coordinate system of their common ancestor.
- (void)testConstraintBetweenViewsOfDifferentSuperviews
{
    var container = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        inner = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        sibling = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(40, 10)];

    [container setTranslatesAutoresizingMaskIntoConstraints:NO];
    [container addSubview:inner];
    [contentView addSubview:container];
    [contentView addSubview:sibling];
    [self activate:[[inner leftAnchor] constraintEqualToAnchor:[container leftAnchor]]];
    [self activate:[[inner topAnchor] constraintEqualToAnchor:[container topAnchor]]];
    [self activate:[[inner rightAnchor] constraintEqualToAnchor:[container rightAnchor]]];
    [self activate:[[inner bottomAnchor] constraintEqualToAnchor:[container bottomAnchor]]];
    [self placeView:container x:10 y:10];
    [self activate:[[sibling leftAnchor] constraintEqualToAnchor:[inner rightAnchor] constant:5]];
    [self activate:[[sibling topAnchor] constraintEqualToAnchor:[inner bottomAnchor] constant:5]];
    [self layout];

    XCTAssertEqualRect([container frame], CGRectMake(10, 10, 30, 10));
    XCTAssertEqualRect([inner frame], CGRectMake(0, 0, 30, 10));
    // inner.right = 10 + 30 and inner.bottom = 10 + 10 in contentView.
    XCTAssertEqualRect([sibling frame], CGRectMake(45, 25, 40, 10));
}

// The anchors are expressed in the coordinate space of the container of the constraint (the common ancestor):
// the positions of the intermediate ancestors are added (see -[CPLayoutAxisAnchor expressionInContext:inEngine:]).
- (void)testConstraintBetweenCousinViews
{
    var box1 = [[CPView alloc] initWithFrame:CGRectMake(10, 20, 100, 100)],
        box2 = [[CPView alloc] initWithFrame:CGRectMake(150, 60, 100, 100)],
        a = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        b = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(40, 10)];

    [box1 addSubview:a];
    [box2 addSubview:b];
    [contentView addSubview:box1];
    [contentView addSubview:box2];
    [self activate:[[a leftAnchor] constraintEqualToAnchor:[box1 leftAnchor] constant:5]];
    [self activate:[[a topAnchor] constraintEqualToAnchor:[box1 topAnchor] constant:7]];

    var left = [self activate:[[b leftAnchor] constraintEqualToAnchor:[a rightAnchor] constant:-200]],
        top = [self activate:[[b topAnchor] constraintEqualToAnchor:[a bottomAnchor] constant:3]];
    [self layout];

    XCTAssertEqual([left container], contentView);
    XCTAssertEqual([top container], contentView);
    XCTAssertEqualRect([a frame], CGRectMake(5, 7, 30, 10));
    // a.right = 10 + 5 + 30 = 45 in contentView, b.x = 45 - 200 - 150 = -305 in box2.
    // a.bottom = 20 + 7 + 10 = 37 in contentView, b.y = 37 + 3 - 60 = -20 in box2.
    XCTAssertEqualRect([b frame], CGRectMake(-305, -20, 40, 10));

    // The positions of the ancestors are variables of the engine: moving box1 moves b.
    [box1 setFrameOrigin:CGPointMake(30, 20)];
    [self layout];
    XCTAssertEqualRect([b frame], CGRectMake(-285, -20, 40, 10));
}

- (void)testConstraintWithAGrandparentView
{
    var box = [[CPView alloc] initWithFrame:CGRectMake(10, 20, 100, 100)],
        inner = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)];

    [box addSubview:inner];
    [contentView addSubview:box];

    var left = [self activate:[[inner leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:50]],
        top = [self activate:[[inner topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:60]];
    [self layout];

    XCTAssertEqual([left container], contentView);
    XCTAssertEqual([top container], contentView);
    XCTAssertEqualRect([inner frame], CGRectMake(40, 40, 30, 10));
}

- (void)testRemovedAutoresizingViewKeepsItsFrameWhenAddedAgain
{
    var box = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        view = [[CPView alloc] initWithFrame:CGRectMake(20, 30, 40, 50)];

    [box setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:box];
    [self placeView:box x:100 y:100];
    [self activate:[[box widthAnchor] constraintEqualToConstant:200]];
    [self activate:[[box heightAnchor] constraintEqualToConstant:150]];
    [contentView addSubview:view];
    [self layout];

    var oldAutoresizingConstraints = [view _autoresizingConstraints];
    XCTAssertTrue([oldAutoresizingConstraints count] > 0);

    // The autoresizing mask constraints refer to the superview: they are removed with the view.
    [view removeFromSuperview];

    XCTAssertTrue([view _autoresizingConstraints] == nil);
    [oldAutoresizingConstraints enumerateObjectsUsingBlock:function(aConstraint)
    {
        XCTAssertFalse([self engineHasConstraint:aConstraint]);
    }];

    // And created again in the new superview.
    [box addSubview:view];
    [self layout];

    XCTAssertTrue([[view _autoresizingConstraints] count] > 0);
    XCTAssertEqualRect([view frame], CGRectMake(20, 30, 40, 50));
}

// MARK: - replaceSubview:with:

- (void)testReplaceSubviewWith
{
    var oldView = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(50, 20)],
        newView = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(70, 30)],
        before = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)],
        after = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];

    [contentView addSubview:before];
    [contentView addSubview:oldView];
    [contentView addSubview:after];
    var oldPosition = [self placeView:oldView x:10 y:20];
    [self layout];

    [contentView replaceSubview:oldView with:newView];

    // Same index, the old view is removed with its constraints.
    XCTAssertEqual([[contentView subviews] indexOfObjectIdenticalTo:newView], 1);
    XCTAssertTrue([oldView superview] == nil);
    XCTAssertFalse([oldPosition[0] isActive]);
    XCTAssertFalse([oldPosition[1] isActive]);

    [self placeView:newView x:30 y:40];
    [self layout];

    XCTAssertEqualRect([newView frame], CGRectMake(30, 40, 70, 30));
    XCTAssertFalse([self engineHasConstraint:oldPosition[0]]);
}

- (void)testReplaceSubviewWithAutoresizingView
{
    var oldView = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(50, 20)],
        newView = [[CPView alloc] initWithFrame:CGRectMake(15, 25, 60, 40)];

    [contentView addSubview:oldView];
    [self placeView:oldView x:10 y:20];
    [self layout];

    [contentView replaceSubview:oldView with:newView];
    [self layout];

    // The autoresizing mask constraints of the new view keep its frame.
    XCTAssertEqualRect([newView frame], CGRectMake(15, 25, 60, 40));
}

// MARK: - setSubviews:

- (void)testSetSubviews
{
    var kept = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(50, 20)],
        removed = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(50, 20)],
        added = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(60, 30)];

    [contentView setSubviews:@[kept, removed]];
    [self placeView:kept x:0 y:0];
    var removedPosition = [self placeView:removed x:0 y:100];
    [self layout];

    [contentView setSubviews:@[added, kept]];

    XCTAssertFalse([removedPosition[0] isActive]);

    [self placeView:added x:100 y:100];
    [self layout];

    XCTAssertEqualRect([kept frame], CGRectMake(0, 0, 50, 20));
    XCTAssertEqualRect([added frame], CGRectMake(100, 100, 60, 30));
    XCTAssertFalse([self engineHasConstraint:removedPosition[0]]);
}


// -isActive has the Cocoa meaning (held by a view), -isInEngine tells if the constraint is in the engine.
- (void)testIsActiveAndIsInEngine
{
    var view = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)];
    [contentView addSubview:view];

    var left = [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10];

    XCTAssertFalse([left isActive]);
    XCTAssertFalse([left isInEngine]);

    // Active as soon as it is held, in the engine after the update pass.
    [left setActive:YES];
    XCTAssertTrue([left isActive]);
    XCTAssertTrue([left container] === contentView);
    XCTAssertFalse([left isInEngine]);

    [self layout];
    XCTAssertTrue([left isActive]);
    XCTAssertTrue([left isInEngine]);

    // Inactive as soon as it is removed, removed from the engine at the next update pass.
    [left setActive:NO];
    XCTAssertFalse([left isActive]);
    XCTAssertFalse([[contentView constraints] containsObjectIdenticalTo:left]);
    XCTAssertTrue([left isInEngine]);

    [self layout];
    XCTAssertFalse([left isActive]);
    XCTAssertFalse([left isInEngine]);
    XCTAssertTrue([left container] == nil);

    // Activated again: held by the common ancestor.
    [left setActive:YES];
    [self layout];
    XCTAssertTrue([left isActive]);
    XCTAssertTrue([left isInEngine]);
    XCTAssertEqual(CGRectGetMinX([view frame]), 10);
}

- (void)testDeactivatedBeforeUpdatePassIsInactive
{
    var view = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        left = [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10];

    [contentView addSubview:view];
    [left setActive:YES];
    [left setActive:NO];

    XCTAssertFalse([left isActive]);
    XCTAssertFalse([left isInEngine]);
    XCTAssertTrue([left container] == nil);

    [self layout];
    XCTAssertFalse([left isInEngine]);
}

// Activated again before the update pass that removes it from the engine: the removal is cancelled.
- (void)testReactivatedBeforeUpdatePassStaysInEngine
{
    var view = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)];

    [contentView addSubview:view];

    var left = [self activate:[[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10]];
    [self activate:[[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:10]];
    [self layout];

    [left setActive:NO];
    [left setConstant:20];
    [left setActive:YES];

    XCTAssertTrue([left isActive]);
    XCTAssertTrue([[contentView constraints] containsObjectIdenticalTo:left]);

    [self layout];

    XCTAssertTrue([left isInEngine]);
    XCTAssertTrue([self engineHasConstraint:left]);
    // The constant changed while the removal was pending is applied.
    XCTAssertEqual(CGRectGetMinX([view frame]), 20);
}

// Held by a view which is not in a window: active, but in no engine.
- (void)testConstraintOfViewOutsideWindowIsActive
{
    var container = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)],
        view = [MutationIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)];

    [container addSubview:view];

    var left = [[view leftAnchor] constraintEqualToAnchor:[container leftAnchor] constant:10];
    [left setActive:YES];

    XCTAssertTrue([left isActive]);
    XCTAssertFalse([left isInEngine]);
}

@end
