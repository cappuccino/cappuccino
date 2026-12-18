/*
 * CPTabView.j
 * AppKit
 *
 * Created by Derek Hammer.
 * Copyright 2010, Derek Hammer.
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

@import "CPBox.j"
@import "CPSegmentedControl.j"
@import "CPTabViewItem.j"
@import "CPView.j"

@typedef CPTabViewType
CPTopTabsBezelBorder     = 0;
//CPLeftTabsBezelBorder  = 1;
CPBottomTabsBezelBorder  = 2;
//CPRightTabsBezelBorder = 3;
CPNoTabsBezelBorder      = 4; //Displays no tabs and has a bezeled border.
CPNoTabsLineBorder       = 5; //Has no tabs and displays a line border.
CPNoTabsNoBorder         = 6; //Displays no tabs and no border.

@class _CPTabViewBox
@class _CPSegmentedControl

var CPTabViewDidSelectTabViewItemSelector           = 1 << 1,
    CPTabViewShouldSelectTabViewItemSelector        = 1 << 2,
    CPTabViewWillSelectTabViewItemSelector          = 1 << 3,
    CPTabViewDidChangeNumberOfTabViewItemsSelector  = 1 << 4;


@protocol CPTabViewDelegate <CPObject>

@optional
- (BOOL)tabView:(CPTabView)tabView shouldSelectTabViewItem:(CPTabViewItem)tabViewItem;
- (void)tabView:(CPTabView)tabView didSelectTabViewItem:(CPTabViewItem)tabViewItem;
- (void)tabView:(CPTabView)tabView willSelectTabViewItem:(CPTabViewItem)tabViewItem;
- (void)tabViewDidChangeNumberOfTabViewItems:(CPTabView)tabView;

@end


/*!
    @ingroup appkit
    @class CPTabView

    A CPTabView object presents a tabbed interface where each page is one a
    complete view hiearchy of its own. The user can navigate between various
    pages by clicking on the tab headers.
*/
@implementation CPTabView : CPView
{
    CPArray                 _items;

    _CPSegmentedControl     _tabs;
    _CPTabViewBox           _box;
    CPView                  _placeholderView @accessors;

    CPTabViewItem           _selectedTabViewItem;

    CPTabViewType           _type;
    CPFont                  _font;

    id <CPTabViewDelegate>  _delegate;
    unsigned                _delegateSelectors;
}

+ (CPString)defaultThemeClass
{
    return @"tab-view";
}

+ (CPDictionary)themeAttributes
{
    return @{
             @"nib2cib-adjustment-frame": [CPNull null],
             @"should-center-on-border": NO,
             @"box-content-inset": CGInsetMakeZero()
             };
}

- (id)initWithFrame:(CGRect)aFrame
{
    if (self = [super initWithFrame:aFrame])
    {
        [self _init];
        _selectedTabViewItem = nil;
        [self setTabViewType:CPTopTabsBezelBorder];
    }

    return self;
}

- (void)_init
{
    /*
        2026-12-09: The tab view keeps its items itself and shows them through
        _tabs with the segment methods only: label, image, width, tag,
        enabled state and selection (-_synchronizeTabs). Earlier, the items
        were the segment objects of the segmented control, which depended on
        its internal storage of segments.
    */
    _items = [];

    _tabs = [[_CPSegmentedControl alloc] initWithFrame:CGRectMakeZero()];
    [_tabs setTabView:self];
    [_tabs setHitTests:NO];
    [_tabs setSegmentCount:0];
    [_tabs setAction:@selector(_reflectSelectedTab:)];
    [_tabs setTarget:self];

    [_tabs sizeToFit];

    _box = [[_CPTabViewBox alloc] initWithFrame:[self bounds]];
    [_box setTabView:self];
    [_box setContentInset:[self currentValueForThemeAttribute:@"box-content-inset"]];
    [_box setContentViewMargins:CGSizeMakeZero()];

    [self addSubview:_box];
    [self addSubview:_tabs];

    _placeholderView = nil;
}

- (CPArray)items
{
    return _items;
}

/*
    Makes the segments of _tabs show the items: one segment for each item,
    with its label, image, width, tag and enabled state, and the selected
    item's segment selected.
*/
- (void)_synchronizeTabs
{
    var count = [_items count];

    [_tabs setSegmentCount:count];

    for (var i = 0; i < count; i++)
        [self _synchronizeTabAtIndex:i];

    [self _reflectSelectionInTabs];
}

