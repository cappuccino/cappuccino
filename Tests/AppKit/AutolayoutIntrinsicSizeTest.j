
@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation IntrinsicView : CPView
{
    float intrinsicContentWidth @accessors;
}

- (id)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        intrinsicContentWidth = -1;
    }
    return self;
}

- (CGSize)intrinsicContentSize
{
    return CGSizeMake(intrinsicContentWidth, 100);
}

@end

@implementation InsetIntrinsicView : IntrinsicView
{
}

- (CGInset)alignmentRectInsets
{
    // top, right, bottom, left
    return CGInsetMake(1, 2, 3, 4);
}

@end

// Without a theme (ojtest), -[CPProgressIndicator intrinsicContentSize] has no spinning image.
@implementation TestSpinningProgressIndicator : CPProgressIndicator
{
}

- (CGSize)intrinsicContentSize
{
    return CGSizeMake(32, 32);
}

@end

@implementation AutolayoutIntrinsicSizeTest : OJTestCase
{
    CPWindow           theWindow;
    IntrinsicView      intrinsicView;
    CPLayoutConstraint left;
    CPLayoutConstraint right;

    float leftPriority;
    float rightPriority;
    float compressionPriority;
    float huggingPriority;
    float oldIntrinsicSize;
    float newIntrinsicSize;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 300) styleMask:CPTitledWindowMask];
    [[theWindow contentView] setIdentifier:@"ContentView"];
    [[theWindow contentView] setTranslatesAutoresizingMaskIntoConstraints:YES];

    intrinsicView = [[IntrinsicView alloc] initWithFrame:CGRectMakeZero()];
    [intrinsicView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[theWindow contentView] addSubview:intrinsicView];

    left = [CPLayoutConstraint constraintWithItem:intrinsicView
                                                            attribute:CPLayoutAttributeLeft relatedBy:CPLayoutRelationEqual toItem:[theWindow contentView] attribute:CPLayoutAttributeLeft multiplier:1 constant:100];

    right = [CPLayoutConstraint constraintWithItem:[theWindow contentView]
                                                             attribute:CPLayoutAttributeRight
                                                             relatedBy:CPLayoutRelationEqual toItem:intrinsicView attribute:CPLayoutAttributeRight multiplier:1 constant:100];

    var top = [CPLayoutConstraint constraintWithItem:intrinsicView
                                                             attribute:CPLayoutAttributeTop
                                                             relatedBy:CPLayoutRelationEqual toItem:[theWindow contentView] attribute:CPLayoutAttributeTop multiplier:1 constant:100];

    [top setActive:YES];
    [theWindow orderFront:nil];

    OJTAssertTrue([theWindow isAutolayoutEnabled]);
}

- (void)testAntiCompression1
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = CPLayoutPriorityRequired;
    compressionPriority = 1;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testAntiCompression2
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 501;
    compressionPriority = 1;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testAntiCompression3
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 498;
    compressionPriority = 499;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

}

- (void)testAntiCompression4
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 499;
    compressionPriority = 498;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testAntiCompression5
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 502;
    compressionPriority = 511;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);
}

- (void)testAntiCompression6
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 501;
    compressionPriority = 502;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);
}

- (void)testAntiCompression7
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 499;
    compressionPriority = 501;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testAntiCompression8
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 501;
    compressionPriority = 499;
    huggingPriority = CPLayoutPriorityRequired;
    oldIntrinsicSize = 100;
    newIntrinsicSize = 200;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testHugging1
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = CPLayoutPriorityRequired;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = CPLayoutPriorityDefaultLow;
    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];
    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);
    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);
    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
}

- (void)testHugging2
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 501;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = 1;
    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);
}

- (void)testHugging3
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 498;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = 499;
    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testHugging4
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 499;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = 498;
    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testHugging5
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 502;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = 501;
    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testHugging6
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 501;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = 502;

    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testHugging7
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 499;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = 501;

    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 300, 2);
}

- (void)testHugging8
{
    leftPriority = CPLayoutPriorityRequired;
    rightPriority = 501;
    compressionPriority = CPLayoutPriorityRequired;
    huggingPriority = 499;

    oldIntrinsicSize = 200;
    newIntrinsicSize = 100;

    [intrinsicView setIntrinsicContentWidth:oldIntrinsicSize];

    [left setPriority:leftPriority];
    [right setPriority:rightPriority];

    [intrinsicView setContentCompressionResistancePriority:compressionPriority forOrientation:CPLayoutConstraintOrientationHorizontal];
    [intrinsicView setContentHuggingPriority:huggingPriority forOrientation:CPLayoutConstraintOrientationHorizontal];

    [CPLayoutConstraint activateConstraints:@[left, right]];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);

    [intrinsicView setIntrinsicContentWidth:newIntrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetMinX([intrinsicView frame]), 100, 2);
    OJTAssertApprox(CGRectGetWidth([intrinsicView frame]), 200, 2);
    OJTAssertApprox(CGRectGetWidth([[theWindow contentView] frame]), 400, 2);
}

