/*
 * CPCellDrawingTest.j
 * AppKit Tests
 *
 * Tests of CPCell theme values, drawing, geometry and hit testing. The
 * test environment has no DOM: the drawing elements are plain objects with
 * the same style properties, and text measures as zero.
 */

@import <AppKit/AppKit.j>

@class _CPCellDrawingTestView
@class _CPCellDrawingTestAppearanceCell
@class _CPCellDrawingTestLineCell

@implementation CPCellDrawingTest : OJTestCase
{
    _CPCellDrawingTestView  view;
}

- (void)setUp
{
    /* Sets the global CPApp, which AppKit uses. */
    [[CPApplication alloc] init];

    view = [[_CPCellDrawingTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)];
}

- (CPImage)image
{
    return [[CPImage alloc] initWithContentsOfFile:@"cell.png" size:CGSizeMake(16.0, 16.0)];
}

- (CPEvent)eventAt:(CGPoint)aPoint
{
    return [CPEvent mouseEventWithType:CPLeftMouseDown location:aPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:0];
}

- (void)assertRect:(CGRect)aRect equals:(CGRect)anotherRect
{
    [self assertTrue:CGRectEqualToRect(aRect, anotherRect) message:@"expected " + CPStringFromRect(aRect) + " but got " + CPStringFromRect(anotherRect)];
}

- (void)assertSize:(CGSize)aSize equals:(CGSize)anotherSize
{
    [self assertTrue:CGSizeEqualToSize(aSize, anotherSize) message:@"expected " + CPStringFromSize(aSize) + " but got " + CPStringFromSize(anotherSize)];
}

- (void)assertElement:(JSObject)anElement frame:(CGRect)aFrame
{
    [self assert:Math.round(CGRectGetMinX(aFrame)) + "px" equals:anElement.style.left];
    [self assert:Math.round(CGRectGetMinY(aFrame)) + "px" equals:anElement.style.top];
    [self assert:Math.round(CGRectGetWidth(aFrame)) + "px" equals:anElement.style.width];
    [self assert:Math.round(CGRectGetHeight(aFrame)) + "px" equals:anElement.style.height];
}

// MARK: - Theme values

- (void)testAnUnsetFontIsTheSystemFontWithoutAView
{
    var cell = [[CPCell alloc] initTextCell:@"Text"];

    [self assert:[CPFont systemFontOfSize:[CPFont systemFontSize]] equals:[cell font]];
    [self assertNull:cell._font];
}

- (void)testAnUnsetFontComesFromTheThemeOfTheControlView
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"],
        themeFont = [CPFont boldSystemFontOfSize:21.0];

    [view setValue:themeFont forThemeAttribute:@"font"];
    [cell setControlView:view];

    [self assert:themeFont equals:[cell font]];
}

- (void)testAFontSetOnTheCellWinsOverTheTheme
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"],
        cellFont = [CPFont systemFontOfSize:9.0];

    [view setValue:[CPFont boldSystemFontOfSize:21.0] forThemeAttribute:@"font"];
    [cell setControlView:view];
    [cell setFont:cellFont];

    [self assert:cellFont equals:[cell font]];
}

- (void)testAlignmentAndLineBreakModeComeFromTheThemeUntilSet
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"];

    [view setValue:CPRightTextAlignment forThemeAttribute:@"alignment"];
    [view setValue:CPLineBreakByTruncatingTail forThemeAttribute:@"line-break-mode"];
    [cell setControlView:view];

    [self assert:CPRightTextAlignment equals:[cell alignment]];
    [self assert:CPLineBreakByTruncatingTail equals:[cell lineBreakMode]];
    [self assertFalse:[cell wraps]];

    [cell setAlignment:CPCenterTextAlignment];
    [cell setLineBreakMode:CPLineBreakByCharWrapping];

    [self assert:CPCenterTextAlignment equals:[cell alignment]];
    [self assert:CPLineBreakByCharWrapping equals:[cell lineBreakMode]];
    [self assertTrue:[cell wraps]];
}

- (void)testThemeValuesUseTheStateOfTheCell
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"],
        normalFont = [CPFont systemFontOfSize:11.0],
        disabledFont = [CPFont systemFontOfSize:12.0],
        highlightedFont = [CPFont systemFontOfSize:13.0],
        selectedFont = [CPFont systemFontOfSize:14.0];

    [view setValue:normalFont forThemeAttribute:@"font"];
    [view setValue:disabledFont forThemeAttribute:@"font" inState:CPThemeStateDisabled];
    [view setValue:highlightedFont forThemeAttribute:@"font" inState:CPThemeStateHighlighted];
    [view setValue:selectedFont forThemeAttribute:@"font" inState:CPThemeStateSelected];
    [cell setControlView:view];

    [self assert:normalFont equals:[cell font]];

    [cell setEnabled:NO];
    [self assert:disabledFont equals:[cell font]];

    [cell setEnabled:YES];
    [cell setHighlighted:YES];
    [self assert:highlightedFont equals:[cell font]];

    [cell setHighlighted:NO];
    [cell setState:CPOnState];
    [self assert:selectedFont equals:[cell font]];
}

