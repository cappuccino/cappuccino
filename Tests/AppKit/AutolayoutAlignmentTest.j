@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation FlippedView : CPView
{
    CGInset m_alignmentRectInsets @accessors(property=_alignmentRectInsets);
    float   m_baselineFromBottom @accessors(property=_baselineFromBottom);
}

- (CGInset)alignmentRectInsets
{
    return m_alignmentRectInsets;
}

@end

@implementation AutolayoutAlignmentTest : OJTestCase
{
    CPView contentView @accessors;
    FlippedView leftView @accessors;
    FlippedView rightView @accessors;
}

- (void)setUp
{
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 1000, 1000) styleMask:CPResizableWindowMask];
    contentView = [theWindow contentView];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];
    [theWindow orderFront:YES];
    XCTAssertTrue([theWindow isAutolayoutEnabled]);

    leftView = [[FlippedView alloc] initWithFrame:CGRectMake(10, 10, 100, 100)];
    [leftView _setAlignmentRectInsets:CGInsetMake(10, 10, 10, 10)];
    [leftView _setBaselineFromBottom:8.0];
    [leftView setTranslatesAutoresizingMaskIntoConstraints:NO];

    rightView = [[FlippedView alloc] initWithFrame:CGRectMake(10, 10, 100, 100)];
    [rightView _setAlignmentRectInsets:CGInsetMake(20, 20, 20, 20)];
    [rightView _setBaselineFromBottom:12.0];
    [rightView setTranslatesAutoresizingMaskIntoConstraints:NO];

    var leftConstraint = [CPLayoutConstraint constraintWithItem:leftView attribute:CPLayoutAttributeLeft relatedBy:CPLayoutRelationEqual toItem:contentView attribute:CPLayoutAttributeLeft multiplier:1 constant:10];

    var widthConstraint = [CPLayoutConstraint constraintWithItem:leftView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    var heightConstraint = [CPLayoutConstraint constraintWithItem:leftView attribute:CPLayoutAttributeHeight relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    var rightToLeftConstraint = [CPLayoutConstraint constraintWithItem:rightView attribute:CPLayoutAttributeLeft relatedBy:CPLayoutRelationEqual toItem:leftView attribute:CPLayoutAttributeRight multiplier:1 constant:50];

    var widthRightConstraint = [CPLayoutConstraint constraintWithItem:rightView attribute:CPLayoutAttributeWidth relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    var heightRightConstraint = [CPLayoutConstraint constraintWithItem:rightView attribute:CPLayoutAttributeHeight relatedBy:CPLayoutRelationEqual toItem:nil attribute:CPLayoutAttributeNotAnAttribute multiplier:1 constant:100];

    // Put setup code here. This method is called before the invocation of each test method in the class.
    [contentView addSubview:leftView];
    [contentView addSubview:rightView];

    [CPLayoutConstraint activateConstraints:@[leftConstraint,widthConstraint,heightConstraint,rightToLeftConstraint,widthRightConstraint,heightRightConstraint]];
}

- (void)testAlignmentRect
{
    var topConstraint = [CPLayoutConstraint constraintWithItem:leftView attribute:CPLayoutAttributeTop relatedBy:CPLayoutRelationEqual toItem:contentView attribute:CPLayoutAttributeTop multiplier:1 constant:50];
    var topLeftRightConstraint = [CPLayoutConstraint constraintWithItem:rightView attribute:CPLayoutAttributeTop relatedBy:CPLayoutRelationEqual toItem:leftView attribute:CPLayoutAttributeTop multiplier:1 constant:0];

    [CPLayoutConstraint activateConstraints:@[topConstraint, topLeftRightConstraint]];
    [[CPRunLoop mainRunLoop] performSelectors];

    var leftFrame = [leftView frame];
    var rightFrame = [rightView frame];

    XCTAssertEqual(leftFrame.origin.y,  50 - [leftView _alignmentRectInsets].top);
    XCTAssertEqual(rightFrame.origin.y, 50 - [rightView _alignmentRectInsets].top);
    XCTAssertEqual(leftFrame.origin.y  + [leftView _alignmentRectInsets].top,
                   rightFrame.origin.y + [rightView _alignmentRectInsets].top);
}

- (void)testBaselineAlignment
{
    var bottomConstraint = [CPLayoutConstraint constraintWithItem:leftView attribute:CPLayoutAttributeBottom relatedBy:CPLayoutRelationEqual toItem:contentView attribute:CPLayoutAttributeBottom multiplier:1 constant:50];

    var baselineLeftRightConstraint = [CPLayoutConstraint constraintWithItem:rightView attribute:CPLayoutAttributeBaseline relatedBy:CPLayoutRelationEqual toItem:leftView attribute:CPLayoutAttributeBaseline multiplier:1 constant:0];

    [CPLayoutConstraint activateConstraints:@[bottomConstraint, baselineLeftRightConstraint]];
    [[CPRunLoop mainRunLoop] performSelectors];

    var leftFrame = [leftView frame];
    var rightFrame = [rightView frame];

    XCTAssertEqual(CGRectGetMaxY(leftFrame)  - [leftView _alignmentRectInsets].bottom  - [rightView _baselineFromBottom],
                   CGRectGetMaxY(rightFrame) - [rightView _alignmentRectInsets].bottom - [rightView _baselineFromBottom]);
}

// -setConstant: on an active constraint keeps the alignment rect offsets of the anchors.
- (void)testSetConstantKeepsAlignmentRectInsets
{
    var view = [[FlippedView alloc] initWithFrame:CGRectMakeZero()];
    [view _setAlignmentRectInsets:CGInsetMake(1, 2, 3, 4)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    var left = [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        top = [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        width = [[view widthAnchor] constraintEqualToConstant:100],
        height = [[view heightAnchor] constraintEqualToConstant:100];

    [CPLayoutConstraint activateConstraints:@[left, top, width, height]];
    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqual(CGRectGetMinX([view frame]), 16);
    XCTAssertEqual(CGRectGetWidth([view frame]), 106);

    [left setConstant:40];
    [width setConstant:150];
    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqual(CGRectGetMinX([view frame]), 36);
    XCTAssertEqual(CGRectGetWidth([view frame]), 156);
    XCTAssertEqual(CGRectGetWidth([view alignmentRectForFrame:[view frame]]), 150);
    XCTAssertEqual(CGRectGetMinY([view frame]), 19);
    XCTAssertEqual(CGRectGetHeight([view frame]), 104);
}

// -setConstant: on an active constraint keeps the constant of an arithmetic anchor.
- (void)testSetConstantKeepsAnchorConstant
{
    var view = [[FlippedView alloc] initWithFrame:CGRectMakeZero()];
    [view _setAlignmentRectInsets:CGInsetMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    var left = [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:0],
        top = [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:0],
        height = [[view heightAnchor] constraintEqualToConstant:10],
        // leftView: width 100 in the alignment rect, 120 in the frame.
        width = [[view widthAnchor] constraintEqualToAnchor:[[leftView widthAnchor] anchorByAddingConstant:30] constant:5];

    [CPLayoutConstraint activateConstraints:@[left, top, height, width]];
    [[CPRunLoop mainRunLoop] performSelectors];

    var initialWidth = CGRectGetWidth([view frame]);

    [width setConstant:15];
    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqual(CGRectGetWidth([view frame]), initialWidth + 10);
}

// A change of the alignment rect insets followed by -invalidateIntrinsicContentSize updates the constraints of the view.
- (void)testAlignmentRectInsetsChangeUpdatesConstraints
{
    var view = [[FlippedView alloc] initWithFrame:CGRectMakeZero()];
    [view _setAlignmentRectInsets:CGInsetMake(1, 2, 3, 4)];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    var left = [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        top = [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        width = [[view widthAnchor] constraintEqualToConstant:100],
        height = [[view heightAnchor] constraintEqualToConstant:100],
        // A constraint installed in the content view, with the view as second item.
        follower = [[FlippedView alloc] initWithFrame:CGRectMakeZero()];

    [follower _setAlignmentRectInsets:CGInsetMakeZero()];
    [follower setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:follower];

    var followerLeft = [[follower leftAnchor] constraintEqualToAnchor:[view rightAnchor] constant:10],
        followerTop = [[follower topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:0],
        followerSize = [[follower widthAnchor] constraintEqualToConstant:10],
        followerHeight = [[follower heightAnchor] constraintEqualToConstant:10];

    [CPLayoutConstraint activateConstraints:@[left, top, width, height, followerLeft, followerTop, followerSize, followerHeight]];
    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqual(CGRectGetMinX([view frame]), 16);
    XCTAssertEqual(CGRectGetWidth([view frame]), 106);
    XCTAssertEqual(CGRectGetMinX([follower frame]), 130);

    [view _setAlignmentRectInsets:CGInsetMake(5, 6, 7, 8)];
    [view invalidateIntrinsicContentSize];
    [[CPRunLoop mainRunLoop] performSelectors];

    // The alignment rect is unchanged: x = 20, width = 100, y = 20, height = 100.
    XCTAssertEqual(CGRectGetMinX([view frame]), 12);
    XCTAssertEqual(CGRectGetWidth([view frame]), 114);
    XCTAssertEqual(CGRectGetMinY([view frame]), 15);
    XCTAssertEqual(CGRectGetHeight([view frame]), 112);
    XCTAssertEqual(CGRectGetMinX([follower frame]), 130);
}

// The alignment rect insets of a text field do not change while it is editing (the bezel includes the focus ring).
- (void)testTextFieldAlignmentRectInsetsIgnoreTransientStates
{
    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)];

    [textField setValue:CGInsetMake(3, 4, 3, 4) forThemeAttribute:@"bezel-inset" inState:CPThemeStateBezeled];
    [textField setValue:CGInsetMake(0, 1, 0, 1) forThemeAttribute:@"bezel-inset" inStates:[CPThemeStateBezeled, CPThemeStateEditing]];
    [textField setBezeled:YES];

    XCTAssertTrue(CGInsetEqualToInset([textField alignmentRectInsets], CGInsetMake(3, 4, 3, 4)));

    [textField setThemeState:CPThemeStateEditing];
    XCTAssertTrue(CGInsetEqualToInset([textField currentValueForThemeAttribute:@"bezel-inset"], CGInsetMake(0, 1, 0, 1)));
    XCTAssertTrue(CGInsetEqualToInset([textField alignmentRectInsets], CGInsetMake(3, 4, 3, 4)));

    [textField unsetThemeState:CPThemeStateEditing];
    [textField setBezeled:NO];
    XCTAssertTrue(CGInsetEqualToInset([textField alignmentRectInsets], CGInsetMakeZero()));
}

// -setBezeled: changes the alignment rect insets of a text field: its constraints are updated.
- (void)testTextFieldSetBezeledUpdatesConstraints
{
    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)];

    [textField setValue:CGInsetMake(3, 4, 3, 4) forThemeAttribute:@"bezel-inset" inState:CPThemeStateBezeled];
    [textField setBezeled:YES];
    [textField setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:textField];

    var left = [[textField leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        top = [[textField topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        width = [[textField widthAnchor] constraintEqualToConstant:100],
        height = [[textField heightAnchor] constraintEqualToConstant:22];

    [CPLayoutConstraint activateConstraints:@[left, top, width, height]];
    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqual(CGRectGetMinX([textField frame]), 16);
    XCTAssertEqual(CGRectGetWidth([textField frame]), 108);

    [textField setBezeled:NO];
    [[CPRunLoop mainRunLoop] performSelectors];

    XCTAssertEqual(CGRectGetMinX([textField frame]), 20);
    XCTAssertEqual(CGRectGetWidth([textField frame]), 100);
    XCTAssertEqual(CGRectGetMinY([textField frame]), 20);
    XCTAssertEqual(CGRectGetHeight([textField frame]), 22);
}

// The shadow of an image view is outside its alignment rect.
- (void)testImageViewShadowIsOutsideAlignmentRect
{
    var imageView = [[CPImageView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];

    XCTAssertTrue(CGInsetEqualToInset([imageView alignmentRectInsets], CGInsetMakeZero()));

    [imageView setHasShadow:YES];

    var shadowView = imageView._shadowView;
    [shadowView setValue:CGInsetMake(3, 3, 5, 3) forThemeAttribute:@"content-inset" inState:[shadowView themeState]];

    XCTAssertTrue(CGInsetEqualToInset([imageView alignmentRectInsets], CGInsetMake(3, 3, 5, 3)));

    [imageView setHasShadow:NO];
    XCTAssertTrue(CGInsetEqualToInset([imageView alignmentRectInsets], CGInsetMakeZero()));
}

@end
