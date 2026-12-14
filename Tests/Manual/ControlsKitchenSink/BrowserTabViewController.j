/*
 * BrowserTabViewController.j
 * ControlsKitchenSink
 *
 * Copyright (c) 2026 Daniel Böhringer, David Richardson
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */

/*
    The Browser tab shows CPBrowser over the same sample tree as the Outline tab, so the two
    ways of navigating one hierarchy can be compared, and so the browser's columns, selection
    and scrollers can be checked against the theme in each appearance and in HUD mode.

    A browser shows one column for each level of the path to the selection. Its delegate is
    item-based, as in AppKit: rootItemForBrowser: gives the root, numberOfChildrenOfItem: and
    child:ofItem: give each column's items, isLeafItem: says which items open no further
    column, and objectValueForItem: gives the text of a row.

    Below the browser, a segmented control chooses the small or the large sample tree; the
    large one makes the columns scroll. Another chooses how the columns are sized: no
    resizing, automatic (equal columns that fill the browser, the default) or user (drag a
    divider). Check boxes change the selection settings, and fields show the selection, the
    path to it, and the last action. The path is built here from the selected row of each
    column, because CPBrowser has no path API yet (AppKit's path, setPath: and pathSeparator).

    A path control shows the same path as a row of components, the companion that canonical
    AppKit offers a browser. It shows the path as a string, split on "/". A click on a
    component selects that level in the browser, through the control's clickedPathItem.

    A second path control, in the pop-up style, shows the same path as its last component.
    A press opens a menu of the components, the last first; choosing one selects that level,
    as a click on the first control does. The path is the application's own, so the control
    is not editable, as an application makes it: its menu has no "Choose…".

    A third path control, in the pop-up style and editable, holds a file. Its menu offers
    "Choose…", which opens an open panel; the chosen file becomes the control's path, and the
    control sends its action with no clicked item. The browser gives no path to a file, so
    the path is the file's name alone.

    The last action field reports each menu as the delegate sees it, and each choice.
*/

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

@import "KitchenSinkTabViewController.j"
@import "KitchenSinkSampleTree.j"

var BrowserTabMargin        = 20.0,
    BrowserTabBrowserHeight = 220.0,
    BrowserTabFieldHeight   = 25.0,
    BrowserTabRowGap        = 10.0,
    BrowserTabLabelWidth    = 85.0,
    BrowserTabWideLabelWidth = 130.0,
    BrowserTabPathBoxHeight = 131.0,
    BrowserTabPathBoxInset  = 12.0,
    BrowserTabPathBoxSpacing = 12.0;

@implementation BrowserTabViewController : KitchenSinkTabViewController
{
    CPArray         _tree;
    CPBrowser       _browser;
    CPTextField     _selectionField;
    CPTextField     _pathField;
    CPPathControl   _pathControl;
    CPPathControl   _popUpPathControl;
    CPPathControl   _filePathControl;
    CPTextField     _actionField;
}

- (id)init
{
    self = [super init];

    if (self)
        _tree = KitchenSinkSampleTree();

    return self;
}

- (CPString)tabIdentifier
{
    return @"Browser";
}

- (CPString)tabLabel
{
    return @"Browser";
}

