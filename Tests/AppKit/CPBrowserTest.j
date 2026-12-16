@import <AppKit/AppKit.j>

@import "BuiltThemes.j"

@class CPBrowserDelegate

@implementation CPBrowserTest : OJTestCase
{
    CPBrowser   browser;
    CPBrowserDelegate delegate;

    // Connected by Resources/BrowserFromCib.cib.
    CPBrowser   cibBrowser;
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    browser = [[CPBrowser alloc] initWithFrame:CGRectMake(0, 0, 500, 300)];
    delegate = [CPBrowserDelegate new];
    [delegate setEntries:[".1", ".1.1", ".1.2", ".1.2.1", ".1.2.2", ".2", ".3", ".3.1"]];
    [browser setDelegate:delegate];
}

/*!
    Verify that the items are loaded into rows in their proper columns.
*/
- (void)testRows
{
    [self assert:".1" equals:[browser itemAtRow:0 inColumn:0]];
    [self assert:".2" equals:[browser itemAtRow:1 inColumn:0]];
    [self assert:".3" equals:[browser itemAtRow:2 inColumn:0]];

    // Only one column so far.
    [self assert:nil equals:[browser itemAtRow:0 inColumn:1]];

    // Drill down.
    [browser selectRowIndexes:[CPIndexSet indexSetWithIndex:0] inColumn:0];
    [browser addColumn];
    [self assert:".1.1" equals:[browser itemAtRow:0 inColumn:1]];
    [self assert:".1.2" equals:[browser itemAtRow:1 inColumn:1]];
}

/*
    Selecting a branch in code shows its children in the next column, unselected, as in
    canonical AppKit (macOS 27.3, by probe); selecting a leaf opens no column.
*/
- (void)testSelectingABranchShowsItsChildren
{
    [browser selectRow:0 inColumn:0];

    [self assert:1 equals:[browser lastColumn]];
    [self assert:".1.1" equals:[browser itemAtRow:0 inColumn:1]];
    [self assert:-1 equals:[browser selectedRowInColumn:1]];
}

- (void)testSelectingALeafOpensNoColumn
{
    [browser selectRow:1 inColumn:0];

    [self assert:0 equals:[browser lastColumn]];
}

- (void)testSelectingAnOpenBranchAgainClosesTheDeeperColumns
{
    [browser selectRow:0 inColumn:0];
    [browser selectRow:1 inColumn:1];

    [self assert:2 equals:[browser lastColumn]];

    [browser selectRow:0 inColumn:0];

    [self assert:1 equals:[browser lastColumn]];
    [self assert:".1.1" equals:[browser itemAtRow:0 inColumn:1]];
}

/*
    The columns fill the visible height of the browser's scroll view. Where the theme
    gives a scroll view without a border a content inset, the visible height is the
    clip view's height, which is less than the browser's height.
*/
- (void)testTheColumnsFillTheVisibleHeightWhereTheScrollViewHasAContentInset
{
    var theme = BuiltThemeWithValue(@"Aristo3", CPScrollView, @"content-inset-no-border", CGInsetMake(1.0, 1.0, 1.0, 1.0)),
        previousTheme = [CPTheme defaultTheme];

    [self assertNotNull:theme message:@"The built blends hold no Aristo3 theme. Build the themes first."];
    [CPTheme setDefaultTheme:theme];

    try
    {
        var insetBrowser = [[CPBrowser alloc] initWithFrame:CGRectMake(0, 0, 500, 300)];

        [insetBrowser setDelegate:delegate];

        var scrollView = insetBrowser._horizontalScrollView,
            visibleHeight = CGRectGetHeight([[scrollView contentView] bounds]);

        [self assert:298 equals:visibleHeight message:@"The clip view leaves the content inset free"];
        [self assert:visibleHeight equals:CGRectGetHeight([[scrollView documentView] frame]) message:@"The content view has the visible height"];
        [self assert:visibleHeight equals:CGRectGetHeight([[[insetBrowser tableViewInColumn:0] enclosingScrollView] frame]) message:@"The column has the visible height"];
    }
    finally
    {
        [CPTheme setDefaultTheme:previousTheme];
    }
}