/*
    Makes the segment at anIndex show the item at anIndex.
*/
- (void)_synchronizeTabAtIndex:(CPInteger)anIndex
{
    var item = _items[anIndex];

    [_tabs setLabel:[item label] forSegment:anIndex];
    [_tabs setImage:[item image] forSegment:anIndex];
    [_tabs setWidth:[item width] forSegment:anIndex];
    [_tabs setTag:[item tag] forSegment:anIndex];
    [_tabs setEnabled:[item enabled] forSegment:anIndex];
}

/*
    Selects the segment of the selected item, or no segment, and sets the
    selected flag of each item.

    2026-12-09: Each item's selected flag tells whether it is the selected
    item. The segmented control set it while the items were its segment
    objects; the tab view now sets it itself.
*/
- (void)_reflectSelectionInTabs
{
    var selectedIndex = _selectedTabViewItem ? [_items indexOfObjectIdenticalTo:_selectedTabViewItem] : CPNotFound;

    [_tabs setSelectedSegment:selectedIndex];

    for (var i = 0, count = [_items count]; i < count; i++)
        [_items[i] setSelected:(i === selectedIndex)];
}

// Adding and Removing Tabs
/*!
    Adds a CPTabViewItem to the tab view.
    @param aTabViewItem the item to add
*/
- (void)addTabViewItem:(CPTabViewItem)aTabViewItem
{
    [self insertTabViewItem:aTabViewItem atIndex:[self numberOfTabViewItems]];
}

/*!
    Inserts a CPTabViewItem into the tab view at the specified index.
    @param aTabViewItem the item to insert
    @param anIndex the index for the item
*/
- (void)insertTabViewItem:(CPTabViewItem)aTabViewItem atIndex:(CPUInteger)anIndex
{
    [self _insertTabViewItems:[aTabViewItem] atIndexes:[CPIndexSet indexSetWithIndex:anIndex] canUpdateSelectedTab:YES];
}

- (void)_insertTabViewItems:(CPArray)tabViewItems atIndexes:(CPIndexSet)indexes canUpdateSelectedTab:(BOOL)canUpdateSelectedTab
{
    var prevItemsCount = [self numberOfTabViewItems];

    [_items insertObjects:tabViewItems atIndexes:indexes];
    [tabViewItems makeObjectsPerformSelector:@selector(_setTabView:) withObject:self];
    [self _synchronizeTabs];

    [self tileWithChangedItem:[tabViewItems firstObject]];
    [self _reverseSetContent];

    [self _sendDelegateTabViewDidChangeNumberOfTabViewItems];

    // Do not allow empty selection if selection bindings are not enabled.
    if (prevItemsCount == 0 && [self numberOfTabViewItems] > 0 && ![self _isSelectionBinded] && canUpdateSelectedTab)
        [self _selectTabViewItemAtIndex:0];
}

/*!
    Removes the specified tab view item from the tab view.
    @param aTabViewItem the item to remove
*/
- (void)removeTabViewItem:(CPTabViewItem)aTabViewItem
{
    var idx = [[self items] indexOfObjectIdenticalTo:aTabViewItem];

    if (idx == CPNotFound)
        return;

    [_items removeObjectAtIndex:idx];
    [aTabViewItem _setTabView:nil];
    [aTabViewItem setSelected:NO];
    [self _synchronizeTabs];

    [self tileWithChangedItem:nil];
    [self _didRemoveTabViewItem:aTabViewItem atIndex:idx];
    [self _reverseSetContent];

    [self _sendDelegateTabViewDidChangeNumberOfTabViewItems];
}

- (void)_didRemoveTabViewItem:(CPTabViewItem)aTabViewItem atIndex:(CPInteger)idx
{
    // If the selection is managed by bindings, let the binder do that.
    if ([self _isSelectionBinded])
        return;

    if (_selectedTabViewItem == aTabViewItem)
    {
        var didSelect = NO;

        if (idx > 0)
            didSelect = [self selectTabViewItemAtIndex:idx - 1];
        else if ([self numberOfTabViewItems] > 0)
            didSelect = [self selectTabViewItemAtIndex:0];

        if (didSelect == NO)
            _selectedTabViewItem == nil;
    }
}

// Accessing Tabs
/*!
    Returns the index of the specified item
    @param aTabViewItem the item to find the index for
    @return the index of aTabViewItem or CPNotFound
*/
- (int)indexOfTabViewItem:(CPTabViewItem)aTabViewItem
{
    return [[self items] indexOfObjectIdenticalTo:aTabViewItem];
}