- (void)loadView
{
    var containerView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 560.0, 596.0)],
        width = CGRectGetWidth([containerView bounds]) - 2.0 * BrowserTabMargin,
        y = BrowserTabMargin;

    /*
        A browser draws no border of its own, as in AppKit; its container gives it one. The box
        has a bezel border, no title and no margins, so the browser fills it.
    */
    var browserBox = [[CPBox alloc] initWithFrame:CGRectMake(BrowserTabMargin, y, width, BrowserTabBrowserHeight)];

    [browserBox setBorderType:CPBezelBorder];
    [browserBox setTitlePosition:CPNoTitle];
    [browserBox setContentViewMargins:CGSizeMake(0.0, 0.0)];
    [browserBox setAutoresizingMask:CPViewWidthSizable];
    [containerView addSubview:browserBox];

    _browser = [[CPBrowser alloc] initWithFrame:[[browserBox contentView] bounds]];
    [_browser setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [_browser setDelegate:self];
    [_browser setTarget:self];
    [_browser setAction:@selector(browserClicked:)];
    [_browser setDoubleAction:@selector(browserDoubleClicked:)];
    [[browserBox contentView] addSubview:_browser];
    y += BrowserTabBrowserHeight + BrowserTabRowGap;

    var dataLabel = [self _addLabel:@"Sample data:" toView:containerView atY:y],
        dataControl = [self _addSegmentedControlWithTitles:[@"Small", @"Large"] selected:0 action:@selector(chooseSampleData:) toView:containerView atX:BrowserTabMargin + BrowserTabLabelWidth y:y];

    /*
        The column resizing type, on the same row. The segment tags are CPBrowser's constants,
        so the browser starts with its default, automatic resizing, chosen.
    */
    var resizingLabel = [CPTextField labelWithTitle:@"Resizing:"];

    [resizingLabel setFrameOrigin:CGPointMake(CGRectGetMaxX([dataControl frame]) + 30.0, y + 4.0)];
    [containerView addSubview:resizingLabel];

    var resizingControl = [self _addSegmentedControlWithTitles:[@"None", @"Automatic", @"User"]
                                                      selected:[_browser columnResizingType]
                                                        action:@selector(chooseColumnResizing:)
                                                        toView:containerView
                                                           atX:CGRectGetMaxX([resizingLabel frame]) + 8.0
                                                             y:y];

    /*
        A segmented control is shorter than a text field, so each label of this row is centred
        on its control, not set at the offset that suits the fields below.
    */
    [self _centreLabel:dataLabel onControl:dataControl];
    [self _centreLabel:resizingLabel onControl:resizingControl];

    y += BrowserTabFieldHeight + BrowserTabRowGap;

    /*
        The selection settings. A change applies to the next selection the user makes.
    */
    var x = BrowserTabMargin;

    x = [self _addCheckBox:@"Multiple selection" state:[_browser allowsMultipleSelection] action:@selector(toggleMultipleSelection:) toView:containerView atX:x y:y];
    x = [self _addCheckBox:@"Empty selection" state:[_browser allowsEmptySelection] action:@selector(toggleEmptySelection:) toView:containerView atX:x y:y];
    x = [self _addCheckBox:@"Autohide scroller" state:[_browser autohidesScroller] action:@selector(toggleAutohidesScroller:) toView:containerView atX:x y:y];
    y += BrowserTabFieldHeight + BrowserTabRowGap;

    _selectionField = [self _addField:@"Selection:" toView:containerView atY:y width:width];
    y += BrowserTabFieldHeight + BrowserTabRowGap;

    _pathField = [self _addField:@"Path:" toView:containerView atY:y width:width];
    y += BrowserTabFieldHeight + BrowserTabRowGap;

    /*
        The path controls, together in a box titled "Path control", so that they read as the
        one control: two on the browser's path, one in each presentation, and one in the
        pop-up presentation on a file. Each row is labelled with its presentation.
    */
    /*
        Extra space above and below the box sets it apart from the fields around it, and its
        title from the field above, until CPBox draws its title as canonical AppKit does.
    */
    y += BrowserTabPathBoxSpacing;

    var pathBox = [[CPBox alloc] initWithFrame:CGRectMake(BrowserTabMargin, y, width, BrowserTabPathBoxHeight)];

    /*
        A box shows no title until it is given a title position. Aristo3's box has no content
        margins, so the rows are inset within the content view.
    */
    [pathBox setTitle:@"Path control"];
    [pathBox setTitlePosition:CPAtTop];
    [pathBox setAutoresizingMask:CPViewWidthSizable];
    [containerView addSubview:pathBox];

    var boxView = [pathBox contentView],
        boxX = BrowserTabPathBoxInset,
        boxWidth = CGRectGetWidth([boxView bounds]) - 2.0 * BrowserTabPathBoxInset,
        boxY = BrowserTabPathBoxInset;

    var pathLabel = [self _addLabel:@"Standard:" toView:boxView atY:boxY];
    _pathControl = [[CPPathControl alloc] initWithFrame:CGRectMake(boxX + BrowserTabWideLabelWidth, boxY + 1.0, boxWidth - BrowserTabWideLabelWidth, 22.0)];
    [_pathControl setPlaceholderString:@"No selection"];
    [_pathControl setTarget:self];
    [_pathControl setAction:@selector(choosePathItem:)];
    [_pathControl setAutoresizingMask:CPViewWidthSizable];
    [boxView addSubview:_pathControl];
    [pathLabel setFrameOrigin:CGPointMake(boxX, 0.0)];
    [self _centreLabel:pathLabel onControl:_pathControl];
    boxY += BrowserTabFieldHeight + BrowserTabRowGap;

    var popUpLabel = [self _addLabel:@"Alternate (pop-up):" toView:boxView atY:boxY];
    _popUpPathControl = [[CPPathControl alloc] initWithFrame:CGRectMake(boxX + BrowserTabWideLabelWidth, boxY + 1.0, 220.0, 19.0)];
    [_popUpPathControl setPathStyle:CPPathStylePopUp];
    [_popUpPathControl setEditable:NO];
    [_popUpPathControl setPlaceholderString:@"No selection"];
    [_popUpPathControl setTarget:self];
    [_popUpPathControl setAction:@selector(choosePathItem:)];
    [_popUpPathControl setDelegate:self];
    [boxView addSubview:_popUpPathControl];
    [popUpLabel setFrameOrigin:CGPointMake(boxX, 0.0)];
    [self _centreLabel:popUpLabel onControl:_popUpPathControl];
    boxY += BrowserTabFieldHeight + BrowserTabRowGap;

    var fileLabel = [self _addLabel:@"File (pop-up):" toView:boxView atY:boxY];
    _filePathControl = [[CPPathControl alloc] initWithFrame:CGRectMake(boxX + BrowserTabWideLabelWidth, boxY + 1.0, 220.0, 19.0)];
    [_filePathControl setPathStyle:CPPathStylePopUp];
    [_filePathControl setPlaceholderString:@"No file"];
    [_filePathControl setTarget:self];
    [_filePathControl setAction:@selector(chooseFileItem:)];
    [_filePathControl setDelegate:self];
    [boxView addSubview:_filePathControl];
    [fileLabel setFrameOrigin:CGPointMake(boxX, 0.0)];
    [self _centreLabel:fileLabel onControl:_filePathControl];
    y += BrowserTabPathBoxHeight + BrowserTabRowGap + BrowserTabPathBoxSpacing;

    _actionField = [self _addField:@"Last action:" toView:containerView atY:y width:width];

    [self setView:containerView];

    [_browser loadColumnZero];
    [self _showSelection];
}