- (void)testCoding
{
    // This should preferably not crash.
    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:browser]];

    // This basic test will serve to verify that the decoded object is not broken.
    browser = decoded;
    [self testRows];
}

/*
    2026-12-07: A disabled browser still selected rows and opened columns, because its columns
    are table views that take clicks themselves and the browser did not pass its enabled state
    to them.
*/
- (void)testDisablingTheBrowserDisablesItsColumns
{
    [browser selectRow:0 inColumn:0];
    [browser selectRow:0 inColumn:1];
    [self assert:1 equals:[browser lastColumn] message:@"two columns are open"];

    [browser setEnabled:NO];

    for (var column = 0; column <= [browser lastColumn]; column++)
        [self assertFalse:[[browser tableViewInColumn:column] isEnabled] message:@"column " + column];

    [browser setEnabled:YES];

    for (var column = 0; column <= [browser lastColumn]; column++)
        [self assertTrue:[[browser tableViewInColumn:column] isEnabled] message:@"column " + column];
}

/*
    Selecting a row in the column after the last one opens that column for the row selected in
    the last one.
*/
- (void)testAColumnAddedToADisabledBrowserIsDisabled
{
    [browser setEnabled:NO];
    [browser selectRow:0 inColumn:0];
    [browser selectRow:0 inColumn:1];

    [self assert:1 equals:[browser lastColumn] message:@"the column of .1 is open"];
    [self assertFalse:[[browser tableViewInColumn:1] isEnabled]];
}

- (void)testADisabledBrowserRefusesFirstResponder
{
    [browser setEnabled:NO];
    [self assertFalse:[browser acceptsFirstResponder]];
}

/*
    2026-12-07: The prototype view set white as its own text colour for a selected table data
    view, which replaced the theme's colour for a row selected in a column without focus. The
    browser's rows must take the same text colours from the theme as any table data view.
*/
- (void)testThePrototypeViewTakesItsSelectedTextColoursFromTheTheme
{
    var prototype = [browser prototypeView],
        plainField = [[CPTextField alloc] initWithFrame:CGRectMakeZero()],
        unfocused = CPThemeStateTableDataView.and(CPThemeStateSelectedDataView).and(CPThemeStateKeyWindow),
        focused = unfocused.and(CPThemeStateFirstResponder);

    [self assert:[plainField valueForThemeAttribute:@"text-color" inState:unfocused]
            same:[prototype valueForThemeAttribute:@"text-color" inState:unfocused]
         message:@"a row selected in a column without focus"];

    [self assert:[plainField valueForThemeAttribute:@"text-color" inState:focused]
            same:[prototype valueForThemeAttribute:@"text-color" inState:focused]
         message:@"a row selected in the focused column"];
}

/*
    2026-12-07: After another column became the selected column, the selected row of the
    earlier column kept the focused state, and drew white text on the unfocused highlight. A
    change of selected column changes the columns' focus without a change of first responder,
    and nothing updated the data views.
*/
- (void)testTheSelectedRowOfAnEarlierColumnLosesTheFocusedState
{
    var window = [[CPWindow alloc] initWithContentRect:CGRectMake(0.0, 0.0, 600.0, 400.0) styleMask:CPTitledWindowMask];

    [[window contentView] addSubview:browser];
    [window makeKeyWindow];
    [window makeFirstResponder:browser];

    [browser selectRow:0 inColumn:0];

    var firstColumn = [browser tableViewInColumn:0];

    [firstColumn layoutSubviews];

    var dataView = [firstColumn viewAtColumn:0 row:0 makeIfNecessary:NO];

    [self assertNotNull:dataView message:@"the selected row of the first column has a data view"];
    [self assertTrue:[dataView hasThemeState:CPThemeStateFirstResponder] message:@"while the first column is the selected column"];

    [browser selectRow:0 inColumn:1];

    [self assertFalse:[dataView hasThemeState:CPThemeStateFirstResponder] message:@"after the second column becomes the selected column"];
}