/*!
    Returns the index of the CPTabViewItem with the specified identifier.
    @param anIdentifier the identifier of the item
    @return the index of the tab view item identified by anIdentifier, or CPNotFound
*/
- (int)indexOfTabViewItemWithIdentifier:(CPString)anIdentifier
{
    return [[self items] indexOfObjectPassingTest:function(item, idx, stop)
    {
        return [[item identifier] isEqual:anIdentifier];
    }];
}

/*!
    Returns the number of items in the tab view.
    @return the number of tab view items in the receiver
*/
- (unsigned)numberOfTabViewItems
{
    return [[self items] count];
}

/*!
    Returns the CPTabViewItem at the specified index.
    @return a tab view item, or nil
*/
- (CPTabViewItem)tabViewItemAtIndex:(CPUInteger)anIndex
{
    return [[self items] objectAtIndex:anIndex];
}

/*!
    Returns the array of items that backs this tab view.
    @return a copy of the array of items in the receiver
*/
- (CPArray)tabViewItems
{
    return [[self items] copy]; // Copy?
}

// Selecting a Tab
/*!
    Sets the first tab view item in the array to be displayed to the user.
    @param aSender the object making this request
*/
- (void)selectFirstTabViewItem:(id)aSender
{
    if ([self numberOfTabViewItems] === 0)
        return; // throw?

    [self selectTabViewItemAtIndex:0];
}

/*!
    Sets the last tab view item in the array to be displayed to the user.
    @param aSender the object making this request
*/
- (void)selectLastTabViewItem:(id)aSender
{
    if ([self numberOfTabViewItems] === 0)
        return; // throw?

    [self selectTabViewItemAtIndex:[self numberOfTabViewItems] - 1];
}

/*!
    Sets the next tab item in the array to be displayed.
    @param aSender the object making this request
*/
- (void)selectNextTabViewItem:(id)aSender
{
    if (_selectedTabViewItem == nil)
        return;

    var nextIndex = [self indexOfTabViewItem:_selectedTabViewItem] + 1;

    if (nextIndex === [self numberOfTabViewItems])
        // does nothing. According to spec at (http://developer.apple.com/mac/library/DOCUMENTATION/Cocoa/Reference/ApplicationKit/Classes/NSTabView_Class/Reference/Reference.html#//apple_ref/occ/instm/NSTabView/selectNextTabViewItem:)
        return;

    [self selectTabViewItemAtIndex:nextIndex];
}

/*!
    Selects the previous item in the array for display.
    @param aSender the object making this request
*/
- (void)selectPreviousTabViewItem:(id)aSender
{
    if (_selectedTabViewItem == nil)
        return;

    var previousIndex = [self indexOfTabViewItem:_selectedTabViewItem] - 1;

    if (previousIndex < 0)
        return; // does nothing. See above.

    [self selectTabViewItemAtIndex:previousIndex];
}

/*!
    Displays the specified item in the tab view.
    @param aTabViewItem the item to display
*/
- (void)selectTabViewItem:(CPTabViewItem)aTabViewItem
{
    [self selectTabViewItemAtIndex:[self indexOfTabViewItem:aTabViewItem]];
}

/*!
    Selects the item at the specified index.
    @param anIndex the index of the item to display.
*/
- (BOOL)selectTabViewItemAtIndex:(CPUInteger)anIndex
{
    if (![self _selectTabViewItemAtIndex:anIndex])
        return NO;

    [self _reverseSetSelectedIndex];

    return YES;
}

/*!
    Selects the tab view item with the specified identifier, as AppKit's method of the same
    name does: the item at indexOfTabViewItemWithIdentifier:.

    2026-12-07: The method was missing, so an application that kept a tab's identifier had to
    look up its index itself.
    @param anIdentifier the identifier of the item to select
*/
- (void)selectTabViewItemWithIdentifier:(id)anIdentifier
{
    [self selectTabViewItemAtIndex:[self indexOfTabViewItemWithIdentifier:anIdentifier]];
}

// Like selectTabViewItemAtIndex: but without bindings interaction
- (BOOL)_selectTabViewItemAtIndex:(CPUInteger)anIndex
{
    var aTabViewItem = [self tabViewItemAtIndex:anIndex];

    if (aTabViewItem == _selectedTabViewItem)
        return NO;

    if (![self _sendDelegateShouldSelectTabViewItem:aTabViewItem])
        return NO;

    [self _sendDelegateWillSelectTabViewItem:aTabViewItem];

    _selectedTabViewItem = aTabViewItem;
    [self _reflectSelectionInTabs];
    [self _loadTabViewItem:aTabViewItem];

    [self _sendDelegateDidSelectTabViewItem:aTabViewItem];

    return YES;
}

