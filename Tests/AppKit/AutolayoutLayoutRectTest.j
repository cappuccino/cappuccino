/*
    CPLayoutRect as a constraint item.

*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
@import <AppKit/CPLayoutRect.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation LayoutRectAnchorObserver : CPObject
{
    CPInteger _count @accessors(readonly, getter=count);
}

- (void)valueOfAnchor:(CPLayoutAnchor)anAnchor didChangeInEngine:(CPLayoutConstraintEngine)anEngine
{
    _count++;
}

@end

@implementation AutolayoutLayoutRectTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
    CPView   container;
    CPView   viewA;
    CPView   viewB;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 400, 300) styleMask:CPResizableWindowMask];
    contentView = [theWindow contentView];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];

    container = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 400, 300)];
    [container setTranslatesAutoresizingMaskIntoConstraints:YES];
    [contentView addSubview:container];

    viewA = [self subview];
    viewB = [self subview];

    [self activate:@[
        [[viewA leadingAnchor] constraintEqualToAnchor:[container leadingAnchor] constant:10],
        [[viewA topAnchor] constraintEqualToAnchor:[container topAnchor] constant:20],
        [[viewA widthAnchor] constraintEqualToConstant:50],
        [[viewA heightAnchor] constraintEqualToConstant:60],
        [[viewB leadingAnchor] constraintEqualToAnchor:[viewA trailingAnchor] constant:5],
        [[viewB topAnchor] constraintEqualToAnchor:[viewA bottomAnchor] constant:5],
        [[viewB widthAnchor] constraintEqualToConstant:70],
        [[viewB heightAnchor] constraintEqualToConstant:80]
    ]];

    [theWindow orderFront:self];
    [self layout];
}

- (CPView)subview
{
    var view = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [container addSubview:view];

    return view;
}

- (void)activate:(CPArray)constraints
{
    [CPLayoutConstraint activateConstraints:constraints];
}

- (void)assertRect:(CGRect)aRect equals:(CGRect)expected
{
    [self assertTrue:CGRectEqualToRect(aRect, expected) message:CPStringFromRect(aRect) + " != " + CPStringFromRect(expected)];
}

- (void)layout
{
    [[CPRunLoop mainRunLoop] performSelectors];
}

// Leading and top of A, trailing and bottom of B.
- (CPLayoutRect)unionRect
{
    return [CPLayoutRect layoutRectWithLeadingAnchor:[viewA leadingAnchor] topAnchor:[viewA topAnchor] trailingAnchor:[viewB trailingAnchor] bottomAnchor:[viewB bottomAnchor]];
}

- (void)testSuperitemIsSuperitemOfCommonAncestor
{
    [self assert:[[self unionRect] _superitem] equals:contentView];
    [self assert:[[viewA layoutRect] _superitem] equals:container];
}

- (void)testItemConstraintContainerIsCommonAncestorView
{
    var rect = [self unionRect],
        constraint = [CPLayoutConstraint constraintWithItem:rect attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationLessThanOrEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:1000];

    [constraint setActive:YES];

    [self assertTrue:[constraint isActive]];
    [self assert:[constraint container] equals:container];
    [self assertTrue:[[container constraints] containsObject:constraint]];
}

// The trailing anchor of the rect is A.leading + B.width: its reference item is A, but it also references B.
// The container must be the common ancestor of A and B, not A.
- (void)testContainerIsNearestAncestorOfTheAnchors
{
    var rect = [CPLayoutRect layoutRectWithLeadingAnchor:[viewA leadingAnchor] topAnchor:[viewA topAnchor] widthAnchor:[viewB widthAnchor] heightAnchor:[viewB heightAnchor]],
        constraint = [CPLayoutConstraint constraintWithItem:rect attribute:CPLayoutAttributeTrailing relatedBy:CPLayoutRelationGreaterThanOrEqual toItem:viewA attribute:CPLayoutAttributeLeading multiplier:1 constant:0];

    [self assert:[constraint firstItem] equals:viewA];

    [constraint setActive:YES];
    [self assert:[constraint container] equals:container];
}

- (void)testConstraintBetweenRectAndView
{
    var rect = [self unionRect],
        constraint = [CPLayoutConstraint constraintWithItem:rect attribute:CPLayoutAttributeTrailing relatedBy:CPLayoutRelationEqual toItem:container attribute:CPLayoutAttributeTrailing multiplier:1 constant:-10];

    [constraint setActive:YES];
    [self assert:[constraint container] equals:container];

    // Free the width of B.
    [[[container constraints] arrayByAddingObjectsFromArray:[viewB constraints]] enumerateObjectsUsingBlock:function(aConstraint)
    {
        if ([aConstraint firstItem] === viewB && [aConstraint firstAttribute] === CPLayoutAttributeWidth)
            [aConstraint setActive:NO];
    }];

    [self layout];

    // trailing(rect) = 390: B.x = 10 + 50 + 5 = 65, B.width = 390 - 65 = 325.
    [self assert:CGRectGetWidth([viewB frame]) equals:325];
    [self assertRect:[rect valueInEngine:nil] equals:CGRectMake(10, 20, 380, 145)];
}

- (void)testNamedRectIsHostedByItsItem
{
    var rect = [CPLayoutRect layoutRectWithName:@"inset" inItem:container],
        observer = [LayoutRectAnchorObserver new];

    [rect setDelegate:observer];

    var constraints = [rect constraintsEqualToLayoutRect:[[container layoutRect] layoutRectByInsettingTop:10 leading:20 bottom:30 trailing:40]];
    [self activate:constraints];

    // The named anchors are hosted by container, the other anchors belong to container.
    [constraints enumerateObjectsUsingBlock:function(aConstraint)
    {
        [self assert:[aConstraint container] equals:container];
    }];

    [self layout];

    [self assertRect:[rect valueInEngine:nil] equals:CGRectMake(20, 10, 340, 260)];
    [self assertTrue:[observer count] > 0];
}

@end
