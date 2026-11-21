@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation CustomIntrinsicSizeView : CPView
{
    CGSize _intrinsicSize @accessors(property=intrinsicSize);
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    _intrinsicSize = CGSizeMake(CPViewNoIntrinsicMetric, CPViewNoIntrinsicMetric);

    return self;
}

- (CGSize)intrinsicContentSize
{
    return _intrinsicSize;
}

@end

@implementation CPLayoutConstraintFittingSizeTest : OJTestCase
{
    CPView contentView;
}

- (void)setUp
{
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 200, 200) styleMask:CPResizableWindowMask];
    contentView = [theWindow contentView];
    [contentView setIdentifier:"ContentView"];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];

    let intrinsicView = [[CustomIntrinsicSizeView alloc] initWithFrame:CGRectMake(10, 10, 100, 100)];
    [intrinsicView setAutoresizingMask:CPViewWidthSizable|CPViewHeightSizable];
    [intrinsicView setIdentifier:"intrinsicView"];
    [intrinsicView setTag:100];
    [intrinsicView setTranslatesAutoresizingMaskIntoConstraints:YES];
    [contentView addSubview:intrinsicView];

    [theWindow orderFront:self];
}

- (void)testFittingNoIntrinsicMetric
{
    let intrinsicView = [contentView viewWithTag:100];
    let fittingSize = [intrinsicView fittingSize];
    XCTAssertEqual(fittingSize.width, 0);
    XCTAssertEqual(fittingSize.height, 0);
}

- (void)testFittingSizeEqualsIntrinsicSize
{
    let intrinsicView = [contentView viewWithTag:100];

    let intrinsicSize = CGSizeMake(50, 50);
    [intrinsicView setIntrinsicSize:intrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];
    let fittingSize = [intrinsicView fittingSize];
    XCTAssertTrue(CGSizeEqualToSize(fittingSize, intrinsicSize));

    intrinsicSize = CGSizeMake(100, 100);
    [intrinsicView setIntrinsicSize:intrinsicSize];
    [intrinsicView invalidateIntrinsicContentSize];
    fittingSize = [intrinsicView fittingSize];
    XCTAssertTrue(CGSizeEqualToSize(fittingSize, intrinsicSize));
}

@end