- (void)_loadTabViewItem:(CPTabViewItem)aTabViewItem
{
    var controller = [aTabViewItem viewController];

    if (controller != nil && ![controller isViewLoaded])
    {
        [controller loadViewWithCompletionHandler:function(view, error)
        {
            if (error != nil)
            {
                CPLog.warn("Could not load the view for item " + aTabViewItem + ". " + error);
            }
            else if (view != nil)
            {
                [aTabViewItem setView:view];

                if ([self selectedTabViewItem] == aTabViewItem)
                    [self _displayItemView:view];
            }
        }];
    }
    else
    {
        [self _displayItemView:[aTabViewItem view]];
    }
}

/*!
    Returns the current item being displayed.
    @return the tab view item currenly being displayed by the receiver
*/
- (CPTabViewItem)selectedTabViewItem
{
    return _selectedTabViewItem;
}

// Modifying the font
/*!
    Returns the font for tab label text.
    @return the font for tab label text
*/
- (CPFont)font
{
    return _font;
}

/*!
    Sets the font for tab label text to font.
    @param font the font the receiver should use for tab label text
*/
- (void)setFont:(CPFont)font
{
    if ([_font isEqual:font])
        return;

    _font = font;
    [_tabs setFont:_font];
    [_tabs sizeToFit];
}

//
/*!
    Sets the tab view type.
    @param aTabViewType the view type
*/
- (void)setTabViewType:(CPTabViewType)aTabViewType
{
    if (_type === aTabViewType)
        return;

    _type = aTabViewType;

    if (_type !== CPTopTabsBezelBorder && _type !== CPBottomTabsBezelBorder)
        [_tabs removeFromSuperview];
    else
        [self addSubview:_tabs];

    switch (_type)
    {
        case CPTopTabsBezelBorder:
        case CPBottomTabsBezelBorder:
        case CPNoTabsBezelBorder:
            [_box setBorderType:CPBezelBorder];
            break;
        case CPNoTabsLineBorder:
            [_box setBorderType:CPLineBorder];
            break;
        case CPNoTabsNoBorder:
            [_box setBorderType:CPNoBorder];
            break;
    }

    [self setNeedsLayout];
}

- (void)tileWithChangedItem:(CPTabViewItem)aTabViewItem
{
    var segment = aTabViewItem ? [self indexOfTabViewItem:aTabViewItem] : CPNotFound;

    if (segment !== CPNotFound)
        [self _synchronizeTabAtIndex:segment];

    [_tabs sizeToFit];

    [self setNeedsLayout];
}

- (void)layoutSubviews
{
    // Even if CPTabView's autoresizesSubviews is NO, _tabs and _box has to be laid out.
    // This means we can't rely on autoresize masks.
    if (_type !== CPTopTabsBezelBorder && _type !== CPBottomTabsBezelBorder)
    {
        [_box setFrame:[self bounds]];
    }
    else
    {
        var aFrame = [self frame],
            segmentedHeight = CGRectGetHeight([_tabs frame]),
            borderWidth = [self currentValueForThemeAttribute:@"should-center-on-border"] ? [_box borderWidth] : 0,
            origin = _type === CPTopTabsBezelBorder ? (segmentedHeight - borderWidth) / 2 : 0;

        [_box setFrame:CGRectMake(0, origin, CGRectGetWidth(aFrame), CGRectGetHeight(aFrame) - (segmentedHeight - borderWidth) / 2)];

        [self _repositionTabs];
    }
}

/*!
    Returns the tab view type.
    @return the tab view type of the receiver
*/
- (CPTabViewType)tabViewType
{
    return _type;
}

/*!
    Returns the receiver's delegate.
    @return the receiver's delegate
*/
- (id)delegate
{
    return _delegate;
}