/*
    2026-12-07: Nothing marked where one column ended and the next began. A browser that
    separates its columns, the default, draws a divider after each column.
*/
- (void)testASeparatingBrowserDrawsADividerAfterEachColumn
{
    // The dividers of loaded columns; automatic resizing would add empty columns.
    [browser setColumnResizingType:CPBrowserUserColumnResizing];
    [browser selectRow:0 inColumn:0];
    [browser selectRow:0 inColumn:1];

    var dividers = browser._columnDividers,
        first = [[browser tableViewInColumn:0] enclosingScrollView],
        second = [[browser tableViewInColumn:1] enclosingScrollView];

    [self assertTrue:[browser separatesColumns] message:@"a browser separates its columns by default"];
    [self assert:2 equals:dividers.length message:@"one divider for each column"];
    [self assert:CGRectGetMaxX([first frame]) equals:CGRectGetMinX([dividers[0] frame]) message:@"the divider follows the first column"];
    [self assert:CGRectGetMaxX([dividers[0] frame]) equals:CGRectGetMinX([second frame]) message:@"the second column follows the divider"];
}

- (void)testABrowserThatDoesNotSeparateColumnsHasNoDividers
{
    [browser selectRow:0 inColumn:0];
    [browser selectRow:0 inColumn:1];
    [browser setSeparatesColumns:NO];

    var first = [[browser tableViewInColumn:0] enclosingScrollView],
        second = [[browser tableViewInColumn:1] enclosingScrollView];

    [self assert:0 equals:browser._columnDividers.length];
    [self assert:CGRectGetMaxX([first frame]) equals:CGRectGetMinX([second frame]) message:@"the columns meet"];
}

- (void)testSeparatesColumnsSurvivesArchiving
{
    [browser setSeparatesColumns:NO];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:browser]];

    [self assertFalse:[decoded separatesColumns]];
}

/*
    2026-12-07: The grabber took its place from the frame of the vertical scroller, so it had no
    proper place when the scroller was hidden. It sits in the bottom right corner of its column.
*/
- (void)testTheResizeControlSitsInTheBottomRightCornerOfItsColumn
{
    var scrollView = [[browser tableViewInColumn:0] enclosingScrollView],
        bounds = [scrollView bounds];

    [scrollView reflectScrolledClipView:[scrollView contentView]];

    var frame = [[scrollView _resizeControl] frame];

    [self assert:CGRectGetMaxX(bounds) equals:CGRectGetMaxX(frame) message:@"at the right edge"];
    [self assert:CGRectGetMaxY(bounds) equals:CGRectGetMaxY(frame) message:@"at the bottom edge"];
    [self assert:[CPScroller scrollerWidth] equals:CGRectGetWidth(frame) message:@"as wide as a scroller"];
}

/*
    The grabber took its image once, as a pattern colour, from a browser it created for that
    purpose, so it did not follow a change of HUD mode or theme. The browser gives it the image
    on each layout.
*/
- (void)testTheResizeControlTakesTheBrowsersImageOnLayout
{
    var scrollView = [[browser tableViewInColumn:0] enclosingScrollView];

    [browser layoutSubviews];

    [self assert:[browser currentValueForThemeAttribute:@"image-control-resize"]
            same:[[scrollView _resizeControl] image]];
}

/*
    2026-12-07: The strip beside a column's table view, where the scroller and the grabber sit,
    showed whatever was behind the browser. A column's background covers its whole width.
*/
- (void)testAColumnsScrollViewTakesTheBackgroundOfItsTableView
{
    var tableView = [browser tableViewInColumn:0];

    [browser layoutSubviews];

    [self assert:[tableView backgroundColor] same:[[tableView enclosingScrollView] backgroundColor]];
}

