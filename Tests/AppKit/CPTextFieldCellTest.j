/*
 * CPTextFieldCellTest.j
 * AppKit Tests
 *
 * Tests of CPTextFieldCell: its defaults, which follow canonical AppKit's
 * NSTextFieldCell (macOS 27.3), its placeholder, also while editing, its
 * colours, theme state, drawing, field editor set-up, copying and
 * coding. The test environment has no DOM: the drawing elements are plain
 * objects with the same style properties.
 */

@import <AppKit/AppKit.j>

@class _CPTextFieldCellTestEditor
@class _CPTextFieldCellTestView

@implementation CPTextFieldCellTest : OJTestCase
{
    CPView  view;
}

- (void)setUp
{
    /* Sets the global CPApp, which AppKit uses. */
    [[CPApplication alloc] init];

    view = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)];
}

- (JSObject)element:(CPString)aName of:(CPCell)aCell
{
    return [view _cellDrawingElement:aName forCell:aCell];
}

// MARK: - Initializing

- (void)testInitMakesATextCellWithTheValueField
{
    var cell = [[CPTextFieldCell alloc] init];

    [self assert:CPTextCellType equals:[cell type]];
    [self assert:@"Field" equals:[cell stringValue]];
}

- (void)testInitTextCellKeepsItsString
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [self assert:CPTextCellType equals:[cell type]];
    [self assert:@"Text" equals:[cell stringValue]];
}

- (void)testInitImageCellStillMakesATextCell
{
    var cell = [[CPTextFieldCell alloc] initImageCell:[[CPImage alloc] init]];

    [self assert:CPTextCellType equals:[cell type]];
    [self assertNull:[cell image]];
}

- (void)testTheDefaultsAreCanonicalAppKits
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [self assert:[CPColor controlTextColor] equals:[cell textColor]];
    [self assert:[CPColor textBackgroundColor] equals:[cell backgroundColor]];
    [self assertFalse:[cell drawsBackground]];
    [self assert:CPTextFieldSquareBezel equals:[cell bezelStyle]];
    [self assertFalse:[cell isBezeled]];
    [self assertFalse:[cell isEditable]];
    [self assertFalse:[cell isSelectable]];
    [self assertNull:[cell placeholderString]];
    [self assertNull:[cell placeholderAttributedString]];
    [self assertNull:[cell allowedInputSourceLocales]];
    [self assertFalse:[cell isOpaque]];
}

// MARK: - Attributes

- (void)testTheCellIsNeverOpaque
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [cell setBackgroundColor:[CPColor redColor]];
    [cell setDrawsBackground:YES];

    [self assertFalse:[cell isOpaque]];
}

- (void)testABezelStyleDoesNotMakeTheCellBezeled
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [cell setBezelStyle:CPTextFieldRoundedBezel];

    [self assert:CPTextFieldRoundedBezel equals:[cell bezelStyle]];
    [self assertFalse:[cell isBezeled]];
}

- (void)testTheTextColourCanBeCleared
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [cell setTextColor:nil];

    [self assertNull:[cell textColor]];
}

- (void)testEachPlaceholderClearsTheOther
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Plain"];
    [cell setPlaceholderAttributedString:[[CPAttributedString alloc] initWithString:@"Attributed"]];

    [self assertNull:[cell placeholderString]];
    [self assert:@"Attributed" equals:[[cell placeholderAttributedString] string]];

    [cell setPlaceholderString:@"Plain again"];

    [self assert:@"Plain again" equals:[cell placeholderString]];
    [self assertNull:[cell placeholderAttributedString]];
}

- (void)testTheInputSourceLocalesAreCopied
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"],
        locales = [@"en"];

    [cell setAllowedInputSourceLocales:locales];
    locales.push(@"fr");

    [self assert:[@"en"] equals:[cell allowedInputSourceLocales]];
}

// MARK: - Drawing

- (void)testAnEmptyCellDrawsItsPlaceholderInThePlaceholderColour
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Search"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var title = [self element:@"title" of:cell];

    [self assert:@"Search" equals:title.textContent];
    [self assert:[[CPColor placeholderTextColor] cssString] equals:title.style.color];
}

- (void)testAValueReplacesThePlaceholder
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Search"];
    [cell setStringValue:@"Found"];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    var title = [self element:@"title" of:cell];

    [self assert:@"Found" equals:title.textContent];
    [self assert:[[CPColor controlTextColor] cssString] equals:title.style.color];
}