- (void)testTheStateOfTheViewDoesNotReplaceTheStateOfTheCell
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"],
        normalFont = [CPFont systemFontOfSize:11.0];

    [view setValue:normalFont forThemeAttribute:@"font"];
    [view setValue:[CPFont systemFontOfSize:12.0] forThemeAttribute:@"font" inState:CPThemeStateDisabled];
    [view setThemeState:CPThemeStateDisabled];
    [cell setControlView:view];

    [self assert:normalFont equals:[cell font]];
}

- (void)testAViewWithoutTheAttributeGivesTheDefault
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"];

    [cell setControlView:[[CPView alloc] initWithFrame:CGRectMakeZero()]];

    [self assert:CPNaturalTextAlignment equals:[cell alignment]];
    [self assert:[CPFont systemFontOfSize:[CPFont systemFontSize]] equals:[cell font]];
}

- (void)testAPlainCellReadsTheThemeOfTheViewItIsDrawnIn
{
    var cell = [[CPCell alloc] initTextCell:@"Text"],
        themeFont = [CPFont boldSystemFontOfSize:21.0];

    [view setValue:themeFont forThemeAttribute:@"font"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:[themeFont cssString] equals:[view _cellDrawingElement:@"title" forCell:cell].style.font];
    [self assert:[CPFont systemFontOfSize:[CPFont systemFontSize]] equals:[cell font]];
}

- (void)testACopyKeepsOnlyValuesSetOnTheCell
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"],
        themeFont = [CPFont boldSystemFontOfSize:21.0];

    [view setValue:themeFont forThemeAttribute:@"font"];
    [cell setControlView:view];

    var copy = [cell copy];

    [self assertNull:copy._font];
    [self assertNull:copy._alignment];
    [self assertNull:copy._lineBreakMode];
    [self assert:themeFont equals:[copy font]];
}

- (void)testCodingKeepsUnsetValuesUnset
{
    var cell = [[CPActionCell alloc] initTextCell:@"Text"],
        decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:cell]];

    [self assertNull:decoded._font];
    [self assertNull:decoded._alignment];
    [self assertNull:decoded._lineBreakMode];

    [view setValue:CPRightTextAlignment forThemeAttribute:@"alignment"];
    [decoded setControlView:view];

    [self assert:CPRightTextAlignment equals:[decoded alignment]];
}

// MARK: - Drawing

- (void)testATextCellDrawsItsTitle
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(10.0, 5.0, 100.0, 20.0);

    [cell setAlignment:CPCenterTextAlignment];
    [cell drawWithFrame:frame inView:view];

    var title = [view _cellDrawingElement:@"title" forCell:cell];

    [self assert:@"Title" equals:title.textContent];
    [self assertElement:title frame:[cell titleRectForBounds:frame]];
    [self assert:@"" equals:title.style.display];
    [self assert:@"center" equals:title.style.textAlign];
    [self assert:[[cell font] cssString] equals:title.style.font];
    [self assert:[[CPColor controlTextColor] cssString] equals:title.style.color];
    [self assertNull:[view _cellDrawingElement:@"image" forCell:cell]];
    [self assertNull:[view _cellDrawingElement:@"border" forCell:cell]];
}

- (void)testDrawingAgainUpdatesTheSameElement
{
    var cell = [[CPCell alloc] initTextCell:@"First"];

    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var title = [view _cellDrawingElement:@"title" forCell:cell];

    [cell setStringValue:@"Second"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 150.0, 20.0) inView:view];

    [self assert:title same:[view _cellDrawingElement:@"title" forCell:cell]];
    [self assert:@"Second" equals:title.textContent];
    [self assert:@"150px" equals:title.style.width];
}

- (void)testTwoCellsInOneViewHaveTheirOwnElements
{
    var first = [[CPCell alloc] initTextCell:@"First"],
        second = [[CPCell alloc] initTextCell:@"Second"];

    [first drawWithFrame:CGRectMake(0.0, 0.0, 50.0, 20.0) inView:view];
    [second drawWithFrame:CGRectMake(50.0, 0.0, 50.0, 20.0) inView:view];

    [self assert:@"First" equals:[view _cellDrawingElement:@"title" forCell:first].textContent];
    [self assert:@"Second" equals:[view _cellDrawingElement:@"title" forCell:second].textContent];
}