/*
    2026-12-07: The clip view of a column covered the strip beside the table view whenever the
    vertical scroller was hidden or an overlay, so after a resize the table view widened itself
    over the strip and the grabber. The clip view of a column always leaves the strip free.

    The strip exists only with legacy scrollers (see the tests of the overlay style below), so
    this test runs in the legacy style.
*/
- (void)testAResizedColumnLeavesTheStripBesideItsTableViewFree
{
    [browser setColumnResizingType:CPBrowserUserColumnResizing];

    [self inScrollerStyle:CPScrollerStyleLegacy perform:function()
    {
        [browser setWidth:200.0 ofColumn:0];

        var tableView = [browser tableViewInColumn:0],
            scrollView = [tableView enclosingScrollView],
            clipView = [scrollView contentView],
            strip = 200.0 - [CPScroller scrollerWidth];

        [self assert:strip equals:CGRectGetWidth([clipView frame]) message:@"the clip view ends at the strip"];
        [self assert:strip equals:CGRectGetWidth([tableView frame]) message:@"the table view keeps the browser's width"];
        [self assertTrue:CGRectGetMaxX([clipView frame]) <= CGRectGetMinX([[scrollView _resizeControl] frame]) message:@"nothing covers the grabber"];
    }];
}

/*
    Runs aFunction with every scroll view in aStyle, and restores the global style after.
*/
- (void)inScrollerStyle:(CPScrollerStyle)aStyle perform:(Function)aFunction
{
    var previousStyle = [CPScrollView globalScrollerStyle];

    [CPScrollView setGlobalScrollerStyle:aStyle];

    try
    {
        aFunction();
    }
    finally
    {
        [CPScrollView setGlobalScrollerStyle:previousStyle];
    }
}

/*
    2026-12-07: CPBrowser had no columnResizingType. As in AppKit, a browser made in code
    resizes its columns automatically; the type is archived.
*/
- (void)testTheColumnResizingTypeIsAutomaticByDefaultAndSurvivesArchiving
{
    [self assert:CPBrowserAutoColumnResizing equals:[browser columnResizingType]];

    [browser setColumnResizingType:CPBrowserNoColumnResizing];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:browser]];

    [self assert:CPBrowserNoColumnResizing equals:[decoded columnResizingType]];
}

/*
    2026-12-07: Each column kept a strip of legacy scroller width, with a grabber, in every
    scroller style. With overlay scrollers, as in AppKit, a column's rows run its full width and
    it has no grabber.
*/
- (void)testWithOverlayScrollersAColumnHasNoStripAndNoGrabber
{
    [browser setColumnResizingType:CPBrowserUserColumnResizing];

    [self inScrollerStyle:CPScrollerStyleOverlay perform:function()
    {
        [browser setWidth:200.0 ofColumn:0];

        var tableView = [browser tableViewInColumn:0],
            scrollView = [tableView enclosingScrollView];

        [self assert:200.0 equals:CGRectGetWidth([[scrollView contentView] frame]) message:@"the clip view spans the column"];
        [self assert:200.0 equals:CGRectGetWidth([tableView frame]) message:@"the table view spans the column"];
        [self assertTrue:[[scrollView _resizeControl] isHidden] message:@"no grabber"];
    }];
}

- (void)testWithLegacyScrollersOnlyUserResizingShowsTheGrabber
{
    [browser setColumnResizingType:CPBrowserUserColumnResizing];

    [self inScrollerStyle:CPScrollerStyleLegacy perform:function()
    {
        var scrollView = [[browser tableViewInColumn:0] enclosingScrollView];

        [self assertFalse:[[scrollView _resizeControl] isHidden] message:@"user resizing"];

        [browser setColumnResizingType:CPBrowserNoColumnResizing];
        [self assertTrue:[[scrollView _resizeControl] isHidden] message:@"no resizing"];
    }];
}

/*
    2026-12-07: The divider took no drag. Where the user resizes columns, the content view gives
    a point within a few points of a divider to the divider, and a drag on it resizes the column
    before it.
*/
- (void)testTheDividerTakesTheMouseNearItWhenTheUserResizesColumns
{
    [browser setColumnResizingType:CPBrowserUserColumnResizing];

    var contentView = browser._contentView,
        divider = browser._columnDividers[0],
        nearPoint = [contentView convertPoint:CGPointMake(CGRectGetMaxX([divider frame]) + 2.0, 10.0) toView:[contentView superview]];

    [self assert:divider same:[contentView hitTest:nearPoint] message:@"user resizing"];

    [browser setColumnResizingType:CPBrowserNoColumnResizing];
    [self assertFalse:[contentView hitTest:nearPoint] === divider message:@"no resizing"];
}