- (float)_addCheckBox:(CPString)aTitle state:(BOOL)isOn action:(SEL)anAction toView:(CPView)aView atX:(float)x y:(float)y
{
    var checkBox = [CPCheckBox checkBoxWithTitle:aTitle];

    [checkBox setState:isOn ? CPOnState : CPOffState];
    [checkBox setTarget:self];
    [checkBox setAction:anAction];
    [checkBox sizeToFit];
    [checkBox setFrameOrigin:CGPointMake(x, y + 3.0)];
    [aView addSubview:checkBox];

    return x + CGRectGetWidth([checkBox frame]) + 20.0;
}

/*
    A read-only field with a label in front of it.
*/
- (CPTextField)_addField:(CPString)aLabel toView:(CPView)aView atY:(float)y width:(float)aWidth
{
    var field = [[CPTextField alloc] initWithFrame:CGRectMake(BrowserTabMargin + BrowserTabLabelWidth, y, aWidth - BrowserTabLabelWidth, BrowserTabFieldHeight)];

    [self _addLabel:aLabel toView:aView atY:y];

    [field setEditable:NO];
    [field setSelectable:YES];
    [field setBezeled:YES];
    [field setAutoresizingMask:CPViewWidthSizable];
    [aView addSubview:field];

    return field;
}