/*!
    Sets the delegate for this tab view.
    @param aDelegate the tab view's delegate
*/
- (void)setDelegate:(id <CPTabViewDelegate>)aDelegate
{
    if (_delegate == aDelegate)
        return;

    _delegate = aDelegate;

    _delegateSelectors = 0;

    if ([_delegate respondsToSelector:@selector(tabView:shouldSelectTabViewItem:)])
        _delegateSelectors |= CPTabViewShouldSelectTabViewItemSelector;

    if ([_delegate respondsToSelector:@selector(tabView:willSelectTabViewItem:)])
        _delegateSelectors |= CPTabViewWillSelectTabViewItemSelector;

    if ([_delegate respondsToSelector:@selector(tabView:didSelectTabViewItem:)])
        _delegateSelectors |= CPTabViewDidSelectTabViewItemSelector;

    if ([_delegate respondsToSelector:@selector(tabViewDidChangeNumberOfTabViewItems:)])
        _delegateSelectors |= CPTabViewDidChangeNumberOfTabViewItemsSelector;
}

- (void)setBackgroundColor:(CPColor)aColor
{
    [_box setBackgroundColor:aColor];
}

- (CPColor)backgroundColor
{
    return [_box backgroundColor];
}

- (void)mouseDown:(CPEvent)anEvent
{
    [_tabs trackSegment:anEvent];
}

- (void)_repositionTabs
{
    var horizontalCenterOfSelf = CGRectGetWidth([self bounds]) / 2,
        verticalCenterOfTabs = CGRectGetHeight([_tabs bounds]) / 2;

    if (_type === CPBottomTabsBezelBorder)
        [_tabs setCenter:CGPointMake(horizontalCenterOfSelf, CGRectGetHeight([self bounds]) - verticalCenterOfTabs)];
    else
        [_tabs setCenter:CGPointMake(horizontalCenterOfSelf, verticalCenterOfTabs)];
}

- (void)_displayItemView:(CPView)aView
{
    [_box setContentView:aView];
}

- (void)_reflectSelectedTab:(id)aSender
{
    [self selectTabViewItemAtIndex:[_tabs selectedSegment]];
}

// DELEGATE METHODS

- (BOOL)_sendDelegateShouldSelectTabViewItem:(CPTabViewItem)aTabViewItem
{
    if (_delegateSelectors & CPTabViewShouldSelectTabViewItemSelector)
        return [_delegate tabView:self shouldSelectTabViewItem:aTabViewItem];

    return YES;
}

- (void)_sendDelegateWillSelectTabViewItem:(CPTabViewItem)aTabViewItem
{
    if (_delegateSelectors & CPTabViewWillSelectTabViewItemSelector)
        [_delegate tabView:self willSelectTabViewItem:aTabViewItem];
}

- (void)_sendDelegateDidSelectTabViewItem:(CPTabViewItem)aTabViewItem
{
    if (_delegateSelectors & CPTabViewDidSelectTabViewItemSelector)
        [_delegate tabView:self didSelectTabViewItem:aTabViewItem];
}

- (void)_sendDelegateTabViewDidChangeNumberOfTabViewItems
{
    if (_delegateSelectors & CPTabViewDidChangeNumberOfTabViewItemsSelector)
        [_delegate tabViewDidChangeNumberOfTabViewItems:self];
}

@end

@implementation CPTabView (BindingSupport)

+ (Class)_binderClassForBinding:(CPString)aBinding
{
    if (aBinding == CPContentBinding)
        return [_CPTabViewContentBinder class];
    else if (aBinding == CPSelectionIndexesBinding || aBinding == CPSelectedIndexBinding)
        return [_CPTabViewSelectionBinder class];

    return [super _binderClassForBinding:aBinding];
}

+ (BOOL)isBindingExclusive:(CPString)aBinding
{
    return (aBinding == CPSelectionIndexesBinding || aBinding == CPSelectedIndexBinding);
}

- (void)_reverseSetContent
{
    var theBinder = [self binderForBinding:CPContentBinding];
    [theBinder reverseSetValueFor:@"items"];
}

- (void)_reverseSetSelectedIndex
{
    var theBinder = [self binderForBinding:CPSelectionIndexesBinding];

    if (theBinder != nil)
        [theBinder reverseSetValueFor:@"selectionIndexes"];
    else
    {
        theBinder = [self binderForBinding:CPSelectedIndexBinding];
        [theBinder reverseSetValueFor:@"selectedIndex"];
    }
}

- (CPBinder)binderForBinding:(CPString)aBinding
{
    var cls = [[self class] _binderClassForBinding:aBinding];
    return [cls getBinding:aBinding forObject:self];
}

- (BOOL)_isSelectionBinded
{
    return [self binderForBinding:CPSelectionIndexesBinding] || [self binderForBinding:CPSelectedIndexBinding];
}