- (void)testAnAttributedPlaceholderDrawsItsCharacters
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderAttributedString:[[CPAttributedString alloc] initWithString:@"Attributed"]];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:@"Attributed" equals:[self element:@"title" of:cell].textContent];
}

- (void)testAnEnabledCellDrawsItsTextColour
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [cell setTextColor:[CPColor blueColor]];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:[[CPColor blueColor] cssString] equals:[self element:@"title" of:cell].style.color];
}

- (void)testADisabledCellDrawsTheDisabledColour
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [cell setTextColor:[CPColor blueColor]];
    [cell setEnabled:NO];
    [cell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    [self assert:[[CPColor disabledControlTextColor] cssString] equals:[self element:@"title" of:cell].style.color];
}

- (void)testTheBackgroundIsDrawnOnlyWhenAsked
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"],
        frame = CGRectMake(10.0, 5.0, 100.0, 20.0);

    [cell setBackgroundColor:[CPColor redColor]];
    [cell drawWithFrame:frame inView:view];

    var background = [self element:@"background" of:cell];

    [self assert:@"none" equals:background.style.display];

    [cell setDrawsBackground:YES];
    [cell drawWithFrame:frame inView:view];

    [self assert:@"" equals:background.style.display];
    [self assert:@"10px" equals:background.style.left];
    [self assert:@"100px" equals:background.style.width];
    [self assert:[[CPColor redColor] cssString] equals:background.style.background];
}

// MARK: - Theme state

- (void)testTheCellsSettingsReplaceTheViewsTextFieldStates
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [themedView setThemeState:CPThemeStateBezeled];
    [themedView setThemeState:CPThemeStateBordered];
    [themedView setThemeState:CPTextFieldStateRounded];
    [themedView setThemeState:CPThemeStateEditable];
    [themedView setThemeState:CPTextFieldStatePlaceholder];

    var state = [cell _themeStateInView:themedView];

    [self assertFalse:state.hasThemeState(CPThemeStateBezeled) message:@"bezeled"];
    [self assertFalse:state.hasThemeState(CPThemeStateBordered) message:@"bordered"];
    [self assertFalse:state.hasThemeState(CPTextFieldStateRounded) message:@"rounded"];
    [self assertFalse:state.hasThemeState(CPThemeStateEditable) message:@"editable"];
    [self assertFalse:state.hasThemeState(CPTextFieldStatePlaceholder) message:@"placeholder"];

    [cell setBezeled:YES];
    [cell setBezelStyle:CPTextFieldRoundedBezel];
    [cell setEditable:YES];
    [cell setPlaceholderString:@"Placeholder"];
    [cell setStringValue:@""];

    state = [cell _themeStateInView:themedView];

    [self assertTrue:state.hasThemeState(CPThemeStateBezeled) message:@"bezeled"];
    [self assertFalse:state.hasThemeState(CPThemeStateBordered) message:@"bordered"];
    [self assertTrue:state.hasThemeState(CPTextFieldStateRounded) message:@"rounded"];
    [self assertTrue:state.hasThemeState(CPThemeStateEditable) message:@"editable"];
    [self assertTrue:state.hasThemeState(CPTextFieldStatePlaceholder) message:@"placeholder"];

    /* A cell has a border or a bezel, not both. */
    [cell setBordered:YES];

    state = [cell _themeStateInView:themedView];

    [self assertTrue:state.hasThemeState(CPThemeStateBordered) message:@"bordered after the border"];
    [self assertFalse:state.hasThemeState(CPThemeStateBezeled) message:@"bezeled after the border"];
}

- (void)testTheViewsOtherStatesStay
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [themedView setThemeState:CPThemeStateTableDataView];
    [themedView setThemeState:CPThemeStateEditing];

    var state = [cell _themeStateInView:themedView];

    [self assertTrue:state.hasThemeState(CPThemeStateTableDataView) message:@"table data view"];
    [self assertTrue:state.hasThemeState(CPThemeStateEditing) message:@"editing"];
}

- (void)testThePlaceholderTakesTheThemesPlaceholderColour
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@""],
        frame = CGRectMake(0.0, 0.0, 100.0, 20.0);

    [themedView setValue:[CPColor blueColor] forThemeAttribute:@"text-color"];
    [themedView setValue:[CPColor redColor] forThemeAttribute:@"text-color" inState:CPTextFieldStatePlaceholder];

    /* The view's own placeholder state must not colour the value. */
    [themedView setThemeState:CPTextFieldStatePlaceholder];

    [cell setPlaceholderString:@"Search"];
    [cell drawWithFrame:frame inView:themedView];

    var title = [themedView _cellDrawingElement:@"title" forCell:cell];

    [self assert:[[CPColor redColor] cssString] equals:title.style.color message:@"placeholder"];

    [cell setStringValue:@"Found"];
    [cell drawWithFrame:frame inView:themedView];

    [self assert:[[CPColor blueColor] cssString] equals:title.style.color message:@"value"];
}