- (void)testTheTextColourComesFromTheThemeInTheStateOfTheCell
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        disabledColor = [CPColor redColor];

    [view setValue:[CPColor blueColor] forThemeAttribute:@"text-color"];
    [view setValue:disabledColor forThemeAttribute:@"text-color" inState:CPThemeStateDisabled];
    [cell setEnabled:NO];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:[disabledColor cssString] equals:[view _cellDrawingElement:@"title" forCell:cell].style.color];
}

- (void)testWithoutAThemeColourADisabledCellDrawsGreyText
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        plainView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0)];

    [cell setEnabled:NO];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:plainView];

    [self assert:[[CPColor disabledControlTextColor] cssString] equals:[plainView _cellDrawingElement:@"title" forCell:cell].style.color];
}

- (void)testLineBreakModes
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [cell setLineBreakMode:CPLineBreakByTruncatingTail];
    [cell drawWithFrame:frame inView:view];

    var style = [view _cellDrawingElement:@"title" forCell:cell].style;

    [self assert:@"pre" equals:style.whiteSpace];
    [self assert:@"ellipsis" equals:style.textOverflow];

    [cell setLineBreakMode:CPLineBreakByCharWrapping];
    [cell drawWithFrame:frame inView:view];

    [self assert:@"pre-wrap" equals:style.whiteSpace];
    [self assert:@"break-all" equals:style.wordBreak];

    [cell setUsesSingleLineMode:YES];
    [cell drawWithFrame:frame inView:view];

    [self assert:@"pre" equals:style.whiteSpace];
    [self assert:@"clip" equals:style.textOverflow];
}

- (void)testHeadAndMiddleTruncationClipTheTextThatTheCellTruncates
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [cell setLineBreakMode:CPLineBreakByTruncatingMiddle];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var title = [view _cellDrawingElement:@"title" forCell:cell];

    [self assert:@"pre" equals:title.style.whiteSpace];
    [self assert:@"clip" equals:title.style.textOverflow];
    [self assert:@"Title" equals:title.textContent];
}

- (void)testTruncatingTheHead
{
    var measure = function(aString) { return _CPCellTextUnits(aString).length * 10.0; };

    [self assert:@"abcdefghij" equals:_CPCellTruncatedString(@"abcdefghij", 100.0, CPLineBreakByTruncatingHead, measure)];
    [self assert:@"…ghij" equals:_CPCellTruncatedString(@"abcdefghij", 55.0, CPLineBreakByTruncatingHead, measure)];
}

- (void)testTruncatingTheMiddle
{
    var measure = function(aString) { return _CPCellTextUnits(aString).length * 10.0; };

    [self assert:@"ab…ij" equals:_CPCellTruncatedString(@"abcdefghij", 55.0, CPLineBreakByTruncatingMiddle, measure)];
    [self assert:@"abc…ij" equals:_CPCellTruncatedString(@"abcdefghij", 65.0, CPLineBreakByTruncatingMiddle, measure)];
}

- (void)testTruncationKeepsTheEllipsisWhenNothingElseFits
{
    var measure = function(aString) { return _CPCellTextUnits(aString).length * 10.0; };

    [self assert:@"…" equals:_CPCellTruncatedString(@"abcdefghij", 5.0, CPLineBreakByTruncatingHead, measure)];
    [self assert:@"…" equals:_CPCellTruncatedString(@"abcdefghij", 5.0, CPLineBreakByTruncatingMiddle, measure)];
}

- (void)testTruncationDoesNotSplitACharacter
{
    var measure = function(aString) { return _CPCellTextUnits(aString).length * 10.0; },
        accented = @"é";

    [self assert:@"…" + accented + accented equals:_CPCellTruncatedString(accented + accented + accented + accented, 35.0, CPLineBreakByTruncatingHead, measure)];
}

- (void)testTruncatingTheLastVisibleLine
{
    var element = { style: {} };

    _CPCellApplyLineBreakMode(element, CPLineBreakByWordWrapping, NO, YES, 3);

    [self assert:@"-webkit-box" equals:element.style.display];
    [self assert:@"vertical" equals:element.style.webkitBoxOrient];
    [self assert:@"3" equals:element.style.webkitLineClamp];
    [self assert:@"ellipsis" equals:element.style.textOverflow];

    _CPCellApplyLineBreakMode(element, CPLineBreakByWordWrapping, NO, NO, 3);

    [self assert:@"" equals:element.style.display];
    [self assert:@"" equals:element.style.webkitLineClamp];
    [self assert:@"clip" equals:element.style.textOverflow];

    _CPCellApplyLineBreakMode(element, CPLineBreakByTruncatingTail, NO, YES, 3);

    [self assert:@"" equals:element.style.webkitLineClamp];
    [self assert:@"ellipsis" equals:element.style.textOverflow];
}

