@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
@import "Aristo2ThemeHelper.j"

[CPApplication sharedApplication];

/*
    Baselines of the controls (-firstBaselineOffsetFromTop, -lastBaselineOffsetFromBottom) with the Aristo2 theme.
    There is no DOM in ojtest: the font metrics are set on the fonts (see MetricsFont()).
*/

// Sets the metrics (ascender, line height) of a font.
var SetFontMetrics = function(aFont, anAscender, aLineHeight)
{
    // The metrics of a system font are the metrics of the shared system font of its size (see -[CPFont ascender]).
    if ([aFont isSystemSize] || aFont._isSystem)
    {
        var systemFont = aFont._isBold ? [CPFont boldSystemFontOfSize:aFont._size] : [CPFont systemFontOfSize:aFont._size];

        if (systemFont !== aFont)
            SetFontMetrics(systemFont, anAscender, aLineHeight);
    }

    aFont._ascender = anAscender;
    aFont._descender = anAscender - aLineHeight;
    aFont._lineHeight = aLineHeight;

    return aFont;
};

// A font with the given metrics.
var MetricsFont = function(aName, aSize, anAscender, aLineHeight)
{
    return SetFontMetrics([CPFont fontWithName:aName size:aSize], anAscender, aLineHeight);
};

// A button with a title. The font of the bordered buttons comes from the theme (-setFont: sets the value of the
// normal state, the theme value of the bordered state wins): its metrics are set to 12 / 15.
var TitledButton = function()
{
    var button = [[CPButton alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];

    [button setTitle:@"OK"];
    SetFontMetrics([button font], 12, 15);

    return button;
};

// A text field that counts the calls to -intrinsicContentSize.
var intrinsicContentSizeCallCount = 0;

@implementation CountingIntrinsicTextField : CPTextField

- (CGSize)intrinsicContentSize
{
    intrinsicContentSizeCallCount++;

    return [super intrinsicContentSize];
}

@end

// A view with a settable intrinsic content size, which counts the calls to -intrinsicContentSize.
@implementation CountingIntrinsicView : CPView
{
    CGSize _size;
}

- (void)_setSize:(CGSize)aSize
{
    _size = aSize;
}

- (CGSize)intrinsicContentSize
{
    intrinsicContentSizeCallCount++;

    return _size || CGSizeMake(CPViewNoIntrinsicMetric, CPViewNoIntrinsicMetric);
}

@end

@implementation AutolayoutBaselineTest : OJTestCase
{
    CPTheme  previousDefaultTheme;
    CPWindow theWindow;
    CPView   contentView;
    CPFont   font;
    CPFont   bigFont;
}

- (async void)setUp
{
    previousDefaultTheme = [CPTheme defaultTheme];
    [CPTheme setDefaultTheme:await LoadAristo2Theme()];

    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 800, 800) styleMask:CPTitledWindowMask];
    contentView = [theWindow contentView];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];
    [theWindow orderFront:nil];

    font = MetricsFont(@"BaselineTestFont", 13, 12, 15);
    bigFont = MetricsFont(@"BaselineTestBigFont", 20, 18, 23);
}

- (void)tearDown
{
    [CPTheme setDefaultTheme:previousDefaultTheme];
}

- (CPTextField)_bezeledTextField
{
    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)];

    [textField setBezeled:YES];
    [textField setEditable:YES];
    [textField setFont:font];

    return textField;
}

- (void)_addView:(CPView)aView
{
    [aView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:aView];
}

