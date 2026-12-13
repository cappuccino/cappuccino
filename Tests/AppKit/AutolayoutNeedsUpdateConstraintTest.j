
@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation IntrinsicView2 : CPView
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

@implementation AutolayoutNeedsUpdateConstraintTest : OJTestCase
{
}

- (void)testNeedsUpdateConstraintsInitialyTrue
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    OJTAssertTrue([view needsUpdateConstraints]);
}

- (void)testNeedsUpdateConstraintsWithNoTranslateAutoresizingMask
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    OJTAssertTrue([view needsUpdateConstraints]);
}

- (void)testNeedsUpdateConstraintsAfterTranslateAutoresizingMask
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [view setNeedsUpdateConstraints:NO];
    [view setTranslatesAutoresizingMaskIntoConstraints:YES];
    OJTAssertTrue([view needsUpdateConstraints]);
}

- (void)testNeedsUpdateConstraintsAfterInvalidateIntrinsicSize
{
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 300) styleMask:CPTitledWindowMask];
    [[theWindow contentView] _engageAutolayout];

    [theWindow orderFront:YES];
    OJTAssertTrue([theWindow isAutolayoutEnabled]);

    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [[theWindow contentView] addSubview:view];

    OJTAssertTrue([view needsUpdateConstraints]);

    [view invalidateIntrinsicContentSize];
    OJTAssertTrue([view needsUpdateConstraints]);
}

- (void)testNeedsUpdateConstraintsAfterLayout
{
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 300) styleMask:CPTitledWindowMask];
    [[theWindow contentView] _engageAutolayout];

    [theWindow orderFront:YES];
    OJTAssertTrue([theWindow isAutolayoutEnabled]);

    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    [[theWindow contentView] addSubview:view];

    OJTAssertTrue([view needsUpdateConstraints]);

    [theWindow setNeedsLayout];
    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertFalse([view needsUpdateConstraints]);
}

@end