/*
    A select-one segmented control with a segment for each title; the tag of each segment is
    its index. The control is sized to its segments with -sizeToFit; a segmented control does
    not resize itself.
*/
- (CPSegmentedControl)_addSegmentedControlWithTitles:(CPArray)titles selected:(int)aSelection action:(SEL)anAction toView:(CPView)aView atX:(float)x y:(float)y
{
    var control = [[CPSegmentedControl alloc] initWithFrame:CGRectMake(x, y, 0.0, 24.0)];

    [control setSegmentCount:titles.length];

    for (var i = 0; i < titles.length; i++)
    {
        [control setLabel:titles[i] forSegment:i];
        [control setTag:i forSegment:i];
    }

    [control sizeToFit];
    [control setSelectedSegment:aSelection];
    [control setTarget:self];
    [control setAction:anAction];
    [aView addSubview:control];

    return control;
}

- (CPTextField)_addLabel:(CPString)aLabel toView:(CPView)aView atY:(float)y
{
    var label = [CPTextField labelWithTitle:aLabel];

    [label setFrameOrigin:CGPointMake(BrowserTabMargin, y + 4.0)];
    [aView addSubview:label];

    return label;
}

- (void)_centreLabel:(CPTextField)aLabel onControl:(CPView)aControl
{
    [aLabel setFrameOrigin:CGPointMake(CGRectGetMinX([aLabel frame]), ROUND(CGRectGetMidY([aControl frame]) - CGRectGetHeight([aLabel frame]) / 2.0))];
}

// --------------------------------------------------------------------------------
// CPBrowserDelegate
// --------------------------------------------------------------------------------

- (id)rootItemForBrowser:(CPBrowser)aBrowser
{
    return _tree[0];
}

- (CPInteger)browser:(CPBrowser)aBrowser numberOfChildrenOfItem:(id)anItem
{
    return [[anItem objectForKey:@"children"] count];
}

- (id)browser:(CPBrowser)aBrowser child:(CPInteger)anIndex ofItem:(id)anItem
{
    return [[anItem objectForKey:@"children"] objectAtIndex:anIndex];
}

- (BOOL)browser:(CPBrowser)aBrowser isLeafItem:(id)anItem
{
    return [[anItem objectForKey:@"children"] count] === 0;
}

- (id)browser:(CPBrowser)aBrowser objectValueForItem:(id)anItem
{
    return [anItem objectForKey:@"name"];
}

- (void)browserSelectionDidChange:(CPBrowser)aBrowser
{
    [self _showSelection];
}

// --------------------------------------------------------------------------------
// Actions
// --------------------------------------------------------------------------------

- (void)browserClicked:(id)sender
{
    var column = [sender selectedColumn];

    [_actionField setStringValue:[CPString stringWithFormat:@"Click: column %d, row %d", column, [sender selectedRowInColumn:column]]];
}

- (void)browserDoubleClicked:(id)sender
{
    var item = [sender selectedItem];

    [_actionField setStringValue:[CPString stringWithFormat:@"Double click: %@", item ? [item objectForKey:@"name"] : @"(no item)"]];
}

/*
    A new tree replaces every column, so the browser reloads from column zero.
*/
- (void)chooseSampleData:(id)sender
{
    _tree = [sender selectedTag] === 1 ? KitchenSinkLargeSampleTree() : KitchenSinkSampleTree();

    [_browser loadColumnZero];
    [_actionField setStringValue:@""];
    [self _showSelection];
}

