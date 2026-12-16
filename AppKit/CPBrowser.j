/*
 * CPBrowser.j
 * AppKit
 *
 * Created by Ross Boucher.
 * Copyright 2010, 280 North, Inc.
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA
 */

@import <Foundation/CPObject.j>
@import <Foundation/CPIndexSet.j>

@import "CPControl.j"
@import "CPCursor.j"
@import "CPImage.j"
@import "CPScrollView.j"
@import "CPTableView.j"
@import "CPTextField.j"

@global CPApp

@protocol CPBrowserDelegate <CPObject>

@optional
- (BOOL)browser:(CPBrowser)browser acceptDrop:(id)info atRow:(CPInteger)row column:(CPInteger)column dropOperation:(CPTableViewDropOperation)dropOperation;
- (BOOL)browser:(CPBrowser)browser canDragRowsWithIndexes:(CPIndexSet)rowIndexes inColumn:(CPInteger)column withEvent:(CPEvent )event;
- (BOOL)browser:(CPBrowser)browser isLeafItem:(id)item;
- (BOOL)browser:(CPBrowser)browser shouldSelectRowIndexes:(CPIndexSet)anIndexSet inColumn:(CPInteger)column;
- (BOOL)browser:(CPBrowser)browser writeRowsWithIndexes:(CPIndexSet)rowIndexes inColumn:(CPInteger)column toPasteboard:(CPPasteboard)pasteboard;
- (CPDragOperation)browser:(CPBrowser)browser validateDrop:(id)info proposedRow:(CPInteger)row column:(CPInteger)column dropOperation:(CPTableViewDropOperation)dropOperation;
- (CPImage)browser:(CPBrowser)browser imageValueForItem:(id)anItem;
- (CPImage)browser:(CPBrowser)browser draggingImageForRowsWithIndexes:(CPIndexSet)rowIndexes inColumn:(CPInteger)column withEvent:(CPEvent)event offset:(CGPoint)dragImageOffset;
- (CPIndexSet)browser:(CPBrowser)browser selectionIndexesForProposedSelection:(CPIndexSet)proposedSelectionIndexes inColumn:(CPInteger)column;
- (CPInteger)browser:(CPBrowser)browser numberOfChildrenOfItem:(id)item;
- (CPView)browser:(CPBrowser)browser draggingViewForRowsWithIndexes:(CPIndexSet)rowIndexes inColumn:(CPInteger)column withEvent:(CPEvent)event offset:(CGPoint)dragImageOffset;
- (id)browser:(CPBrowser)browser child:(CPInteger)index ofItem:(id)item;
- (id)browser:(CPBrowser)browser objectValueForItem:(id)item;
- (id)rootItemForBrowser:(CPBrowser)browser;
- (void)browser:(CPBrowser)browser didChangeLastColumn:(CPInteger)oldLastColumn toColumn:(CPInteger)column;
- (void)browser:(CPBrowser)browser didResizeColumn:(CPInteger)column;
- (void)browserSelectionIsChanging:(CPBrowser)browser;
- (void)browserSelectionDidChange:(CPBrowser)browser;

@end

var CPBrowserDelegate_browser_acceptDrop_atRow_column_dropOperation_                        = 1 << 1,
    CPBrowserDelegate_browser_canDragRowsWithIndexes_inColumn_withEvent_                    = 1 << 2,
    CPBrowserDelegate_browser_isLeafItem_                                                   = 1 << 3,
    CPBrowserDelegate_browser_shouldSelectRowIndexes_inColumn_                              = 1 << 4,
    CPBrowserDelegate_browser_writeRowsWithIndexes_inColumn_toPasteboard_                   = 1 << 5,
    CPBrowserDelegate_browser_validateDrop_proposedRow_column_dropOperation_                = 1 << 6,
    CPBrowserDelegate_browser_draggingImageForRowsWithIndexes_inColumn_withEvent_offset_    = 1 << 7,
    CPBrowserDelegate_browser_imageValueForItem_                                            = 1 << 8,
    CPBrowserDelegate_browser_selectionIndexesForProposedSelection_inColumn_                = 1 << 9,
    CPBrowserDelegate_browser_numberOfChildrenOfItem_                                       = 1 << 10,
    CPBrowserDelegate_browser_draggingViewForRowsWithIndexes_inColumn_withEvent_offset_     = 1 << 11,
    CPBrowserDelegate_browser_child_ofItem_                                                 = 1 << 12,
    CPBrowserDelegate_browser_objectValueForItem_                                           = 1 << 13,
    CPBrowserDelegate_rootItemForBrowser_                                                   = 1 << 14,
    CPBrowserDelegate_browser_didChangeLastColumn_toColumn_                                 = 1 << 15,
    CPBrowserDelegate_browser_didResizeColumn_                                              = 1 << 16,
    CPBrowserDelegate_browserSelectionIsChanging_                                           = 1 << 17,
    CPBrowserDelegate_browserSelectionDidChange_                                            = 1 << 18;

/*!
    @ingroup appkit
    @class CPBrowser
*/
/*
    The width of the divider that a browser that separates its columns draws after each column.
*/
var CPBrowserColumnDividerWidth = 1.0,
    CPBrowserColumnDividerHitInset = 3.0,
    CPBrowserResizeControlHeight = 14.0;

/*!
    How the columns of a browser are sized, as in AppKit:
    - CPBrowserNoColumnResizing: the columns keep their widths, and the user cannot resize them.
    - CPBrowserAutoColumnResizing: the columns share the browser's width.
    - CPBrowserUserColumnResizing: the user resizes each column by dragging its divider, or
      the grabber at its foot where columns show legacy scrollers.
*/
CPBrowserNoColumnResizing   = 0;
CPBrowserAutoColumnResizing = 1;
CPBrowserUserColumnResizing = 2;

@implementation CPBrowser : CPControl
{
    id <CPBrowserDelegate>  _delegate;
    CPString                _pathSeparator;
    unsigned                _implementedDelegateMethods;

    CPView                  _contentView;
    CPScrollView            _horizontalScrollView;
    CPView                  _prototypeView;

    CPArray                 _tableViews;
    CPArray                 _tableDelegates;

    id                      _rootItem;

    BOOL                    _delegateSupportsImages;

    SEL                     _doubleAction @accessors(property=doubleAction);

    BOOL                    _allowsMultipleSelection;
    BOOL                    _allowsEmptySelection;

    Class                   _tableViewClass @accessors(property=tableViewClass);

    float                   _rowHeight;
    float                   _imageWidth;
    float                   _leafWidth;
    float                   _minColumnWidth;
    float                   _defaultColumnWidth @accessors(property=defaultColumnWidth);

    CPArray                 _columnWidths;

    BOOL                    _separatesColumns;
    CPArray                 _columnDividers;
    CPInteger               _columnResizingType;
    CPInteger               _maxVisibleColumns;
    CPArray                 _emptyColumns;
}

+ (CPString)defaultThemeClass
{
    return "browser";
}

+ (CPDictionary)themeAttributes
{
    return @{
        @"image-control-resize": [CPNull null],
        @"column-divider-color": [CPNull null],
        @"image-control-leaf": [CPNull null],
        @"image-control-leaf-pressed": [CPNull null]
    };
}

- (id)initWithFrame:(CGRect)aFrame
{
    if (self = [super initWithFrame:aFrame])
    {
        [self _init];
    }

    return self;
}