- (void)testDraggingADividerResizesItsColumn
{
    [browser setColumnResizingType:CPBrowserUserColumnResizing];

    var divider = browser._columnDividers[0],
        width = [browser widthOfColumn:0],
        down = [CPEvent mouseEventWithType:CPLeftMouseDown location:CGPointMake(100.0, 10.0) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:0],
        drag = [CPEvent mouseEventWithType:CPLeftMouseDragged location:CGPointMake(130.0, 10.0) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:0];

    [divider mouseDown:down];
    [divider mouseDragged:drag];

    [self assert:width + 30.0 equals:[browser widthOfColumn:0]];
}

/*
    2026-12-07: CPBrowser had no automatic column resizing. With CPBrowserAutoColumnResizing it
    shows as many columns as fit at the minimum width, up to maxVisibleColumns, in equal shares
    of its width, and fills the shares after the last loaded column with empty columns.
*/
- (void)testMaxVisibleColumnsIsThreeByDefaultAndSurvivesArchiving
{
    [self assert:3 equals:[browser maxVisibleColumns]];

    [browser setMaxVisibleColumns:5];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:browser]];

    [self assert:5 equals:[decoded maxVisibleColumns]];
}

- (void)testAutomaticResizingSharesTheWidthAmongTheVisibleColumns
{
    [browser setMinColumnWidth:80.0];
    [browser setColumnResizingType:CPBrowserAutoColumnResizing];

    var areaWidth = CGRectGetWidth([[browser._horizontalScrollView contentView] bounds]),
        expected = FLOOR((areaWidth - 3 * 1.0) / 3);

    [self assert:3 equals:[browser numberOfVisibleColumns] message:@"three columns, the default maximum"];
    [self assert:expected equals:CGRectGetWidth([[[browser tableViewInColumn:0] enclosingScrollView] frame]) message:@"an equal share"];
    [self assert:2 equals:browser._emptyColumns.length message:@"two empty columns after the one loaded column"];
}

- (void)testAutomaticResizingShowsFewerColumnsInANarrowBrowser
{
    [browser setMinColumnWidth:80.0];
    [browser setColumnResizingType:CPBrowserAutoColumnResizing];
    [browser setFrameSize:CGSizeMake(200.0, 300.0)];

    [self assert:2 equals:[browser numberOfVisibleColumns] message:@"two columns of at least 80 points fit in 200"];
}

- (void)testOpeningColumnsTakesThePlaceOfEmptyColumns
{
    [browser setColumnResizingType:CPBrowserAutoColumnResizing];
    [browser selectRow:0 inColumn:0];
    [browser selectRow:0 inColumn:1];

    [self assert:1 equals:browser._emptyColumns.length message:@"two loaded columns and one empty column"];
}

- (void)testUserResizingKeepsEachColumnsOwnWidth
{
    [browser setColumnResizingType:CPBrowserUserColumnResizing];
    [browser setWidth:210.0 ofColumn:0];

    [self assert:210.0 equals:CGRectGetWidth([[[browser tableViewInColumn:0] enclosingScrollView] frame])];
    [self assert:0 equals:browser._emptyColumns.length message:@"no empty columns"];
}

/*
    2026-12-07: The default column width was not archived.
*/
- (void)testTheDefaultColumnWidthSurvivesArchiving
{
    [browser setDefaultColumnWidth:175.0];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:browser]];

    [self assert:175.0 equals:[decoded defaultColumnWidth]];
}

