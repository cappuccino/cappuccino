@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

/*
    The setters that change the intrinsic content size must call -invalidateIntrinsicContentSize.
    Without a theme (ojtest), most intrinsic content sizes do not change, so the calls are counted: the views are
    instances of subclasses created at runtime, which record the calls to -invalidateIntrinsicContentSize.
*/

var invalidatedViews = [],
    countingClasses = {};

// A subclass of aClass that records the calls to -invalidateIntrinsicContentSize.
var CountingClass = function(aClass)
{
    var name = "Counting" + class_getName(aClass),
        countingClass = countingClasses[name];

    if (countingClass)
        return countingClass;

    countingClass = objj_allocateClassPair(aClass, name);
    objj_registerClassPair(countingClass);

    class_addMethod(countingClass, @selector(invalidateIntrinsicContentSize), function(self, _cmd)
    {
        invalidatedViews.push(self);
        return objj_msgSendSuper({ receiver:self, super_class:aClass }, _cmd);
    }, "");

    countingClasses[name] = countingClass;

    return countingClass;
};

@implementation AutolayoutInvalidateIntrinsicContentSizeTest : OJTestCase
{
    CPWindow theWindow;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 500, 500) styleMask:CPTitledWindowMask];
    [[theWindow contentView] setTranslatesAutoresizingMaskIntoConstraints:YES];
    [theWindow orderFront:nil];

    XCTAssertTrue([theWindow isAutolayoutEnabled]);
}

- (void)_assertView:(CPView)aView invalidatesWhen:(CPString)aDescription block:(Function)aBlock
{
    invalidatedViews = [];
    aBlock();

    [self assertTrue:invalidatedViews.indexOf(aView) !== -1 message:[aView className] + ": " + aDescription + " does not invalidate the intrinsic content size"];
}

