/*
    When a window engages constraint based layout, and programmatic resize (-setFrame:) of a window with a content
    view using autoresizing masks.

    Like Apple, a window uses constraint based layout when one of its views holds a constraint (other than its content
    size constraints) or requires constraint based layout: -[NSView _tryToAddConstraint:…], -[NSView _setWindow:],
    -[NSView _layoutEngine_windowDidChange] and -[NSWindow _autolayoutEngagedSomewhereInWindow].
    The translatesAutoresizingMaskIntoConstraints flag of the content view does not matter.

    A popover window is resized with -setFrame: (-[CPPopover setContentSize:] calls -[_CPPopoverWindow updateFrameWithSize:]).
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation WindowFrameRequiresConstraintsView : CPView

+ (BOOL)requiresConstraintBasedLayout
{
    return YES;
}

@end

@implementation AutolayoutWindowFrameTest : OJTestCase
{
    CPWindow theWindow;
    CPView   content;
    CPView   box;
    CPView   corner;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 320, 200) styleMask:CPBorderlessWindowMask];
    content = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 320, 200)];
    box = [[CPView alloc] initWithFrame:CGRectMake(10, 10, 300, 180)];
    corner = [[CPView alloc] initWithFrame:CGRectMake(240, 150, 60, 30)];

    [content setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [box setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [corner setAutoresizingMask:CPViewMinXMargin | CPViewMinYMargin];
    [content addSubview:box];
    [content addSubview:corner];
    // The content view translates its autoresizing mask into constraints (the default for a view created in code).
    [theWindow setContentView:content];
    [theWindow orderFront:self];
    [self layout];
}

- (void)layout
{
    [[CPRunLoop mainRunLoop] performSelectors];
}

- (void)assertResizesTheContent
{
    [theWindow setFrame:CGRectMake(0, 0, 420, 260)];
    [self layout];

    XCTAssertEqualRect([theWindow frame], CGRectMake(0, 0, 420, 260));
    XCTAssertEqualRect([content frame], CGRectMake(0, 0, 420, 260));
    XCTAssertEqualRect([box frame], CGRectMake(10, 10, 400, 240));
    XCTAssertEqualRect([corner frame], CGRectMake(340, 210, 60, 30));

    // Smaller, and the window keeps its new size after another layout pass.
    [theWindow setFrame:CGRectMake(0, 0, 240, 150)];
    [self layout];
    [content setNeedsLayout];
    [self layout];

    XCTAssertEqualRect([theWindow frame], CGRectMake(0, 0, 240, 150));
    XCTAssertEqualRect([box frame], CGRectMake(10, 10, 220, 130));
    XCTAssertEqualRect([corner frame], CGRectMake(160, 100, 60, 30));
}

// MARK: Engaging autolayout

- (void)testAutoresizingContentDoesNotEngageAutolayout
{
    XCTAssertFalse([theWindow isAutolayoutEnabled]);
    XCTAssertTrue([theWindow _layoutEngineIfExists] == nil);
    XCTAssertEqualRect([box frame], CGRectMake(10, 10, 300, 180));
}

- (void)testAddingAConstraintEngagesAutolayout
{
    [[[corner widthAnchor] constraintEqualToConstant:60] setActive:YES];

    XCTAssertTrue([theWindow isAutolayoutEnabled]);
    [self layout];
    XCTAssertTrue([theWindow _layoutEngineIfExists] != nil);
    XCTAssertEqualRect([box frame], CGRectMake(10, 10, 300, 180));
    XCTAssertEqualRect([corner frame], CGRectMake(240, 150, 60, 30));
}

- (void)testViewWithConstraintsEngagesAutolayoutWhenAddedToTheWindow
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
    [[[view widthAnchor] constraintEqualToConstant:50] setActive:YES];
    XCTAssertFalse([theWindow isAutolayoutEnabled]);

    [content addSubview:view];
    XCTAssertTrue([theWindow isAutolayoutEnabled]);
}

- (void)testViewRequiringConstraintBasedLayoutEngagesAutolayout
{
    [content addSubview:[[WindowFrameRequiresConstraintsView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)]];
    XCTAssertTrue([theWindow isAutolayoutEnabled]);
}

- (void)testAutolayoutIsEngagedWhenTheWindowIsOrderedIn
{
    var window = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 100, 100) styleMask:CPBorderlessWindowMask],
        view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];

    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[window contentView] addSubview:view];
    [[[view leftAnchor] constraintEqualToAnchor:[[window contentView] leftAnchor]] setActive:YES];
    [[[view topAnchor] constraintEqualToAnchor:[[window contentView] topAnchor]] setActive:YES];
    [[[view heightAnchor] constraintEqualToConstant:10] setActive:YES];
    [[[view widthAnchor] constraintEqualToConstant:50] setActive:YES];
    XCTAssertFalse([window isAutolayoutEnabled]);

    [window orderFront:self];
    XCTAssertTrue([window isAutolayoutEnabled]);
    [self layout];
    XCTAssertEqual(CGRectGetWidth([view frame]), 50);
}

- (void)testIntrinsicContentSizeDoesNotEngageAutolayout
{
    var button = [CPButton buttonWithTitle:@"Button"];
    [content addSubview:button];
    [button invalidateIntrinsicContentSize];
    [self layout];

    XCTAssertFalse([theWindow isAutolayoutEnabled]);
}

// MARK: setFrame:

- (void)testSetFrameResizesTheContentWithoutAutolayout
{
    [self assertResizesTheContent];
    XCTAssertFalse([theWindow isAutolayoutEnabled]);
}

- (void)testSetFrameResizesTheContentWithAutolayout
{
    [[[corner widthAnchor] constraintEqualToConstant:60] setActive:YES];
    [self layout];

    [self assertResizesTheContent];
    XCTAssertTrue([theWindow isAutolayoutEnabled]);
}

@end