// Like NSView: no baseline, the baselines are the top and the bottom of the alignment rect.
- (void)testViewDefaultBaselines
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];

    [self assert:0 equals:[view firstBaselineOffsetFromTop]];
    [self assert:0 equals:[view lastBaselineOffsetFromBottom]];
    [self assert:0 equals:[view baselineOffsetFromBottom]];

    var other = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [self _addView:view];
    [self _addView:other];

    [CPLayoutConstraint activateConstraints:@[
        [[other leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:0],
        [[other topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:30],
        [[other widthAnchor] constraintEqualToConstant:10],
        [[other heightAnchor] constraintEqualToConstant:10],
        [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:0],
        [[view widthAnchor] constraintEqualToConstant:10],
        [[view heightAnchor] constraintEqualToConstant:50],
        [[view firstBaselineAnchor] constraintEqualToAnchor:[other topAnchor]]
    ]];
    [[CPRunLoop mainRunLoop] performSelectors];

    // The first baseline is the top of the view (it was the bottom before).
    [self assert:30 equals:CGRectGetMinY([view frame])];
}

// Bezeled text field: top aligned text in the content rect (content-inset 8, 7, 5, 10), bezel-inset 3, 4, 3, 4,
// frame height 29 (min-size). The baseline is at 8 + ascender (12) = 20 from the top of the frame.
- (void)testTextFieldBaselines
{
    var textField = [self _bezeledTextField];

    [self assert:CPTopVerticalTextAlignment equals:[textField currentValueForThemeAttribute:@"vertical-alignment"]];
    [self assert:17 equals:[textField firstBaselineOffsetFromTop]];
    [self assert:6 equals:[textField lastBaselineOffsetFromBottom]];
    [self assert:6 equals:[textField baselineOffsetFromBottom]];

    // Like Apple, the baselines are computed at the intrinsic size: they do not depend on the frame.
    [textField setFrameSize:CGSizeMake(300, 80)];
    [self assert:17 equals:[textField firstBaselineOffsetFromTop]];
    [self assert:6 equals:[textField lastBaselineOffsetFromBottom]];

}

// The vertical alignment of the text changes the baselines (a label: the bezeled text fields are top aligned by the theme).
- (void)testVerticalAlignmentChangesBaselines
{
    var label = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 40)];

    [label setFont:font];
    [label setStringValue:@"Label"];

    var height = [label intrinsicContentSize].height,
        contentInset = [label currentValueForThemeAttribute:@"content-inset"],
        contentHeight = height - contentInset.top - contentInset.bottom;

    [self assert:CPTopVerticalTextAlignment equals:[label currentValueForThemeAttribute:@"vertical-alignment"]];
    [self assert:contentInset.top + 12 equals:[label firstBaselineOffsetFromTop]];

    [label setVerticalAlignment:CPCenterVerticalTextAlignment];
    [self assert:ROUND(contentInset.top + (contentHeight - 15) / 2) + 12 equals:[label firstBaselineOffsetFromTop]];

    [label setVerticalAlignment:CPBottomVerticalTextAlignment];
    [self assert:ROUND(contentInset.top + contentHeight - 15 - 1) + 12 equals:[label firstBaselineOffsetFromTop]];
    [self assert:height - [label firstBaselineOffsetFromTop] equals:[label lastBaselineOffsetFromBottom]];
}

// Buttons: centered text, frame height 25, no bezel-inset: (25 - 15) / 2 = 5, the baseline is at 5 + 12 = 17.
- (void)testButtonBaselines
{
    var button = TitledButton();

    [self assertTrue:CGInsetEqualToInset([button alignmentRectInsets], CGInsetMakeZero())];
    [self assert:25 equals:[button intrinsicContentSize].height];
    [self assert:17 equals:[button firstBaselineOffsetFromTop]];
    [self assert:8 equals:[button lastBaselineOffsetFromBottom]];

    var popUpButton = [[CPPopUpButton alloc] initWithFrame:CGRectMake(0, 0, 100, 25) pullsDown:NO];
    [popUpButton addItemWithTitle:@"Item"];
    SetFontMetrics([popUpButton font], 12, 15);

    [self assert:17 equals:[popUpButton firstBaselineOffsetFromTop]];
    [self assert:8 equals:[popUpButton lastBaselineOffsetFromBottom]];
}

// An image only button has no text: like NSView, its baselines are its top and bottom.
- (void)testImageOnlyButtonHasNoBaseline
{
    var button = [[CPButton alloc] initWithFrame:CGRectMake(0, 0, 25, 25)],
        image = [[CPImage alloc] initWithContentsOfFile:@"image.png" size:CGSizeMake(16, 16)];

    [button setImage:image];
    [button setImagePosition:CPImageOnly];

    [self assert:0 equals:[button firstBaselineOffsetFromTop]];
    [self assert:0 equals:[button lastBaselineOffsetFromBottom]];
}

