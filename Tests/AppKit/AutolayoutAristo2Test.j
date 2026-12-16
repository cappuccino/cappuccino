@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
@import "Aristo2ThemeHelper.j"

[CPApplication sharedApplication];

/*
    Alignment rect insets and intrinsic content sizes with the values of the Aristo2 theme (see Aristo2ThemeHelper.j).
    There is no DOM in ojtest: only the sizes that do not depend on the text are tested.
*/

@implementation AutolayoutAristo2Test : OJTestCase
{
    CPTheme  previousDefaultTheme;
    CPWindow theWindow;
}

- (async void)setUp
{
    previousDefaultTheme = [CPTheme defaultTheme];
    [CPTheme setDefaultTheme:await LoadAristo2Theme()];

    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 800, 800) styleMask:CPTitledWindowMask];
    [[theWindow contentView] setTranslatesAutoresizingMaskIntoConstraints:YES];
    [theWindow orderFront:nil];
}

- (void)tearDown
{
    [CPTheme setDefaultTheme:previousDefaultTheme];
}

- (void)_assertInsets:(CGInset)anInset equal:(CGInset)expectedInset message:(CPString)aMessage
{
    [self assertTrue:CGInsetEqualToInset(anInset, expectedInset) message:aMessage + ": expected " + JSON.stringify(expectedInset) + " but was " + JSON.stringify(anInset)];
}

- (void)_assertSize:(CGSize)aSize equal:(CGSize)expectedSize message:(CPString)aMessage
{
    [self assertTrue:CGSizeEqualToSize(aSize, expectedSize) message:aMessage + ": expected " + JSON.stringify(expectedSize) + " but was " + JSON.stringify(aSize)];
}

- (void)testThemeIsLoaded
{
    [self assert:@"Aristo2" equals:[[CPTheme defaultTheme] name]];
    [self assert:@"Aristo2" equals:[[[[CPButton alloc] initWithFrame:CGRectMakeZero()] theme] name]];
}