- (void)_init
{
    _rowHeight = 23.0;
    _defaultColumnWidth = 140.0;
    _minColumnWidth = 80.0;
    _imageWidth = 23.0;
    _leafWidth = 13.0;
    _columnWidths = [];

    _pathSeparator = "/";
    _tableViews = [];
    _tableDelegates = [];
    _allowsMultipleSelection = YES;
    _allowsEmptySelection = YES;
    _separatesColumns = YES;
    _columnDividers = [];
    /*
        AppKit's default for a browser made in code is automatic resizing (checked natively,
        2026-12-07), which is also Interface Builder's.
    */
    _columnResizingType = CPBrowserAutoColumnResizing;
    _maxVisibleColumns = 3;
    _emptyColumns = [];
    _tableViewClass = [_CPBrowserTableView class];

    /*
        2026-12-07: The selected row of a column without focus drew white text on the light grey
        of an unfocused selection. The prototype view set white as its own text colour for
        every selected table data view, which replaced the theme's colour for a row selected
        without focus; a focused row has more states and still took the theme's colour. The
        theme gives both colours, so the prototype view sets none.
    */
    _prototypeView = [[CPTextField alloc] initWithFrame:CGRectMakeZero()];
    [_prototypeView setVerticalAlignment:CPCenterVerticalTextAlignment];
    [_prototypeView setLineBreakMode:CPLineBreakByTruncatingTail];

    _horizontalScrollView = [[CPScrollView alloc] initWithFrame:[self bounds]];

    [_horizontalScrollView setHasVerticalScroller:NO];
    [_horizontalScrollView setAutohidesScrollers:YES];
    [_horizontalScrollView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

    /*
        The columns fill the visible height of the scroll view, which is its clip
        view's height. The content view took the browser's height, so where the
        theme gives the scroll view a content inset, the content view was taller
        than the clip view and could scroll.
    */
    _contentView = [[_CPBrowserContentView alloc] initWithFrame:CGRectMake(0, 0, 0, CGRectGetHeight([[_horizontalScrollView contentView] bounds]))];
    [_contentView _setBrowser:self];
    [_contentView setAutoresizingMask:CPViewHeightSizable];

    [_horizontalScrollView setDocumentView:_contentView];

    [self addSubview:_horizontalScrollView];
}

- (void)setPrototypeView:(CPView)aPrototypeView
{
    _prototypeView = [CPKeyedUnarchiver unarchiveObjectWithData:
                        [CPKeyedArchiver archivedDataWithRootObject:aPrototypeView]];
}

- (CPView)prototypeView
{
    return [CPKeyedUnarchiver unarchiveObjectWithData:
            [CPKeyedArchiver archivedDataWithRootObject:_prototypeView]];
}

- (void)setDelegate:(id <CPBrowserDelegate>)anObject
{
    if (_delegate === anObject)
        return;

    _delegate = anObject;
    _implementedDelegateMethods = 0;
    _delegateSupportsImages = NO;

    if ([_delegate respondsToSelector:@selector(browser:acceptDrop:atRow:column:dropOperation:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_acceptDrop_atRow_column_dropOperation_;

    if ([_delegate respondsToSelector:@selector(browser:canDragRowsWithIndexes:inColumn:withEvent:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_canDragRowsWithIndexes_inColumn_withEvent_;

    if ([_delegate respondsToSelector:@selector(browser:isLeafItem:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_isLeafItem_;

    if ([_delegate respondsToSelector:@selector(browser:shouldSelectRowIndexes:inColumn:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_shouldSelectRowIndexes_inColumn_;

    if ([_delegate respondsToSelector:@selector(browser:writeRowsWithIndexes:inColumn:toPasteboard:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_writeRowsWithIndexes_inColumn_toPasteboard_;

    if ([_delegate respondsToSelector:@selector(browser:validateDrop:proposedRow:column:dropOperation:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_validateDrop_proposedRow_column_dropOperation_;

    if ([_delegate respondsToSelector:@selector(browser:draggingImageForRowsWithIndexes:inColumn:withEvent:offset:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_draggingImageForRowsWithIndexes_inColumn_withEvent_offset_;

    if ([_delegate respondsToSelector:@selector(browser:imageValueForItem:)])
    {
        _delegateSupportsImages = YES;
        _implementedDelegateMethods |= CPBrowserDelegate_browser_imageValueForItem_;
    }

    if ([_delegate respondsToSelector:@selector(browser:selectionIndexesForProposedSelection:inColumn:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_selectionIndexesForProposedSelection_inColumn_;

    if ([_delegate respondsToSelector:@selector(browser:numberOfChildrenOfItem:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_numberOfChildrenOfItem_;

    if ([_delegate respondsToSelector:@selector(browser:draggingViewForRowsWithIndexes:inColumn:withEvent:offset:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_draggingViewForRowsWithIndexes_inColumn_withEvent_offset_;

    if ([_delegate respondsToSelector:@selector(browser:child:ofItem:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_child_ofItem_;

    if ([_delegate respondsToSelector:@selector(browser:objectValueForItem:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_objectValueForItem_;

    if ([_delegate respondsToSelector:@selector(rootItemForBrowser:)])
        _implementedDelegateMethods |= CPBrowserDelegate_rootItemForBrowser_;

    if ([_delegate respondsToSelector:@selector(browser:didChangeLastColumn:toColumn:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_didChangeLastColumn_toColumn_;

    if ([_delegate respondsToSelector:@selector(browser:didChangeLastColumn:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browser_didResizeColumn_;

    if ([_delegate respondsToSelector:@selector(browserSelectionIsChanging:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browserSelectionIsChanging_;

    if ([_delegate respondsToSelector:@selector(browserSelectionDidChange:)])
        _implementedDelegateMethods |= CPBrowserDelegate_browserSelectionDidChange_;

    [self loadColumnZero];
}

- (id)delegate
{
    return _delegate;
}

- (CPTableView)tableViewInColumn:(unsigned)index
{
    return _tableViews[index];
}

- (unsigned)columnOfTableView:(CPTableView)aTableView
{
    return [_tableViews indexOfObject:aTableView];
}

- (void)loadColumnZero
{
    _rootItem = [self _sendDelegateRootItemForBrowser];

    [self setLastColumn:-1];
    [self addColumn];
}

- (void)setLastColumn:(CPInteger)columnIndex
{
    if (columnIndex >= _tableViews.length)
        return;

    var oldValue = _tableViews.length - 1,
        indexPlusOne = columnIndex + 1; // unloads all later columns.

    if (columnIndex > 0)
        [_tableViews[columnIndex - 1] setNeedsDisplay:YES];

    [_tableViews[columnIndex] setNeedsDisplay:YES];

    [[_tableViews.slice(indexPlusOne) valueForKey:"enclosingScrollView"]
      makeObjectsPerformSelector:@selector(removeFromSuperview)];

    _tableViews = _tableViews.slice(0, indexPlusOne);
    _tableDelegates = _tableDelegates.slice(0, indexPlusOne);

    [self _sendDelegateBrowserDidChangeLastColumn:oldValue toColumn:columnIndex];

    [self tile];
}

- (int)lastColumn
{
    return _tableViews.length - 1;
}

- (void)addColumn
{
    var lastIndex = [self lastColumn],
        lastColumn = _tableViews[lastIndex],
        selectionIndexes = [lastColumn selectedRowIndexes];

    if (lastIndex >= 0 && [selectionIndexes count] > 1)
        [CPException raise:CPInvalidArgumentException
                    reason:"Can't add column, column "+lastIndex+" has invalid selection."];

    var index = lastIndex + 1,
        item = index === 0 ? _rootItem : [_tableDelegates[lastIndex] childAtIndex:[selectionIndexes firstIndex]];

    if (index > 0 && item && [self isLeafItem:item])
        return;

    var table = [[_tableViewClass alloc] initWithFrame:CGRectMakeZero() browser:self];

    [table setHeaderView:nil];
    [table setCornerView:nil];
    [table setEnabled:[self isEnabled]];
    [table setAllowsMultipleSelection:_allowsMultipleSelection];
    [table setAllowsEmptySelection:_allowsEmptySelection];
    [table registerForDraggedTypes:[self registeredDraggedTypes]];

    [self _addTableColumnsToTableView:table forColumnIndex:index];

    var delegate = [[_CPBrowserTableDelegate alloc] init];

    [delegate _setDelegate:_delegate];
    [delegate _setBrowser:self];
    [delegate _setIndex:index];
    [delegate _setItem:item];

    _tableViews[index] = table;
    _tableDelegates[index] = delegate;

    [table setDelegate:delegate];
    [table setDataSource:delegate];
    [table setTarget:delegate];
    [table setAction:@selector(_tableViewClicked:)];
    [table setDoubleAction:@selector(_tableViewDoubleClicked:)];
    [table setDraggingDestinationFeedbackStyle:CPTableViewDraggingDestinationFeedbackStyleRegular];

    var scrollView = [[_CPBrowserScrollView alloc] initWithFrame:CGRectMakeZero()];
    [scrollView _setBrowser:self];
    [scrollView setDocumentView:table];
    [scrollView setHasHorizontalScroller:NO];
    [scrollView setAutoresizingMask:CPViewHeightSizable];

    [_contentView addSubview:scrollView];

    [self tile];

    [self scrollColumnToVisible:index];
}

- (void)_addTableColumnsToTableView:(CPTableView)aTableView forColumnIndex:(unsigned)index
{
    if (_delegateSupportsImages)
    {
        var column = [[CPTableColumn alloc] initWithIdentifier:@"Image"],
            view = [[CPImageView alloc] initWithFrame:CGRectMakeZero()];

        [view setImageScaling:CPImageScaleProportionallyDown];

        [column setDataView:view];
        [column setResizingMask:CPTableColumnNoResizing];

        [aTableView addTableColumn:column];
    }

    var column = [[CPTableColumn alloc] initWithIdentifier:@"Content"];

    [column setDataView:_prototypeView];
    [column setResizingMask:CPTableColumnNoResizing];

    [aTableView addTableColumn:column];

    var column = [[CPTableColumn alloc] initWithIdentifier:@"Leaf"],
        view = [[_CPBrowserLeafView alloc] initWithFrame:CGRectMakeZero()];


    [column setDataView:view];
    [column setResizingMask:CPTableColumnNoResizing];

    [aTableView addTableColumn:column];
}

- (void)reloadColumn:(CPInteger)column
{
    [[self tableViewInColumn:column] reloadData];
}

- (void)tile
{
    /*
        The height comes from the clip view, not from the content view itself, so
        that tile gives the columns the visible height whatever the content view's
        height was.
    */
    var xOrigin = 0,
        stripWidth = [self _columnStripWidth],
        showsGrabbers = [self _columnsShowGrabbers],
        height = CGRectGetHeight([[_horizontalScrollView contentView] bounds]),
        isAutomatic = _columnResizingType === CPBrowserAutoColumnResizing,
        automaticWidth = isAutomatic ? [self _automaticColumnWidth] : 0.0;

    for (var i = 0, count = _tableViews.length; i < count; i++)
    {
        var tableView = _tableViews[i],
            scrollView = [tableView enclosingScrollView],
            width = isAutomatic ? automaticWidth : [self widthOfColumn:i],
            tableHeight = CGRectGetHeight([tableView bounds]);

        [[tableView tableColumnWithIdentifier:"Image"] setWidth:_imageWidth];
        [[tableView tableColumnWithIdentifier:"Content"] setWidth:[self columnContentWidthForColumnWidth:width]];
        [[tableView tableColumnWithIdentifier:"Leaf"] setWidth:_leafWidth];

        [tableView setRowHeight:_rowHeight];
        [tableView setFrameSize:CGSizeMake(width - stripWidth, tableHeight)];
        [scrollView setFrameOrigin:CGPointMake(xOrigin, 0)];
        [scrollView setFrameSize:CGSizeMake(width, height)];
        [[scrollView _resizeControl] setHidden:!showsGrabbers];

        xOrigin += width;

        if (_separatesColumns)
        {
            var divider = [self _columnDividerAtIndex:i];

            [divider setFrame:CGRectMake(xOrigin, 0, CPBrowserColumnDividerWidth, height)];
            [divider _setColumnIndex:i];
            xOrigin += CPBrowserColumnDividerWidth;
        }
    }

    /*
        With automatic resizing the browser shows its visible columns in full: where fewer
        columns are loaded than are visible, empty columns fill the rest of its width, as in
        AppKit.
    */
    var emptyCount = isAutomatic ? MAX(0, [self _automaticVisibleColumnCount] - count) : 0;

    for (var e = 0; e < emptyCount; e++)
    {
        [[self _emptyColumnAtIndex:e] setFrame:CGRectMake(xOrigin, 0, automaticWidth, height)];
        xOrigin += automaticWidth;

        if (_separatesColumns)
        {
            var emptyDivider = [self _columnDividerAtIndex:count + e];

            [emptyDivider setFrame:CGRectMake(xOrigin, 0, CPBrowserColumnDividerWidth, height)];
            [emptyDivider _setColumnIndex:CPNotFound];
            xOrigin += CPBrowserColumnDividerWidth;
        }
    }

    [self _removeEmptyColumnsFromIndex:emptyCount];
    [self _removeColumnDividersFromIndex:_separatesColumns ? count + emptyCount : 0];
    [_contentView setFrameSize:CGSizeMake(xOrigin, height)];
    [_contentView updateTrackingAreas];
    [self setNeedsLayout];
}

/*
    2026-12-07: CPBrowser had no automatic column resizing. As in AppKit, with
    CPBrowserAutoColumnResizing the browser shows as many columns as fit at the minimum column
    width, up to maxVisibleColumns and at least one, and gives them equal shares of its width
    after the dividers. The widths follow the browser's width; the user cannot resize them.
*/
- (CPInteger)_automaticVisibleColumnCount
{
    var width = [self _visibleColumnAreaWidth],
        separator = _separatesColumns ? CPBrowserColumnDividerWidth : 0.0,
        fitting = FLOOR((width + separator) / (MAX(_minColumnWidth, 1.0) + separator));

    if (_maxVisibleColumns > 0)
        fitting = MIN(fitting, _maxVisibleColumns);

    return MAX(1, fitting);
}

- (float)_automaticColumnWidth
{
    var count = [self _automaticVisibleColumnCount],
        separator = _separatesColumns ? CPBrowserColumnDividerWidth : 0.0;

    return FLOOR(([self _visibleColumnAreaWidth] - count * separator) / count);
}

- (float)_visibleColumnAreaWidth
{
    return CGRectGetWidth([[_horizontalScrollView contentView] bounds]);
}

- (CPView)_emptyColumnAtIndex:(int)anIndex
{
    var column = _emptyColumns[anIndex];

    if (!column)
    {
        column = [[CPView alloc] initWithFrame:CGRectMakeZero()];
        [_contentView addSubview:column positioned:CPWindowBelow relativeTo:nil];
        _emptyColumns[anIndex] = column;
    }

    return column;
}

- (void)_removeEmptyColumnsFromIndex:(int)anIndex
{
    for (var i = anIndex, count = _emptyColumns.length; i < count; i++)
        [_emptyColumns[i] removeFromSuperview];

    _emptyColumns = _emptyColumns.slice(0, anIndex);
}

/*!
    Returns the most columns the browser shows at once with automatic column resizing. The
    default is 3.
*/
- (CPInteger)maxVisibleColumns
{
    return _maxVisibleColumns;
}

/*!
    Sets the most columns the browser shows at once with automatic column resizing.
*/
- (void)setMaxVisibleColumns:(CPInteger)aCount
{
    if (aCount < 1 || _maxVisibleColumns === aCount)
        return;

    _maxVisibleColumns = aCount;
    [self tile];
}

/*!
    Returns the index of the first column the browser shows, wholly or in part.
*/
- (CPInteger)firstVisibleColumn
{
    var visibleRect = [_horizontalScrollView documentVisibleRect],
        frames = [self _columnSlotFrames];

    for (var i = 0, count = frames.length; i < count; i++)
        if (CGRectIntersectsRect(frames[i], visibleRect))
            return i;

    return CPNotFound;
}

/*!
    Returns the index of the last column the browser shows, wholly or in part. With automatic
    resizing, it counts the empty columns after the last loaded one.
*/
- (CPInteger)lastVisibleColumn
{
    var visibleRect = [_horizontalScrollView documentVisibleRect],
        frames = [self _columnSlotFrames];

    for (var i = frames.length - 1; i >= 0; i--)
        if (CGRectIntersectsRect(frames[i], visibleRect))
            return i;

    return CPNotFound;
}

/*!
    Returns the number of columns the browser shows, wholly or in part.
*/
- (CPInteger)numberOfVisibleColumns
{
    var first = [self firstVisibleColumn];

    return first === CPNotFound ? 0 : [self lastVisibleColumn] - first + 1;
}

/*
    The frames of the loaded columns, then of the empty columns, in the content view.
*/
- (CPArray)_columnSlotFrames
{
    var frames = [];

    for (var i = 0, count = _tableViews.length; i < count; i++)
        frames.push([[_tableViews[i] enclosingScrollView] frame]);

    for (var i = 0, count = _emptyColumns.length; i < count; i++)
        frames.push([_emptyColumns[i] frame]);

    return frames;
}

/*
    2026-12-07: Each column kept a strip of legacy scroller width beside its table view in
    every scroller style, with a grabber at its foot. In AppKit that strip belongs to the
    legacy style, where it holds the scroller's track; with overlay scrollers the column's
    rows run its full width, the scroller lies over them, and the column has no grabber.
*/
- (float)_columnStripWidth
{
    return [self _columnScrollerStyle] === CPScrollerStyleLegacy ? [CPScroller scrollerWidth] : 0.0;
}

- (CPScrollerStyle)_columnScrollerStyle
{
    return _tableViews.length ? [[_tableViews[0] enclosingScrollView] scrollerStyle] : [CPScrollView globalScrollerStyle];
}

/*
    A column shows its grabber only where the user resizes columns and the column has the
    legacy strip to hold it.
*/
- (BOOL)_columnsShowGrabbers
{
    return _columnResizingType === CPBrowserUserColumnResizing && [self _columnScrollerStyle] === CPScrollerStyleLegacy;
}

/*!
    Returns how the browser sizes its columns: CPBrowserNoColumnResizing,
    CPBrowserAutoColumnResizing or CPBrowserUserColumnResizing.
*/
- (CPInteger)columnResizingType
{
    return _columnResizingType;
}

/*!
    Sets how the browser sizes its columns.
*/
- (void)setColumnResizingType:(CPInteger)aType
{
    if (_columnResizingType === aType)
        return;

    _columnResizingType = aType;
    [self tile];
}

/*
    2026-12-07: Nothing marked where one column ended and the next began: the columns were
    borderless scroll views placed edge to edge. As in AppKit, a browser that separates its
    columns (the default) now draws a divider after each column, in the theme's
    column-divider-color. The dividers are views in the content view, placed by tile.
*/
- (CPView)_columnDividerAtIndex:(int)anIndex
{
    var divider = _columnDividers[anIndex];

    if (!divider)
    {
        divider = [[_CPBrowserColumnDivider alloc] initWithFrame:CGRectMakeZero()];
        [divider _setBrowser:self];
        [divider setBackgroundColor:[self currentValueForThemeAttribute:@"column-divider-color"]];
        [_contentView addSubview:divider];
        _columnDividers[anIndex] = divider;
    }

    return divider;
}

- (void)_removeColumnDividersFromIndex:(int)anIndex
{
    for (var i = anIndex, count = _columnDividers.length; i < count; i++)
        [_columnDividers[i] removeFromSuperview];

    _columnDividers = _columnDividers.slice(0, anIndex);
}

/*!
    Returns YES if the browser draws a divider after each column. The default is YES.
*/
- (BOOL)separatesColumns
{
    return _separatesColumns;
}

/*!
    Sets whether the browser draws a divider after each column.
*/
- (void)setSeparatesColumns:(BOOL)shouldSeparate
{
    shouldSeparate = !!shouldSeparate;

    if (_separatesColumns === shouldSeparate)
        return;

    _separatesColumns = shouldSeparate;
    [self tile];
}

/*
    The column dividers and the resize grabbers take their theme values here, so they follow a
    change of HUD mode, of appearance or of theme.

    2026-12-07: The strip beside each table view, where the vertical scroller and the grabber
    sit, showed whatever was behind the browser: the column's scroll view had no background.
    As in AppKit, a column's background covers its whole width, so each column's scroll view
    takes its table view's background colour.
*/
- (void)layoutSubviews
{
    [super layoutSubviews];

    var dividerColor = [self currentValueForThemeAttribute:@"column-divider-color"],
        resizeImage = [self currentValueForThemeAttribute:@"image-control-resize"];

    for (var i = 0, count = _columnDividers.length; i < count; i++)
        [_columnDividers[i] setBackgroundColor:dividerColor];

    for (var i = 0, count = _tableViews.length; i < count; i++)
    {
        var tableView = _tableViews[i],
            scrollView = [tableView enclosingScrollView];

        [scrollView setBackgroundColor:[tableView backgroundColor]];
        [scrollView _setResizeControlImage:resizeImage];
    }

    var columnBackground = _tableViews.length ? [_tableViews[0] backgroundColor] : nil;

    for (var i = 0, count = _emptyColumns.length; i < count; i++)
        [_emptyColumns[i] setBackgroundColor:columnBackground];
}

/*
    With automatic column resizing the column widths follow the browser's width.
*/
- (void)setFrameSize:(CGSize)aSize
{
    [super setFrameSize:aSize];

    if (_columnResizingType === CPBrowserAutoColumnResizing)
        [self tile];
}

- (unsigned)rowAtPoint:(CGPoint)aPoint
{
    var column = [self columnAtPoint:aPoint];
    if (column === -1)
        return -1;

    var tableView = _tableViews[column];
    return [tableView rowAtPoint:[tableView convertPoint:aPoint fromView:self]];
}

- (unsigned)columnAtPoint:(CGPoint)aPoint
{
    var adjustedPoint = [_contentView convertPoint:aPoint fromView:self];

    for (var i = 0, count = _tableViews.length; i < count; i++)
    {
        var frame = [[_tableViews[i] enclosingScrollView] frame];
        if (CGRectContainsPoint(frame, adjustedPoint))
            return i;
    }

    return -1;
}

- (CGRect)rectOfRow:(unsigned)aRow inColumn:(unsigned)aColumn
{
    var tableView = _tableViews[aColumn],
        rect = [tableView rectOfRow:aRow];

    rect.origin = [self convertPoint:rect.origin fromView:tableView];
    return rect;
}

// ITEMS

- (id)itemAtRow:(CPInteger)row inColumn:(CPInteger)column
{
    return [_tableDelegates[column] childAtIndex:row] || nil;
}

- (BOOL)isLeafItem:(id)item
{
    return (_implementedDelegateMethods & CPBrowserDelegate_browser_isLeafItem_) && [_delegate browser:self isLeafItem:item];
}

- (id)parentForItemsInColumn:(CPInteger)column
{
    return [_tableDelegates[column] _item] || nil;
}

- (CPSet)selectedItems
{
    var selectedColumn = [self selectedColumn],
        selectedIndexes = [self selectedRowIndexesInColumn:selectedColumn],
        set = [CPSet set],
        index = [selectedIndexes firstIndex];

    while (index !== CPNotFound)
    {
        [set addObject:[self itemAtRow:index inColumn:selectedColumn]];
        index = [selectedIndexes indexGreaterThanIndex:index];
    }

    return set;
}

- (id)selectedItem
{
    var selectedColumn = [self selectedColumn],
        selectedRow = [self selectedRowInColumn:selectedColumn];

    return [self itemAtRow:selectedRow inColumn:selectedColumn];
}

// CLICK EVENTS

- (void)trackMouse:(CPEvent)anEvent
{
}

/*
    2026-12-16: A click first changes the selection, which already opens the clicked branch's
    column; the columns are rebuilt here only when they do not yet end at the clicked row, as
    after a click on the row that was already selected, which changes no selection.
*/
- (void)_column:(unsigned)columnIndex clickedRow:(unsigned)rowIndex
{
    var expectedLastColumn = columnIndex;

    if (rowIndex >= 0 && [[_tableViews[columnIndex] selectedRowIndexes] count] === 1 && ![self isLeafItem:[self itemAtRow:rowIndex inColumn:columnIndex]])
        expectedLastColumn = columnIndex + 1;

    if ([self lastColumn] !== expectedLastColumn)
    {
        [self setLastColumn:columnIndex];

        if (rowIndex >= 0)
            [self addColumn];
    }

    [self doClick:self];
}

- (void)sendAction
{
    [self sendAction:_action to:_target];
}

- (void)doClick:(id)sender
{
    [self sendAction:_action to:_target];
}

- (void)doDoubleClick:(id)sender
{
    [self sendAction:_doubleAction to:_target];
}

- (void)keyDown:(CPEvent)anEvent
{
    if (![self isEnabled])
        return [super keyDown:anEvent];

    var key = [anEvent charactersIgnoringModifiers],
        column = [self selectedColumn];

    if (column === CPNotFound)
        return;

    if (key === CPLeftArrowFunctionKey || key === CPRightArrowFunctionKey)
    {
        if (key === CPLeftArrowFunctionKey)
        {
            var previousColumn = column - 1,
                selectedRow = [self selectedRowInColumn:previousColumn];

            [self selectRow:selectedRow inColumn:previousColumn];
        }
        else
            [self selectRow:0 inColumn:column + 1];
    }
    else
        [_tableViews[column] keyDown:anEvent];
}

// SIZING

- (float)columnContentWidthForColumnWidth:(float)aWidth
{
    var columnSpacing = [_tableViews[0] intercellSpacing].width;
    return aWidth - (_leafWidth + columnSpacing + (_delegateSupportsImages ? _imageWidth + columnSpacing : 0)) - columnSpacing - [self _columnStripWidth];
}

- (float)columnWidthForColumnContentWidth:(float)aWidth
{
    var columnSpacing = [_tableViews[0] intercellSpacing].width;
    return aWidth + (_leafWidth + columnSpacing + (_delegateSupportsImages ? _imageWidth + columnSpacing: 0)) + columnSpacing + [self _columnStripWidth];
}

- (void)setImageWidth:(float)aWidth
{
    _imageWidth = aWidth;
    [self tile];
}

- (float)imageWidth
{
    return _imageWidth;
}

- (void)setMinColumnWidth:(float)minWidth
{
    _minColumnWidth = minWidth;
    [self tile];
}

- (float)minColumnWidth
{
    return _minColumnWidth;
}

- (void)setWidth:(float)aWidth ofColumn:(unsigned)column
{
    _columnWidths[column] = aWidth;

    [self _sendDelegateBrowserDidResizeColumn:column];
    [self tile];
}

- (float)widthOfColumn:(unsigned)column
{
    var width = _columnWidths[column];

    if (width == null)
        width = _defaultColumnWidth;

    return MAX([CPScroller scrollerWidth], MAX(_minColumnWidth, width));
}

- (void)setRowHeight:(float)aHeight
{
    _rowHeight = aHeight;
}

- (float)rowHeight
{
    return _rowHeight;
}

// SCROLLERS

- (void)scrollColumnToVisible:(unsigned)columnIndex
{
    [_contentView scrollRectToVisible:[[[self tableViewInColumn:columnIndex] enclosingScrollView] frame]];
}

- (void)scrollRowToVisible:(unsigned)rowIndex inColumn:(unsigned)columnIndex
{
    [self scrollColumnToVisible:columnIndex];
    [[self tableViewInColumn:columnIndex] scrollRowToVisible:rowIndex];
}

- (BOOL)autohidesScroller
{
    return [_horizontalScrollView autohidesScrollers];
}

- (void)setAutohidesScroller:(BOOL)shouldHide
{
    [_horizontalScrollView setAutohidesScrollers:shouldHide];
}

// SELECTION

- (unsigned)selectedRowInColumn:(unsigned)columnIndex
{
    if (columnIndex > [self lastColumn] || columnIndex < 0)
        return -1;

    return [_tableViews[columnIndex] selectedRow];
}

- (unsigned)selectedColumn
{
    var column = [self lastColumn],
        row = [self selectedRowInColumn:column];

    if (row >= 0)
        return column;
    else
        return column - 1;
}

- (void)selectRow:(unsigned)row inColumn:(unsigned)column
{
    var selectedIndexes = row === -1 ? [CPIndexSet indexSet] : [CPIndexSet indexSetWithIndex:row];
    [self selectRowIndexes:selectedIndexes inColumn:column];
}

- (BOOL)allowsMultipleSelection
{
    return _allowsMultipleSelection;
}

- (void)setAllowsMultipleSelection:(BOOL)shouldAllow
{
    if (_allowsMultipleSelection === shouldAllow)
        return;

    _allowsMultipleSelection = shouldAllow;
    [_tableViews makeObjectsPerformSelector:@selector(setAllowsMultipleSelection:) withObject:shouldAllow];
}

- (BOOL)allowsEmptySelection
{
    return _allowsEmptySelection;
}

- (void)setAllowsEmptySelection:(BOOL)shouldAllow
{
    if (_allowsEmptySelection === shouldAllow)
        return;

    _allowsEmptySelection = shouldAllow;
    [_tableViews makeObjectsPerformSelector:@selector(setAllowsEmptySelection:) withObject:shouldAllow];
}

- (CPIndexSet)selectedRowIndexesInColumn:(unsigned)column
{
    if (column < 0 || column > [self lastColumn] +1)
        return [CPIndexSet indexSet];

    return [[self tableViewInColumn:column] selectedRowIndexes];
}

- (void)selectRowIndexes:(CPIndexSet)indexSet inColumn:(unsigned)column
{
    if (column < 0 || column > [self lastColumn] + 1)
        return;

    indexSet = [self _sendDelegateBrowserSelectionIndexesForProposedSelection:indexSet inColumn:column];

    if (![self _sendDelegateBrowserShouldSelectRowIndexes:indexSet inColumn:column])
        return;

    [self _sendDelegateBrowserSelectionIsChanging];

    if (column > [self lastColumn])
        [self addColumn];

    [self setLastColumn:column];

    [[self tableViewInColumn:column] selectRowIndexes:indexSet byExtendingSelection:NO];

    /*
        2026-12-16: A single selected branch shows its children in the next column, as in
        canonical AppKit (macOS 27.3, by probe: -selectRow:inColumn: on a branch makes the next
        column the last, unselected; on a leaf the selected column stays the last). The
        browser removed the later columns and selected the row but opened no column, so a
        selection made in code, such as a path control's choice, showed an empty column where
        the branch's children belonged. -addColumn opens no column for a leaf.

        The table's selection change comes back here through -tableViewSelectionDidChange:
        while the table selects, and that inner call opens the column; the outer call opens
        none when the column is already open, or it would open a stray column after it.
    */
    if ([indexSet count] === 1 && [self lastColumn] === column)
        [self addColumn];

    [self _updateColumnsFocusState];
    [self scrollColumnToVisible:column];

    [self _sendDelegateBrowserSelectionDidChange];
}

/*
    2026-12-07: The selected row of a column drew white text after another column became the
    selected column. Only the selected column counts as focused, so a change of selected column
    changes the focus of the columns without a change of first responder. A table view updates
    the focus state of its data views only when the window's first responder or key state
    changes, so the earlier column kept the focused state on its selected row: white text on the
    unfocused grey highlight. The browser now updates every column after each change of
    selection.
*/
- (void)_updateColumnsFocusState
{
    for (var i = 0, count = [_tableViews count]; i < count; i++)
    {
        [_tableViews[i] _updateDataViewsFocusState];
        [_tableViews[i] setNeedsDisplay:YES];
    }
}

- (void)setBackgroundColor:(CPColor)aColor
{
    [super setBackgroundColor:aColor];
    [_contentView setBackgroundColor:aColor];
}

- (BOOL)acceptsFirstResponder
{
    return [self isEnabled];
}

/*
    2026-12-07: A disabled browser still selected rows and opened columns. Each column is a
    table view that takes the clicks itself, and the browser did not pass its enabled state to
    them, so only the browser's own theme state changed. The browser now passes the state to
    every column, and addColumn gives it to each new column. A disabled browser also refuses
    first responder and passes keys on.
*/
- (void)setEnabled:(BOOL)isEnabled
{
    [super setEnabled:isEnabled];

    for (var i = 0, count = [_tableViews count]; i < count; i++)
        [_tableViews[i] setEnabled:isEnabled];
}

// DRAG AND DROP

- (void)registerForDraggedTypes:(CPArray)types
{
    [super registerForDraggedTypes:types];
    [_tableViews makeObjectsPerformSelector:@selector(registerForDraggedTypes:) withObject:types];
}

@end

@implementation CPBrowser (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        [self _init];

        _allowsEmptySelection = [aCoder decodeBoolForKey:@"CPBrowserAllowsEmptySelectionKey"];
        _allowsMultipleSelection = [aCoder decodeBoolForKey:@"CPBrowserAllowsMultipleSelectionKey"];
        _prototypeView = [aCoder decodeObjectForKey:@"CPBrowserPrototypeViewKey"];
        _rowHeight = [aCoder decodeFloatForKey:@"CPBrowserRowHeightKey"];
        _imageWidth = [aCoder decodeFloatForKey:@"CPBrowserImageWidthKey"];
        _minColumnWidth = [aCoder decodeFloatForKey:@"CPBrowserMinColumnWidthKey"];
        _columnWidths = [aCoder decodeObjectForKey:@"CPBrowserColumnWidthsKey"];

        if ([aCoder containsValueForKey:@"CPBrowserSeparatesColumnsKey"])
            _separatesColumns = [aCoder decodeBoolForKey:@"CPBrowserSeparatesColumnsKey"];

        if ([aCoder containsValueForKey:@"CPBrowserColumnResizingTypeKey"])
            _columnResizingType = [aCoder decodeIntForKey:@"CPBrowserColumnResizingTypeKey"];

        if ([aCoder containsValueForKey:@"CPBrowserMaxVisibleColumnsKey"])
            _maxVisibleColumns = [aCoder decodeIntForKey:@"CPBrowserMaxVisibleColumnsKey"];

        /*
            2026-12-07: The default column width was not archived, so a browser from a cib or
            an archive took 140 whatever its own width was.
        */
        if ([aCoder containsValueForKey:@"CPBrowserDefaultColumnWidthKey"])
            _defaultColumnWidth = [aCoder decodeFloatForKey:@"CPBrowserDefaultColumnWidthKey"];

        [self setDelegate:[aCoder decodeObjectForKey:@"CPBrowserDelegateKey"]];
        /*
            2026-12-07: A browser from a cib stopped autohiding its horizontal scroller. The
            archive held null for the setting, because nib2cib makes no scroll view to ask, and
            the null decoded as NO. The setting is now archived only where a scroll view holds
            it; without it, the browser keeps its default.
        */
        if ([aCoder containsValueForKey:@"CPBrowserAutohidesScrollerKey"])
            [self setAutohidesScroller:[aCoder decodeBoolForKey:@"CPBrowserAutohidesScrollerKey"]];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    // Don't encode the subviews, they're transient and will be recreated from data.
    var actualSubviews = _subviews;
    _subviews = [];
    [super encodeWithCoder:aCoder];
    _subviews = actualSubviews;

    if (_horizontalScrollView)
        [aCoder encodeBool:[self autohidesScroller] forKey:@"CPBrowserAutohidesScrollerKey"];
    [aCoder encodeBool:_allowsEmptySelection forKey:@"CPBrowserAllowsEmptySelectionKey"];
    [aCoder encodeBool:_allowsMultipleSelection forKey:@"CPBrowserAllowsMultipleSelectionKey"];
    [aCoder encodeObject:_delegate forKey:@"CPBrowserDelegateKey"];
    [aCoder encodeObject:_prototypeView forKey:@"CPBrowserPrototypeViewKey"];
    [aCoder encodeFloat:_rowHeight forKey:@"CPBrowserRowHeightKey"];
    [aCoder encodeFloat:_imageWidth forKey:@"CPBrowserImageWidthKey"];
    [aCoder encodeFloat:_minColumnWidth forKey:@"CPBrowserMinColumnWidthKey"];
    [aCoder encodeObject:_columnWidths forKey:@"CPBrowserColumnWidthsKey"];
    [aCoder encodeBool:_separatesColumns forKey:@"CPBrowserSeparatesColumnsKey"];
    [aCoder encodeInt:_columnResizingType forKey:@"CPBrowserColumnResizingTypeKey"];
    [aCoder encodeInt:_maxVisibleColumns forKey:@"CPBrowserMaxVisibleColumnsKey"];
    [aCoder encodeFloat:_defaultColumnWidth forKey:@"CPBrowserDefaultColumnWidthKey"];
}

@end


/*
    The grabber at the foot of a column, which resizes the column when dragged. It shows the
    browser's image-control-resize, which the browser gives it on each layout.
*/
@implementation _CPBrowserResizeControl : CPView
{
    CGPoint     _mouseDownX;
    CPBrowser   _browser;
    unsigned    _index;
    unsigned    _width;
    CPImageView _imageView;
}

- (id)initWithFrame:(CGRect)aFrame
{
    if (self = [super initWithFrame:aFrame])
    {
        _imageView = [[CPImageView alloc] initWithFrame:[self bounds]];
        [_imageView setImageScaling:CPImageScaleNone];
        [_imageView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
        [self addSubview:_imageView];

        [self addTrackingArea:[[CPTrackingArea alloc] initWithRect:CGRectMakeZero()
                                                           options:CPTrackingCursorUpdate | CPTrackingActiveInKeyWindow | CPTrackingInVisibleRect
                                                             owner:self
                                                          userInfo:nil]];
    }

    return self;
}

/*
    The left-right resize cursor shows over the grabber, as in AppKit.
*/
- (void)cursorUpdate:(CPEvent)anEvent
{
    [[CPCursor resizeLeftRightCursor] set];
}

- (void)setImage:(CPImage)anImage
{
    [_imageView setImage:anImage];
}

- (CPImage)image
{
    return [_imageView image];
}

/*
    The grabber takes the mouse itself, not its image view, so that a drag resizes the column.
*/
- (CPView)hitTest:(CGPoint)aPoint
{
    return CGRectContainsPoint([self frame], aPoint) ? self : nil;
}

- (void)mouseDown:(CPEvent)anEvent
{
    _mouseDownX = [anEvent locationInWindow].x;
    _browser = [[self superview] _browser];
    _index = [_browser columnOfTableView:[[self superview] documentView]];
    _width = [_browser widthOfColumn:_index];
}

- (void)mouseDragged:(CPEvent)anEvent
{
    var deltaX = [anEvent locationInWindow].x - _mouseDownX;
    [_browser setWidth:_width + deltaX ofColumn:_index];
}

- (void)mouseUp:(CPEvent)anEvent
{
}

@end

/*
    The divider after a column. Where the user resizes columns, dragging it resizes the column
    before it, and the resize cursor shows over it, as in AppKit. The divider is one point wide;
    the browser's content view gives it the mouse within a few points on either side, so it is
    easy to hit.
*/
@implementation _CPBrowserColumnDivider : CPView
{
    CPBrowser   _browser;
    CPInteger   _columnIndex;
    float       _mouseDownX;
    float       _width;
}

- (void)_setBrowser:(CPBrowser)aBrowser
{
    _browser = aBrowser;
}

- (void)_setColumnIndex:(CPInteger)anIndex
{
    _columnIndex = anIndex;
}

- (CPInteger)_columnIndex
{
    return _columnIndex;
}

- (void)mouseDown:(CPEvent)anEvent
{
    _mouseDownX = [anEvent locationInWindow].x;
    _width = [_browser widthOfColumn:_columnIndex];
}

- (void)mouseDragged:(CPEvent)anEvent
{
    [_browser setWidth:_width + [anEvent locationInWindow].x - _mouseDownX ofColumn:_columnIndex];
}

- (void)mouseUp:(CPEvent)anEvent
{
}

@end

/*
    The browser's content view, which holds the columns and the dividers. Where the user
    resizes columns, it gives a point within CPBrowserColumnDividerHitInset of a divider to
    that divider, and shows the resize cursor there.
*/
@implementation _CPBrowserContentView : CPView
{
    CPBrowser   _browser;
}

- (void)_setBrowser:(CPBrowser)aBrowser
{
    _browser = aBrowser;
}

- (CGRect)_hitRectOfDivider:(CPView)aDivider
{
    return CGRectInset([aDivider frame], -CPBrowserColumnDividerHitInset, 0.0);
}

- (CPView)hitTest:(CGPoint)aPoint
{
    if ([_browser columnResizingType] === CPBrowserUserColumnResizing && ![self isHidden])
    {
        var localPoint = [self convertPoint:aPoint fromView:[self superview]],
            dividers = _browser._columnDividers;

        for (var i = 0, count = dividers.length; i < count; i++)
            if (CGRectContainsPoint([self _hitRectOfDivider:dividers[i]], localPoint))
                return dividers[i];
    }

    return [super hitTest:aPoint];
}

- (void)updateTrackingAreas
{
    var areas = [[self trackingAreas] copy];

    for (var i = 0, count = [areas count]; i < count; i++)
        [self removeTrackingArea:areas[i]];

    if ([_browser columnResizingType] === CPBrowserUserColumnResizing)
    {
        var dividers = _browser._columnDividers;

        for (var i = 0, count = dividers.length; i < count; i++)
            [self addTrackingArea:[[CPTrackingArea alloc] initWithRect:[self _hitRectOfDivider:dividers[i]]
                                                               options:CPTrackingCursorUpdate | CPTrackingActiveInKeyWindow
                                                                 owner:self
                                                              userInfo:nil]];
    }

    [super updateTrackingAreas];
}

- (void)cursorUpdate:(CPEvent)anEvent
{
    [[CPCursor resizeLeftRightCursor] set];
}

@end

/*
    The scroll view of one column. Its grabber sits in the bottom right corner, in the strip of
    scroller width that tile keeps free beside the table view, whether or not the vertical
    scroller shows.
*/
@implementation _CPBrowserScrollView : CPScrollView
{
    _CPBrowserResizeControl  _resizeControl;
    CPBrowser                _browser @accessors;
}

- (id)initWithFrame:(CGRect)aFrame
{
    if (self = [super initWithFrame:aFrame])
    {
        /*
            2026-12-07: The grabber flickered while its column was resized. It had no
            autoresizing mask, so a resize of the scroll view left it at its old position until
            reflectScrolledClipView: moved it to the new corner. It is now pinned to the bottom
            right corner, so the resize itself carries it.
        */
        _resizeControl = [[_CPBrowserResizeControl alloc] initWithFrame:CGRectMakeZero()];
        [_resizeControl setAutoresizingMask:CPViewMinXMargin | CPViewMinYMargin];
        [self addSubview:_resizeControl];
    }

    return self;
}

- (void)_setResizeControlImage:(CPImage)anImage
{
    [_resizeControl setImage:anImage];
}

/*
    2026-12-07: While a column was resized, the selected row of its parent column flickered
    between ending short of the divider and reaching it, and the grabber stopped taking the
    mouse until the selection changed. The clip view excluded the strip beside the table view
    only for a shown legacy scroller; with a hidden or overlay scroller it covered the strip.
    The browser's tile narrowed the table view, then the clip view's frame change made the
    table view widen itself to the clip view, over the strip and the grabber. The clip view
    of a column now always leaves the strip free, so the table view and the browser agree on
    its width.
*/
- (CGRect)_layoutScrollersInFrame:(CGRect)aFrame
                  showingVertical:(BOOL)showVertical
                showingHorizontal:(BOOL)showHorizontal
                      verticalGap:(BOOL)verticalGap
                    horizontalGap:(BOOL)horizontalGap
{
    var contentFrame = [super _layoutScrollersInFrame:aFrame
                                      showingVertical:showVertical
                                    showingHorizontal:showHorizontal
                                          verticalGap:verticalGap
                                        horizontalGap:horizontalGap];

    contentFrame.size.width = MIN(CGRectGetWidth(contentFrame), CGRectGetWidth(aFrame) - [_browser _columnStripWidth]);

    return contentFrame;
}

/*
    A change of scroller style changes the column's strip, so the browser lays its columns out
    again.
*/
- (void)setScrollerStyle:(CPScrollerStyle)aStyle
{
    [super setScrollerStyle:aStyle];
    [_browser tile];
}

- (_CPBrowserResizeControl)_resizeControl
{
    return _resizeControl;
}

/*
    2026-12-07: The grabber took its place from the frame of the vertical scroller, so when the
    scroller was hidden (a short column, autohiding or overlay scrollers) the grabber had no
    proper place. It now sits in the bottom right corner of the column, and a visible vertical
    scroller ends above it.
*/
- (void)reflectScrolledClipView:(CPClipView)aClipView
{
    [super reflectScrolledClipView:aClipView];

    var bounds = [self bounds],
        width = [CPScroller scrollerWidth],
        height = CPBrowserResizeControlHeight,
        resizeFrame = CGRectMake(CGRectGetWidth(bounds) - width, CGRectGetHeight(bounds) - height, width, height);

    if (![_verticalScroller isHidden])
    {
        var frame = [_verticalScroller frame];

        frame.size.height = CGRectGetMinY(resizeFrame) - frame.origin.y;
        [_verticalScroller setFrameSize:frame.size];
    }

    [_resizeControl setFrame:resizeFrame];
}

@end

@implementation _CPBrowserTableView : CPTableView
{
    CPBrowser   _browser;
}

- (id)initWithFrame:(CGRect)aFrame browser:(CPBrowser)aBrowser
{
    if (self = [super initWithFrame:aFrame])
        _browser = aBrowser;

    return self;
}

- (BOOL)acceptsFirstResponder
{
    return NO;
}

- (void)mouseDown:(CPEvent)anEvent
{
    [super mouseDown:anEvent];
    [[self window] makeFirstResponder:_browser];
}

- (CPView)browserView
{
    return _browser;
}

/*!
    @ignore
*/
- (BOOL)_isFocused
{
    return ([super _isFocused] || [_browser tableViewInColumn:[_browser selectedColumn]] === self);
}

- (BOOL)canDragRowsWithIndexes:(CPIndexSet)rowIndexes atPoint:(CGPoint)mouseDownPoint
{
    return [_browser canDragRowsWithIndexes:rowIndexes inColumn:[_browser columnOfTableView:self] withEvent:[CPApp currentEvent]];
}

- (CPImage)dragImageForRowsWithIndexes:(CPIndexSet)dragRows tableColumns:(CPArray)theTableColumns event:(CPEvent)dragEvent offset:(CGPoint)dragImageOffset
{
    return [_browser draggingImageForRowsWithIndexes:dragRows inColumn:[_browser columnOfTableView:self] withEvent:dragEvent offset:dragImageOffset] ||
           [super dragImageForRowsWithIndexes:dragRows tableColumns:theTableColumns event:dragEvent offset:dragImageOffset];
}

- (CPView)dragViewForRowsWithIndexes:(CPIndexSet)dragRows tableColumns:(CPArray)theTableColumns event:(CPEvent)dragEvent offset:(CGPoint)dragViewOffset
{
    var count = theTableColumns.length;
    while (count--)
    {
        if ([theTableColumns[count] identifier] === "Leaf")
            [theTableColumns removeObject:theTableColumns[count]];
    }

    return [_browser draggingViewForRowsWithIndexes:dragRows inColumn:[_browser columnOfTableView:self] withEvent:dragEvent offset:dragViewOffset] ||
           [super dragViewForRowsWithIndexes:dragRows tableColumns:theTableColumns event:dragEvent offset:dragViewOffset];
}


@end

@implementation _CPBrowserTableDelegate : CPObject
{
    CPBrowser   _browser @accessors;
    unsigned    _index @accessors;
    id          _delegate @accessors;
    id          _item @accessors;
}

- (unsigned)numberOfRowsInTableView:(CPTableView)aTableView
{
    return [_delegate browser:_browser numberOfChildrenOfItem:_item];
}

- (void)tableView:(CPTableView)aTableView objectValueForTableColumn:(CPTableColumn)column row:(unsigned)row
{
    if ([column identifier] === "Image")
        return [_delegate browser:_browser imageValueForItem:[self childAtIndex:row]];
    else if ([column identifier] === "Leaf")
        return ![_browser isLeafItem:[self childAtIndex:row]];
    else
        return [_delegate browser:_browser objectValueForItem:[self childAtIndex:row]];
}

- (void)_tableViewDoubleClicked:(CPTableView)aTableView
{
    [_browser doDoubleClick:self];
}

- (void)_tableViewClicked:(CPTableView)aTableView
{
    var selectedIndexes = [aTableView selectedRowIndexes];
    [_browser _column:_index clickedRow:[selectedIndexes count] === 1 ? [selectedIndexes firstIndex] : -1];
}

- (void)tableViewSelectionDidChange:(CPNotification)aNotification
{
    var selectedIndexes = [[aNotification object] selectedRowIndexes];
    [_browser selectRowIndexes:selectedIndexes inColumn:_index];
}

- (id)childAtIndex:(CPUInteger)index
{
    return [_delegate browser:_browser child:index ofItem:_item];
}

- (BOOL)tableView:(CPTableView)aTableView acceptDrop:(id)info row:(CPInteger)row dropOperation:(CPTableViewDropOperation)operation
{
    if (_browser._implementedDelegateMethods & CPBrowserDelegate_browser_acceptDrop_atRow_column_dropOperation_)
        return [_delegate browser:_browser acceptDrop:info atRow:row column:_index dropOperation:operation];
    else
        return NO;
}

- (CPDragOperation)tableView:(CPTableView)aTableView validateDrop:(id)info proposedRow:(CPInteger)row proposedDropOperation:(CPTableViewDropOperation)operation
{
    if (_browser._implementedDelegateMethods & CPBrowserDelegate_browser_validateDrop_proposedRow_column_dropOperation_)
        return [_delegate browser:_browser validateDrop:info proposedRow:row column:_index dropOperation:operation];
    else
        return CPDragOperationNone;
}

- (BOOL)tableView:(CPTableView)aTableView writeRowsWithIndexes:(CPIndexSet)rowIndexes toPasteboard:(CPPasteboard)pboard
{
    if (_browser._implementedDelegateMethods & CPBrowserDelegate_browser_writeRowsWithIndexes_inColumn_toPasteboard_)
        return [_delegate browser:_browser writeRowsWithIndexes:rowIndexes inColumn:_index toPasteboard:pboard];
    else
        return NO;
}

- (BOOL)respondsToSelector:(SEL)aSelector
{
    if (aSelector === @selector(browser:writeRowsWithIndexes:inColumn:toPasteboard:))
        return [_delegate respondsToSelector:@selector(browser:writeRowsWithIndexes:inColumn:toPasteboard:)];
    else
        return [super respondsToSelector:aSelector];
}

@end

@implementation _CPBrowserLeafView : CPView
{
    BOOL        _isLeaf @accessors(readonly, property=isLeaf);
}

- (BOOL)objectValue
{
    return _isLeaf;
}

- (void)setObjectValue:(id)aValue
{
    _isLeaf = !!aValue;
    [self setNeedsLayout];
}

- (CGRect)rectForEphemeralSubviewNamed:(CPString)aName
{
    if (aName === "image-view")
        return CGRectInset([self bounds], 1, 1);

    return [super rectForEphemeralSubviewNamed:aName];
}

- (CPView)createEphemeralSubviewNamed:(CPString)aName
{
    if (aName === "image-view")
        return [[CPImageView alloc] initWithFrame:CGRectMakeZero()];

    return [super createEphemeralSubviewNamed:aName];
}

- (void)layoutSubviews
{
    var imageView = [self layoutEphemeralSubviewNamed:@"image-view"
                                           positioned:CPWindowAbove
                      relativeToEphemeralSubviewNamed:nil];

    [imageView setImage:_isLeaf ? [self _branchImage] : nil];
    [imageView setImageScaling:CPImageScaleNone];
}

/*
    2026-12-07: A branch row showed one pressed image in every selected row, while its text
    follows the theme by state: in Aristo3 it is white only in a selected row of a focused
    column, and black in any selected row of a HUD window. The leaf view also kept copies of
    the images from when its column was made, so it did not follow a later change of HUD mode.
    It now asks the browser's theme in its own theme state, which holds the row's states
    (selected, first responder, key window, HUD): image-control-leaf for an unselected row,
    image-control-leaf-pressed for a selected one. The theme gives each per state, as it gives
    the text colour.
*/
- (CPImage)_branchImage
{
    var tableView = [self superview],
        browser = [tableView respondsToSelector:@selector(browserView)] ? [tableView browserView] : nil,
        attribute = [self hasThemeState:CPThemeStateSelectedDataView] ? @"image-control-leaf-pressed" : @"image-control-leaf";

    return [browser valueForThemeAttribute:attribute inState:[self themeState]];
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeBool:_isLeaf forKey:"_CPBrowserLeafViewIsLeafKey"];
}

- (id)initWithCoder:(CPCoder)aCoder
{
    if (self = [super initWithCoder:aCoder])
    {
        _isLeaf = [aCoder decodeBoolForKey:"_CPBrowserLeafViewIsLeafKey"];
    }

    return self;
}

@end

@implementation CPBrowser (CPBrowserDelegate)

/*!
    @ignore
    Call delegate rootItemForBrowser:
*/
- (id)_sendDelegateRootItemForBrowser
{
    if (!(_implementedDelegateMethods & CPBrowserDelegate_rootItemForBrowser_))
        return nil;

    return [_delegate rootItemForBrowser:self];
}

/*!
    @ignore
    Call delegate browser:didChangeLastColumn:toColumn:
*/
- (void)_sendDelegateBrowserDidChangeLastColumn:(CPInteger)lastColumn toColumn:(CPInteger)newColumn
{
    if (!(_implementedDelegateMethods & CPBrowserDelegate_browser_didChangeLastColumn_toColumn_))
        return;

    [_delegate browser:self didChangeLastColumn:lastColumn toColumn:newColumn];
}

/*!
    @ignore
    Call delegate browser:didResizeColumn:
*/
- (void)_sendDelegateBrowserDidResizeColumn:(CPInteger)column
{
    if (!(_implementedDelegateMethods & CPBrowserDelegate_browser_didResizeColumn_))
        return;

    [_delegate browser:self didResizeColumn:column];
}

/*!
    @ignore
    Call delegate browserSelectionIsChanging:
*/
- (void)_sendDelegateBrowserSelectionIsChanging
{
    if (!(_implementedDelegateMethods & CPBrowserDelegate_browserSelectionIsChanging_))
        return;

    [_delegate browserSelectionIsChanging:self];
}

/*!
    @ignore
    Call delegate browser:shouldSelectRowIndexes:inColumn:
*/
- (BOOL)_sendDelegateBrowserShouldSelectRowIndexes:(CPIndexSet)anIndexSet inColumn:(CPInteger)aColumn
{
    if (!(_implementedDelegateMethods & CPBrowserDelegate_browser_shouldSelectRowIndexes_inColumn_))
        return YES;

    return [_delegate browser:self shouldSelectRowIndexes:anIndexSet inColumn:aColumn];
}

/*!
    @ignore
    Call delegate browser:selectionIndexesForProposedSelection:inColumn:
*/
- (CPIndexSet)_sendDelegateBrowserSelectionIndexesForProposedSelection:(CPIndexSet)anIndexSet inColumn:(CPInteger)aColumn
{
    if (!(_implementedDelegateMethods & CPBrowserDelegate_browser_selectionIndexesForProposedSelection_inColumn_))
        return anIndexSet;

    return [_delegate browser:self selectionIndexesForProposedSelection:anIndexSet inColumn:aColumn];
}

/*!
    @ignore
    Call delegate browserSelectionDidChange
*/
- (void)_sendDelegateBrowserSelectionDidChange
{
    if (!(_implementedDelegateMethods & CPBrowserDelegate_browserSelectionDidChange_))
        return;

    [_delegate browserSelectionDidChange:self];
}

- (BOOL)canDragRowsWithIndexes:(CPIndexSet)rowIndexes inColumn:(CPInteger)columnIndex withEvent:(CPEvent)dragEvent
{
    if (_implementedDelegateMethods & CPBrowserDelegate_browser_canDragRowsWithIndexes_inColumn_withEvent_)
        return [_delegate browser:self canDragRowsWithIndexes:rowIndexes inColumn:columnIndex withEvent:dragEvent];

    return YES;
}

- (CPImage)draggingImageForRowsWithIndexes:(CPIndexSet)rowIndexes inColumn:(CPInteger)columnIndex withEvent:(CPEvent)dragEvent offset:(CGPoint)dragImageOffset
{
    if (_implementedDelegateMethods & CPBrowserDelegate_browser_draggingImageForRowsWithIndexes_inColumn_withEvent_offset_)
        return [_delegate browser:self draggingImageForRowsWithIndexes:rowIndexes inColumn:columnIndex withEvent:dragEvent offset:dragImageOffset];

    return nil;
}

- (CPView)draggingViewForRowsWithIndexes:(CPIndexSet)rowIndexes inColumn:(CPInteger)columnIndex withEvent:(CPEvent)dragEvent offset:(CGPoint)dragImageOffset
{
    if (_implementedDelegateMethods & CPBrowserDelegate_browser_draggingViewForRowsWithIndexes_inColumn_withEvent_offset_)
        return [_delegate browser:self draggingViewForRowsWithIndexes:rowIndexes inColumn:columnIndex withEvent:dragEvent offset:dragImageOffset];

    return nil;
}

@end
