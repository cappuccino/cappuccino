/*
 * CPPathControlTest.j
 * AppKit Tests
 *
 * Tests of the path control family: CPPathControl, CPPathCell,
 * CPPathComponentCell and CPPathControlItem. The defaults follow
 * canonical AppKit's (macOS 27.3, by probe).
 */

@import <AppKit/AppKit.j>

@class _CPPathControlTestTarget

@implementation CPPathControlTest : OJTestCase
{
    /* Connected by Resources/PathControlFromCib.cib */
    CPPathControl   cibStandardPathControl;
    CPPathControl   cibPopUpPathControl;
}

- (void)setUp
{
    /* Sets the global CPApp, which AppKit uses. */
    [[CPApplication alloc] init];
}

// MARK: - Constants and classes

- (void)testThePathStylesHaveCanonicalValues
{
    [self assert:0 equals:CPPathStyleStandard];
    [self assert:1 equals:CPPathStyleNavigationBar];
    [self assert:2 equals:CPPathStylePopUp];
}

- (void)testTheClassesDescendAsInCanonicalAppKit
{
    [self assert:[CPControl class] equals:[CPPathControl superclass]];
    [self assert:[CPActionCell class] equals:[CPPathCell superclass]];
    [self assert:[CPTextFieldCell class] equals:[CPPathComponentCell superclass]];
    [self assert:[CPObject class] equals:[CPPathControlItem superclass]];
}

- (void)testTheCellClasses
{
    [self assert:[CPPathCell class] equals:[CPPathControl cellClass]];
    [self assert:[CPPathComponentCell class] equals:[CPPathCell pathComponentCellClass]];
}

// MARK: - Defaults

- (void)testANewControlHasCanonicalDefaults
{
    var control = [[CPPathControl alloc] initWithFrame:CGRectMake(0.0, 0.0, 400.0, 22.0)];

    [self assert:CPPathStyleStandard equals:[control pathStyle]];
    [self assertTrue:[control isEditable]];
    [self assertNull:[control allowedTypes]];
    [self assertNull:[control placeholderString]];
    [self assertNull:[control placeholderAttributedString]];
    [self assertNull:[control backgroundColor]];
    [self assertNull:[control URL]];
    [self assertNull:[control menu]];
    [self assertNull:[control clickedPathItem]];
    [self assertNull:[control doubleAction]];
    [self assertNull:[control delegate]];
    [self assert:[] equals:[control pathItems]];
}

- (void)testANewPathCellHasCanonicalDefaults
{
    var cell = [[CPPathCell alloc] init];

    [self assert:CPPathStyleStandard equals:[cell pathStyle]];
    [self assertNull:[cell URL]];
    [self assertNull:[cell allowedTypes]];
    [self assertNull:[cell backgroundColor]];
    [self assertNull:[cell placeholderString]];
    [self assertNull:[cell clickedPathComponentCell]];
    [self assertNull:[cell doubleAction]];
    [self assert:[] equals:[cell pathComponentCells]];
    [self assert:CPLeftMouseUpMask equals:[cell sendActionOn:CPLeftMouseUpMask]];
}

/*
    The placeholder is drawn in the cell's font, so the cell must have one.
*/
- (void)testANewPathCellIsATextCellWithAFont
{
    var cell = [[CPPathCell alloc] init];

    [self assert:CPTextCellType equals:[cell type]];
    [self assertNotNull:[cell font]];
    [self assertNull:[cell objectValue]];
}

- (void)testAPathCellFindsNoComponentWithoutAPath
{
    var cell = [[CPPathCell alloc] init],
        view = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 22.0)];

    [self assertNull:[cell pathComponentCellAtPoint:CGPointMake(10.0, 10.0) withFrame:[view bounds] inView:view]];
    [self assertTrue:CGRectIsEmpty([cell rectOfPathComponentCell:[[CPPathComponentCell alloc] init] withFrame:[view bounds] inView:view])];
}