- (void)testABezelComesFromTheTheme
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0),
        bezelColor = [CPColor greenColor];

    [view setValue:bezelColor forThemeAttribute:@"bezel-color"];
    [cell setBezeled:YES];
    [cell drawWithFrame:frame inView:view];

    var border = [view _cellDrawingElement:@"border" forCell:cell];

    [self assertElement:border frame:frame];
    [self assert:[bezelColor cssString] equals:border.style.background];
    [self assert:@"" equals:border.style.border];
}

- (void)testABorderComesFromTheTheme
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        borderColor = [CPColor blackColor];

    [view setValue:borderColor forThemeAttribute:@"border-color"];
    [cell setBordered:YES];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var border = [view _cellDrawingElement:@"border" forCell:cell];

    [self assert:@"1px solid " + [borderColor cssString] equals:border.style.border];
    [self assert:@"" equals:border.style.background];
}

- (void)testWithoutAThemeValueNoBorderIsDrawn
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [cell setBezeled:YES];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assertNull:[view _cellDrawingElement:@"border" forCell:cell]];

    [view setValue:[CPColor greenColor] forThemeAttribute:@"bezel-color"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];
    [cell setBezeled:NO];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:@"none" equals:[view _cellDrawingElement:@"border" forCell:cell].style.display];
}

- (void)testACSSBezelColourStylesTheElement
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"red", @"border-radius": @"3px" }] forThemeAttribute:@"bezel-color"];
    [cell setBezeled:YES];
    [cell drawWithFrame:frame inView:view];

    var border = [view _cellDrawingElement:@"border" forCell:cell];

    [self assertElement:border frame:frame];
    [self assert:@"red" equals:border.style["background-color"]];
    [self assert:@"3px" equals:border.style["border-radius"]];
}

- (void)testANewCSSColourPutsBackTheValuesOfTheLastOne
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"red", @"border-radius": @"3px" }] forThemeAttribute:@"bezel-color"];
    [cell setBezeled:YES];
    [cell drawWithFrame:frame inView:view];

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"blue" }] forThemeAttribute:@"bezel-color"];
    [cell drawWithFrame:frame inView:view];

    var style = [view _cellDrawingElement:@"border" forCell:cell].style;

    [self assert:@"blue" equals:style["background-color"]];
    [self assertFalse:!!style["border-radius"]];
}

- (void)testAPlainColourAfterACSSColourPutsBackTheCSSValues
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0),
        plainColor = [CPColor greenColor];

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"red", @"border-radius": @"3px" }] forThemeAttribute:@"bezel-color"];
    [cell setBezeled:YES];
    [cell drawWithFrame:frame inView:view];

    [view setValue:plainColor forThemeAttribute:@"bezel-color"];
    [cell drawWithFrame:frame inView:view];

    var style = [view _cellDrawingElement:@"border" forCell:cell].style;

    [self assert:[plainColor cssString] equals:style.background];
    [self assertFalse:!!style["background-color"]];
    [self assertFalse:!!style["border-radius"]];
}

- (void)testACSSBorderColourStylesTheElement
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"border": @"2px dashed black" }] forThemeAttribute:@"border-color"];
    [cell setBordered:YES];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var style = [view _cellDrawingElement:@"border" forCell:cell].style;

    [self assert:@"2px dashed black" equals:style["border"]];
}

- (void)testPseudoElementsGetAClassOfTheElementsOwn
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0),
        color = [CPColor colorWithCSSDictionary:@{ @"background-color": @"red" }
                               beforeDictionary:@{ @"content": @"''", @"width": @"4px" }
                                afterDictionary:nil];

    [view setValue:color forThemeAttribute:@"bezel-color"];
    [cell setBezeled:YES];
    [cell drawWithFrame:frame inView:view];

    var border = [view _cellDrawingElement:@"border" forCell:cell],
        className = border._CPCellPseudoClassName;

    [self assertTrue:className.indexOf("CPCellPseudo") === 0];
    [self assert:className equals:border.className];
    [self assertTrue:border._CPCellPseudoStyleText.indexOf("." + className + "::before { ") === 0];
    [self assertTrue:border._CPCellPseudoStyleText.indexOf("width: 4px; ") > 0];

    [cell drawWithFrame:frame inView:view];

    [self assert:className equals:border._CPCellPseudoClassName];

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"blue" }] forThemeAttribute:@"bezel-color"];
    [cell drawWithFrame:frame inView:view];

    [self assertNull:border._CPCellPseudoClassName];
    [self assertNull:border._CPCellPseudoStyleText];
    [self assert:@"" equals:border.className];
}