/*
    The tags of the resizing segments are CPBrowserNoColumnResizing,
    CPBrowserAutoColumnResizing and CPBrowserUserColumnResizing.
*/
- (void)chooseColumnResizing:(id)sender
{
    [_browser setColumnResizingType:[sender selectedTag]];
}

- (void)toggleMultipleSelection:(id)sender
{
    [_browser setAllowsMultipleSelection:[sender state] === CPOnState];
}

- (void)toggleEmptySelection:(id)sender
{
    [_browser setAllowsEmptySelection:[sender state] === CPOnState];
}

- (void)toggleAutohidesScroller:(id)sender
{
    [_browser setAutohidesScroller:[sender state] === CPOnState];
}


// --------------------------------------------------------------------------------
// Path control delegate
// --------------------------------------------------------------------------------

- (void)pathControl:(CPPathControl)aPathControl willPopUpMenu:(CPMenu)aMenu
{
    [_actionField setStringValue:[CPString stringWithFormat:@"%@: menu of %d items", [self _nameOfPathControl:aPathControl], [aMenu numberOfItems]]];
}

- (void)pathControl:(CPPathControl)aPathControl willDisplayOpenPanel:(CPOpenPanel)anOpenPanel
{
    [_actionField setStringValue:[CPString stringWithFormat:@"%@: Choose\u2026 opens the open panel", [self _nameOfPathControl:aPathControl]]];
}

- (CPString)_nameOfPathControl:(CPPathControl)aPathControl
{
    if (aPathControl === _filePathControl)
        return @"File (pop-up)";

    return aPathControl === _popUpPathControl ? @"Alternate (pop-up)" : @"Standard";
}

// --------------------------------------------------------------------------------
// Selection and Path
// --------------------------------------------------------------------------------

/*
    The path control's action: the clicked component's index is its column in the browser.
    Selecting that column's selected row again makes it the last selection: the browser shows
    its contents and drops the deeper selection.
*/
- (void)choosePathItem:(id)sender
{
    var column = [[sender pathItems] indexOfObjectIdenticalTo:[sender clickedPathItem]];

    if (column === CPNotFound || column < 0)
        return;

    [_actionField setStringValue:[CPString stringWithFormat:@"%@: chose %@", [self _nameOfPathControl:sender], [[sender clickedPathItem] title]]];

    [_browser selectRow:[_browser selectedRowInColumn:column] inColumn:column];
    [self _showSelection];
}

/*
    The file path control's action. With no clicked item, "Choose…" has set the path from the
    open panel; otherwise a component was chosen from the menu, which changes nothing.
*/
- (void)chooseFileItem:(id)sender
{
    if ([sender clickedPathItem])
        [_actionField setStringValue:[CPString stringWithFormat:@"File (pop-up): chose %@", [[sender clickedPathItem] title]]];
    else
        [_actionField setStringValue:[CPString stringWithFormat:@"File (pop-up): Choose\u2026 set the path to %@", [[sender URL] absoluteString]]];
}

/*
    The names of the selected items in the last selected column, and the path to them: the
    name of the selected row in each column up to that column.
*/
- (void)_showSelection
{
    var names = [],
        enumerator = [[_browser selectedItems] objectEnumerator],
        item;

    while ((item = [enumerator nextObject]) !== nil)
        names.push([item objectForKey:@"name"]);

    [_selectionField setStringValue:names.length ? names.sort().join(@", ") : @"(none)"];

    var path = [],
        lastColumn = [_browser selectedColumn];

    for (var column = 0; column <= lastColumn; column++)
    {
        var row = [_browser selectedRowInColumn:column];

        if (row < 0)
            break;

        path.push([[_browser itemAtRow:row inColumn:column] objectForKey:@"name"]);
    }

    [_pathField setStringValue:@"/" + path.join(@"/")];
    [_pathControl setObjectValue:path.length ? @"/" + path.join(@"/") : nil];
    [_popUpPathControl setObjectValue:path.length ? @"/" + path.join(@"/") : nil];
}

@end