- (void)testANewComponentCellIsATextFieldCell
{
    var cell = [[CPPathComponentCell alloc] init];

    [self assert:CPTextCellType equals:[cell type]];
    [self assertNull:[cell image]];
    [self assertNull:[cell URL]];
}

- (void)testANewItemHasNoURL
{
    [self assertNull:[[[CPPathControlItem alloc] init] URL]];
}

// MARK: - Helpers

- (CPPathControl)control
{
    return [[CPPathControl alloc] initWithFrame:CGRectMake(0.0, 0.0, 400.0, 22.0)];
}

- (CPArray)titlesOf:(CPPathControl)aControl
{
    return [aControl pathItems].map(function(anItem) { return [anItem title]; });
}

- (CPArray)URLsOf:(CPPathControl)aControl
{
    return [aControl pathItems].map(function(anItem) { return [[anItem URL] absoluteString]; });
}

- (CPPathControlItem)itemTitled:(CPString)aTitle
{
    var item = [[CPPathControlItem alloc] init];

    [item setTitle:aTitle];

    return item;
}

// MARK: - The path from a URL or a string

- (void)testAWebURLGivesAComponentForEachElementOfItsPath
{
    var control = [self control],
        URL = [CPURL URLWithString:@"https://example.com/a/b/c.html"];

    [control setURL:URL];

    [self assert:[@"a", @"b", @"c.html"] equals:[self titlesOf:control]];
    [self assert:[@"https://example.com/a", @"https://example.com/a/b", @"https://example.com/a/b/c.html"] equals:[self URLsOf:control]];
    [self assert:URL equals:[control URL]];
    [self assert:URL equals:[control objectValue]];
}

- (void)testTitlesAreDecoded
{
    var control = [self control];

    [control setURL:[CPURL URLWithString:@"https://example.com/My%20Folder/File"]];

    [self assert:[@"My Folder", @"File"] equals:[self titlesOf:control]];
}

- (void)testAStringIsSplitOnSlashes
{
    var control = [self control];

    [control setObjectValue:@"/a/b/c"];

    [self assert:[@"a", @"b", @"c"] equals:[self titlesOf:control]];
    [self assert:@"/a/b/c" equals:[control objectValue]];
    [self assert:@"/a/b/c" equals:[[control URL] absoluteString]];
}

- (void)testAColonDoesNotSeparateAString
{
    var control = [self control];

    [control setObjectValue:@"a:b:c"];

    [self assert:[@"a:b:c"] equals:[self titlesOf:control]];
}

- (void)testNilClearsThePath
{
    var control = [self control];

    [control setURL:[CPURL URLWithString:@"https://example.com/a/b"]];
    [control setObjectValue:nil];

    [self assert:[] equals:[control pathItems]];
    [self assertNull:[control URL]];
}

- (void)testAnyOtherValueRaises
{
    var control = [self control];

    [self assertThrows:function()
    {
        [control setObjectValue:42];
    }];
}

// MARK: - Items

- (void)testANewItemIsTitledField
{
    [self assert:@"Field" equals:[[[CPPathControlItem alloc] init] title]];
}

- (void)testAnItemsTitlesFollowEachOther
{
    var item = [[CPPathControlItem alloc] init];

    [item setTitle:@"Plain"];
    [self assert:@"Plain" equals:[[item attributedTitle] string]];

    [item setAttributedTitle:[[CPAttributedString alloc] initWithString:@"Attributed"]];
    [self assert:@"Attributed" equals:[item title]];
}

- (void)testTheControlKeepsTheItemsAndCopiesTheArray
{
    var control = [self control],
        items = [[self itemTitled:@"One"], [self itemTitled:@"Two"]];

    [control setPathItems:items];

    var kept = [control pathItems];

    [self assert:items[0] same:kept[0]];
    [self assert:kept[1] same:[control pathItems][1]];

    items.push([self itemTitled:@"Three"]);

    [self assert:2 equals:[[control pathItems] count]];
}