- (void)testTwoCellsGetDifferentPseudoElementClasses
{
    var first = [[CPCell alloc] initTextCell:@"First"],
        second = [[CPCell alloc] initTextCell:@"Second"],
        color = [CPColor colorWithCSSDictionary:@{} beforeDictionary:@{ @"content": @"''" } afterDictionary:nil];

    [view setValue:color forThemeAttribute:@"bezel-color"];
    [first setBezeled:YES];
    [second setBezeled:YES];
    [first drawWithFrame:CGRectMake(0.0, 0.0, 50.0, 20.0) inView:view];
    [second drawWithFrame:CGRectMake(50.0, 0.0, 50.0, 20.0) inView:view];

    [self assert:[view _cellDrawingElement:@"border" forCell:first]._CPCellPseudoClassName
        notEqual:[view _cellDrawingElement:@"border" forCell:second]._CPCellPseudoClassName];
}

- (void)testRemovingTheElementsRemovesThePseudoElementStyle
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        color = [CPColor colorWithCSSDictionary:@{} beforeDictionary:@{ @"content": @"''" } afterDictionary:nil];

    [view setValue:color forThemeAttribute:@"bezel-color"];
    [cell setBezeled:YES];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var border = [view _cellDrawingElement:@"border" forCell:cell];

    [view _removeCellDrawingElementsForCell:cell];

    [self assertNull:border._CPCellPseudoClassName];
    [self assertNull:border._CPCellPseudoStyleText];
}

- (void)testTheCurrentFrameWinsOverACSSFrameValue
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"width": @"10px" }] forThemeAttribute:@"bezel-color"];
    [cell setBezeled:YES];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var style = [view _cellDrawingElement:@"border" forCell:cell].style;

    [self assert:@"10px" equals:style["width"]];

    [view setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"blue" }] forThemeAttribute:@"bezel-color"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 150.0, 20.0) inView:view];

    [self assert:@"150px" equals:style.width];
}

- (void)testTheInteriorDrawsInTheAppearanceOfTheView
{
    var cell = [[_CPCellDrawingTestAppearanceCell alloc] initTextCell:@"Title"];

    [view setAppearance:[CPAppearance appearanceNamed:CPAppearanceNameDarkAqua]];
    [cell drawInteriorWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:CPAppearanceNameDarkAqua equals:[cell drawingAppearanceName]];
    [self assert:CPAppearanceNameDarkAqua notEqual:[[CPAppearance currentDrawingAppearance] name]];
}

- (void)testAnImageCellDrawsItsImageCentred
{
    var image = [self image],
        cell = [[CPCell alloc] initImageCell:image],
        frame = CGRectMake(0.0, 0.0, 40.0, 30.0);

    [cell drawWithFrame:frame inView:view];

    var element = [view _cellDrawingElement:@"image" forCell:cell];

    [self assert:@"IMG" equals:element.tagName];
    [self assert:[image filename] equals:element.src];
    [self assertElement:element frame:CGRectMake(12.0, 7.0, 16.0, 16.0)];
    [self assertNull:[view _cellDrawingElement:@"title" forCell:cell]];
}

- (void)testAnImageCellDrawsACSSBasedImage
{
    var image = [CPImage imageWithCSSDictionary:@{ @"background-color": @"red" } size:CGSizeMake(16.0, 16.0)],
        cell = [[CPCell alloc] initImageCell:image],
        frame = CGRectMake(0.0, 0.0, 40.0, 30.0);

    [cell drawWithFrame:frame inView:view];

    var element = [view _cellDrawingElement:@"image-css" forCell:cell];

    [self assert:@"DIV" equals:element.tagName];
    [self assert:@"red" equals:element.style["background-color"]];
    [self assertElement:element frame:CGRectMake(12.0, 7.0, 16.0, 16.0)];
    [self assertNull:[view _cellDrawingElement:@"image" forCell:cell]];

    [cell setImage:[self image]];
    [cell drawWithFrame:frame inView:view];

    [self assert:@"none" equals:element.style.display];
    [self assert:@"" equals:[view _cellDrawingElement:@"image" forCell:cell].style.display];
}

- (void)testChangingTheTypeHidesTheOtherElement
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 40.0, 30.0);

    [cell drawWithFrame:frame inView:view];
    [cell setImage:[self image]];
    [cell drawWithFrame:frame inView:view];

    [self assert:@"none" equals:[view _cellDrawingElement:@"title" forCell:cell].style.display];
    [self assert:@"" equals:[view _cellDrawingElement:@"image" forCell:cell].style.display];
}

- (void)testANullCellDrawsNothing
{
    var cell = [[CPCell alloc] init];

    [cell drawWithFrame:CGRectMake(0.0, 0.0, 40.0, 30.0) inView:view];

    [self assertNull:[view _cellDrawingElement:@"title" forCell:cell]];
    [self assertNull:[view _cellDrawingElement:@"image" forCell:cell]];
    [self assertNull:[view _cellDrawingElement:@"border" forCell:cell]];
}

- (void)testDrawingWithoutAViewIsSafe
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [self assertNoThrow:function() { [cell drawWithFrame:CGRectMake(0.0, 0.0, 40.0, 30.0) inView:nil]; }];
}