// MARK: - Editing by the control view

- (void)testAControlViewThatEditsTheTextHidesTheTitle
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [self assert:@"" equals:[self titleOf:cell drawnIn:view].style.display message:@"before editing"];

    [cell _setTextEditingControlView:view];

    [self assert:@"none" equals:[self titleOf:cell drawnIn:view].style.display message:@"while editing"];

    [cell _setTextEditingControlView:nil];

    [self assert:@"" equals:[self titleOf:cell drawnIn:view].style.display message:@"after editing"];
}

- (void)testAnEmptyCellEditedByItsControlViewShowsItsPlaceholderUntilAValueArrives
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Search"];
    [cell _setTextEditingControlView:view];

    var title = [self titleOf:cell drawnIn:view];

    [self assert:@"" equals:title.style.display message:@"empty"];
    [self assert:@"Search" equals:title.textContent];

    [cell setStringValue:@"a"];

    [self assert:@"none" equals:[self titleOf:cell drawnIn:view].style.display message:@"with a value"];
}

- (void)testOtherViewsStillShowTheTitle
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"],
        otherView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)];

    [cell _setTextEditingControlView:view];

    [self assert:@"" equals:[self titleOf:cell drawnIn:otherView].style.display];
}

- (void)testSettingTheEditingViewLaysItOutAgain
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"],
        editingView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)];

    [editingView resetLayoutRequests];
    [cell _setTextEditingControlView:editingView];

    [self assert:1 equals:[editingView layoutRequests] message:@"set"];

    [editingView resetLayoutRequests];
    [cell _setTextEditingControlView:nil];

    [self assert:1 equals:[editingView layoutRequests] message:@"cleared"];
}

// MARK: - Bezel and background

- (void)testTheThemesBezelColourIsDrawnWhetherOrNotTheCellIsBezeled
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [themedView setValue:[CPColor redColor] forThemeAttribute:@"bezel-color"];
    [cell drawWithFrame:CGRectMake(10.0, 5.0, 100.0, 20.0) inView:themedView];

    var bezel = [themedView _cellDrawingElement:@"border" forCell:cell];

    [self assert:@"" equals:bezel.style.display];
    [self assert:[[CPColor redColor] cssString] equals:bezel.style.background];
}

- (void)testTheBezelColourComesFromTheStateOfTheCell
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"],
        frame = CGRectMake(10.0, 5.0, 100.0, 20.0);

    [themedView setValue:[CPColor redColor] forThemeAttribute:@"bezel-color"];
    [themedView setValue:[CPColor blueColor] forThemeAttribute:@"bezel-color" inState:CPThemeStateBordered];

    [cell setBordered:YES];
    [cell drawWithFrame:frame inView:themedView];

    [self assert:[[CPColor blueColor] cssString] equals:[themedView _cellDrawingElement:@"border" forCell:cell].style.background];
}

- (void)testAPlainBezelLiesAtTheBezelInset
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [themedView setValue:[CPColor redColor] forThemeAttribute:@"bezel-color"];
    [themedView setValue:CGInsetMake(2.0, 4.0, 4.0, 5.0) forThemeAttribute:@"bezel-inset"];
    [cell drawWithFrame:CGRectMake(10.0, 5.0, 100.0, 20.0) inView:themedView];

    var style = [themedView _cellDrawingElement:@"border" forCell:cell].style;

    [self assert:@"15px" equals:style.left];
    [self assert:@"7px" equals:style.top];
    [self assert:@"91px" equals:style.width];
    [self assert:@"14px" equals:style.height];
}

- (void)testACSSBezelCoversTheFrame
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [themedView setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"white" }] forThemeAttribute:@"bezel-color"];
    [themedView setValue:CGInsetMake(2.0, 4.0, 4.0, 5.0) forThemeAttribute:@"bezel-inset"];
    [cell drawWithFrame:CGRectMake(10.0, 5.0, 100.0, 20.0) inView:themedView];

    var style = [themedView _cellDrawingElement:@"border" forCell:cell].style;

    [self assert:@"10px" equals:style.left];
    [self assert:@"5px" equals:style.top];
    [self assert:@"100px" equals:style.width];
    [self assert:@"20px" equals:style.height];
}