- (void)testSettingItemsKeepsTheURL
{
    var control = [self control],
        URL = [CPURL URLWithString:@"https://example.com/a"];

    [control setURL:URL];
    [control setPathItems:[[self itemTitled:@"One"]]];

    [self assert:URL equals:[control URL]];
    [self assertNull:[[control pathItems][0] URL]];
}

- (void)testAnItemAndItsComponentCellShareTheirTitle
{
    var control = [self control],
        item = [self itemTitled:@"One"];

    [control setPathItems:[item]];

    var cell = [control pathComponentCells][0];

    [item setTitle:@"Changed"];
    [self assert:@"Changed" equals:[cell stringValue]];

    [cell setStringValue:@"From the cell"];
    [self assert:@"From the cell" equals:[item title]];
}

- (void)testComponentCellsSetOnTheCellBecomeItems
{
    var control = [self control],
        first = [[CPPathComponentCell alloc] initTextCell:@"A"],
        second = [[CPPathComponentCell alloc] initTextCell:@"B"];

    [second setURL:[CPURL URLWithString:@"https://example.com/b"]];
    [[control cell] setPathComponentCells:[first, second]];

    [self assert:[@"A", @"B"] equals:[self titlesOf:control]];
    [self assertNull:[[control pathItems][0] URL]];
    [self assert:@"https://example.com/b" equals:[[[control pathItems][1] URL] absoluteString]];
    [self assert:first same:[control pathComponentCells][0]];
    [self assertNull:[control URL]];
}

// MARK: - Cell

- (void)testTheComponentCellsTakeTheControlViewAndSize
{
    var control = [self control];

    [control setURL:[CPURL URLWithString:@"https://example.com/a/b"]];
    [control setControlSize:CPSmallControlSize];

    var cell = [control pathComponentCells][0];

    [self assert:control same:[cell controlView]];
    [self assert:CPSmallControlSize equals:[cell controlSize]];
}

- (void)testACopyOfTheCellCopiesItsComponentCells
{
    var cell = [[CPPathCell alloc] init];

    [cell setURL:[CPURL URLWithString:@"https://example.com/a/b"]];

    var copy = [cell copy];

    [self assert:2 equals:[[copy pathComponentCells] count]];
    [self assertFalse:[copy pathComponentCells][0] === [cell pathComponentCells][0]];
    [self assert:[cell URL] equals:[copy URL]];
}

- (void)testCodingKeepsTheItemsTheURLAndTheStyle
{
    var control = [self control];

    [control setURL:[CPURL URLWithString:@"https://example.com/x/y"]];
    [control setPathStyle:CPPathStylePopUp];
    [control setPlaceholderString:@"No path"];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:control]];

    [self assert:[@"x", @"y"] equals:[self titlesOf:decoded]];
    [self assert:@"https://example.com/x/y" equals:[[decoded URL] absoluteString]];
    [self assert:CPPathStylePopUp equals:[decoded pathStyle]];
    [self assert:@"No path" equals:[decoded placeholderString]];
}

// MARK: - Control

- (void)testTheDraggingMasksDefaultToEverythingInsideAndNothingOutside
{
    var control = [self control];

    [self assert:CPDragOperationEvery equals:[control draggingSourceOperationMaskForLocal:YES]];
    [self assert:CPDragOperationNone equals:[control draggingSourceOperationMaskForLocal:NO]];

    [control setDraggingSourceOperationMask:CPDragOperationCopy forLocal:NO];

    [self assert:CPDragOperationCopy equals:[control draggingSourceOperationMaskForLocal:NO]];
}

- (void)testTheMenuIsTheViewsMenu
{
    var control = [self control],
        menu = [[CPMenu alloc] initWithTitle:@"Path"];

    [control setMenu:menu];

    [self assert:menu same:[control menu]];
}

- (void)testEditableCanBeTurnedOff
{
    var control = [self control];

    [control setEditable:NO];

    [self assertFalse:[control isEditable]];
}

// MARK: - Pop-up style