- (void)setItems:(CPArray)tabViewItems
{
    if ([tabViewItems isEqualToArray:_items])
        return;

    [_items makeObjectsPerformSelector:@selector(_setTabView:) withObject:nil];
    _items = [tabViewItems mutableCopy];
    [_items makeObjectsPerformSelector:@selector(_setTabView:) withObject:self];

    [self _synchronizeTabs];
    [self tileWithChangedItem:nil];

    // should we send delegate methods in bindings mode ?
    //[self _delegateTabViewDidChangeNumberOfTabViewItems:self];
}

- (void)_deselectAll
{
    _selectedTabViewItem = nil;
    [self _reflectSelectionInTabs];
}

- (void)_displayPlaceholder:(CPString)aPlaceholder
{
    if (_placeholderView == nil)
    {
        _placeholderView = [[CPView alloc] initWithFrame:CGRectMakeZero()];
        var textField = [[CPTextField alloc] initWithFrame:CGRectMakeZero()];
        [textField setTag:1000];
        [textField setTextColor:[CPColor whiteColor]];
        [textField setFont:[CPFont boldFontWithName:@"Geneva" size:18 italic:YES]];
        [_placeholderView addSubview:textField];
    }

    var textField = [_placeholderView viewWithTag:1000];
    [textField setStringValue:aPlaceholder];
    [textField sizeToFit];

    var boxBounds = [_box bounds],
        textFieldBounds = [textField bounds],
        origin = CGPointMake(CGRectGetWidth(boxBounds)/2 - CGRectGetWidth(textFieldBounds)/2, CGRectGetHeight(boxBounds)/2 - CGRectGetHeight(textFieldBounds));

    [textField setFrameOrigin:origin];

    [self _displayItemView:_placeholderView];
}

// MARK: -
// MARK: Override

/*!
    Enabled controls accept first mouse by default.
*/
- (BOOL)acceptsFirstMouse:(CPEvent)anEvent
{
    return YES;
}

@end

var _CPTabViewContentBinderNull = @"NO CONTENT";

@implementation _CPTabViewContentBinder : CPBinder
{
}

- (void)_updatePlaceholdersWithOptions:(CPDictionary)options
{
    [super _updatePlaceholdersWithOptions:options];
    [self _setPlaceholder:_CPTabViewContentBinderNull forMarker:CPNullMarker isDefault:YES];
}

- (void)setPlaceholderValue:(id)aValue withMarker:(CPString)aMarker forBinding:(CPString)aBinding
{
    [_source setItems:@[]];
    [_source _setPlaceholderView:aValue];
}

- (void)setValue:(id)aValue forBinding:(CPString)aBinding
{
    [_source setItems:aValue];
}

- (id)valueForBinding:(CPString)aBinding
{
    return [_source items];
}

@end

var _CPTabViewSelectionBinderMultipleValues = @"Multiple Selection",
    _CPTabViewSelectionBinderNoSelection = @"No Selection";

@implementation _CPTabViewSelectionBinder : CPBinder
{
}

- (void)_updatePlaceholdersWithOptions:(CPDictionary)options
{
    [super _updatePlaceholdersWithOptions:options];

    [self _setPlaceholder:_CPTabViewSelectionBinderMultipleValues forMarker:CPMultipleValuesMarker isDefault:YES];
    [self _setPlaceholder:_CPTabViewSelectionBinderNoSelection forMarker:CPNoSelectionMarker isDefault:YES];
}

- (void)setPlaceholderValue:(id)aValue withMarker:(CPString)aMarker forBinding:(CPString)aBinding
{
    if (aMarker == CPNoSelectionMarker || aMarker == CPNullMarker)
        [_source _deselectAll];

    [_source _displayPlaceholder:aValue];
}

- (void)setValue:(id)aValue forBinding:(CPString)aBinding
{
    if (aBinding == CPSelectionIndexesBinding)
    {
        if (aValue == nil || [aValue count] == 0)
        {
            [_source _deselectAll];
            [_source _displayPlaceholder:_CPTabViewSelectionBinderNoSelection];
        }
        else if ([aValue count] > 1)
            [_source _displayPlaceholder:_CPTabViewSelectionBinderMultipleValues];
        else if ([aValue firstIndex] < [_source numberOfTabViewItems])
            [_source _selectTabViewItemAtIndex:[aValue firstIndex]];
    }
    else if (aBinding == CPSelectedIndexBinding)
    {
        if (aValue == CPNotFound)
        {
            [_source _deselectAll];
            [_source _displayPlaceholder:_CPTabViewSelectionBinderNoSelection];
        }
        else if (aValue < [_source numberOfTabViewItems])
            [_source _selectTabViewItemAtIndex:aValue];
    }
}

