/*
    Setting the value a theme attribute already has.

    -[_CPThemeAttribute attributeBySettingValue:forState:] returns the receiver when the value of the state does not
    change: the setters of the controls can tell that nothing changed and skip the layout and the intrinsic content
    size invalidation. The title bar of the windows sets the theme values of its title field at each layout.
*/

@import <AppKit/AppKit.j>
#include "macros.h"

[CPApplication sharedApplication];

// Counts the layouts and the intrinsic content size invalidations.
@implementation ThemeCountingTextField : CPTextField
{
    CPInteger layoutCount       @accessors;
    CPInteger invalidationCount @accessors;
}

- (void)layoutSubviews
{
    layoutCount++;
    [super layoutSubviews];
}

- (void)invalidateIntrinsicContentSize
{
    invalidationCount++;
    [super invalidateIntrinsicContentSize];
}

- (void)resetCounts
{
    layoutCount = 0;
    invalidationCount = 0;
}

@end

@implementation ThemeCountingButton : CPButton
{
    CPInteger invalidationCount @accessors;
}

- (void)invalidateIntrinsicContentSize
{
    invalidationCount++;
    [super invalidateIntrinsicContentSize];
}

@end

@implementation CPThemeAttributeUnchangedValueTest : OJTestCase

- (void)testSettingTheSameValueReturnsTheSameAttribute
{
    var attribute = [[_CPThemeAttribute alloc] initWithName:@"test" defaultValue:nil defaultAttribute:nil],
        red = [CPColor redColor],
        blue = [CPColor blueColor],
        withRed = [attribute attributeBySettingValue:red];

    OJTAssertTrue(withRed !== attribute);
    OJTAssertTrue([withRed attributeBySettingValue:red] === withRed);
    OJTAssertTrue([withRed attributeBySettingValue:red forState:CPThemeStateNormal] === withRed);

    // Another value, or the same value in another state: a new attribute.
    var withBlue = [withRed attributeBySettingValue:blue];
    OJTAssertTrue(withBlue !== withRed);
    OJTAssertTrue([withBlue value] === blue);
    OJTAssertTrue([withRed value] === red);
    OJTAssertTrue([withRed attributeBySettingValue:red forState:CPThemeStateHighlighted] !== withRed);

    // Removing an absent value: unchanged. Removing a value: a new attribute.
    OJTAssertTrue([attribute attributeBySettingValue:nil] === attribute);
    OJTAssertTrue([withRed attributeBySettingValue:nil forState:CPThemeStateHighlighted] === withRed);
    OJTAssertTrue([withRed attributeBySettingValue:nil] !== withRed);
}

- (void)testATextFieldIsNotLaidOutAgainForTheSameTextColor
{
    var field = [[ThemeCountingTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 20)],
        color = [CPColor redColor];

    [field setTextColor:color];
    [field resetCounts];

    [field setTextColor:color];
    OJTAssertEqual([field layoutCount], 0);

    [field setTextColor:[CPColor blueColor]];
    OJTAssertEqual([field layoutCount], 1);
    OJTAssertTrue([field textColor] === [CPColor blueColor]);
}

- (void)testTheIntrinsicContentSizeIsNotInvalidatedForTheSameVerticalAlignmentOrFont
{
    var field = [[ThemeCountingTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 20)];

    [field setVerticalAlignment:CPBottomVerticalTextAlignment];
    [field resetCounts];

    [field setVerticalAlignment:CPBottomVerticalTextAlignment];
    OJTAssertEqual([field invalidationCount], 0);

    [field setVerticalAlignment:CPTopVerticalTextAlignment];
    OJTAssertEqual([field invalidationCount], 1);
    OJTAssertEqual([field verticalAlignment], CPTopVerticalTextAlignment);

    // -[CPControl setFont:]
    var button = [[ThemeCountingButton alloc] initWithFrame:CGRectMake(0, 0, 100, 20)],
        font = [CPFont boldSystemFontOfSize:15];

    [button setFont:font];
    [button setInvalidationCount:0];

    [button setFont:font];
    OJTAssertEqual([button invalidationCount], 0);

    [button setFont:[CPFont systemFontOfSize:17]];
    OJTAssertEqual([button invalidationCount], 1);
}

// The title bar sets the same theme values at each layout: the attributes of its title field stay the same.
- (void)testTheLayoutOfTheTitleBarLeavesTheThemeAttributesOfTheTitleUnchanged
{
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPTitledWindowMask | CPResizableWindowMask],
        windowView = [theWindow _windowView],
        titleField = windowView._titleField;

    OJTAssertTrue([windowView isKindOfClass:[_CPTitleableWindowView class]]);

    [windowView layoutSubviews];

    var attributes = {},
        name;

    for (name in titleField._themeAttributes)
        attributes[name] = titleField._themeAttributes[name];

    [windowView layoutSubviews];

    for (name in titleField._themeAttributes)
        OJTAssertTrue(titleField._themeAttributes[name] === attributes[name], name);
}

@end