/*
    In the test environment text measures zero, and a title gets one point
    more than it measures. With an inset of 4 at each side, a component or
    an empty control's title is 9 points wide; the pop-up indicator adds
    49, and the pop-up style is 19 points high.

    Geometry is compared in its string form: OJTest compares objects with
    -isEqual:, which a plain structure such as a CGSize does not answer.
*/
- (CPPathControl)popUpControl
{
    var control = [self control];

    [control setValue:CGInsetMake(0.0, 4.0, 0.0, 4.0) forThemeAttribute:@"component-inset"];
    [control setValue:7.0 forThemeAttribute:@"separator-width"];
    [control setValue:CGSizeMake(-1.0, 22.0) forThemeAttribute:@"min-size"];
    [control setValue:CGSizeMake(-1.0, 19.0) forThemeAttribute:@"pop-up-min-size"];
    [control setValue:49.0 forThemeAttribute:@"pop-up-indicator-width"];
    [control setPathStyle:CPPathStylePopUp];

    return control;
}

- (void)testThePopUpStyleIsTheLastComponentAndTheIndicator
{
    var control = [self popUpControl];

    [control setObjectValue:@"a/b/c"];

    [self assert:CGStringFromSize(CGSizeMake(58.0, 19.0)) equals:CGStringFromSize([[control cell] cellSize])];
}

- (void)testThePopUpStyleLaysOutTheLastComponentOnly
{
    var control = [self popUpControl],
        cell = [control cell];

    [control setObjectValue:@"a/b/c"];

    var cells = [cell pathComponentCells],
        bounds = CGRectMake(0.0, 0.0, 58.0, 19.0);

    [self assertTrue:CGRectIsEmpty([cell rectOfPathComponentCell:cells[0] withFrame:bounds inView:control])];
    [self assertTrue:CGRectIsEmpty([cell rectOfPathComponentCell:cells[1] withFrame:bounds inView:control])];
    [self assert:CGStringFromRect(CGRectMake(0.0, 0.0, 9.0, 19.0)) equals:CGStringFromRect([cell rectOfPathComponentCell:cells[2] withFrame:bounds inView:control])];
}

/*
    The indicator is not part of the last component, as in canonical
    AppKit (macOS 27.3, by probe).
*/
- (void)testThePopUpIndicatorIsNoComponent
{
    var control = [self popUpControl],
        cell = [control cell];

    [control setObjectValue:@"a/b/c"];

    var bounds = CGRectMake(0.0, 0.0, 58.0, 19.0);

    [self assert:[cell pathComponentCells][2] same:[cell pathComponentCellAtPoint:CGPointMake(5.0, 10.0) withFrame:bounds inView:control]];
    [self assertNull:[cell pathComponentCellAtPoint:CGPointMake(50.0, 10.0) withFrame:bounds inView:control]];
}

/*
    An empty pop-up style control shows "Choose…" when it has no
    placeholder, so it is as wide as one with a one-component path.
*/
- (void)testAnEmptyPopUpStyleControlShowsATitle
{
    var control = [self popUpControl];

    [self assert:CGStringFromSize(CGSizeMake(58.0, 19.0)) equals:CGStringFromSize([[control cell] cellSize])];
}

- (void)testAnEmptyPopUpStyleControlShowsItsPlaceholder
{
    var control = [self popUpControl];

    [control setPlaceholderString:@"No path"];

    [self assert:CGStringFromSize(CGSizeMake(58.0, 19.0)) equals:CGStringFromSize([[control cell] cellSize])];
}

- (void)testAnEmptyStandardStyleControlWithoutPlaceholderHasNoSize
{
    var control = [self popUpControl];

    [control setPathStyle:CPPathStyleStandard];

    [self assert:CGStringFromSize(CGSizeMakeZero()) equals:CGStringFromSize([[control cell] cellSize])];
}