// Segmented control: centered labels in the content frame of the segments (min-size height 25).
- (void)testSegmentedControlBaselines
{
    var segmentedControl = [[CPSegmentedControl alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];

    [self assert:0 equals:[segmentedControl firstBaselineOffsetFromTop] message:@"no segment, no baseline"];

    [segmentedControl setSegmentCount:2];
    [segmentedControl setLabel:@"One" forSegment:0];
    [segmentedControl setLabel:@"Two" forSegment:1];
    SetFontMetrics([segmentedControl font], 12, 15);

    var contentInset = [segmentedControl currentValueForThemeAttribute:@"content-inset"],
        height = [segmentedControl currentValueForThemeAttribute:@"min-size"].height - contentInset.top - contentInset.bottom,
        baseline = ROUND(contentInset.top + (height - 15) / 2) + 12;

    [self assert:CPCenterVerticalTextAlignment equals:[segmentedControl currentValueForThemeAttribute:@"vertical-alignment"]];
    [self assert:baseline equals:[segmentedControl firstBaselineOffsetFromTop]];
    [self assert:25 - baseline equals:[segmentedControl lastBaselineOffsetFromBottom]];
}

// A label and a bezeled text field aligned on their baselines.
- (void)testLastBaselineAlignment
{
    var textField = [self _bezeledTextField],
        button = TitledButton();

    [self _addView:textField];
    [self _addView:button];

    [CPLayoutConstraint activateConstraints:@[
        [[textField leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        [[textField topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        [[textField widthAnchor] constraintEqualToConstant:100],
        [[button leftAnchor] constraintEqualToAnchor:[textField rightAnchor] constant:8],
        [[button lastBaselineAnchor] constraintEqualToAnchor:[textField lastBaselineAnchor]]
    ]];
    [[CPRunLoop mainRunLoop] performSelectors];

    // The baseline of the text field is at 17 + 20 = 37 (alignment rect top 20, frame top 17), the baseline of the
    // button at 17 from its top.
    [self assert:17 equals:CGRectGetMinY([textField frame])];
    [self assert:37 equals:CGRectGetMaxY([button frame]) - [button lastBaselineOffsetFromBottom]];
    [self assert:20 equals:CGRectGetMinY([button frame])];
}

- (void)testFirstBaselineAlignment
{
    var textField = [self _bezeledTextField],
        button = TitledButton();

    [self _addView:textField];
    [self _addView:button];

    [CPLayoutConstraint activateConstraints:@[
        [[textField leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        [[textField topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        [[textField widthAnchor] constraintEqualToConstant:100],
        [[button leftAnchor] constraintEqualToAnchor:[textField rightAnchor] constant:8],
        [[button firstBaselineAnchor] constraintEqualToAnchor:[textField firstBaselineAnchor]]
    ]];
    [[CPRunLoop mainRunLoop] performSelectors];

    // Single line controls: same result as the last baseline.
    [self assert:20 equals:CGRectGetMinY([button frame])];
}

// -setFont: changes the baseline: the baseline constraints are updated.
- (void)testSetFontUpdatesBaselineConstraints
{
    var textField = [self _bezeledTextField],
        label = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 20)];

    [label setFont:font];
    [self _addView:textField];
    [self _addView:label];

    [CPLayoutConstraint activateConstraints:@[
        [[textField leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        [[textField topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        [[textField widthAnchor] constraintEqualToConstant:100],
        [[label leftAnchor] constraintEqualToAnchor:[textField rightAnchor] constant:8],
        [[label firstBaselineAnchor] constraintEqualToAnchor:[textField firstBaselineAnchor]]
    ]];
    [[CPRunLoop mainRunLoop] performSelectors];

    var labelTop = CGRectGetMinY([label frame]);
    [self assert:37 equals:labelTop + [label firstBaselineOffsetFromTop]];

    // The ascender of the text field grows by 6: its baseline moves down by 6.
    [textField setFont:bigFont];
    [[CPRunLoop mainRunLoop] performSelectors];

    [self assert:17 equals:CGRectGetMinY([textField frame])];
    [self assert:43 equals:CGRectGetMinY([label frame]) + [label firstBaselineOffsetFromTop]];
    [self assert:labelTop + 6 equals:CGRectGetMinY([label frame])];
}

// When a baseline anchor is used, -invalidateIntrinsicContentSize computes the baselines at the intrinsic content
// size it has just computed: the intrinsic content size is computed once.
- (void)testInvalidateComputesIntrinsicContentSizeOnce
{
    var textField = [[CountingIntrinsicTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)],
        label = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 20)];

    [textField setBezeled:YES];
    [textField setFont:font];
    [label setFont:font];
    [self _addView:textField];
    [self _addView:label];

    [CPLayoutConstraint activateConstraints:@[
        [[textField leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        [[textField topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        [[textField widthAnchor] constraintEqualToConstant:100],
        [[label leftAnchor] constraintEqualToAnchor:[textField rightAnchor] constant:8],
        [[label firstBaselineAnchor] constraintEqualToAnchor:[textField firstBaselineAnchor]]
    ]];
    [[CPRunLoop mainRunLoop] performSelectors];

    // The intrinsic content size does not change: only the update of the alignment metrics could compute it again.
    intrinsicContentSizeCallCount = 0;
    [textField invalidateIntrinsicContentSize];

    [self assert:1 equals:intrinsicContentSizeCallCount];
}

// When the intrinsic content size changes in both orientations, -invalidateIntrinsicContentSize gives the size it
// has computed to -_addOrRemoveContentSizeConstraint:withIntrinsicContentSize:: it is computed once.
- (void)testInvalidateWithSizeChangeComputesIntrinsicContentSizeOnce
{
    var view = [[CountingIntrinsicView alloc] initWithFrame:CGRectMakeZero()];

    [view _setSize:CGSizeMake(50, 20)];
    [self _addView:view];

    [CPLayoutConstraint activateConstraints:@[
        [[view leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20]
    ]];
    [view invalidateIntrinsicContentSize];
    [[CPRunLoop mainRunLoop] performSelectors];

    [self assert:50 equals:CGRectGetWidth([view frame])];

    [view _setSize:CGSizeMake(80, 30)];
    intrinsicContentSizeCallCount = 0;
    [view invalidateIntrinsicContentSize];

    [self assert:1 equals:intrinsicContentSizeCallCount];

    [[CPRunLoop mainRunLoop] performSelectors];
    [self assert:80 equals:CGRectGetWidth([view frame])];
    [self assert:30 equals:CGRectGetHeight([view frame])];
}

@end