- (void)testControl
{
    var button = [[CountingClass([CPButton class]) alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];

    [self _assertView:button invalidatesWhen:@"setFont:" block:function() { [button setFont:[CPFont boldSystemFontOfSize:20]]; }];
    [self _assertView:button invalidatesWhen:@"setImagePosition:" block:function() { [button setImagePosition:CPImageAbove]; }];
    [self _assertView:button invalidatesWhen:@"setControlSize:" block:function() { [button setControlSize:CPSmallControlSize]; }];
}

- (void)testButton
{
    var button = [[CountingClass([CPButton class]) alloc] initWithFrame:CGRectMake(0, 0, 100, 25)],
        image = [[CPImage alloc] initWithContentsOfFile:@"image.png" size:CGSizeMake(16, 16)];

    [self _assertView:button invalidatesWhen:@"setImage:" block:function() { [button setImage:image]; }];
    [self _assertView:button invalidatesWhen:@"setAlternateImage:" block:function() { [button setAlternateImage:image]; }];
    [self _assertView:button invalidatesWhen:@"setAlternateTitle:" block:function() { [button setAlternateTitle:@"Alternate"]; }];
    [self _assertView:button invalidatesWhen:@"setButtonType:" block:function() { [button setButtonType:CPToggleButton]; }];
    [self _assertView:button invalidatesWhen:@"setBordered:" block:function() { [button setBordered:NO]; }];
    [self _assertView:button invalidatesWhen:@"setBezelStyle:" block:function() { [button setBezelStyle:CPSmallSquareBezelStyle]; }];
}

- (void)testTextField
{
    var textField = [[CountingClass([CPTextField class]) alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];

    [self _assertView:textField invalidatesWhen:@"setPlaceholderString:" block:function() { [textField setPlaceholderString:@"Placeholder"]; }];
    [self _assertView:textField invalidatesWhen:@"setFont:" block:function() { [textField setFont:[CPFont boldSystemFontOfSize:20]]; }];
    [self _assertView:textField invalidatesWhen:@"setEditable:" block:function() { [textField setEditable:![textField isEditable]]; }];
    [self _assertView:textField invalidatesWhen:@"setBezeled:" block:function() { [textField setBezeled:![textField isBezeled]]; }];
    [self _assertView:textField invalidatesWhen:@"setBezelStyle:" block:function() { [textField setBezelStyle:CPTextFieldRoundedBezel]; }];
    [self _assertView:textField invalidatesWhen:@"setBordered:" block:function() { [textField setBordered:![textField isBordered]]; }];
    [self _assertView:textField invalidatesWhen:@"setStringValue:" block:function() { [textField setStringValue:@"Value"]; }];
    [self _assertView:textField invalidatesWhen:@"setObjectValue:" block:function() { [textField setObjectValue:@"Other value"]; }];

    // Like Apple (-[NSCell setObjectValue:]), the same value does not invalidate.
    invalidatedViews = [];
    [textField setStringValue:@"Other value"];
    [self assertTrue:invalidatedViews.indexOf(textField) === -1 message:@"CPTextField: setStringValue: with the same value invalidates the intrinsic content size"];
}

- (void)testPopUpButton
{
    var popUpButton = [[CountingClass([CPPopUpButton class]) alloc] initWithFrame:CGRectMake(0, 0, 100, 25) pullsDown:NO];

    [self _assertView:popUpButton invalidatesWhen:@"addItemWithTitle:" block:function() { [popUpButton addItemsWithTitles:@[@"One", @"Two", @"Three"]]; }];
    [self _assertView:popUpButton invalidatesWhen:@"removeItemAtIndex:" block:function() { [popUpButton removeItemAtIndex:2]; }];
    [self _assertView:popUpButton invalidatesWhen:@"-[CPMenuItem setTitle:] (item not selected)" block:function() { [[popUpButton itemAtIndex:1] setTitle:@"A much longer title"]; }];
    [self _assertView:popUpButton invalidatesWhen:@"setPullsDown:" block:function() { [popUpButton setPullsDown:YES]; }];

    var menu = [[CPMenu alloc] initWithTitle:@""];
    [menu addItemWithTitle:@"Four" action:nil keyEquivalent:@""];

    [self _assertView:popUpButton invalidatesWhen:@"setMenu:" block:function() { [popUpButton setMenu:menu]; }];
    [self _assertView:popUpButton invalidatesWhen:@"-[CPMenuItem setTitle:] (item of the new menu)" block:function() { [[menu itemAtIndex:0] setTitle:@"Five"]; }];
}

- (void)testSegmentedControl
{
    var segmentedControl = [[CountingClass([CPSegmentedControl class]) alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];

    [self _assertView:segmentedControl invalidatesWhen:@"setSegmentCount:" block:function() { [segmentedControl setSegmentCount:2]; }];
    [self _assertView:segmentedControl invalidatesWhen:@"setLabel:forSegment:" block:function() { [segmentedControl setLabel:@"Label" forSegment:0]; }];
    [self _assertView:segmentedControl invalidatesWhen:@"setWidth:forSegment:" block:function() { [segmentedControl setWidth:50 forSegment:1]; }];
}

- (void)testSlider
{
    var slider = [[CountingClass([CPSlider class]) alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];

    // FIXME: -setNumberOfTickMarks: from 0 to n (or n to 0) sends -removeEphemeralSubviewNamed:, which is not implemented.
    [self _assertView:slider invalidatesWhen:@"setNumberOfTickMarks:" block:function() { [slider setNumberOfTickMarks:5]; }];
    [self _assertView:slider invalidatesWhen:@"setSliderType:" block:function() { [slider setSliderType:CPCircularSlider]; }];
}

- (void)testScroller
{
    var scroller = [[CountingClass([CPScroller class]) alloc] initWithFrame:CGRectMake(0, 0, 15, 100)],
        style = ([scroller style] === CPScrollerStyleLegacy) ? CPScrollerStyleOverlay : CPScrollerStyleLegacy;

    [self _assertView:scroller invalidatesWhen:@"setStyle:" block:function() { [scroller setStyle:style]; }];
}

- (void)testTableView
{
    var tableView = [[CountingClass([CPTableView class]) alloc] initWithFrame:CGRectMake(0, 0, 200, 200)],
        column = [[CPTableColumn alloc] initWithIdentifier:@"A"];

    [tableView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[theWindow contentView] addSubview:tableView];

    [self _assertView:tableView invalidatesWhen:@"addTableColumn:" block:function() { [tableView addTableColumn:column]; }];
    [self _assertView:tableView invalidatesWhen:@"-[CPTableColumn setWidth:]" block:function() { [column setWidth:150]; }];
    [self _assertView:tableView invalidatesWhen:@"-[CPTableColumn setHidden:]" block:function() { [column setHidden:YES]; }];
    [self _assertView:tableView invalidatesWhen:@"setRowHeight:" block:function() { [tableView setRowHeight:40]; }];
    [self _assertView:tableView invalidatesWhen:@"setIntercellSpacing:" block:function() { [tableView setIntercellSpacing:CGSizeMake(10, 10)]; }];
    [self _assertView:tableView invalidatesWhen:@"reloadData" block:function() { [tableView reloadData]; }];
}

- (void)testDatePicker
{
    var datePicker = [[CountingClass([CPDatePicker class]) alloc] initWithFrame:CGRectMake(0, 0, 200, 29)];

    [self _assertView:datePicker invalidatesWhen:@"setDatePickerElements:" block:function() { [datePicker setDatePickerElements:CPYearMonthDayDatePickerElementFlag]; }];
    [self _assertView:datePicker invalidatesWhen:@"setBezeled:" block:function() { [datePicker setBezeled:![datePicker isBezeled]]; }];
    [self _assertView:datePicker invalidatesWhen:@"setBordered:" block:function() { [datePicker setBordered:![datePicker isBordered]]; }];
    [self _assertView:datePicker invalidatesWhen:@"setDatePickerStyle:" block:function() { [datePicker setDatePickerStyle:CPTextFieldDatePickerStyle]; }];
}

- (void)testProgressIndicator
{
    var progressIndicator = [[CountingClass([CPProgressIndicator class]) alloc] initWithFrame:CGRectMake(0, 0, 100, 20)];

    // The intrinsic content size of the spinning style needs the theme: only the bar styles are tested.
    [self _assertView:progressIndicator invalidatesWhen:@"setStyle:" block:function() { [progressIndicator setStyle:CPProgressIndicatorHUDBarStyle]; }];
}

- (void)testRuleEditor
{
    var ruleEditor = [[CountingClass([CPRuleEditor class]) alloc] initWithFrame:CGRectMake(0, 0, 400, 100)];

    [self _assertView:ruleEditor invalidatesWhen:@"setRowHeight:" block:function() { [ruleEditor setRowHeight:40]; }];
}

@end
