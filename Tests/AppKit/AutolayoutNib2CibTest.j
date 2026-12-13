/*
    Constraints and autolayout properties converted by nib2cib from Resources/AutolayoutNib2Cib.xib.
    The cib is generated with: cd Tests/AppKit && nib2cib Resources/AutolayoutNib2Cib.xib
*/

@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation AutolayoutNib2CibTest : OJTestCase
{
    CPView container;
}

- (void)setUp
{
    container = nil;
    [CPBundle loadCibFile:[[CPBundle bundleForClass:AutolayoutNib2CibTest] pathForResource:@"AutolayoutNib2Cib.cib"] externalNameTable:@{ CPCibOwner: self }];
}

- (CPView)subviewWithIdentifier:(CPString)anIdentifier
{
    return [[[container subviews] filteredArrayUsingBlock:function(aSubview)
    {
        return [aSubview identifier] === anIdentifier;
    }] firstObject];
}

- (CPLayoutConstraint)constraintIn:(CPView)aView firstItem:(id)anItem attribute:(CPLayoutAttribute)anAttribute
{
    return [[[aView constraints] filteredArrayUsingBlock:function(aConstraint)
    {
        return [aConstraint firstItem] === anItem && [[aConstraint firstAnchor] attribute] === anAttribute;
    }] firstObject];
}

- (void)testConstraintsAreDecoded
{
    OJTAssertTrue(container != nil);

    var a = [self subviewWithIdentifier:@"A"],
        b = [self subviewWithIdentifier:@"B"];

    OJTAssertEqual([[container constraints] count], 5);
    OJTAssertEqual([[a constraints] count], 1);
    OJTAssertEqual([[b constraints] count], 2);

    // Defaults: relation ==, multiplier 1, priority required, archived constraint.
    var leading = [self constraintIn:container firstItem:a attribute:[[a leadingAnchor] attribute]];
    OJTAssertTrue([leading secondItem] === container);
    OJTAssertEqual([leading relation], CPLayoutRelationEqual);
    OJTAssertEqual([leading multiplier], 1);
    OJTAssertEqual([leading constant], 10);
    OJTAssertEqual([leading priority], CPLayoutPriorityRequired);
    OJTAssertTrue([leading shouldBeArchived]);
    OJTAssertTrue([leading identifier] == nil);
    OJTAssertTrue([leading isActive]);

    var top = [self constraintIn:container firstItem:a attribute:CPLayoutAttributeTop];
    OJTAssertEqual([top relation], CPLayoutRelationGreaterThanOrEqual);
    OJTAssertEqual([top constant], 20);
    OJTAssertEqual([top priority], 750);
    OJTAssertEqual([top identifier], @"top");

    var width = [self constraintIn:container firstItem:a attribute:CPLayoutAttributeWidth];
    OJTAssertEqual([width multiplier], 0.5);
    OJTAssertEqual([width constant], -4);

    // No second item.
    var height = [self constraintIn:a firstItem:a attribute:CPLayoutAttributeHeight];
    OJTAssertTrue([height secondAnchor] == nil);
    OJTAssertEqual([height relation], CPLayoutRelationLessThanOrEqual);
    OJTAssertEqual([height constant], 100);
}

// B.top == A.bottom + NSSpace (standard spacing between siblings: 8). The symbolic constant multiplier is not
// available in Interface Builder: it is 1.
- (void)testSymbolicConstant
{
    var a = [self subviewWithIdentifier:@"A"],
        b = [self subviewWithIdentifier:@"B"],
        top = [self constraintIn:container firstItem:b attribute:CPLayoutAttributeTop];

    OJTAssertTrue([top secondItem] === a);
    OJTAssertEqual([top symbolicConstant], @"NSSpace");
    OJTAssertEqual([top symbolicConstantMultiplier], 1);
    OJTAssertEqual([top constant], 8);
}

// Cappuccino has no layout margins: a margin attribute (here leadingMargin) is converted to the edge, with the legacy
// constant of the archive, which includes the margin (0 for a plain NSView when ibtool compiles the xib).
- (void)testMarginAttributeIsConvertedToEdge
{
    var b = [self subviewWithIdentifier:@"B"],
        leading = [self constraintIn:container firstItem:b attribute:[[b leadingAnchor] attribute]];

    OJTAssertTrue([leading secondItem] === container);
    OJTAssertEqual([[leading secondAnchor] attribute], [[container leadingAnchor] attribute]);
    OJTAssertEqual([leading constant], 5);
}

- (void)testViewProperties
{
    var a = [self subviewWithIdentifier:@"A"],
        b = [self subviewWithIdentifier:@"B"];

    OJTAssertTrue([container translatesAutoresizingMaskIntoConstraints]);
    OJTAssertFalse([a translatesAutoresizingMaskIntoConstraints]);
    OJTAssertFalse([b translatesAutoresizingMaskIntoConstraints]);

    OJTAssertEqual([b contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], 1);
    OJTAssertEqual([b contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], 999);
    // Not in the xib: the defaults of CPView.
    OJTAssertEqual([b contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical], CPLayoutPriorityDefaultLow);
    OJTAssertEqual([b contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationHorizontal], CPLayoutPriorityDefaultHigh);
}

- (void)testLayout
{
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 400, 300) styleMask:CPResizableWindowMask],
        a = [self subviewWithIdentifier:@"A"],
        b = [self subviewWithIdentifier:@"B"];

    [theWindow setContentView:container];
    [theWindow orderFront:self];
    [[CPRunLoop mainRunLoop] performSelectors];

    // The window border makes the content view a bit smaller than the window.
    OJTAssertEqual(CGRectGetMinX([a frame]), 10);
    OJTAssertEqual(CGRectGetWidth([a frame]), CGRectGetWidth([container frame]) * 0.5 - 4);
    OJTAssertEqual(CGRectGetMinY([a frame]), 20);
    OJTAssertEqual(CGRectGetHeight([a frame]), 100);
    OJTAssertEqual(CGRectGetMinX([b frame]), 5);
    OJTAssertEqual(CGRectGetMinY([b frame]), CGRectGetMaxY([a frame]) + 8);
    OJTAssertEqualSize([b frame].size, CGSizeMake(40, 30));
}

@end