- (void)testDrawingMakesTheViewTheControlViewOfAnActionCell
{
    var cell = [[CPActionCell alloc] initTextCell:@"Title"];

    [cell drawWithFrame:CGRectMake(0.0, 0.0, 40.0, 30.0) inView:view];

    [self assert:view same:[cell controlView]];
}

- (void)testRemovingTheElementsOfACell
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [cell drawWithFrame:CGRectMake(0.0, 0.0, 40.0, 30.0) inView:view];
    [view _removeCellDrawingElementsForCell:cell];

    [self assertNull:[view _cellDrawingElement:@"title" forCell:cell]];
}

- (void)testAnImageThatLoadsLaysTheViewOutAgain
{
    var image = [self image],
        cell = [[CPCell alloc] initImageCell:image];

    [self assertTrue:[image loadStatus] !== CPImageLoadStatusCompleted];

    [cell drawWithFrame:CGRectMake(0.0, 0.0, 40.0, 30.0) inView:view];
    [view resetLayoutRequests];

    [[CPNotificationCenter defaultCenter] postNotificationName:CPImageDidLoadNotification object:image];
    [[CPNotificationCenter defaultCenter] postNotificationName:CPImageDidLoadNotification object:image];

    [self assert:1 equals:[view layoutRequests]];
}

- (void)testAChangeToAnActionCellLaysOutAViewWithoutUpdateCell
{
    var cell = [[CPActionCell alloc] initTextCell:@"Title"];

    [cell setControlView:view];
    [view resetLayoutRequests];
    [cell setStringValue:@"Changed"];

    [self assertTrue:[view layoutRequests] > 0];
}

- (void)testDraggingImageComponentsAreAnEmptyArrayForEachCellType
{
    var frame = CGRectMake(10.0, 20.0, 120.0, 22.0),
        cells = [[[CPCell alloc] init], [[CPCell alloc] initTextCell:@"Title"], [[CPCell alloc] initImageCell:[self image]]];

    for (var i = 0; i < cells.length; i++)
    {
        var components = [cells[i] draggingImageComponentsWithFrame:frame inView:view];

        [self assertNotNull:components];
        [self assert:0 equals:[components count]];
    }
}

- (void)testDraggingImageComponentsDoNotChangeTheControlViewOfAnActionCell
{
    var cell = [[CPActionCell alloc] initTextCell:@"Title"];

    [cell draggingImageComponentsWithFrame:CGRectMake(0.0, 0.0, 40.0, 30.0) inView:view];

    [self assertNull:[cell controlView]];
}

// MARK: - Vertical alignment

- (void)testWithoutAVerticalAlignmentTheTitleKeepsItsRectangle
{
    var cell = [[_CPCellDrawingTestLineCell alloc] initTextCell:@"Title"];

    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 40.0) inView:view];

    var style = [view _cellDrawingElement:@"title" forCell:cell].style;

    [self assert:@"0px" equals:style.top];
    [self assert:@"40px" equals:style.height];
    [self assert:@"15px" equals:style.lineHeight];
}

- (void)testACentredTitleIsOneLineHighInTheMiddle
{
    var cell = [[_CPCellDrawingTestLineCell alloc] initTextCell:@"Title"];

    [cell setLineBreakMode:CPLineBreakByClipping];
    [view setValue:CPCenterVerticalTextAlignment forThemeAttribute:@"vertical-alignment"];
    [cell drawWithFrame:CGRectMake(0.0, 10.0, 100.0, 41.0) inView:view];

    var style = [view _cellDrawingElement:@"title" forCell:cell].style;

    [self assert:@"23px" equals:style.top];
    [self assert:@"15px" equals:style.height];
    [self assert:@"15px" equals:style.lineHeight];
}

- (void)testABottomTitleIsOneLineHighAtTheBottom
{
    var cell = [[_CPCellDrawingTestLineCell alloc] initTextCell:@"Title"];

    [cell setLineBreakMode:CPLineBreakByClipping];
    [view setValue:CPBottomVerticalTextAlignment forThemeAttribute:@"vertical-alignment"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 40.0) inView:view];

    var style = [view _cellDrawingElement:@"title" forCell:cell].style;

    [self assert:@"25px" equals:style.top];
    [self assert:@"15px" equals:style.height];
}

- (void)testACentredWrappingTitleTakesTheHeightOfItsLines
{
    var cell = [[_CPCellDrawingTestLineCell alloc] initTextCell:@"Title"];

    [cell setLineBreakMode:CPLineBreakByWordWrapping];
    [view setValue:CPCenterVerticalTextAlignment forThemeAttribute:@"vertical-alignment"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 40.0) inView:view];

    var style = [view _cellDrawingElement:@"title" forCell:cell].style;

    [self assert:@"5px" equals:style.top];
    [self assert:@"30px" equals:style.height];
}