- (id)valueForBinding:(CPString)aBinding
{
    if (aBinding == CPSelectionIndexesBinding)
    {
        var result = [CPIndexSet indexSet],
            idx = [_source indexOfTabViewItem:[_source selectedTabViewItem]];

        if (idx !== CPNotFound)
            [result addIndex:idx];

        return result;
    }
    else if (aBinding == CPSelectedIndexBinding)
        return [_source indexOfTabViewItem:[_source selectedTabViewItem]];
}

@end

var CPTabViewItemsKey               = "CPTabViewItemsKey",
    CPTabViewSelectedItemKey        = "CPTabViewSelectedItemKey",
    CPTabViewTypeKey                = "CPTabViewTypeKey",
    CPTabViewFontKey                = "CPTabViewFontKey",
    CPTabViewDelegateKey            = "CPTabViewDelegateKey";

@implementation CPTabView (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    if (self = [super initWithCoder:aCoder])
    {
        [self _init];

        _font = [aCoder decodeObjectForKey:CPTabViewFontKey];
        [_tabs setFont:_font];

        var items = [aCoder decodeObjectForKey:CPTabViewItemsKey] || [CPArray array];
        [self _insertTabViewItems:items atIndexes:[CPIndexSet indexSetWithIndexesInRange:CPMakeRange(0, [items count])] canUpdateSelectedTab:NO];

        // Inserting the items selected the first one. This is done before there is a
        // delegate, because decoding is not a selection made by the user.
        var selectedItem = [aCoder decodeObjectForKey:CPTabViewSelectedItemKey];

        if (selectedItem)
            [self _selectTabViewItemAtIndex:[self indexOfTabViewItem:selectedItem]];

        [self setDelegate:[aCoder decodeObjectForKey:CPTabViewDelegateKey]];

        _type = [aCoder decodeIntForKey:CPTabViewTypeKey];
    }

    return self;
}

- (void)awakeFromCib
{
    [super awakeFromCib];

    // This cannot be run in initWithCoder because it might call selectTabViewItem:, which is
    // not safe to call before the views of the tab views items are fully decoded.

    if (_selectedTabViewItem)
    {
        var idx = [self indexOfTabViewItem:_selectedTabViewItem];

        if (idx !== CPNotFound)
        {
            // Temporarily set the selected item to not selected.
            // It allows the initial selection to be made correctly.
            _selectedTabViewItem = nil;

            [self selectTabViewItemAtIndex:idx];
        }
    }

    var type = _type;
    _type = nil;
    [self setTabViewType:type];

    [self setNeedsLayout];
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    // Don't bother to encode the CPBox or the tabs. We will recreate them on decode and its content view is already
    // stored by the tab view item. Not encoding _box makes the resulting archive smaller and reduces
    // the surface for decoding bugs (of which we've had many in tab view).
    var subviews = [self subviews];
    [_box removeFromSuperview];
    [_tabs removeFromSuperview];
    [super encodeWithCoder:aCoder];
    [self setSubviews:subviews];

    [aCoder encodeObject:_items forKey:CPTabViewItemsKey];

    [aCoder encodeConditionalObject:_selectedTabViewItem forKey:CPTabViewSelectedItemKey];

    [aCoder encodeInt:_type forKey:CPTabViewTypeKey];
    [aCoder encodeObject:_font forKey:CPTabViewFontKey];

    [aCoder encodeConditionalObject:_delegate forKey:CPTabViewDelegateKey];
}

@end

// MARK: -

@implementation CPTabView (CSSTheming)

// MARK: Override

- (void)_setThemeIncludingDescendants:(CPTheme)aTheme
{
    [super _setThemeIncludingDescendants:aTheme];

    /*
        The views of the items that are not selected are outside the hierarchy, so they are
        visited here with the theme they would inherit from the receiver.
    */
    var theme = [self theme];

    for (var i = 0, allItems = [self items], count = allItems.length; i < count; i++)
        if (allItems[i] != _selectedTabViewItem)
            [[allItems[i] view] _setThemeIncludingDescendants:theme];
}

@end

// MARK: -

@implementation _CPTabViewBox : CPBox
{
    CPTabView   _tabView        @accessors(property=tabView);
    CGInset     _contentInset   @accessors(property=contentInset);
}


