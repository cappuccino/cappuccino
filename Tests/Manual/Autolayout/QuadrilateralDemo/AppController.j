/*
 * AppController.j
 * QuadrilateralDemo
 *
 * Created by cacaodev on August 4, 2016.
 * Copyright 2016.
 *
 * Based on the original QuadrilateralDemo by Greg J. Badros
 * Refactored and optimized by Alex Russell
 * http://infrequently.org/12/txjs/demos/cassowary/demos/quad/quaddemo.html
 */

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>
@import <AppKit/CPObjectController.j>

@import "ConstraintsView.j"
@import "LayoutPoint.j"

@implementation AppController : CPObject
{
    CPView container;
}

- (void)applicationDidFinishLaunching:(CPNotification)aNotification
{
    var constraints = @[];

    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMakeZero() styleMask:CPBorderlessBridgeWindowMask],
        contentView = [theWindow contentView];
    [[theWindow _windowView] setBackgroundColor:[CPColor grayColor]];
    [contentView setIdentifier:@"contentView"];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];

    container = [[ColorView alloc] initWithFrame:CGRectMakeZero()];
    [container setIdentifier:@"container"];
    [container setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:container];

    var tf = [[CPTextField alloc] initWithFrame:CGRectMake(50, 10, 1200, 50)];
    [tf setTranslatesAutoresizingMaskIntoConstraints:NO];
    [tf setFont:[CPFont boldSystemFontOfSize:16]];
    [tf setTextColor:[CPColor grayColor]];
    [tf setStringValue:@"Right click on a point to edit the priority of its constrained coordinates."];
    [contentView addSubview:tf];

    var tfCenter = [[tf centerXAnchor] constraintEqualToAnchor:[container centerXAnchor]],
        tfBottom = [[tf topAnchor] constraintEqualToAnchor:[container bottomAnchor] constant:10];
    [CPLayoutConstraint activateConstraints:@[tfCenter, tfBottom]];

    const inset = 50;
    const radius = 25;
// Add constraints for the container view
    var left = [[container leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:inset],
        top  = [[container topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:inset],
        right = [[container rightAnchor] constraintEqualToAnchor:[contentView rightAnchor] constant:-inset],
        bottom = [[container bottomAnchor] constraintEqualToAnchor:[contentView bottomAnchor] constant:-inset];

    [CPLayoutConstraint activateConstraints:@[left, top, right, bottom]];

    let bounds = CGRectInset([contentView bounds], inset, inset);
// Install edges points
    var p1 = [self installLayoutPointAtLocation:CGPointMake(radius, radius) inView:container priority:400 name:"top-left"];
    var p2 = [self installLayoutPointAtLocation:CGPointMake(CGRectGetMaxX(bounds) - radius, radius) inView:container priority:410 name:"top-right"];
    var p3 = [self installLayoutPointAtLocation:CGPointMake(CGRectGetMaxX(bounds) - radius, CGRectGetMaxY(bounds) - 25) inView:container priority:420 name:"bottom-right"];
    var p4 = [self installLayoutPointAtLocation:CGPointMake(25, CGRectGetMaxY(bounds) - radius) inView:container priority:430  name:"bottom-left"];

// Install mid points
    var p5 = [self installLayoutPointAtLocation:CGPointMake(CGRectGetWidth(bounds) / 2, radius) inView:container priority:250 name:"mid-top"];
    var p6 = [self installLayoutPointAtLocation:CGPointMake(CGRectGetWidth(bounds) - radius, CGRectGetHeight(bounds) / 2) inView:container priority:250 name:"mid-right"];
    var p7 = [self installLayoutPointAtLocation:CGPointMake(CGRectGetWidth(bounds) / 2, CGRectGetHeight(bounds) - radius) inView:container priority:250 name:"mid-bottom"];
    var p8 = [self installLayoutPointAtLocation:CGPointMake(radius, CGRectGetHeight(bounds) / 2) inView:container priority:250 name:"mid-left"];

// Constrain mid points
    var midConstraints1 = [p5 constraintsBetweenPoint:p1 andPoint:p2];
    var midConstraints2 = [p6 constraintsBetweenPoint:p2 andPoint:p3];
    var midConstraints3 = [p7 constraintsBetweenPoint:p3 andPoint:p4];
    var midConstraints4 = [p8 constraintsBetweenPoint:p4 andPoint:p1];

    [constraints addObjectsFromArray:midConstraints1];
    [constraints addObjectsFromArray:midConstraints2];
    [constraints addObjectsFromArray:midConstraints3];
    [constraints addObjectsFromArray:midConstraints4];

// Constrain edge points inside the box
    var withinContainerConstraint1 = [p1 constraintsInsideView:container];
    var withinContainerConstraint2 = [p2 constraintsInsideView:container];
    var withinContainerConstraint3 = [p3 constraintsInsideView:container];
    var withinContainerConstraint4 = [p4 constraintsInsideView:container];

    [constraints addObjectsFromArray:withinContainerConstraint1];
    [constraints addObjectsFromArray:withinContainerConstraint2];
    [constraints addObjectsFromArray:withinContainerConstraint3];
    [constraints addObjectsFromArray:withinContainerConstraint4];

// Activate the Quadrilateral constraints
    [CPLayoutConstraint activateConstraints:constraints];
    [theWindow orderFront:self];

    setTimeout(function() {
        let desc = [[theWindow _layoutEngine] description];
        console.log(desc);
    }, 2000);
}

- (id)installLayoutPointAtLocation:(CPPoint)aLocation inView:(CPView)aView priority:(CPInteger)priority name:(CPString)aName
{
    var myLayoutPoint = [[LayoutPoint alloc] initAtLocation:aLocation name:aName priority:priority owner:aView];
    [[myLayoutPoint layoutPoint] setDelegate:self];
    [[aView layoutPoints] addObject:myLayoutPoint];

    [CPLayoutConstraint activateConstraints:[myLayoutPoint constraints]];

    return myLayoutPoint;
}

- (void)valueOfAnchor:(CPLayoutAnchor)anAnchor didChangeInEngine:(CPLayoutConstraintEngine)anEngine
{
    [container setNeedsDisplay:YES];
}

@end

@implementation CPFloatToIntegerTransformer : CPValueTransformer
{
}

+ (BOOL)allowsReverseTransformation
{
    return YES;
}

- (id)transformedValue:(id)aValue
{
    return ROUND(aValue);
}

- (id)reverseTransformedValue:(id)aValue
{
    return aValue;
}

@end