- (void)testThePopUpStyleTakesItsOwnHeight
{
    var control = [self popUpControl];

    [control setObjectValue:@"a/b/c"];
    [control setPathStyle:CPPathStyleStandard];

    [self assert:22.0 equals:[[control cell] cellSize].height];

    [control setPathStyle:CPPathStylePopUp];

    [self assert:19.0 equals:[[control cell] cellSize].height];
}

// MARK: - Pop-up menu

/*
    A press on a pop-up style control builds its menu and shows it to the
    delegates. The control is in no window, so the menu does not open, but
    its items act as they do when chosen.
*/
- (CPMenu)menuOfPopUpControl:(CPPathControl)aControl delegate:(_CPPathControlTestTarget)aDelegate
{
    [aControl setDelegate:aDelegate];
    [aControl mouseDown:[CPEvent mouseEventWithType:CPLeftMouseDown location:CGPointMake(5.0, 10.0) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:0]];

    return [aDelegate menu];
}

- (CPArray)titlesOfMenu:(CPMenu)aMenu
{
    return [aMenu itemArray].map(function(anItem) { return [anItem isSeparatorItem] ? @"---" : [anItem title]; });
}

- (CPMenuItem)itemTitled:(CPString)aTitle inMenu:(CPMenu)aMenu
{
    return [aMenu itemAtIndex:[aMenu indexOfItemWithTitle:aTitle]];
}

- (void)testThePopUpMenuOffersChooseAndTheComponentsLastFirst
{
    var control = [self popUpControl],
        menu;

    [control setObjectValue:@"a/b/c"];
    menu = [self menuOfPopUpControl:control delegate:[_CPPathControlTestTarget new]];

    [self assert:[@"Choose\u2026", @"---", @"c", @"b", @"a"] equals:[self titlesOfMenu:menu]];
    [self assert:CPOnState equals:[[self itemTitled:@"c" inMenu:menu] state]];
    [self assert:CPOffState equals:[[self itemTitled:@"b" inMenu:menu] state]];
}

- (void)testThePopUpMenuOfAControlThatIsNotEditableHasTheComponentsOnly
{
    var control = [self popUpControl],
        menu;

    [control setObjectValue:@"a/b/c"];
    [control setEditable:NO];
    menu = [self menuOfPopUpControl:control delegate:[_CPPathControlTestTarget new]];

    [self assert:[@"c", @"b", @"a"] equals:[self titlesOfMenu:menu]];
    [self assert:CPOffState equals:[[self itemTitled:@"c" inMenu:menu] state]];
}

- (void)testThePopUpMenuOfAnEmptyControlOffersChooseAlone
{
    var menu = [self menuOfPopUpControl:[self popUpControl] delegate:[_CPPathControlTestTarget new]];

    [self assert:[@"Choose\u2026"] equals:[self titlesOfMenu:menu]];
}

- (void)testThePopUpMenuIsBuiltForEachPressAndIsNotTheViewsMenu
{
    var control = [self popUpControl],
        delegate = [_CPPathControlTestTarget new],
        contextMenu = [[CPMenu alloc] initWithTitle:@"Context"];

    [control setObjectValue:@"a/b/c"];
    [control setMenu:contextMenu];

    var first = [self menuOfPopUpControl:control delegate:delegate],
        second = [self menuOfPopUpControl:control delegate:delegate];

    [self assert:contextMenu same:[control menu]];
    [self assertFalse:first === contextMenu];
    [self assertFalse:first === second];
}

- (void)testTheCellsDelegateSeesThePopUpMenuToo
{
    var control = [self popUpControl],
        cellDelegate = [_CPPathControlTestTarget new],
        controlDelegate = [_CPPathControlTestTarget new];

    [control setObjectValue:@"a/b/c"];
    [[control cell] setDelegate:cellDelegate];

    var menu = [self menuOfPopUpControl:control delegate:controlDelegate];

    [self assert:menu same:[cellDelegate cellMenu]];
}