/*
    2026-12-07: nib2cib refused every xib that contained a browser, then lost settings in the
    conversion: dividers, column resizing and the maximum visible columns were left undefined,
    the selection settings were read from the column title bits, the image width was never set,
    and autohiding was archived as null. Resources/BrowserFromCib.xib holds one browser with
    settings that differ from CPBrowser's defaults; its cib is converted with the tree's
    nib2cib. The browser loaded from the cib must keep every setting.

    The cib changes only when it is converted again, so a later nib2cib change shows here only
    after a fresh conversion of the xib.
*/
- (void)testABrowserFromACibKeepsItsSettings
{
    var cib = [CPBundle loadCibFile:[[CPBundle bundleForClass:CPBrowserTest] pathForResource:"BrowserFromCib.cib"] externalNameTable:@{ CPCibOwner: self }];

    [self assertNotNull:cib message:@"the cib loads"];
    [self assertNotNull:cibBrowser message:@"the cib connects its browser"];

    [self assertFalse:[cibBrowser separatesColumns] message:@"separatesColumns"];
    [self assert:CPBrowserUserColumnResizing equals:[cibBrowser columnResizingType] message:@"columnResizingType"];
    [self assert:4 equals:[cibBrowser maxVisibleColumns] message:@"maxVisibleColumns"];
    [self assertTrue:[cibBrowser allowsMultipleSelection] message:@"allowsMultipleSelection"];
    [self assertFalse:[cibBrowser allowsEmptySelection] message:@"allowsEmptySelection"];
    [self assert:175.0 equals:[cibBrowser defaultColumnWidth] message:@"defaultColumnWidth"];
    [self assert:90.0 equals:[cibBrowser minColumnWidth] message:@"minColumnWidth"];
    [self assert:23.0 equals:[cibBrowser imageWidth] message:@"imageWidth, CPBrowser's default"];
    [self assertTrue:[cibBrowser autohidesScroller] message:@"autohidesScroller, CPBrowser's default"];
}

/*
    2026-12-07: A branch row showed one pressed image in every selected row, while its text
    follows the theme by state, and kept copies of its images from when its column was made.
    The leaf view asks the browser's theme in its own theme state: image-control-leaf for an
    unselected row, image-control-leaf-pressed for a selected one. The test compares the image
    with the theme's value for each state, so it holds for any theme.
*/
- (void)testTheBranchImageIsTheThemesImageForTheRowsState
{
    var tableView = [browser tableViewInColumn:0],
        leafView = [[_CPBrowserLeafView alloc] initWithFrame:CGRectMake(0.0, 0.0, 13.0, 23.0)],
        selected = CPThemeStateSelectedDataView,
        focusedSelection = selected.and(CPThemeStateFirstResponder).and(CPThemeStateKeyWindow),
        cases = [
            [CPThemeStateNormal, @"image-control-leaf", @"an unselected row"],
            [selected, @"image-control-leaf-pressed", @"a selected row without focus"],
            [focusedSelection, @"image-control-leaf-pressed", @"a selected row with focus"],
            [CPThemeStateHUD, @"image-control-leaf", @"an unselected row in HUD"],
            [focusedSelection.and(CPThemeStateHUD), @"image-control-leaf-pressed", @"a selected row with focus in HUD"]
        ];

    [tableView addSubview:leafView];
    [leafView setObjectValue:YES];

    for (var i = 0; i < cases.length; i++)
    {
        var state = cases[i][0];

        [leafView unsetThemeState:[leafView themeState]];
        [leafView setThemeState:state];

        [self assert:[browser valueForThemeAttribute:cases[i][1] inState:[leafView themeState]]
                same:[leafView _branchImage]
             message:cases[i][2]];
    }
}

@end

@implementation CPBrowserDelegate : CPObject
{
    CPArray entries @accessors;
}

- (CPArray)childrenOfPrefix:(CPString)theItem
{
    if (!theItem)
        theItem = "";

    var matcher = new RegExp("^" + theItem + "\\.\\d$"),
        children = [];
    for (var i = 0; i < entries.length; i++)
        if (matcher.exec(entries[i]))
            children.push(entries[i]);

    return children;
}

- (id)browser:(id)aBrowser numberOfChildrenOfItem:(id)theItem
{
    return [[self childrenOfPrefix:theItem] count];
}

- (id)browser:(id)aBrowser child:(int)theIndex ofItem:(id)theItem
{
    return [self childrenOfPrefix:theItem][theIndex];
}

- (id)browser:(id)aBrowser objectValueForItem:(id)theItem
{
    return theItem;
}

- (id)browser:(id)aBrowser isLeafItem:(id)theItem
{
    return ![[self childrenOfPrefix:theItem] count];
}

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super init];

    if (self)
    {
        entries = [aCoder decodeObjectForKey:"entries"];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [aCoder encodeObject:entries forKey:"entries"];
}

@end
