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