- (void)testTheBackgroundLiesInTheBezelAtTheBackgroundInset
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [themedView setValue:[CPColor colorWithCSSDictionary:@{ @"background-color": @"white" }] forThemeAttribute:@"bezel-color"];
    [themedView setValue:CGInsetMake(1.0, 3.0, 3.0, 1.0) forThemeAttribute:@"background-inset"];

    [cell setBezeled:YES];
    [cell setBackgroundColor:[CPColor yellowColor]];
    [cell setDrawsBackground:YES];
    [cell drawWithFrame:CGRectMake(10.0, 5.0, 100.0, 20.0) inView:themedView];

    var style = [themedView _cellDrawingElement:@"background" forCell:cell].style;

    /* The frame is relative to the bezel, which covers the cell's frame. */
    [self assert:@"" equals:style.display];
    [self assert:@"1px" equals:style.left];
    [self assert:@"1px" equals:style.top];
    [self assert:@"96px" equals:style.width];
    [self assert:@"16px" equals:style.height];
    [self assert:[[CPColor yellowColor] cssString] equals:style.background];
}

- (void)testTheThemesContentInsetIsTheWholeTitleInset
{
    var themedView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [themedView setValue:CGInsetMake(1.0, 3.0, 3.0, 5.0) forThemeAttribute:@"content-inset"];
    [cell setBezeled:YES];
    [cell setControlView:themedView];

    var titleRect = [cell titleRectForBounds:CGRectMake(0.0, 0.0, 100.0, 22.0)];

    [self assertTrue:CGRectEqualToRect(CGRectMake(5.0, 1.0, 92.0, 18.0), titleRect) message:@"title rect " + CPStringFromRect(titleRect)];
}

// MARK: - Field editor

- (void)testTheFieldEditorGetsTheTextColourAndNoBackground
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"],
        editor = [[_CPTextFieldCellTestEditor alloc] initWithFrame:CGRectMakeZero()];

    [cell setTextColor:[CPColor blueColor]];
    [cell setBackgroundColor:[CPColor yellowColor]];
    [cell setDrawsBackground:YES];
    [cell setEnabled:NO];

    [self assert:editor same:[cell setUpFieldEditorAttributes:editor]];
    [self assert:[CPColor blueColor] equals:[editor textColor]];
    [self assertFalse:[editor drawsBackground]];
}

// MARK: - Placeholder while editing

/*
    Starts editing aCell in a new themed view with a new editor, and returns
    the view; the editor is the view's only subview.
*/
- (_CPTextFieldCellTestView)edit:(CPTextFieldCell)aCell
{
    var editingView = [[_CPTextFieldCellTestView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)],
        editor = [[_CPTextFieldCellTestEditor alloc] initWithFrame:CGRectMakeZero()];

    [aCell setEditable:YES];
    [aCell editWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:editingView editor:editor delegate:nil event:nil];
    [editingView resetLayoutRequests];

    return editingView;
}

- (JSObject)titleOf:(CPTextFieldCell)aCell drawnIn:(CPView)aView
{
    [aCell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:aView];

    return [aView _cellDrawingElement:@"title" forCell:aCell];
}

- (void)testAnEmptyCellKeepsItsPlaceholderAsEditingBegins
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Search"];

    var editingView = [self edit:cell],
        title = [self titleOf:cell drawnIn:editingView];

    [self assert:@"" equals:title.style.display];
    [self assert:@"Search" equals:title.textContent];
}

- (void)testTheFirstCharacterTypedHidesThePlaceholder
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Search"];

    var editingView = [self edit:cell];

    [self assert:@"" equals:[self titleOf:cell drawnIn:editingView].style.display message:@"before typing"];

    [editingView resetLayoutRequests];
    [[editingView subviews][0] typeString:@"a"];

    [self assert:1 equals:[editingView layoutRequests] message:@"layout requests"];
    [self assert:@"none" equals:[self titleOf:cell drawnIn:editingView].style.display message:@"after typing"];
}

- (void)testDeletingEveryCharacterShowsThePlaceholderAgain
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Found"];

    [cell setPlaceholderString:@"Search"];

    var editingView = [self edit:cell];

    /* A title hidden on its first drawing in a view has no element. */
    [self assertNull:[self titleOf:cell drawnIn:editingView] message:@"with text"];

    [[editingView subviews][0] replaceString:@""];

    var title = [self titleOf:cell drawnIn:editingView];

    [self assert:@"" equals:title.style.display message:@"emptied"];
    [self assert:@"Search" equals:title.textContent];
}