- (void)testATitleTallerThanItsRectangleStartsAtTheTop
{
    var cell = [[_CPCellDrawingTestLineCell alloc] initTextCell:@"Title"];

    [cell setLineBreakMode:CPLineBreakByClipping];
    [view setValue:CPCenterVerticalTextAlignment forThemeAttribute:@"vertical-alignment"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 10.0) inView:view];

    var style = [view _cellDrawingElement:@"title" forCell:cell].style;

    [self assert:@"0px" equals:style.top];
    [self assert:@"10px" equals:style.height];
}

- (void)testTheVerticalAlignmentComesFromTheStateOfTheCell
{
    var cell = [[_CPCellDrawingTestLineCell alloc] initTextCell:@"Title"];

    [view setValue:CPCenterVerticalTextAlignment forThemeAttribute:@"vertical-alignment"];
    [view setValue:CPTopVerticalTextAlignment forThemeAttribute:@"vertical-alignment" inState:CPThemeStateDisabled];
    [cell setEnabled:NO];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 40.0) inView:view];

    [self assert:@"0px" equals:[view _cellDrawingElement:@"title" forCell:cell].style.top];
}

// MARK: - Text shadow

- (void)testWithoutAThemeShadowTheTitleHasNone
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:@"" equals:[view _cellDrawingElement:@"title" forCell:cell].style.textShadow];
}

- (void)testTheThemeShadowIsDrawnUnblurredAtItsOffset
{
    var cell = [[CPCell alloc] initTextCell:@"Title"];

    [view setValue:[CPColor whiteColor] forThemeAttribute:@"text-shadow-color"];
    [view setValue:CGSizeMake(0.0, 1.0) forThemeAttribute:@"text-shadow-offset"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:@"0px 1px 0px " + [[CPColor whiteColor] cssString] equals:[view _cellDrawingElement:@"title" forCell:cell].style.textShadow];
}

- (void)testTheShadowComesFromTheStateOfTheCell
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [view setValue:[CPColor blackColor] forThemeAttribute:@"text-shadow-color" inState:CPThemeStateHighlighted];
    [view setValue:CGSizeMake(1.0, 2.0) forThemeAttribute:@"text-shadow-offset" inState:CPThemeStateHighlighted];
    [cell drawWithFrame:frame inView:view];

    var style = [view _cellDrawingElement:@"title" forCell:cell].style;

    [self assert:@"" equals:style.textShadow message:@"normal"];

    [cell setHighlighted:YES];
    [cell drawWithFrame:frame inView:view];

    [self assert:@"1px 2px 0px " + [[CPColor blackColor] cssString] equals:style.textShadow message:@"highlighted"];
}

// MARK: - Geometry

- (void)testTheDrawingRectangleIsInsetByTheBorderOrBezel
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        bounds = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [self assertRect:bounds equals:[cell drawingRectForBounds:bounds]];

    [cell setBordered:YES];
    [self assertRect:CGRectMake(1.0, 1.0, 98.0, 18.0) equals:[cell drawingRectForBounds:bounds]];

    [cell setBezeled:YES];
    [self assertRect:CGRectMake(2.0, 2.0, 96.0, 16.0) equals:[cell drawingRectForBounds:bounds]];
}

- (void)testAThemeContentInsetReplacesTheBorderInset
{
    var cell = [[CPActionCell alloc] initTextCell:@"Title"];

    [view setValue:CGInsetMake(4.0, 5.0, 6.0, 7.0) forThemeAttribute:@"content-inset"];
    [cell setControlView:view];
    [cell setBezeled:YES];

    [self assertRect:CGRectMake(7.0, 4.0, 88.0, 10.0) equals:[cell drawingRectForBounds:CGRectMake(0.0, 0.0, 100.0, 20.0)]];
}

- (void)testTheTitleRectangleOfATextCell
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        bounds = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [self assertRect:bounds equals:[cell titleRectForBounds:bounds]];

    [cell setBezeled:YES];
    [self assertRect:CGRectMake(5.0, 3.0, 90.0, 14.0) equals:[cell titleRectForBounds:bounds]];
    [self assertRect:bounds equals:[cell imageRectForBounds:bounds]];
}

- (void)testTheImageRectangleOfAnImageCell
{
    var cell = [[CPCell alloc] initImageCell:[self image]],
        bounds = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [cell setBordered:YES];

    [self assertRect:CGRectMake(4.0, 2.0, 92.0, 16.0) equals:[cell imageRectForBounds:bounds]];
    [self assertRect:bounds equals:[cell titleRectForBounds:bounds]];
}