- (void)testAPressInTheStandardStyleBuildsNoMenu
{
    var control = [self popUpControl],
        delegate = [_CPPathControlTestTarget new];

    [control setObjectValue:@"a/b/c"];
    [control setPathStyle:CPPathStyleStandard];
    [control setDelegate:delegate];
    [self click:control at:5.0 count:1];

    [self assertNull:[delegate menu]];
}

- (void)testAComponentChosenFromTheMenuSendsTheActionWithItAsTheClickedItem
{
    var control = [self popUpControl],
        target = [_CPPathControlTestTarget new];

    [control setObjectValue:@"a/b/c"];
    [control setTarget:target];
    [control setAction:@selector(pathAction:)];

    var item = [self itemTitled:@"b" inMenu:[self menuOfPopUpControl:control delegate:target]];

    [[item target] performSelector:[item action] withObject:item];

    [self assert:[@"action b"] equals:[target log]];
    [self assertNull:[control clickedPathItem]];
    [self assert:@"a/b/c" equals:[control objectValue]];
}

// MARK: - Expansion

/*
    With text measuring zero, an inset of 4 at each side and a separator of 7, the components
    of "a/b/c/d" are 16, 16, 16 and 9 points wide, 57 in all. In 50 points, with a minimum of
    10, the middle component b shrinks first, to 10, and then a, to 15.
*/
- (CPPathControl)shortenedControl
{
    var control = [self popUpControl];

    [control setPathStyle:CPPathStyleStandard];
    [control setValue:10.0 forThemeAttribute:@"minimum-component-width"];
    [control setObjectValue:@"a/b/c/d"];

    return control;
}

- (CPArray)widthsOf:(CPPathControl)aControl
{
    var cell = [aControl cell],
        frame = CGRectMake(0.0, 0.0, 50.0, 22.0);

    return [cell pathComponentCells].map(function(aComponent)
    {
        return CGRectGetWidth([cell rectOfPathComponentCell:aComponent withFrame:frame inView:aControl]);
    });
}

- (CPEvent)pointerEventAt:(float)x
{
    return [CPEvent mouseEventWithType:CPMouseMoved location:CGPointMake(x, 10.0) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:0 pressure:0];
}

- (void)testAShortenedComponentExpandsUnderThePointer
{
    var control = [self shortenedControl];

    [self assert:[15, 10, 16, 9] equals:[self widthsOf:control]];

    [[control cell] mouseEntered:[self pointerEventAt:20.0] withFrame:CGRectMake(0.0, 0.0, 50.0, 22.0) inView:control];

    [self assert:[10, 16, 15, 9] equals:[self widthsOf:control] message:@"b takes its full width; a and then c shrink to make room"];
}

- (void)testTheExpansionEndsWhenThePointerLeaves
{
    var control = [self shortenedControl],
        cell = [control cell];

    [cell mouseEntered:[self pointerEventAt:20.0] withFrame:CGRectMake(0.0, 0.0, 50.0, 22.0) inView:control];
    [cell mouseExited:[self pointerEventAt:60.0] withFrame:CGRectMake(0.0, 0.0, 50.0, 22.0) inView:control];

    [self assert:[15, 10, 16, 9] equals:[self widthsOf:control]];
}

- (void)testThePopUpStyleDoesNotExpand
{
    var control = [self shortenedControl],
        cell = [control cell];

    [control setPathStyle:CPPathStylePopUp];
    [cell mouseEntered:[self pointerEventAt:5.0] withFrame:CGRectMake(0.0, 0.0, 50.0, 22.0) inView:control];
    [control setPathStyle:CPPathStyleStandard];

    [self assert:[15, 10, 16, 9] equals:[self widthsOf:control]];
}

// MARK: - Conversion from a xib

/*
    Resources/PathControlFromCib.cib is converted by nib2cib from the xib beside it: a
    standard path control with a URL, a placeholder and two allowed types, not editable, and an
    editable pop-up path control with a placeholder.
*/
- (void)loadPathControlCib
{
    var cib = [CPBundle loadCibFile:[[CPBundle bundleForClass:CPPathControlTest] pathForResource:"PathControlFromCib.cib"] externalNameTable:@{ CPCibOwner: self }];

    [self assertNotNull:cib message:@"the cib loads"];
    [self assertNotNull:cibStandardPathControl message:@"the cib connects its standard path control"];
    [self assertNotNull:cibPopUpPathControl message:@"the cib connects its pop-up path control"];
}