// Like Apple, the intrinsic content size is the size of the alignment rect: the frame includes the alignment insets.
- (void)testIntrinsicContentSizeIsInAlignmentRect
{
    var insetView = [[InsetIntrinsicView alloc] initWithFrame:CGRectMakeZero()];
    [insetView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [insetView setIntrinsicContentWidth:100];
    [insetView setContentCompressionResistancePriority:CPLayoutPriorityRequired forOrientation:CPLayoutConstraintOrientationHorizontal];
    [insetView setContentHuggingPriority:CPLayoutPriorityRequired forOrientation:CPLayoutConstraintOrientationHorizontal];
    [insetView setContentCompressionResistancePriority:CPLayoutPriorityRequired forOrientation:CPLayoutConstraintOrientationVertical];
    [insetView setContentHuggingPriority:CPLayoutPriorityRequired forOrientation:CPLayoutConstraintOrientationVertical];
    [[theWindow contentView] addSubview:insetView];

    [[[insetView leftAnchor] constraintEqualToAnchor:[[theWindow contentView] leftAnchor] constant:20] setActive:YES];
    [[[insetView topAnchor] constraintEqualToAnchor:[[theWindow contentView] topAnchor] constant:20] setActive:YES];

    [[CPRunLoop mainRunLoop] performSelectors];

    var frame = [insetView frame];
    OJTAssertApprox(CGRectGetMinX(frame), 16, 0.5);
    OJTAssertApprox(CGRectGetMinY(frame), 19, 0.5);
    OJTAssertApprox(CGRectGetWidth(frame), 106, 0.5);
    OJTAssertApprox(CGRectGetHeight(frame), 104, 0.5);

    var alignmentRect = [insetView alignmentRectForFrame:frame];
    OJTAssertApprox(CGRectGetWidth(alignmentRect), 100, 0.5);
    OJTAssertApprox(CGRectGetHeight(alignmentRect), 100, 0.5);

    // The constant of the solver constraint is updated with the frame based constant.
    [insetView setIntrinsicContentWidth:150];
    [insetView invalidateIntrinsicContentSize];

    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertApprox(CGRectGetWidth([insetView frame]), 156, 0.5);
    OJTAssertApprox(CGRectGetMinX([insetView frame]), 16, 0.5);
}

// The default priorities depend on the state of the view, the priorities set by the user always win.
- (void)testTextFieldDefaultHuggingPrioritiesDependOnEditable
{
    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 30)];
    [textField setTranslatesAutoresizingMaskIntoConstraints:NO];
    [textField setEditable:YES];
    [[theWindow contentView] addSubview:textField];
    [textField invalidateIntrinsicContentSize];
    [[CPRunLoop mainRunLoop] performSelectors];

    var H = CPLayoutConstraintOrientationHorizontal,
        V = CPLayoutConstraintOrientationVertical;

    OJTAssertEqual([textField contentHuggingPriorityForOrientation:H], CPLayoutPriorityDefaultLow);
    OJTAssertEqual([textField contentHuggingPriorityForOrientation:V], CPLayoutPriorityDefaultHigh);

    [textField setEditable:NO];
    OJTAssertEqual([textField contentHuggingPriorityForOrientation:H], 271);

    // The existing content size constraints are updated.
    var constraint = [textField _contentSizeConstraints][H];
    OJTAssertTrue(constraint !== NULL);
    OJTAssertEqual([constraint huggingPriority], 271);
    [[CPRunLoop mainRunLoop] performSelectors];

    [textField setContentHuggingPriority:300 forOrientation:H];
    [textField setEditable:YES];
    OJTAssertEqual([textField contentHuggingPriorityForOrientation:H], 300);
    OJTAssertEqual([constraint huggingPriority], 300);
}

- (void)testButtonSquareBezelStyleKeepsUserHuggingPriorities
{
    var button = [[CPButton alloc] initWithFrame:CGRectMake(0, 0, 100, 30)],
        H = CPLayoutConstraintOrientationHorizontal,
        V = CPLayoutConstraintOrientationVertical;

    OJTAssertEqual([button contentHuggingPriorityForOrientation:V], CPLayoutPriorityDefaultHigh);

    [button setBezelStyle:CPSmallSquareBezelStyle];
    OJTAssertEqual([button contentHuggingPriorityForOrientation:H], CPLayoutPriorityDefaultLow);
    OJTAssertEqual([button contentHuggingPriorityForOrientation:V], CPLayoutPriorityDefaultLow);

    [button setContentHuggingPriority:600 forOrientation:V];
    OJTAssertEqual([button contentHuggingPriorityForOrientation:V], 600);
    OJTAssertEqual([button contentHuggingPriorityForOrientation:H], CPLayoutPriorityDefaultLow);
}

- (void)testProgressIndicatorSpinningStyleKeepsUserHuggingPriorities
{
    var indicator = [[TestSpinningProgressIndicator alloc] initWithFrame:CGRectMake(0, 0, 32, 32)],
        H = CPLayoutConstraintOrientationHorizontal;

    [indicator setStyle:CPProgressIndicatorSpinningStyle];
    OJTAssertEqual([indicator contentHuggingPriorityForOrientation:H], CPLayoutPriorityDefaultHigh);

    [indicator setContentHuggingPriority:100 forOrientation:H];
    OJTAssertEqual([indicator contentHuggingPriorityForOrientation:H], 100);
}

- (void)testBoxDefaultHuggingPrioritiesDependOnBoxType
{
    // A separator is horizontal when its height is 5 (-[CPBox _separatorBoxIsHorizontal]).
    var box = [[CPBox alloc] initWithFrame:CGRectMake(0, 0, 200, 5)],
        H = CPLayoutConstraintOrientationHorizontal,
        V = CPLayoutConstraintOrientationVertical;

    OJTAssertEqual([box contentHuggingPriorityForOrientation:V], CPLayoutPriorityDefaultLow);

    [box setBoxType:CPBoxSeparator];
    OJTAssertEqual([box contentHuggingPriorityForOrientation:V], CPLayoutPriorityDefaultHigh);
    OJTAssertEqual([box contentHuggingPriorityForOrientation:H], CPLayoutPriorityDefaultLow);

    [box setBoxType:CPBoxPrimary];
    OJTAssertEqual([box contentHuggingPriorityForOrientation:V], CPLayoutPriorityDefaultLow);
}

@end
