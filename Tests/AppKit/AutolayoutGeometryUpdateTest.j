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

// A view counting the layout requests.
@implementation GeometryUpdateLayoutRequestCountingView : CPView
{
    CPInteger layoutRequestCount @accessors;
}

- (void)setNeedsLayout
{
    layoutRequestCount++;
    [super setNeedsLayout];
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
    OJTAssertEqualRect([view frame], CGRectMake(10, 20, 30, 40));

    [view setOriginCount:0];
    [view setSizeCount:0];

    [left setConstant:11];
    [top setConstant:21];
    [width setConstant:31];
    [height setConstant:41];
    [contentView layoutSubtreeIfNeeded];

    // The frames are set when -layoutSubtreeIfNeeded returns, once for the origin and once for the size.
    OJTAssertEqualRect([view frame], CGRectMake(11, 21, 31, 41));
    OJTAssertEqual([view originCount], 1);
    OJTAssertEqual([view sizeCount], 1);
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

    OJTAssertEqualRect([view frame], CGRectMake(5, 6, 70, 40));
    OJTAssertEqualRect([[container subviewFramesDuringLayout] firstObject], CGRectMake(5, 6, 70, 40));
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
    OJTAssertEqualRect([view frame], CGRectMake(5, 5, 20, 20));

    [contentView layoutSubtreeIfNeeded];
    OJTAssertEqualRect([view frame], CGRectMake(5, 5, 20, 20));
}

// The superview is asked for a layout when the mask of the view becomes dirty, not for each changed variable.
- (void)testTheSuperviewIsAskedOnceForALayoutWhenTheFourVariablesOfASubviewChange
{
    var container = [[GeometryUpdateLayoutRequestCountingView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)],
        view = [[CPView alloc] initWithFrame:CGRectMakeZero()];

    [contentView addSubview:container];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [container addSubview:view];

    var left = [[view leftAnchor] constraintEqualToAnchor:[container leftAnchor] constant:10],
        top = [[view topAnchor] constraintEqualToAnchor:[container topAnchor] constant:20],
        width = [[view widthAnchor] constraintEqualToConstant:30],
        height = [[view heightAnchor] constraintEqualToConstant:40];

    [CPLayoutConstraint activateConstraints:@[left, top, width, height]];
    [contentView layoutSubtreeIfNeeded];
    [container setLayoutRequestCount:0];

    [left setConstant:11];
    [top setConstant:21];
    [width setConstant:31];
    [height setConstant:41];
    [contentView layoutSubtreeIfNeeded];

    OJTAssertEqualRect([view frame], CGRectMake(11, 21, 31, 41));
    OJTAssertEqual([container layoutRequestCount], 1);
}

// An explicit frame change of a view under constraints asks its superview for a layout: the frame computed by the
// engine is set again at the next layout pass.
- (void)testTheExplicitFrameOfAViewUnderConstraintsIsSetBackAtTheNextLayoutPass
{
    var view = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    [self activateConstraintsWithFrame:CGRectMake(10, 20, 30, 40) forView:view inView:contentView];
    [contentView layoutSubtreeIfNeeded];

    [view setFrame:CGRectMake(1, 2, 3, 4)];
    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertEqualRect([view frame], CGRectMake(10, 20, 30, 40));
}

// A view removed before the layout of its superview (its mask is still dirty) is laid out by its new superview.
- (void)testAViewRemovedBeforeTheLayoutOfItsSuperviewIsLaidOutByItsNewSuperview
{
    var container = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 300, 200)],
        view = [[CPView alloc] initWithFrame:CGRectMakeZero()];

    [contentView addSubview:container];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    [self activateConstraintsWithFrame:CGRectMake(10, 20, 30, 40) forView:view inView:contentView];
    [contentView layoutSubtreeIfNeeded];

    // The mask of the view is dirty, the layout of the content view is pending.
    [view setFrame:CGRectMake(1, 2, 3, 4)];
    OJTAssertTrue(view._geometryDirtyMask !== 0);

    // Its width and height constraints are kept: only its position changes in the new superview.
    [container addSubview:view];
    [CPLayoutConstraint activateConstraints:@[
        [[view leftAnchor] constraintEqualToAnchor:[container leftAnchor] constant:50],
        [[view topAnchor] constraintEqualToAnchor:[container topAnchor] constant:60]
    ]];
    [[CPRunLoop mainRunLoop] performSelectors];

    OJTAssertEqualRect([view frame], CGRectMake(50, 60, 30, 40));
}

// -valueOfAnchor:didChangeInEngine:.
- (void)testAViewOverridingTheEngineDelegateMethodIsNotifiedByTheEngine
{
    var plainView = [[CPView alloc] initWithFrame:CGRectMakeZero()],
        delegateView = [[GeometryUpdateEngineDelegateView alloc] initWithFrame:CGRectMakeZero()];

    OJTAssertFalse([plainView _hasEngineDelegate]);
    OJTAssertTrue([delegateView _hasEngineDelegate]);

    [delegateView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:delegateView];
    [self activateConstraintsWithInset:10 forView:delegateView inView:contentView];
    [contentView layoutSubtreeIfNeeded];

    OJTAssertTrue([delegateView changeCount] > 0);
    OJTAssertEqualRect([delegateView frame], CGRectMake(10, 10, 280, 180));
}

// The variables of a view cached for -_updateGeometry belong to the engine of its window.
- (void)testTheFrameOfAViewMovedToAnotherWindowIsSetFromTheEngineOfTheNewWindow
{
    var view = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    [self activateConstraintsWithInset:10 forView:view inView:contentView];
    [contentView layoutSubtreeIfNeeded];
    OJTAssertEqualRect([view frame], CGRectMake(10, 10, 280, 180));

    var otherWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPBorderlessWindowMask],
        otherContentView = [otherWindow contentView];

    [otherContentView _engageAutolayout];
    [otherWindow orderFront:self];
    [[CPRunLoop mainRunLoop] performSelectors];

    [otherContentView addSubview:view];
    [self activateConstraintsWithInset:20 forView:view inView:otherContentView];
    [otherContentView layoutSubtreeIfNeeded];

    OJTAssertEqualRect([view frame], CGRectMake(20, 20, 260, 160));
}

// Position relative to the superview, constant size (held by the view).
- (void)activateConstraintsWithFrame:(CGRect)aFrame forView:(CPView)aView inView:(CPView)aSuperview
{
    [CPLayoutConstraint activateConstraints:@[
        [[aView leftAnchor] constraintEqualToAnchor:[aSuperview leftAnchor] constant:CGRectGetMinX(aFrame)],
        [[aView topAnchor] constraintEqualToAnchor:[aSuperview topAnchor] constant:CGRectGetMinY(aFrame)],
        [[aView widthAnchor] constraintEqualToConstant:CGRectGetWidth(aFrame)],
        [[aView heightAnchor] constraintEqualToConstant:CGRectGetHeight(aFrame)]
    ]];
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