// The bezel of the text fields is inset in the frame (bezel-inset): it is the alignment rect.
- (void)testTextFieldsAlignmentRectInsets
{
    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)];

    [self _assertInsets:[textField alignmentRectInsets] equal:CGInsetMakeZero() message:@"text field not bezeled"];

    [textField setBezeled:YES];
    [self _assertInsets:[textField alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"bezeled text field"];

    [textField setControlSize:CPSmallControlSize];
    [self _assertInsets:[textField alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"small bezeled text field"];

    [textField setControlSize:CPRegularControlSize];
    [textField setBezelStyle:CPTextFieldRoundedBezel];
    [self _assertInsets:[textField alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"rounded text field"];

    [self _assertInsets:[[[CPComboBox alloc] initWithFrame:CGRectMake(0, 0, 100, 29)] alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"combo box"];
    [self _assertInsets:[[[CPSearchField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)] alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"search field"];
    [self _assertInsets:[[[CPTokenField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)] alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"token field"];
    [self _assertInsets:[[[CPDatePicker alloc] initWithFrame:CGRectMake(0, 0, 100, 29)] alignmentRectInsets] equal:CGInsetMake(3, 0, 3, 0) message:@"date picker"];
}

// While editing, the bezel includes the focus ring (bezel-inset 0, 1, 0, 1): the alignment rect does not change.
- (void)testEditingDoesNotChangeAlignmentRectInsets
{
    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)],
        comboBox = [[CPComboBox alloc] initWithFrame:CGRectMake(0, 0, 100, 29)];

    [textField setBezeled:YES];
    [textField setThemeState:CPThemeStateEditing];
    [comboBox setThemeState:CPThemeStateEditing];

    [self _assertInsets:[textField currentValueForThemeAttribute:@"bezel-inset"] equal:CGInsetMake(0, 1, 0, 1) message:@"bezel-inset of the editing text field"];
    [self _assertInsets:[textField alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"editing text field"];
    [self _assertInsets:[comboBox alignmentRectInsets] equal:CGInsetMake(3, 4, 3, 4) message:@"editing combo box"];
}

// The bezels of these controls fill their frame (the artwork has no transparent margin).
- (void)testBezelFillingControlsHaveNoAlignmentRectInsets
{
    var segmentedControl = [[CPSegmentedControl alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];
    [segmentedControl setSegmentCount:2];

    var views = [
        [[CPButton alloc] initWithFrame:CGRectMake(0, 0, 60, 25)],
        [[CPPopUpButton alloc] initWithFrame:CGRectMake(0, 0, 100, 25) pullsDown:NO],
        [[CPPopUpButton alloc] initWithFrame:CGRectMake(0, 0, 100, 25) pullsDown:YES],
        segmentedControl,
        [[CPStepper alloc] initWithFrame:CGRectMake(0, 0, 25, 25)],
        [[CPSlider alloc] initWithFrame:CGRectMake(0, 0, 100, 21)],
        [[CPProgressIndicator alloc] initWithFrame:CGRectMake(0, 0, 100, 20)],
        [[CPColorWell alloc] initWithFrame:CGRectMake(0, 0, 44, 24)]
    ];

    for (var i = 0; i < views.length; i++)
        [self _assertInsets:[views[i] alignmentRectInsets] equal:CGInsetMakeZero() message:[views[i] className]];
}

// Like the frame styles of Apple, the shadow of an image view is outside its alignment rect.
- (void)testImageViewShadowAlignmentRectInsets
{
    var imageView = [[CPImageView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];

    [self _assertInsets:[imageView alignmentRectInsets] equal:CGInsetMakeZero() message:@"image view without shadow"];

    [imageView setHasShadow:YES];
    [self _assertInsets:[imageView alignmentRectInsets] equal:CGInsetMake(3, 3, 5, 3) message:@"image view with a light shadow"];
}

// The min-size of the theme is a frame size: the intrinsic height is the height of the bezel.
- (void)testTextFieldIntrinsicHeightIsTheBezelHeight
{
    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)];
    [textField setBezeled:YES];

    [self assert:29 equals:[textField currentValueForThemeAttribute:@"min-size"].height];
    [self assert:23 equals:[textField intrinsicContentSize].height];
}

- (void)testIntrinsicSizesFromTheTheme
{
    var verticalScroller = [[CPScroller alloc] initWithFrame:CGRectMake(0, 0, 15, 100)],
        horizontalScroller = [[CPScroller alloc] initWithFrame:CGRectMake(0, 0, 100, 15)];

    [self _assertSize:[verticalScroller intrinsicContentSize] equal:CGSizeMake([verticalScroller scrollerWidth], CPViewNoIntrinsicMetric) message:@"vertical scroller"];
    [self _assertSize:[horizontalScroller intrinsicContentSize] equal:CGSizeMake(CPViewNoIntrinsicMetric, [horizontalScroller scrollerWidth]) message:@"horizontal scroller"];

    [verticalScroller setStyle:CPScrollerStyleLegacy];
    [self _assertSize:[verticalScroller intrinsicContentSize] equal:CGSizeMake(14, CPViewNoIntrinsicMetric) message:@"legacy vertical scroller"];

    // The knob is 21 x 21.
    var horizontalSlider = [[CPSlider alloc] initWithFrame:CGRectMake(0, 0, 100, 21)],
        verticalSlider = [[CPSlider alloc] initWithFrame:CGRectMake(0, 0, 21, 100)],
        circularSlider = [[CPSlider alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];

    [circularSlider setSliderType:CPCircularSlider];

    [self _assertSize:[horizontalSlider intrinsicContentSize] equal:CGSizeMake(CPViewNoIntrinsicMetric, 21) message:@"horizontal slider"];
    [self _assertSize:[verticalSlider intrinsicContentSize] equal:CGSizeMake(21, CPViewNoIntrinsicMetric) message:@"vertical slider"];
    [self _assertSize:[circularSlider intrinsicContentSize] equal:CGSizeMake(30, 30) message:@"circular slider"];

    var progressIndicator = [[CPProgressIndicator alloc] initWithFrame:CGRectMake(0, 0, 100, 20)];

    [self _assertSize:[progressIndicator intrinsicContentSize] equal:CGSizeMake(CPViewNoIntrinsicMetric, 20) message:@"bar progress indicator"];

    [progressIndicator setStyle:CPProgressIndicatorSpinningStyle];
    [self _assertSize:[progressIndicator intrinsicContentSize] equal:CGSizeMake(64, 64) message:@"spinning progress indicator"];

    [self _assertSize:[[[CPLevelIndicator alloc] initWithFrame:CGRectMake(0, 0, 100, 18)] intrinsicContentSize] equal:CGSizeMake(CPViewNoIntrinsicMetric, 18) message:@"level indicator"];
    [self _assertSize:[[[CPStepper alloc] initWithFrame:CGRectMake(0, 0, 25, 25)] intrinsicContentSize] equal:CGSizeMake(25, 25) message:@"stepper"];

    var separator = [[CPBox alloc] initWithFrame:CGRectMake(0, 0, 100, 5)];
    [separator setBoxType:CPBoxSeparator];
    [self _assertSize:[separator intrinsicContentSize] equal:CGSizeMake(CPViewNoIntrinsicMetric, 1) message:@"horizontal separator"];

    // The segments have a fixed width: 40 + 50 and a divider.
    var segmentedControl = [[CPSegmentedControl alloc] initWithFrame:CGRectMake(0, 0, 100, 25)];
    [segmentedControl setSegmentCount:2];
    [segmentedControl setWidth:40 forSegment:0];
    [segmentedControl setWidth:50 forSegment:1];
    [self _assertSize:[segmentedControl intrinsicContentSize] equal:CGSizeMake(91, 25) message:@"segmented control"];
}

// The constraints are expressed in the alignment rect: the frame of a bezeled text field includes the bezel-inset,
// it does not move while editing, and -setBezeled: updates it.
- (void)testTextFieldFrameFollowsTheAlignmentRect
{
    var contentView = [theWindow contentView],
        textField = [[CPTextField alloc] initWithFrame:CGRectMake(0, 0, 100, 29)];

    [textField setBezeled:YES];
    [textField setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:textField];

    [CPLayoutConstraint activateConstraints:@[
        [[textField leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20],
        [[textField topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:20],
        [[textField widthAnchor] constraintEqualToConstant:100]
    ]];
    [[CPRunLoop mainRunLoop] performSelectors];

    var frame = [textField frame];
    [self assert:16 equals:CGRectGetMinX(frame)];
    [self assert:17 equals:CGRectGetMinY(frame)];
    [self assert:108 equals:CGRectGetWidth(frame)];
    [self assert:29 equals:CGRectGetHeight(frame)];

    [textField setThemeState:CPThemeStateEditing];
    [textField invalidateIntrinsicContentSize];
    [[CPRunLoop mainRunLoop] performSelectors];
    [self assertTrue:CGRectEqualToRect([textField frame], frame) message:@"editing moves the text field: " + CPStringFromRect([textField frame])];

    [textField unsetThemeState:CPThemeStateEditing];
    [textField setBezeled:NO];
    [[CPRunLoop mainRunLoop] performSelectors];

    [self assert:20 equals:CGRectGetMinX([textField frame])];
    [self assert:20 equals:CGRectGetMinY([textField frame])];
    [self assert:100 equals:CGRectGetWidth([textField frame])];
}

@end