// MARK: -
// MARK: Override

- (id)initWithFrame:(CGRect)aFrame
{
    if (self = [super initWithFrame:aFrame])
    {
        [self setBoxType:CPBoxPrimary];

        /* A new box has a title at the top, as in canonical AppKit; the tab view's box has none */
        [self setTitlePosition:CPNoTitle];
    }

    return self;
}

- (CPView)hitTest:(CGPoint)aPoint
{
    // Here we check if we have clicked on the segmentedControl of the tabView or not
    // If YES, the CPBox should not handle the click
    var segmentIndex = [_tabView._tabs testSegment:[_tabView._tabs convertPoint:aPoint fromView:[self superview]]];

    if (segmentIndex != CPNotFound)
        return nil;

    return [super hitTest:aPoint];
}

// Some CPBox overrides because CPTabView use of CPBox differs from legacy CPBox regarding layout.

- (void)setContentView:(CPView)aView
{
    if (aView === _contentView)
        return;

    if (_contentInset)
        [aView setFrame:CGRectInsetByInset([self bounds], _contentInset)];
    [aView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

    //  A nil contentView is allowed (tested in Cocoa 2013-02-22).
    if (!aView)
        [_contentView removeFromSuperview];
    else if (_contentView)
        [_boxView replaceSubview:_contentView with:aView];
    else
        [_boxView addSubview:aView];

    _contentView = aView;

    [self refreshDisplay];
}

- (void)sizeToFit
{
    var offset = [self _titleHeightOffset],
        size = [self frameSize];

    [_boxView setFrame:CGRectMake(0, offset[1], size.width, size.height - offset[0])];

    if (!_contentView)
        return;

    var boxSize = [_boxView frameSize];

    if (_contentInset)
        [_contentView setFrame:CGRectMake(_contentInset.left, _contentInset.top, boxSize.width - _contentInset.left - _contentInset.right, boxSize.height - _contentInset.top - _contentInset.bottom)];
}

@end

// This subclass of CPSegmentedControl implements specific behaviour needed by CPTabView, which
// differs in some ways from normal CPSegmentedControl habits :
//
// - all items are enabled
// - when you select a tab (mouse down, holding) and drag upon another tab, the second one reacts
//   (showing a pushed state) and can then be selected by releasing the mouse over it.
// - a delegate has the opportunity to accept or not the selection of an item

@implementation _CPSegmentedControl : CPSegmentedControl
{
    CPTabView   _tabView        @accessors(property=tabView);

    /*
        2026-12-09: The tab under a press while the tab view tracks, or
        CPNotFound. The control keeps it itself and uses only the segment
        methods of CPSegmentedControl; earlier it used the superclass's
        private tracking and selection variables.
    */
    CPInteger   _trackedTab;
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
        _trackedTab = CPNotFound;

    return self;
}

- (void)trackSegment:(CPEvent)anEvent
{
    var type           = [anEvent type],
        location       = [self convertPoint:[anEvent locationInWindow] fromView:nil],
        currentSegment = [self testSegment:location];

    switch (type)
    {
        case CPLeftMouseUp:

            if (_trackedTab === CPNotFound)
                return;

            if ((_trackedTab !== [self selectedSegment]) &&
                [_tabView _sendDelegateShouldSelectTabViewItem:[_tabView tabViewItemAtIndex:_trackedTab]])
            {
                [self setSelectedSegment:_trackedTab];
                [self sendAction:[self action] to:[self target]];
            }

            [self drawSegmentBezel:_trackedTab highlight:NO];

            _trackedTab = CPNotFound;

            return;

        case CPLeftMouseDown:

            if (currentSegment > CPNotFound)
            {
                _trackedTab = currentSegment;
                [self drawSegmentBezel:_trackedTab highlight:YES];
            }

            break;

        case CPLeftMouseDragged:

            if (_trackedTab !== currentSegment)
            {
                if (_trackedTab > CPNotFound)
                    [self drawSegmentBezel:_trackedTab highlight:NO];

                _trackedTab = currentSegment;

                if (_trackedTab > CPNotFound)
                    [self drawSegmentBezel:_trackedTab highlight:YES];
            }

            break;
    }

    [CPApp setTarget:self selector:@selector(trackSegment:) forNextEventMatchingMask:CPLeftMouseDraggedMask | CPLeftMouseUpMask untilDate:nil inMode:nil dequeue:YES];
}

@end
