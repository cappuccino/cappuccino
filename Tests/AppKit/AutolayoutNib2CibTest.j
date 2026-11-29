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
    XCTAssertTrue(container != nil);

    var a = [self subviewWithIdentifier:@"A"],
        b = [self subviewWithIdentifier:@"B"];

    XCTAssertEqual([[container constraints] count], 5);
    XCTAssertEqual([[a constraints] count], 1);
    XCTAssertEqual([[b constraints] count], 2);

    // Defaults: relation ==, multiplier 1, priority required, archived constraint.
    var leading = [self constraintIn:container firstItem:a attribute:[[a leadingAnchor] attribute]];
    XCTAssertTrue([leading secondItem] === container);
    XCTAssertEqual([leading relation], CPLayoutRelationEqual);
    XCTAssertEqual([leading multiplier], 1);
    XCTAssertEqual([leading constant], 10);
    XCTAssertEqual([leading priority], CPLayoutPriorityRequired);
    XCTAssertTrue([leading shouldBeArchived]);
    XCTAssertTrue([leading identifier] == nil);
    XCTAssertTrue([leading isActive]);

    var top = [self constraintIn:container firstItem:a attribute:CPLayoutAttributeTop];
    XCTAssertEqual([top relation], CPLayoutRelationGreaterThanOrEqual);
    XCTAssertEqual([top constant], 20);
    XCTAssertEqual([top priority], 750);
    XCTAssertEqual([top identifier], @"top");

    var width = [self constraintIn:container firstItem:a attribute:CPLayoutAttributeWidth];
    XCTAssertEqual([width multiplier], 0.5);
    XCTAssertEqual([width constant], -4);

    // No second item.
    var height = [self constraintIn:a firstItem:a attribute:CPLayoutAttributeHeight];
    XCTAssertTrue([height secondAnchor] == nil);
    XCTAssertEqual([height relation], CPLayoutRelationLessThanOrEqual);
    XCTAssertEqual([height constant], 100);
}

// B.top == A.bottom + NSSpace (standard spacing between siblings: 8). The symbolic constant multiplier is not
// available in Interface Builder: it is 1.
- (void)testSymbolicConstant
{
    var a = [self subviewWithIdentifier:@"A"],
        b = [self subviewWithIdentifier:@"B"],
        top = [self constraintIn:container firstItem:b attribute:CPLayoutAttributeTop];

    XCTAssertTrue([top secondItem] === a);
    XCTAssertEqual([top symbolicConstant], @"NSSpace");
    XCTAssertEqual([top symbolicConstantMultiplier], 1);
    XCTAssertEqual([top constant], 8);
}

// Cappuccino has no layout margins: a margin attribute (here leadingMargin) is converted to the edge, with the legacy
// constant of the archive, which includes the margin (0 for a plain NSView when ibtool compiles the xib).
- (void)testMarginAttributeIsConvertedToEdge
{
    var b = [self subviewWithIdentifier:@"B"],
        leading = [self constraintIn:container firstItem:b attribute:[[b leadingAnchor] attribute]];

    XCTAssertTrue([leading secondItem] === container);
    XCTAssertEqual([[leading secondAnchor] attribute], [[container leadingAnchor] attribute]);
    XCTAssertEqual([leading constant], 5);
}

- (void)testViewProperties
{
    var a = [self subviewWithIdentifier:@"A"],
        b = [self subviewWithIdentifier:@"B"];

    XCTAssertTrue([container translatesAutoresizingMaskIntoConstraints]);
    XCTAssertFalse([a translatesAutoresizingMaskIntoConstraints]);
    XCTAssertFalse([b translatesAutoresizingMaskIntoConstraints]);

    XCTAssertEqual([b contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], 1);
    XCTAssertEqual([b contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], 999);
    // Not in the xib: the defaults of CPView.
    XCTAssertEqual([b contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical], CPLayoutPriorityDefaultLow);
    XCTAssertEqual([b contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationHorizontal], CPLayoutPriorityDefaultHigh);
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
    XCTAssertEqual(CGRectGetMinX([a frame]), 10);
    XCTAssertEqual(CGRectGetWidth([a frame]), CGRectGetWidth([container frame]) * 0.5 - 4);
    XCTAssertEqual(CGRectGetMinY([a frame]), 20);
    XCTAssertEqual(CGRectGetHeight([a frame]), 100);
    XCTAssertEqual(CGRectGetMinX([b frame]), 5);
    XCTAssertEqual(CGRectGetMinY([b frame]), CGRectGetMaxY([a frame]) + 8);
    XCTAssertEqualSize([b frame].size, CGSizeMake(40, 30));
}

@end