- (void)testAPathControlFromACibKeepsItsSettings
{
    [self loadPathControlCib];

    var control = cibStandardPathControl;

    [self assert:[CPPathControl class] equals:[control class]];
    [self assert:[CPPathCell class] equals:[[control cell] class]];
    [self assert:CPPathStyleStandard equals:[control pathStyle]];
    [self assert:@"https://example.com/Users/Shared/Projects" equals:[[control URL] absoluteString]];
    [self assert:[@"Users", @"Shared", @"Projects"] equals:[self titlesOf:control]];
    [self assert:@"No path" equals:[control placeholderString]];
    [self assert:[@"public.plain-text", @"public.folder"] equals:[control allowedTypes]];
    [self assertFalse:[control isEditable] message:@"not editable"];
    [self assertTrue:[control isEnabled]];
}

- (void)testAPopUpPathControlFromACibKeepsItsSettings
{
    [self loadPathControlCib];

    var control = cibPopUpPathControl;

    [self assert:CPPathStylePopUp equals:[control pathStyle]];
    [self assertNull:[control URL]];
    [self assert:[] equals:[control pathItems]];
    [self assert:@"No file" equals:[control placeholderString]];
    [self assertTrue:[control isEditable] message:@"editable"];
}

- (void)testAPathControlFromACibHasTheControlsDefaults
{
    [self loadPathControlCib];

    [self assertNull:[cibStandardPathControl delegate]];
    [self assert:CPDragOperationEvery equals:[cibStandardPathControl draggingSourceOperationMaskForLocal:YES]];
    [self assert:CPDragOperationNone equals:[cibStandardPathControl draggingSourceOperationMaskForLocal:NO]];
}

// MARK: - Keyboard

- (CPEvent)keyEvent:(CPString)aCharacter code:(int)aCode
{
    return [CPEvent keyEventWithType:CPKeyDown location:CGPointMakeZero() modifierFlags:0 timestamp:0 windowNumber:0 context:nil characters:aCharacter charactersIgnoringModifiers:aCharacter isARepeat:NO keyCode:aCode];
}

- (void)testAnEnabledControlTakesFocus
{
    var control = [self control];

    [self assertTrue:[control acceptsFirstResponder]];

    [control setEnabled:NO];
    [self assertFalse:[control acceptsFirstResponder]];
}

- (void)testSpaceInTheStandardStyleSendsTheActionWithNoClickedItem
{
    var control = [self popUpControl],
        target = [_CPPathControlTestTarget new];

    [control setPathStyle:CPPathStyleStandard];
    [control setObjectValue:@"a/b/c"];
    [control setTarget:target];
    [control setAction:@selector(pathAction:)];

    [control keyDown:[self keyEvent:@" " code:49]];

    [self assert:[@"action null"] equals:[target log]];
}

- (void)testReturnInTheStandardStyleSendsNothing
{
    var control = [self popUpControl],
        target = [_CPPathControlTestTarget new];

    [control setPathStyle:CPPathStyleStandard];
    [control setObjectValue:@"a/b/c"];
    [control setTarget:target];
    [control setAction:@selector(pathAction:)];

    [control keyDown:[self keyEvent:@"\r" code:36]];

    [self assert:[] equals:[target log]];
}

- (void)testSpaceInThePopUpStyleOpensTheMenu
{
    var control = [self popUpControl],
        target = [_CPPathControlTestTarget new];

    [control setObjectValue:@"a/b/c"];
    [control setTarget:target];
    [control setAction:@selector(pathAction:)];
    [control setDelegate:target];

    [control keyDown:[self keyEvent:@" " code:49]];

    [self assert:[@"c", @"b", @"a"] equals:[self titlesOfMenu:[target menu]].slice(2)];
    [self assert:[] equals:[target log]];
}

