/*
    How the frames computed by the layout engine are set.

    Like Apple: a variable change only marks the view and asks its superview for a layout
    (-[NSView _subview:valueOfVariable:didChangeInEngine:]); the superview sets the frames of its subviews in -layout
    (_NSViewUpdateFrameFromLayoutEngine), before the custom layout. -layoutSubtreeIfNeeded returns with the frames set.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation GeometryUpdateRecordingView : CPView
{
    CPInteger originCount @accessors;
    CPInteger sizeCount   @accessors;
}

- (void)setFrameOrigin:(CGPoint)aPoint
{
    if (!CGPointEqualToPoint(aPoint, [self frameOrigin]))
        originCount++;

    [super setFrameOrigin:aPoint];
}

- (void)setFrameSize:(CGSize)aSize
{
    if (!CGSizeEqualToSize(aSize, [self frameSize]))
        sizeCount++;

    [super setFrameSize:aSize];
}

@end

@implementation GeometryUpdateLayoutView : CPView
{
    CPArray subviewFramesDuringLayout @accessors;
}

- (void)layoutSubviews
{
    subviewFramesDuringLayout = [[self subviews] arrayByApplyingBlock:function(aView)
    {
        return CGRectMakeCopy([aView frame]);
    }];
}

@end

@implementation GeometryUpdateEngineDelegateView : CPView
{
    CPInteger changeCount @accessors;
}

- (void)valueOfAnchor:(CPLayoutAnchor)anAnchor didChangeInEngine:(CPLayoutConstraintEngine)anEngine
{
    changeCount++;
    [super valueOfAnchor:anAnchor didChangeInEngine:anEngine];
}

@end

@implementation AutolayoutGeometryUpdateTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPBorderlessWindowMask];
    contentView = [theWindow contentView];
    [contentView _engageAutolayout];
    [theWindow orderFront:self];
    [[CPRunLoop mainRunLoop] performSelectors];
}

- (void)testTheFrameIsSetOnceWhenItsFourVariablesChange
{
    var view = [[GeometryUpdateRecordingView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];

    var left = [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10],
        top = [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        width = [[view widthAnchor] constraintEqualToConstant:30],
        height = [[view heightAnchor] constraintEqualToConstant:40];

    [CPLayoutConstraint activateConstraints:@[left, top, width, height]];
    [contentView layoutSubtreeIfNeeded];
    XCTAssertEqualRect([view frame], CGRectMake(10, 20, 30, 40));

    [view setOriginCount:0];
    [view setSizeCount:0];

    [left setConstant:11];
    [top setConstant:21];
    [width setConstant:31];
    [height setConstant:41];
    [contentView layoutSubtreeIfNeeded];

    // The frames are set when -layoutSubtreeIfNeeded returns, once for the origin and once for the size.
    XCTAssertEqualRect([view frame], CGRectMake(11, 21, 31, 41));
    XCTAssertEqual([view originCount], 1);
    XCTAssertEqual([view sizeCount], 1);
}

- (void)testTheCustomLayoutOfTheSuperviewSeesTheNewFramesOfItsSubviews
{
    var container = [[GeometryUpdateLayoutView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)],
        view = [[CPView alloc] initWithFrame:CGRectMakeZero()];

    [contentView addSubview:container];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [container addSubview:view];

    var width = [[view widthAnchor] constraintEqualToConstant:30];
    [CPLayoutConstraint activateConstraints:@[
        [[view leftAnchor] constraintEqualToAnchor:[container leftAnchor] constant:5],
        [[view topAnchor] constraintEqualToAnchor:[container topAnchor] constant:6],
        width,
        [[view heightAnchor] constraintEqualToConstant:40]
    ]];
    [contentView layoutSubtreeIfNeeded];

    [width setConstant:70];
    [contentView layoutSubtreeIfNeeded];

    XCTAssertEqualRect([view frame], CGRectMake(5, 6, 70, 40));
    XCTAssertEqualRect([[container subviewFramesDuringLayout] firstObject], CGRectMake(5, 6, 70, 40));
}

- (void)testExplicitFrameOfAViewTranslatingItsAutoresizingMaskIsKept
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(10, 10, 50, 50)];
    [contentView addSubview:view];
    [contentView layoutSubtreeIfNeeded];

    [view setFrame:CGRectMake(5, 5, 20, 20)];
    // A layout of the superview before the constraints update pass does not set the frame back.
    [contentView setNeedsLayout];
    [contentView layoutIfNeeded];
    XCTAssertEqualRect([view frame], CGRectMake(5, 5, 20, 20));

    [contentView layoutSubtreeIfNeeded];
    XCTAssertEqualRect([view frame], CGRectMake(5, 5, 20, 20));
}

// -valueOfAnchor:didChangeInEngine:.
- (void)testAViewOverridingTheEngineDelegateMethodIsNotifiedByTheEngine
{
    var plainView = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        delegateView = [[GeometryUpdateEngineDelegateView alloc] initWithFrame:CGRectMakeZero()];

    XCTAssertFalse([plainView _hasEngineDelegate]);
    XCTAssertTrue([delegateView _hasEngineDelegate]);

    [delegateView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:delegateView];
    [self activateConstraintsWithInset:10 forView:delegateView inView:contentView];
    [contentView layoutSubtreeIfNeeded];

    XCTAssertTrue([delegateView changeCount] > 0);
    XCTAssertEqualRect([delegateView frame], CGRectMake(10, 10, 280, 180));
}

// The variables of a view cached for -_updateGeometry belong to the engine of its window.
- (void)testTheFrameOfAViewMovedToAnotherWindowIsSetFromTheEngineOfTheNewWindow
{
    var view = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    [self activateConstraintsWithInset:10 forView:view inView:contentView];
    [contentView layoutSubtreeIfNeeded];
    XCTAssertEqualRect([view frame], CGRectMake(10, 10, 280, 180));

    var otherWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPBorderlessWindowMask],
        otherContentView = [otherWindow contentView];

    [otherContentView _engageAutolayout];
    [otherWindow orderFront:self];
    [[CPRunLoop mainRunLoop] performSelectors];

    [otherContentView addSubview:view];
    [self activateConstraintsWithInset:20 forView:view inView:otherContentView];
    [otherContentView layoutSubtreeIfNeeded];

    XCTAssertEqualRect([view frame], CGRectMake(20, 20, 260, 160));
}

- (void)activateConstraintsWithInset:(float)anInset forView:(CPView)aView inView:(CPView)aSuperview
{
    [CPLayoutConstraint activateConstraints:@[
        [[aView leftAnchor] constraintEqualToAnchor:[aSuperview leftAnchor] constant:anInset],
        [[aView topAnchor] constraintEqualToAnchor:[aSuperview topAnchor] constant:anInset],
        [[aSuperview rightAnchor] constraintEqualToAnchor:[aView rightAnchor] constant:anInset],
        [[aSuperview bottomAnchor] constraintEqualToAnchor:[aView bottomAnchor] constant:anInset]
    ]];
}

@end