- (void)testAChangeThatKeepsThePlaceholderHiddenDoesNotLayOutAgain
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Search"];

    var editingView = [self edit:cell],
        editor = [editingView subviews][0];

    [editor typeString:@"a"];
    [editingView resetLayoutRequests];
    [editor typeString:@"b"];

    [self assert:0 equals:[editingView layoutRequests]];
}

- (void)testACellWithoutAPlaceholderHidesItsTitleWhileEditing
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""],
        editingView = [self edit:cell];

    /* A title hidden on its first drawing in a view has no element. */
    [self assertNull:[self titleOf:cell drawnIn:editingView]];
}

- (void)testEndingEditingStopsFollowingTheEditor
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Search"];

    var editingView = [self edit:cell],
        editor = [editingView subviews][0];

    [cell endEditing:editor];
    [editingView resetLayoutRequests];
    [editor typeString:@"a"];

    [self assert:0 equals:[editingView layoutRequests]];
}

// MARK: - Copying and coding

- (void)testACopyKeepsTheSettings
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Placeholder"];
    [cell setBezelStyle:CPTextFieldRoundedBezel];
    [cell setDrawsBackground:YES];
    [cell setAllowedInputSourceLocales:[@"en"]];

    var copy = [cell copy];

    [self assert:@"Placeholder" equals:[copy placeholderString]];
    [self assert:CPTextFieldRoundedBezel equals:[copy bezelStyle]];
    [self assertTrue:[copy drawsBackground]];
    [self assert:[@"en"] equals:[copy allowedInputSourceLocales]];
}

- (void)testCodingKeepsTheSettings
{
    var cell = [[CPTextFieldCell alloc] initTextCell:@"Text"];

    [cell setTextColor:[CPColor blueColor]];
    [cell setBackgroundColor:[CPColor yellowColor]];
    [cell setDrawsBackground:YES];
    [cell setBezelStyle:CPTextFieldRoundedBezel];
    [cell setPlaceholderString:@"Placeholder"];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:cell]];

    [self assert:@"Text" equals:[decoded stringValue]];
    [self assert:[[CPColor blueColor] cssString] equals:[[decoded textColor] cssString]];
    [self assert:[[CPColor yellowColor] cssString] equals:[[decoded backgroundColor] cssString]];
    [self assertTrue:[decoded drawsBackground]];
    [self assert:CPTextFieldRoundedBezel equals:[decoded bezelStyle]];
    [self assert:@"Placeholder" equals:[decoded placeholderString]];
}

@end

/*
    A field editor that records the attributes the cell sets.
*/
@implementation _CPTextFieldCellTestEditor : CPText
{
    CPColor     _editorTextColor        @accessors(property=textColor);
    CPColor     _editorBackgroundColor  @accessors(property=backgroundColor);
    BOOL        _editorDrawsBackground  @accessors(property=drawsBackground);
    CPString    _editorString;
}

- (CPString)string
{
    return _editorString || @"";
}

- (void)replaceCharactersInRange:(CPRange)aRange withString:(CPString)aString
{
    var string = [self string];

    _editorString = string.substring(0, aRange.location) + aString + string.substring(CPMaxRange(aRange));
}

/*
    Adds aString at the end of the text, and posts the change, as a field
    editor does when the user types.
*/
- (void)typeString:(CPString)aString
{
    [self replaceCharactersInRange:CPMakeRange([[self string] length], 0) withString:aString];
    [[CPNotificationCenter defaultCenter] postNotificationName:CPTextDidChangeNotification object:self];
}

/*
    Replaces the whole text with aString, and posts the change.
*/
- (void)replaceString:(CPString)aString
{
    [self setString:aString];
    [[CPNotificationCenter defaultCenter] postNotificationName:CPTextDidChangeNotification object:self];
}

/* CPText is abstract; the cell sends these to every field editor. */
- (void)setFont:(CPFont)aFont
{
}

- (void)setEditable:(BOOL)flag
{
}

- (void)setSelectable:(BOOL)flag
{
}

@end

/*
    A view with the theme attributes of a text field that the cell reads,
    which counts the requests to lay it out again.
*/
@implementation _CPTextFieldCellTestView : CPView
{
    int _layoutRequests;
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

+ (CPString)defaultThemeClass
{
    return @"text-field-cell-test-view";
}

+ (CPDictionary)themeAttributes
{
    return @{
        @"text-color": [CPNull null],
        @"bezel-color": [CPNull null],
        @"bezel-inset": [CPNull null],
        @"background-inset": [CPNull null],
        @"content-inset": [CPNull null]
    };
}

@end