- (void)testSpaceInADisabledControlDoesNothing
{
    var control = [self popUpControl],
        target = [_CPPathControlTestTarget new];

    [control setPathStyle:CPPathStyleStandard];
    [control setTarget:target];
    [control setAction:@selector(pathAction:)];
    [control setEnabled:NO];

    [control keyDown:[self keyEvent:@" " code:49]];

    [self assert:[] equals:[target log]];
}

// MARK: - Tracking

/*
    In the test environment text measures zero. With an inset of 4 at each
    side and a separator of 7, the components of "a/b/c" are 16, 16 and 9
    points wide: a from 0, b from 16, c from 32.
*/
- (CPPathControl)trackedControlWithTarget:(_CPPathControlTestTarget)aTarget
{
    var control = [self control];

    [control setValue:CGInsetMake(0.0, 4.0, 0.0, 4.0) forThemeAttribute:@"component-inset"];
    [control setValue:7.0 forThemeAttribute:@"separator-width"];

    [control setObjectValue:@"a/b/c"];
    [control setTarget:aTarget];
    [control setAction:@selector(pathAction:)];
    [control setDoubleAction:@selector(pathDoubleAction:)];

    return control;
}

- (void)click:(CPPathControl)aControl at:(float)x count:(int)aCount
{
    [aControl mouseDown:[CPEvent mouseEventWithType:CPLeftMouseDown location:CGPointMake(x, 10.0) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:aCount pressure:0]];
    [CPApp sendEvent:[CPEvent mouseEventWithType:CPLeftMouseUp location:CGPointMake(x, 10.0) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:aCount pressure:0]];
}

- (void)testAClickSendsTheActionWithTheClickedItem
{
    var target = [_CPPathControlTestTarget new],
        control = [self trackedControlWithTarget:target];

    [self click:control at:20.0 count:1];

    [self assert:[@"action b"] equals:[target log]];
    [self assertNull:[control clickedPathItem]];
}

- (void)testTheSecondClickOfADoubleClickSendsTheDoubleActionAlone
{
    var target = [_CPPathControlTestTarget new],
        control = [self trackedControlWithTarget:target];

    [self click:control at:5.0 count:1];
    [self click:control at:5.0 count:2];

    [self assert:[@"action a", @"double a"] equals:[target log]];
}

- (void)testAReleaseOutsideTheComponentsSendsNothing
{
    var target = [_CPPathControlTestTarget new],
        control = [self trackedControlWithTarget:target];

    [self click:control at:200.0 count:1];

    [self assert:[] equals:[target log]];
}

- (void)testAClickDoesNotChangeThePath
{
    var target = [_CPPathControlTestTarget new],
        control = [self trackedControlWithTarget:target];

    [self click:control at:5.0 count:1];

    [self assert:@"a/b/c" equals:[control objectValue]];
}

@end

/*
    A target that records each action and the title of the clicked item.
*/
@implementation _CPPathControlTestTarget : CPObject
{
    CPArray _log;
    CPMenu  _menu       @accessors(readonly, property=menu);
    CPMenu  _cellMenu   @accessors(readonly, property=cellMenu);
}

- (void)pathControl:(CPPathControl)aPathControl willPopUpMenu:(CPMenu)aMenu
{
    _menu = aMenu;
}

- (void)pathCell:(CPPathCell)aPathCell willPopUpMenu:(CPMenu)aMenu
{
    _cellMenu = aMenu;
}

- (CPArray)log
{
    return _log || [];
}

- (void)pathAction:(CPPathControl)sender
{
    _log = [self log];
    _log.push(@"action " + [[sender clickedPathItem] title]);
}

- (void)pathDoubleAction:(CPPathControl)sender
{
    _log = [self log];
    _log.push(@"double " + [[sender clickedPathItem] title]);
}

@end