- (void)testCellSizes
{
    var nullCell = [[CPCell alloc] init],
        emptyImageCell = [[CPCell alloc] initImageCell:nil],
        imageCell = [[CPCell alloc] initImageCell:[self image]],
        textCell = [[CPCell alloc] initTextCell:@""];

    [self assertSize:CGSizeMake(10000.0, 10000.0) equals:[nullCell cellSize]];
    [self assertSize:CGSizeMake(30.0, 40.0) equals:[nullCell cellSizeForBounds:CGRectMake(0.0, 0.0, 30.0, 40.0)]];
    [self assertSize:CGSizeMakeZero() equals:[emptyImageCell cellSize]];

    [imageCell setBordered:YES];
    [self assertSize:CGSizeMake(24.0, 20.0) equals:[imageCell cellSize]];

    [textCell setBezeled:YES];
    [self assertSize:CGSizeMake(10.0, 6.0) equals:[textCell cellSize]];
}

// MARK: - Hit testing

- (void)testHitTestingAnImageCell
{
    var cell = [[CPCell alloc] initImageCell:[self image]],
        frame = CGRectMake(0.0, 0.0, 40.0, 30.0);

    [self assert:CPCellHitContentArea equals:[cell hitTestForEvent:[self eventAt:CGPointMake(20.0, 15.0)] inRect:frame ofView:view]];
    [self assert:CPCellHitNone equals:[cell hitTestForEvent:[self eventAt:CGPointMake(2.0, 2.0)] inRect:frame ofView:view]];
}

- (void)testHitTestingATextCell
{
    var cell = [[CPCell alloc] initTextCell:@"Title"],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0),
        inside = [self eventAt:CGPointMake(50.0, 10.0)];

    [self assert:(CPCellHitContentArea | CPCellHitEditableTextArea) equals:[cell hitTestForEvent:inside inRect:frame ofView:view]];
    [self assert:CPCellHitNone equals:[cell hitTestForEvent:[self eventAt:CGPointMake(150.0, 10.0)] inRect:frame ofView:view]];

    [cell setEnabled:NO];
    [self assert:CPCellHitContentArea equals:[cell hitTestForEvent:inside inRect:frame ofView:view]];

    [cell setStringValue:@""];
    [self assert:CPCellHitNone equals:[cell hitTestForEvent:inside inRect:frame ofView:view]];
}

- (void)testHitTestingANullCell
{
    var cell = [[CPCell alloc] init],
        event = [self eventAt:CGPointMake(5.0, 5.0)];

    [self assert:(CPCellHitContentArea | CPCellHitTrackableArea) equals:[cell hitTestForEvent:event inRect:CGRectMake(0.0, 0.0, 10.0, 10.0) ofView:view]];

    [cell setEnabled:NO];
    [self assert:CPCellHitContentArea equals:[cell hitTestForEvent:event inRect:CGRectMake(0.0, 0.0, 10.0, 10.0) ofView:view]];
}

@end

/*
    A view with the theme attributes that a cell reads, which counts the
    requests to lay it out again.
*/
@implementation _CPCellDrawingTestView : CPView
{
    int _layoutRequests;
}

+ (CPString)defaultThemeClass
{
    return @"cell-drawing-test-view";
}

+ (CPDictionary)themeAttributes
{
    return @{
        @"font": [CPNull null],
        @"text-color": [CPNull null],
        @"alignment": [CPNull null],
        @"line-break-mode": [CPNull null],
        @"bezel-color": [CPNull null],
        @"border-color": [CPNull null],
        @"content-inset": [CPNull null],
        @"vertical-alignment": [CPNull null],
        @"text-shadow-color": [CPNull null],
        @"text-shadow-offset": [CPNull null]
    };
}

- (void)resetLayoutRequests
{
    _layoutRequests = 0;
}

- (int)layoutRequests
{
    return _layoutRequests || 0;
}

- (void)setNeedsLayout
{
    _layoutRequests = (_layoutRequests || 0) + 1;

    [super setNeedsLayout];
}

@end

/*
    A cell that records the drawing appearance in which it draws its title.
*/
@implementation _CPCellDrawingTestAppearanceCell : CPCell
{
    CPString _drawingAppearanceName;
}

- (CPString)drawingAppearanceName
{
    return _drawingAppearanceName;
}

- (void)_drawTitleWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    _drawingAppearanceName = [[CPAppearance currentDrawingAppearance] name];

    [super _drawTitleWithFrame:aFrame inView:aView];
}

@end

/*
    A text cell whose lines are 15 points high and whose wrapped text is two
    lines high, because the test environment has no DOM to measure text.
*/
@implementation _CPCellDrawingTestLineCell : CPCell
{
}

- (float)_titleLineHeight
{
    return 15.0;
}

- (float)_titleHeightOfString:(CPString)aString forWidth:(float)aWidth
{
    return 30.0;
}

@end
