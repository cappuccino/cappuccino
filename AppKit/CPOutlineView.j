/*
 * CPOutlineView.j
 * AppKit
 *
 * Created by Francisco Tolmasky.
 * Copyright 2009, 280 North, Inc.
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

@import "CPButton.j"
@import "CPCompatibility.j"
@import "CPTableColumn.j"
@import "CPTableView.j"
@import "CPViewAnimation.j"
@import "CPWorkspace.j"
@import "CPAnimationContext.j"
@import "CPTreeNode.j"

@global CPApp
@global document

CPOutlineViewColumnDidMoveNotification          = @"CPOutlineViewColumnDidMoveNotification";
CPOutlineViewColumnDidResizeNotification        = @"CPOutlineViewColumnDidResizeNotification";
CPOutlineViewItemDidCollapseNotification        = @"CPOutlineViewItemDidCollapseNotification";
CPOutlineViewItemDidExpandNotification          = @"CPOutlineViewItemDidExpandNotification";
CPOutlineViewItemWillCollapseNotification       = @"CPOutlineViewItemWillCollapseNotification";
CPOutlineViewItemWillExpandNotification         = @"CPOutlineViewItemWillExpandNotification";
CPOutlineViewSelectionDidChangeNotification     = @"CPOutlineViewSelectionDidChangeNotification";
CPOutlineViewSelectionIsChangingNotification    = @"CPOutlineViewSelectionIsChangingNotification";

var CPOutlineViewDataSource_outlineView_objectValue_forTableColumn_byItem_                          = 1 << 1,
    CPOutlineViewDataSource_outlineView_setObjectValue_forTableColumn_byItem_                       = 1 << 2,
    CPOutlineViewDataSource_outlineView_shouldDeferDisplayingChildrenOfItem_                        = 1 << 3,

    CPOutlineViewDataSource_outlineView_acceptDrop_item_childIndex_                                 = 1 << 4,
    CPOutlineViewDataSource_outlineView_validateDrop_proposedItem_proposedChildIndex_               = 1 << 5,
    CPOutlineViewDataSource_outlineView_validateDrop_proposedRow_proposedDropOperation_             = 1 << 6,
    CPOutlineViewDataSource_outlineView_namesOfPromisedFilesDroppedAtDestination_forDraggedItems_   = 1 << 7,

    CPOutlineViewDataSource_outlineView_itemForPersistentObject_                                    = 1 << 8,
    CPOutlineViewDataSource_outlineView_persistentObjectForItem_                                    = 1 << 9,

    CPOutlineViewDataSource_outlineView_writeItems_toPasteboard_                                    = 1 << 10,

    CPOutlineViewDataSource_outlineView_sortDescriptorsDidChange_                                   = 1 << 11;

var CPOutlineViewDelegate_outlineView_dataViewForTableColumn_item_                                  = 1 << 1,
    CPOutlineViewDelegate_outlineView_didClickTableColumn_                                          = 1 << 2,
    CPOutlineViewDelegate_outlineView_didDragTableColumn_                                           = 1 << 3,
    CPOutlineViewDelegate_outlineView_heightOfRowByItem_                                            = 1 << 4,
    CPOutlineViewDelegate_outlineView_isGroupItem_                                                  = 1 << 5,
    CPOutlineViewDelegate_outlineView_mouseDownInHeaderOfTableColumn_                               = 1 << 6,
    CPOutlineViewDelegate_outlineView_nextTypeSelectMatchFromItem_toItem_forString_                 = 1 << 7,
    CPOutlineViewDelegate_outlineView_selectionIndexesForProposedSelection_                         = 1 << 8,
    CPOutlineViewDelegate_outlineView_shouldCollapseItem_                                           = 1 << 9,
    CPOutlineViewDelegate_outlineView_shouldEditTableColumn_item_                                   = 1 << 10,
    CPOutlineViewDelegate_outlineView_shouldExpandItem_                                             = 1 << 11,
    CPOutlineViewDelegate_outlineView_shouldReorderColumn_toColumn_                                 = 1 << 12,
    CPOutlineViewDelegate_outlineView_shouldSelectItem_                                             = 1 << 13,
    CPOutlineViewDelegate_outlineView_shouldSelectTableColumn_                                      = 1 << 14,
    CPOutlineViewDelegate_outlineView_shouldShowOutlineDisclosureControlForItem_                    = 1 << 15,
    CPOutlineViewDelegate_outlineView_shouldShowViewExpansionForTableColumn_item_                   = 1 << 16,
    CPOutlineViewDelegate_outlineView_shouldTrackView_forTableColumn_item_                          = 1 << 17,
    CPOutlineViewDelegate_outlineView_shouldTypeSelectForEvent_withCurrentSearchString_             = 1 << 18,
    CPOutlineViewDelegate_outlineView_sizeToFitWidthOfColumn_                                       = 1 << 19,
    CPOutlineViewDelegate_outlineView_toolTipForView_rect_tableColumn_item_mouseLocation_           = 1 << 20,
    CPOutlineViewDelegate_outlineView_typeSelectStringForTableColumn_item_                          = 1 << 21,
    CPOutlineViewDelegate_outlineView_willDisplayOutlineView_forTableColumn_item_                   = 1 << 22,
    CPOutlineViewDelegate_outlineView_willDisplayView_forTableColumn_item_                          = 1 << 23,
    CPOutlineViewDelegate_outlineView_willRemoveView_forTableColumn_item_                           = 1 << 24,
    CPOutlineViewDelegate_selectionShouldChangeInOutlineView_                                       = 1 << 25,
    CPOutlineViewDelegate_outlineView_menuForTableColumn_item_                                      = 1 << 26,
    CPOutlineViewDelegate_outlineView_viewForTableColumn_item_                                      = 1 << 27,
    CPOutlineViewDelegate_outlineView_rowViewForItem_                                               = 1 << 28,
    CPOutlineViewDelegate_outlineView_didAddRowView_forRow_                                         = 1 << 29,
    CPOutlineViewDelegate_outlineView_didRemoveRowView_forRow_                                      = 1 << 30;

CPOutlineViewDropOnItemIndex = -1;

var CPOutlineViewCoalesceSelectionNotificationStateOff  = 0,
    CPOutlineViewCoalesceSelectionNotificationStateOn   = 1,
    CPOutlineViewCoalesceSelectionNotificationStateDid  = 2;

function SELECTION_SHOULD_CHANGE(anOutlineView)
{
    return (!((anOutlineView)._implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_selectionShouldChangeInOutlineView_) || [(anOutlineView)._outlineViewDelegate selectionShouldChangeInOutlineView:(anOutlineView)]);
}

function SHOULD_SELECT_ITEM(anOutlineView, anItem)
{
    return (!((anOutlineView)._implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_shouldSelectItem_) || [(anOutlineView)._outlineViewDelegate outlineView:(anOutlineView) shouldSelectItem:(anItem)]);
}


@protocol CPOutlineViewDelegate <CPObject>

@optional
- (BOOL)outlineView:(CPOutlineView)anOutlineView isGroupItem:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldCollapseItem:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldEditTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldExpandItem:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldReorderColumn:(CPInteger)columnIndex toColumn:(CPInteger)newColumnIndex;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldSelectItem:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldSelectTableColumn:(CPTableColumn)aTableColumn;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldShowOutlineDisclosureControlForItem:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldShowViewExpansionForTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldTrackView:(CPView)aView forTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldTypeSelectForEvent:(CPEvent)anEvent withCurrentSearchString:(CPString)searchString;
- (BOOL)selectionShouldChangeInOutlineView:(CPOutlineView)anOutlineView;
- (CPIndexSet)outlineView:(CPOutlineView)anOutlineView selectionIndexesForProposedSelection:(CPIndexSet)proposedSelectionIndexes;
- (CPMenu)outlineView:(CPOutlineView)anOutlineView menuForTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (CPString)outlineView:(CPOutlineView)anOutlineView toolTipForView:(CPView)aView rect:(CGRect)aRect tableColumn:(CPTableColumn)aTableColumn item:(id)anItem mouseLocation:(CGPoint)mouseLocation;
- (CPString)outlineView:(CPOutlineView)anOutlineView typeSelectStringForTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (CPView)outlineView:(CPOutlineView)anOutlineView dataViewForTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (CPView)outlineView:(CPOutlineView)anOutlineView viewForTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (CPTableRowView)outlineView:(CPOutlineView)anOutlineView rowViewForItem:(id)anItem;
- (float)outlineView:(CPOutlineView)anOutlineView heightOfRowByItem:(id)anItem;
- (float)outlineView:(CPOutlineView)anOutlineView sizeToFitWidthOfColumn:(CPTableColumn)aTableColumn;
- (id)outlineView:(CPOutlineView)anOutlineView nextTypeSelectMatchFromItem:(id)startItem toItem:(id)endItem forString:(CPString)searchString;
- (void)outlineView:(CPOutlineView)anOutlineView didAddRowView:(CPTableRowView)aRowView forRow:(CPInteger)aRow;
- (void)outlineView:(CPOutlineView)anOutlineView didClickTableColumn:(CPTableColumn)aTableColumn;
- (void)outlineView:(CPOutlineView)anOutlineView didDragTableColumn:(CPTableColumn)aTableColumn;
- (void)outlineView:(CPOutlineView)anOutlineView didRemoveRowView:(CPTableRowView)aRowView forRow:(CPInteger)aRow;
- (void)outlineView:(CPOutlineView)anOutlineView mouseDownInHeaderOfTableColumn:(CPTableColumn)aTableColumn;
- (void)outlineView:(CPOutlineView)anOutlineView willDisplayOutlineView:(CPView)aView forTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (void)outlineView:(CPOutlineView)anOutlineView willDisplayView:(CPView)aView forTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;
- (void)outlineView:(CPOutlineView)anOutlineView willRemoveView:(CPView)aView forTableColumn:(CPTableColumn)aTableColumn item:(id)anItem;

@end


@protocol CPOutlineViewDataSource <CPObject>

@optional
/*!
    @abstract Invoked when a drag operation concludes over the outline view.
    @discussion The data source should incorporate the data from the dragging pasteboard and update its data model.
    @param anOutlineView The outline view that is the destination of the drop.
    @param info An object that contains information about the dragging session.
    @param anItem The item that is the proposed parent for the dropped data. If anItem is nil, the data is to be dropped at the root level.
    @param anIndex The index at which to drop the data among the item's children. If you want to drop on anItem, this will be CPOutlineViewDropOnItemIndex (-1).
    @return YES if the drop was successful; otherwise, NO.
*/
- (BOOL)outlineView:(CPOutlineView)anOutlineView acceptDrop:(id /*<CPDraggingInfo>*/)info item:(id)anItem childIndex:(CPInteger)anIndex;

/*!
    @abstract Asks the data source whether to defer displaying the children of a given item.
    @discussion This method is useful for implementing lazy loading of outline view data. Returning NO prevents the outline view from querying for children of anItem, even if it is expandable.
    @param anOutlineView The outline view that sent the message.
    @param anItem The item being considered for expansion.
    @return YES to allow the outline view to query for children of anItem; otherwise, NO. The default is YES.
*/
- (BOOL)outlineView:(CPOutlineView)anOutlineView shouldDeferDisplayingChildrenOfItem:(id)anItem;

/*!
    @abstract Invoked when a drag should begin.
    @discussion The data source should write the representation of the specified items to the pasteboard.
    @param anOutlineView The outline view that is the source of the drag.
    @param items An array of items to be dragged.
    @param pboard The pasteboard to which the data for the dragged items should be written.
    @return YES if the drag should begin; NO to prevent the drag.
*/
- (BOOL)outlineView:(CPOutlineView)anOutlineView writeItems:(CPArray)items toPasteboard:(CPPasteboard)pboard;

/*!
    @abstract Used for promised-file dragging.
    @discussion When a promised-file drag is dropped, this method is invoked to ask the data source to create the files at the specified destination and return their names.
    @param anOutlineView The outline view that was the source of the drag.
    @param dropDestination The URL of the directory where the files should be created.
    @param items The items that were dragged, representing the promised files.
    @return An array of strings containing the names of the files that were created.
*/
- (CPArray)outlineView:(CPOutlineView)anOutlineView namesOfPromisedFilesDroppedAtDestination:(CPURL)dropDestination forDraggedItems:(CPArray)items;

/*!
    @abstract Invoked to determine if a drop is allowed at a specified location.
    @discussion This method is called repeatedly while the user drags over the outline view. It should return the drag operation that should be performed.
    @param anOutlineView The outline view that is the destination of the drag.
    @param info An object that contains information about the dragging session.
    @param anItem The item that is the proposed parent for the dropped data.
    @param anIndex The index at which to drop the data among the item's children. If you want to drop on anItem, this will be CPOutlineViewDropOnItemIndex (-1).
    @return A CPDragOperation value that indicates the type of operation to perform.
*/
- (CPDragOperation)outlineView:(CPOutlineView)anOutlineView validateDrop:(id /*<CPDraggingInfo>*/)info proposedItem:(id)anItem proposedChildIndex:(CPInteger)anIndex;

/*!
    @abstract Invoked to determine if a drop is allowed at a specified row.
    @discussion This is a legacy method from CPTableView. It is recommended to implement outlineView:validateDrop:proposedItem:proposedChildIndex: instead for more precise control in an outline view.
    @param anOutlineView The outline view that is the destination of the drag.
    @param info An object that contains information about the dragging session.
    @param theRow The proposed row for the drop.
    @param theOperation The proposed drop operation (CPTableViewDropOn or CPTableViewDropAbove).
    @return A CPDragOperation value that indicates the type of operation to perform.
*/
- (CPDragOperation)outlineView:(CPOutlineView)anOutlineView validateDrop:(id /*<CPDraggingInfo>*/)info proposedRow:(int)theRow proposedDropOperation:(CPTableViewDropOperation)theOperation;

/*!
    @abstract Used for state preservation.
    @discussion This method is called to convert a persistent, serializable object back into a model item.
    @param anOutlineView The outline view requesting the item.
    @param anObject The persistent object used to identify the model item.
    @return The model item corresponding to anObject, or nil if it cannot be found.
*/
- (id)outlineView:(CPOutlineView)anOutlineView itemForPersistentObject:(id)anObject;

/*!
    @abstract Returns the data object to be displayed for a given item and column.
    @discussion This method is called by the outline view to get the value for each cell. It is required for cell-based outline views.
    @param anOutlineView The outline view that sent the message.
    @param aTableColumn The column for which the value is requested.
    @param anItem The item for the row being displayed.
    @return The data object (e.g., a CPString) for the specified item and column.
*/
- (id)outlineView:(CPOutlineView)anOutlineView objectValueforTableColumn:(CPTableColumn)aTableColumn byItem:(id)anItem;

/*!
    @abstract Used for state preservation.
    @discussion This method is called to convert a model item into a persistent, serializable object (e.g., a string identifier) that can be saved.
    @param anOutlineView The outline view requesting the persistent object.
    @param anItem The item to be converted.
    @return A serializable object that persistently identifies anItem.
*/
- (id)outlineView:(CPOutlineView)anOutlineView persistentObjectForItem:(id)anItem;

/*!
    @abstract Sets the data object for a given item and column.
    @discussion This method is called when the user edits a cell's value. The data source should update its model with the new value.
    @param anOutlineView The outline view that sent the message.
    @param anObject The new value.
    @param aTableColumn The column that was edited.
    @param anItem The item whose value was edited.
*/
- (void)outlineView:(CPOutlineView)anOutlineView setObjectValue:(id)anObject forTableColumn:(CPTableColumn)aTableColumn byItem:(id)anItem;

/*!
    @abstract Notifies the data source that the sort descriptors have changed.
    @discussion This method is called after the user clicks a column header to change the sort order. The data source should re-sort its data based on the outline view's new 'sortDescriptors' property and then call `reloadData`.
    @param anOutlineView The outline view that sent the message.
    @param oldDescriptors The previous sort descriptors.
*/
- (void)outlineView:(CPOutlineView)anOutlineView sortDescriptorsDidChange:(CPArray)oldDescriptors;

@end

/*!
    @ingroup appkit
    @class CPOutlineView

    CPOutlineView is a subclass of CPTableView that inherits the row and
    column format to display hierarchical data. The outlineview adds the
    ability to expand and collapse items. This is useful for browsing a tree
    like structure such as directories or a filesystem.

    Like the tableview, an outlineview uses a data source to supply its data.
    For this reason you must implement a couple data source methods
    (documented in setDataSource:).

    Theme states for custom data views are documented in CPTableView.
*/
@implementation CPOutlineView : CPTableView
{
    id <CPOutlineViewDataSource>    _outlineViewDataSource;
    id <CPOutlineViewDelegate>      _outlineViewDelegate;
    CPTableColumn                   _outlineTableColumn;

    float                           _indentationPerLevel;
    BOOL                            _indentationMarkerFollowsDataView;

    CPInteger                       _implementedOutlineViewDataSourceMethods;
    CPInteger                       _implementedOutlineViewDelegateMethods;

    Object                          _rootItemInfo;
    CPMutableArray                  _itemsForRows;
    Object                          _itemInfosForItems;

    CPControl                       _disclosureControlPrototype;
    CPArray                         _disclosureControlsForRows;
    CPData                          _disclosureControlData;
    CPArray                         _disclosureControlQueue;

    BOOL                            _shouldRetargetItem;
    id                              _retargetedItem;

    BOOL                            _shouldRetargetChildIndex;
    CPInteger                       _retargedChildIndex;
    CPTimer                         _dragHoverTimer;
    id                              _dropItem;

    BOOL                            _coalesceSelectionNotificationState;

    CPArray                         _pendingItemToClean;
    CPArray                         _itemAddedDuringLastLoading;

    CPIndexSet                      _animatingDisclosureRows;

    BOOL                            _isUserDisclosureOperation;
    CPViewAnimation                 _rowsAnimation;
    CPArray                         _animationGhosts;
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        _selectionHighlightStyle = CPTableViewSelectionHighlightStyleSourceList;

        // The root item has weight "0", thus represents the weight solely of its descendants.
        _rootItemInfo = { isExpanded:YES, isExpandable:NO, shouldShowOutlineDisclosureControl:NO, level:-1, row:-1, children:[], weight:0 };

        _itemsForRows = [];
        _itemInfosForItems = { };
        _disclosureControlsForRows = [];

        _retargetedItem = nil;
        _shouldRetargetItem = NO;

        _retargedChildIndex = nil;
        _shouldRetargetChildIndex = NO;

        [self setIndentationPerLevel:16.0];
        [self setIndentationMarkerFollowsDataView:YES];

        [super setDataSource:self];
        [super setDelegate:self];

        [self setDisclosureControlPrototype:[[CPDisclosureButton alloc] initWithFrame:CGRectMake(0.0, 0.0, 10.0, 10.0)]];

        _animatingDisclosureRows = [CPIndexSet indexSet];
        _isUserDisclosureOperation = NO;
    }

    return self;
}

- (void)_initSubclass
{
    _BlockDeselectView = function(view, row, column)
    {
        [view unsetThemeState:CPThemeStateSelectedDataView];
        // Ensure we clear the focus state so the text goes back to normal color
        [view unsetThemeState:CPThemeStateFirstResponder];
        
        [_disclosureControlsForRows[row] unsetThemeState:CPThemeStateSelected];
    };

    _BlockSelectView = function(view, row, column)
    {
        [view setThemeState:CPThemeStateSelectedDataView];

        // If the table is focused, apply the state that turns text white immediately
        if ([self _isFocused])
            [view setThemeState:CPThemeStateFirstResponder];
        else
            [view unsetThemeState:CPThemeStateFirstResponder];

        [_disclosureControlsForRows[row] setThemeState:CPThemeStateSelected];
    };
}

/*!
    In addition to standard delegation, the outline view also supports data
    source delegation. This method sets the data source object. Just like the
    TableView you have CPTableColumns but instead of rows you deal with items.

    @section required You must implement these data source methods:

    Returns the child item at an index of a given item. if item is nil you should return the appropriate root item.
    @code - (id)outlineView:(CPOutlineView)outlineView child:(CPInteger)index ofItem:(id)item; @endcode

    Returns YES if the item is expandable, otherwise NO.
    @code - (BOOL)outlineView:(CPOutlineView)outlineView isItemExpandable:(id)item; @endcode

    Returns the number of child items of a given item. If item is nil you should return the number of top level (root) items.
    @code - (int)outlineView:(CPOutlineView)outlineView numberOfChildrenOfItem:(id)item; @endcode

    Returns the object value of the item in a given column.
    @code - (id)outlineView:(CPOutlineView)outlineView objectValueForTableColumn:(CPTableColumn)tableColumn byItem:(id)item; @endcode

    ---------

    @section optional The following methods are optional:

    @section editin Editing:
    Sets the data object value for an item in a given column. This needs to be implemented if you want inline editing support.
    @code - (void)outlineView:(CPOutlineView)outlineView setObjectValue:(id)object forTableColumn:(CPTableColumn)tableColumn byItem:(id)item; @endcode


    @section sorting Sorting:
    The outlineview will call this method if you click the table header. You should sort the datasource based off of the new sort descriptors and reload the data
    @code - (void)outlineView:(CPOutlineView)outlineView sortDescriptorsDidChange:(CPArray)oldDescriptors; @endcode

    @section draganddrop Drag and Drop:
    @note In order for the outlineview to receive drops don't forget to first
    register the tableview for drag types like you do with every other view @endnote

    Return YES if the operation was successful otherwise return NO.
    The data source should incorporate the data from the dragging pasteboard in this method implementation.
    To get this data use the draggingPasteboard method on the CPDraggingInfo object.
    @code - (BOOL)outlineView:(CPOutlineView)outlineView acceptDrop:(id < CPDraggingInfo >)info item:(id)item childIndex:(CPInteger)index; @endcode


    Return the drag operation (move, copy, etc) that should be performed if a registered drag type is over the tableview
    The data source can retarget a drop if you want by calling <pre>-(void)setDropItem:(id)anItem dropChildIndex:(int)anIndex;</pre>
    @code - (CPDragOperation)outlineView:(CPOutlineView)outlineView validateDrop:(id < CPDraggingInfo >)info proposedItem:(id)item proposedChildIndex:(CPInteger)index; @endcode

    Returns YES if the drop operation is allowed otherwise NO.
    This method is invoked by the outlineview after a drag should begin, but before it is started. If you don't want the drag to being return NO.
    If you want the drag to begin you should return YES and place the drag data on the pboard.
    @code - (BOOL)outlineView:(CPOutlineView)outlineView writeItems:(CPArray)items toPasteboard:(CPPasteboard)pboard; @endcode
*/
- (void)setDataSource:(id <CPOutlineViewDataSource>)aDataSource
{
    if (_outlineViewDataSource === aDataSource)
        return;

    if (![aDataSource respondsToSelector:@selector(outlineView:child:ofItem:)])
        [CPException raise:CPInternalInconsistencyException reason:"Data source must implement 'outlineView:child:ofItem:'"];

    if (![aDataSource respondsToSelector:@selector(outlineView:isItemExpandable:)])
        [CPException raise:CPInternalInconsistencyException reason:"Data source must implement 'outlineView:isItemExpandable:'"];

    if (![aDataSource respondsToSelector:@selector(outlineView:numberOfChildrenOfItem:)])
        [CPException raise:CPInternalInconsistencyException reason:"Data source must implement 'outlineView:numberOfChildrenOfItem:'"];

    _outlineViewDataSource = aDataSource;
    _implementedOutlineViewDataSourceMethods = 0;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:objectValueForTableColumn:byItem:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_objectValue_forTableColumn_byItem_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:setObjectValue:forTableColumn:byItem:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_setObjectValue_forTableColumn_byItem_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:shouldDeferDisplayingChildrenOfItem:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_shouldDeferDisplayingChildrenOfItem_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:acceptDrop:item:childIndex:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_acceptDrop_item_childIndex_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:validateDrop:proposedItem:proposedChildIndex:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_validateDrop_proposedItem_proposedChildIndex_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:validateDrop:proposedRow:proposedDropOperation:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_validateDrop_proposedRow_proposedDropOperation_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:namesOfPromisedFilesDroppedAtDestination:forDraggedItems:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_namesOfPromisedFilesDroppedAtDestination_forDraggedItems_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:itemForPersistentObject:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_itemForPersistentObject_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:persistentObjectForItem:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_persistentObjectForItem_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:writeItems:toPasteboard:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_writeItems_toPasteboard_;

    if ([_outlineViewDataSource respondsToSelector:@selector(outlineView:sortDescriptorsDidChange:)])
        _implementedOutlineViewDataSourceMethods |= CPOutlineViewDataSource_outlineView_sortDescriptorsDidChange_;

    [self reloadData];
}

/*!
    Returns the datasource object.

    @return id - The data source object
*/
- (id)dataSource
{
    return _outlineViewDataSource;
}

/*!
    Used to query whether an item is expandable or not.

    @param anItem - the item you are interested in.

    @return BOOL - YES if the item is expandable, otherwise NO.
*/
- (BOOL)isExpandable:(id)anItem
{
    if (!anItem)
        return YES;

    var itemInfo = [self _itemInfosForItem:anItem];

    if (!itemInfo)
        return NO;

    return itemInfo.isExpandable;
}

- (BOOL)_shouldShowOutlineDisclosureControlForItem:(id)anItem
{
    if (!anItem)
        return YES;

    var itemInfo = _itemInfosForItems[[anItem UID]];

    if (!itemInfo)
        return YES;

    return itemInfo.shouldShowOutlineDisclosureControl;
}

- (void)_noteDisclosureAnimationWillStartForRow:(CPInteger)aRow
{
    [_animatingDisclosureRows addIndex:aRow];
    // We do not need to setNeedsDisplay here because the button itself 
    // will trigger a redraw when its state changes or when the animation setup occurs.
}

- (void)_noteDisclosureAnimationDidStopForRow:(CPInteger)aRow
{
    [_animatingDisclosureRows removeIndex:aRow];
    
    // Explicitly find the button for this row and force it to redraw.
    // The button was returning early from drawRect during the animation.
    // Now that the flag is cleared, we must tell it to paint again.
    if (_disclosureControlsForRows && aRow < _disclosureControlsForRows.length)
    {
        var button = _disclosureControlsForRows[aRow];

        if (button)
            [button display];
    }
}
- (BOOL)_isRowAnimatingDisclosure:(CPInteger)aRow
{
    return [_animatingDisclosureRows containsIndex:aRow];
}

- (CPInteger)rowForView:(CPView)aView
{
    // 1. Try the standard lookup (for normal cells)
    var row = [super rowForView:aView];

    if (row !== CPNotFound)
        return row;

    // 2. If not found, check if it is a disclosure button
    if ([aView isKindOfClass:[CPDisclosureButton class]])
    {
        // Check the list of active disclosure buttons
        // _disclosureControlsForRows is a native JS array, so we use indexOf
        var index = _disclosureControlsForRows.indexOf(aView);

        if (index > -1)
            return index;

        // 3. Check if it is an animation clone (from the fix in the previous step)
        // The clone is not in the array, but it carries the row index.
        if (aView._animatingRowIndex !== undefined && aView._animatingRowIndex !== null)
            return aView._animatingRowIndex;
    }

    return CPNotFound;
}

/*!
    Used to find if an item is already expanded.

    @param anItem - the item you are interest in.

    @return BOOL - Yes if the item is already expanded, otherwise NO.
*/
- (BOOL)isItemExpanded:(id)anItem
{
    if (!anItem)
        return YES;

    var itemInfo = [self _itemInfosForItem:anItem];

    if (!itemInfo)
        return NO;

    return itemInfo.isExpanded;
}

/*!
    Returns the item at a given row index. If no item exists nil is returned.

    @param aRow - The row index you want to find the item at.
    @return id - The item at a given index.
*/
- (id)itemAtRow:(CPInteger)aRow
{
    return _itemsForRows[aRow] || nil;
}

/*!
    Returns the row of a given item

    @param anItem - The item you want to find the row of.
    @return int - The row index of a given item.
*/
- (CPInteger)rowForItem:(id)anItem
{
    if (!anItem)
        return _rootItemInfo.row;

    var itemInfo = [self _itemInfosForItem:anItem];

    if (!itemInfo)
        return CPNotFound;

    return itemInfo.row;
}

/*!
    Returns the indentation level of a given item. If the item is nil (the top
    level root item) CPNotFound is returned. Indentation levels are zero
    based, thus items that are not indented return 0.

    @param anItem - The item you want the indentation level for.
    @return int - the indentation level of anItem.
*/
- (CPInteger)levelForItem:(id)anItem
{
    if (!anItem)
        return _rootItemInfo.level;

    var itemInfo = [self _itemInfosForItem:anItem];

    if (!itemInfo)
        return CPNotFound;

    return itemInfo.level;
}

/*!
    Returns the indentation level for a given row. If the row is invalid
    CPNotFound is returned. Rows that are not indented return 0.

    @param aRow - the row of the receiver
    @return int - the indentation level of aRow.
*/
- (CPInteger)levelForRow:(CPInteger)aRow
{
    var item = [self itemAtRow:aRow];

    if (!item && aRow >= 0)
        item = [CPObject new];

    return [self levelForItem:item];
}

/*!
    @ignore
    Return the itemInfos for the given item.
    The method returns only itemInfo for displayed items
*/
- (Object)_itemInfosForItem:(id)anItem
{
    var itemInfo = _itemInfosForItems[[anItem UID]];

    if (!itemInfo || [self _parentIsCollapsed:[self parentForItem:anItem]])
        return nil;

    return itemInfo;
}

/*!
    @ignore
    Return a boolean to know if one parent of the given item is collapsed or not
*/
- (BOOL)_parentIsCollapsed:(id)anItem
{
    var parentItem = [self parentForItem:anItem],
        itemInfo = _itemInfosForItems[[anItem UID]];

    if (!itemInfo)
        return NO;

    if (!itemInfo.isExpanded)
        return YES;

    return [self _parentIsCollapsed:parentItem];
}

/*!
    Expands a given item.

    @param anItem - the item to expand.
*/
- (void)expandItem:(id)anItem
{
    [self expandItem:anItem expandChildren:NO];
}

/*!
    Expands a given item, and optionally all the children of that item.

    @param anItem - the item you want to expand.
    @param shouldExpandChildren - Pass YES if you want to expand all the children of anItem, otherwise NO.
*/
- (void)expandItem:(id)anItem expandChildren:(BOOL)shouldExpandChildren
{
    var oldRowCount = [self numberOfRows],
        parentIndex = [self rowForItem:anItem],
        animationDuration = [self _disclosureAnimationDuration];

    if ([self _delegateRespondsToShouldExpandItem])
        if ([_outlineViewDelegate outlineView:self shouldExpandItem:anItem] == NO)
            return;

    var itemInfo = null;

    if (!anItem)
        itemInfo = _rootItemInfo;
    else
        itemInfo = _itemInfosForItems[[anItem UID]];

    if (!itemInfo)
        return;

    // When shouldExpandChildren is YES, we need to make sure we're collecting
    // selection notifications so that exactly one IsChanging and one
    // DidChange is sent as needed, for the totality of the operation.
    var isTopLevel = NO;

    if (!_coalesceSelectionNotificationState)
    {
        isTopLevel = YES;
        _coalesceSelectionNotificationState = CPOutlineViewCoalesceSelectionNotificationStateOn;
    }

    // To prevent items which are already expanded from firing notifications.
    if (!itemInfo.isExpanded)
    {
        [self _noteItemWillExpand:anItem];

        var previousRowCount = [self numberOfRows];

        itemInfo.isExpanded = YES;
        [self reloadItem:anItem reloadChildren:YES];
        [self _noteItemDidExpand:anItem];

        // Shift selection indexes below so that the same items remain selected.
        var rowCountDelta = [self numberOfRows] - previousRowCount;

        if (rowCountDelta)
        {
            var selection = [self selectedRowIndexes],
                expandIndex = parentIndex + 1;

            if ([selection intersectsIndexesInRange:CPMakeRange(expandIndex, _itemsForRows.length)])
            {
                [self _noteSelectionIsChanging];
                [selection shiftIndexesStartingAtIndex:expandIndex by:rowCountDelta];
                [self _setSelectedRowIndexes:selection]; // _noteSelectionDidChange will be suppressed.
            }
        }
    }

    if (shouldExpandChildren)
    {
        var children = itemInfo.children,
            childIndex = children.length;

        while (childIndex--)
            [self expandItem:children[childIndex] expandChildren:YES];
    }

    if (isTopLevel)
    {
        var r = _coalesceSelectionNotificationState;
        _coalesceSelectionNotificationState = CPOutlineViewCoalesceSelectionNotificationStateOff;
        if (r === CPOutlineViewCoalesceSelectionNotificationStateDid)
            [self _noteSelectionDidChange];
    }

    // FIX: Animation logic moved to the end to match Version 1 behavior.
    // This ensures views are ready and handles both single and recursive expansion.
    var newRowCount = [self numberOfRows],
        addedCount = newRowCount - oldRowCount;

    if (animationDuration > 0 && addedCount > 0)
    {
        [self _layoutSubviewsInEffectiveAppearance]; // Force views to spawn so we can animate them
        [self _animateExpandFromIndex:parentIndex addedCount:addedCount duration:animationDuration];
    }
}

/*!
    Collapse a given item.

    @param anItem - The item you want to collapse.
*/
- (void)collapseItem:(id)anItem
{
    if (!anItem)
        return;

    var collapseTopIndex = [self rowForItem:anItem];

    // FIX 1: Safety check to prevent "jumping". 
    // If the parent row isn't found or invisible, we cannot animate.
    if (collapseTopIndex === CPNotFound || collapseTopIndex < 0)
        return;

    if ([self _delegateRespondsToShouldCollapseItem])
        if ([_outlineViewDelegate outlineView:self shouldCollapseItem:anItem] == NO)
            return;

    var itemInfo = _itemInfosForItems[[anItem UID]];

    if (!itemInfo || !itemInfo.isExpanded)
        return;

    _coalesceSelectionNotificationState = CPOutlineViewCoalesceSelectionNotificationStateOn;

    [self _noteItemWillCollapse:anItem];

    var topLevel = [self levelForRow:collapseTopIndex],
        collapseEndIndex = collapseTopIndex;

    // Calculate how many items are being removed
    while (collapseEndIndex + 1 < _itemsForRows.length && [self levelForRow:collapseEndIndex + 1] > topLevel)
        collapseEndIndex++;

    var collapseRange = CPMakeRange(collapseTopIndex + 1, collapseEndIndex - collapseTopIndex);

    if (collapseRange.length)
    {
        var selection = [self selectedRowIndexes];

        if ([selection intersectsIndexesInRange:collapseRange])
        {
            [self _noteSelectionIsChanging];
            [selection removeIndexesInRange:collapseRange];
            [self _setSelectedRowIndexes:selection]; 
        }

        if ([selection intersectsIndexesInRange:CPMakeRange(collapseEndIndex + 1, _itemsForRows.length)])
        {
            [self _noteSelectionIsChanging];
            [selection shiftIndexesStartingAtIndex:collapseEndIndex + 1 by:-collapseRange.length];
            [self _setSelectedRowIndexes:selection];
        }
    }

    // Capture visual ghosts BEFORE the data is removed
    var ghosts = nil,
        animationDuration = [self _disclosureAnimationDuration];

    if (animationDuration > 0 && collapseRange.length > 0)
        ghosts = [self _createGhostsForRowsFrom:collapseRange.location to:CPMaxRange(collapseRange) - 1];

    // Collapse the model
    itemInfo.isExpanded = NO;
    [self reloadItem:anItem reloadChildren:YES];
    [self _noteItemDidCollapse:anItem];

    // Trigger Animation
    if (animationDuration > 0 && collapseRange.length > 0)
    {
        [self _layoutSubviewsInEffectiveAppearance];
        [self _animateCollapseFromIndex:collapseTopIndex removedCount:collapseRange.length ghosts:ghosts duration:animationDuration];
    }

    var r = _coalesceSelectionNotificationState;
    _coalesceSelectionNotificationState = CPOutlineViewCoalesceSelectionNotificationStateOff;

    if (r === CPOutlineViewCoalesceSelectionNotificationStateDid)
        [self _noteSelectionDidChange];
}

/*
    Returns the duration of the animation of an expand or a collapse that is starting, or 0 when
    it does not animate. As in AppKit, a direct -expandItem: or -collapseItem: does not animate.
    It animates when the developer calls it through the animator, for the context's duration, or
    when the user clicks a disclosure control or presses an arrow key. Under reduced motion
    nothing animates, and the rows take their end state at once.

    2026-11-26: every expand and collapse animated, by an animates property that NSOutlineView
    does not have. A collapse put copies of the removed rows over the table while it animated,
    in front of what the table draws on its rows.
*/
- (double)_disclosureAnimationDuration
{
    if ([[CPWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion])
        return 0.0;

    if (_isUserDisclosureOperation)
        return 0.25;

    var context = [CPAnimationContext _currentContextIfAny];

    return context ? [context _animatorOperationDuration] : 0.0;
}

/*
    Runs anOperation, an expand or a collapse that the user started, so that it animates.
*/
- (void)_performUserDisclosureOperation:(Function)anOperation
{
    var wasUserDisclosureOperation = _isUserDisclosureOperation;

    _isUserDisclosureOperation = YES;

    try
    {
        anOperation();
    }
    finally
    {
        _isUserDisclosureOperation = wasUserDisclosureOperation;
    }
}

- (void)_animateCollapseFromIndex:(CPInteger)parentIndex removedCount:(CPInteger)removedCount ghosts:(CPArray)ghosts duration:(double)aDuration
{
    // Ensure we don't animate if parent is invalid
    if (parentIndex < 0)
        return;

    if (_rowsAnimation && [_rowsAnimation isAnimating])
        [_rowsAnimation stopAnimation];

    var viewAnimations = [],
        // The Y position the ghosts will slide INTO (the parent row's Y position)
        parentY = [self frameOfDataViewAtColumn:0 row:parentIndex].origin.y;

    // Calculate shift offset based on ghost height or row height
    var shiftOffset = 0;
    if (ghosts && ghosts.length > 0)
    {
        var firstGhostFrame = [ghosts[0] frame],
            maxY = CGRectGetMaxY(firstGhostFrame);
        for(var i = 1; i < ghosts.length; i++)
            maxY = MAX(maxY, CGRectGetMaxY([ghosts[i] frame]));
        shiftOffset = maxY - firstGhostFrame.origin.y;
    }
    else
    {
        shiftOffset = removedCount * [self rowHeight];
    }

    // 1. Ghost views slide up into parent and fade out
    if (ghosts)
    {
        for (var i = 0; i < ghosts.length; i++)
        {
            var ghost = ghosts[i],
                startFrame = [ghost frame],
                targetFrame = CGRectMake(startFrame.origin.x, parentY, startFrame.size.width, startFrame.size.height);
            
            // FIX 3: Removed [self addSubview:positioned:relativeTo:] 
            // Ghosts remain at the top of the view stack (where they were created) 
            // ensuring they are visible and don't get hidden behind the background.
            
            [viewAnimations addObject:@{
                CPViewAnimationTargetKey: ghost,
                CPViewAnimationStartFrameKey: startFrame,
                CPViewAnimationEndFrameKey: targetFrame,
                CPViewAnimationEffectKey: CPViewAnimationFadeOutEffect
            }];
        }
    }

    // 2. Siblings (rows below the collapsed group) slide UP to fill the gap
    var columns = [self tableColumns],
        colIndexes = [CPIndexSet indexSetWithIndexesInRange:CPMakeRange(0, columns.length)],
        startIndex = parentIndex + 1,
        rowCount = [self numberOfRows];
    
    // FIX 4: Only animate rows that actually exist after the parent
    if (startIndex < rowCount)
    {
        var rowIndexes = [CPIndexSet indexSetWithIndexesInRange:CPMakeRange(startIndex, rowCount - startIndex)];
        
        [self _enumerateViewsInRows:rowIndexes columns:colIndexes usingBlock:function(view, row, column, stop) {
            
            var targetFrame = [view frame];
            
            // Siblings start lower (at target Y + shift) and move UP to target Y
            var startFrame = CGRectMake(targetFrame.origin.x, targetFrame.origin.y + shiftOffset, targetFrame.size.width, targetFrame.size.height);
            
            [view setFrame:startFrame];
            
            [viewAnimations addObject:@{
                CPViewAnimationTargetKey: view,
                CPViewAnimationStartFrameKey: startFrame,
                CPViewAnimationEndFrameKey: targetFrame
            }];
        }];
        
        // Also animate disclosure triangles for the siblings
        var disclosureRows = [];
        [rowIndexes getIndexes:disclosureRows maxCount:-1 inIndexRange:nil];
        
        for (var i = 0; i < disclosureRows.length; i++)
        {
            var btn = _disclosureControlsForRows[disclosureRows[i]];
            if (btn)
            {
                var targetBtnFrame = [btn frame],
                    startBtnFrame = CGRectMake(targetBtnFrame.origin.x, targetBtnFrame.origin.y + shiftOffset, targetBtnFrame.size.width, targetBtnFrame.size.height);
                
                [btn setFrame:startBtnFrame];
                
                [viewAnimations addObject:@{
                    CPViewAnimationTargetKey: btn,
                    CPViewAnimationStartFrameKey: startBtnFrame,
                    CPViewAnimationEndFrameKey: targetBtnFrame
                }];
            }
        }
    }

    [self _runAnimation:viewAnimations withGhosts:ghosts duration:aDuration];
}

// MARK: - CPRuleEditor Style Animations

- (CPArray)_createGhostsForRowsFrom:(CPInteger)startRow to:(CPInteger)endRow
{
    var ghosts = [];
    var columns = [self tableColumns];
    var rowIndexes =[CPIndexSet indexSetWithIndexesInRange:CPMakeRange(startRow, endRow - startRow + 1)];
    var colIndexes =[CPIndexSet indexSetWithIndexesInRange:CPMakeRange(0, columns.length)];[self _enumerateViewsInRows:rowIndexes columns:colIndexes usingBlock:function(view, row, column, stop) {
        var ghost = [[CPView alloc] initWithFrame:[view frame]];
        if (view._DOMElement)
            ghost._DOMElement.innerHTML = view._DOMElement.innerHTML;
        [self addSubview:ghost];
        [ghosts addObject:ghost];
    }];
    
    var disclosureRows = [];[rowIndexes getIndexes:disclosureRows maxCount:-1 inIndexRange:nil];
    for (var i = 0; i < disclosureRows.length; i++)
    {
        var btn = _disclosureControlsForRows[disclosureRows[i]];
        if (btn)
        {
            var ghostBtn = [[CPView alloc] initWithFrame:[btn frame]];
            if (btn._DOMElement)
                ghostBtn._DOMElement.innerHTML = btn._DOMElement.innerHTML;[self addSubview:ghostBtn];
            [ghosts addObject:ghostBtn];
        }
    }
    
    return ghosts;
}

- (void)_animateExpandFromIndex:(CPInteger)parentIndex addedCount:(CPInteger)addedCount duration:(double)aDuration
{
    if (_rowsAnimation && [_rowsAnimation isAnimating])
        [_rowsAnimation stopAnimation];

    var viewAnimations = [];
    var columns = [self tableColumns];
    var colIndexes = [CPIndexSet indexSetWithIndexesInRange:CPMakeRange(0, columns.length)];
    
    var startIndex = parentIndex + 1;
    var rowIndexes =[CPIndexSet indexSetWithIndexesInRange:CPMakeRange(startIndex, [self numberOfRows] - startIndex)];
    var parentY = parentIndex >= 0 ? [self frameOfDataViewAtColumn:0 row:parentIndex].origin.y : 0;
    
    // Safely calculate the shift gap even with variable row heights
    var shiftOffset = 0;
    if (addedCount > 0 && (startIndex + addedCount) < [self numberOfRows])
    {
        var firstNewTarget = [self frameOfDataViewAtColumn:0 row:startIndex].origin.y;
        var firstDisplacedTarget = [self frameOfDataViewAtColumn:0 row:startIndex + addedCount].origin.y;
        shiftOffset = firstDisplacedTarget - firstNewTarget;
    }
    else
        shiftOffset = addedCount * [self rowHeight];[self _enumerateViewsInRows:rowIndexes columns:colIndexes usingBlock:function(view, row, column, stop) {
        var isNewRow = (row < startIndex + addedCount);
        var targetFrame = [view frame];
        var startFrame;
        var animDict = @{ CPViewAnimationTargetKey: view, CPViewAnimationEndFrameKey: targetFrame };

        if (isNewRow)
        {
            startFrame = CGRectMake(targetFrame.origin.x, parentY, targetFrame.size.width, targetFrame.size.height);
            [animDict setObject:CPViewAnimationFadeInEffect forKey:CPViewAnimationEffectKey];[view setAlphaValue:0.0];
        }
        else
            startFrame = CGRectMake(targetFrame.origin.x, targetFrame.origin.y - shiftOffset, targetFrame.size.width, targetFrame.size.height);

        [view setFrame:startFrame];[animDict setObject:startFrame forKey:CPViewAnimationStartFrameKey];
        [viewAnimations addObject:animDict];
    }];

    var disclosureRows = [];
    [rowIndexes getIndexes:disclosureRows maxCount:-1 inIndexRange:nil];
    for (var i = 0; i < disclosureRows.length; i++)
    {
        var r = disclosureRows[i];
        var btn = _disclosureControlsForRows[r];
        if (btn)
        {
            var isNewRow = (r < startIndex + addedCount);
            var targetBtnFrame = [btn frame];
            var startBtnFrame;
            var animBtnDict = @{ CPViewAnimationTargetKey: btn, CPViewAnimationEndFrameKey: targetBtnFrame };

            if (isNewRow)
            {
                startBtnFrame = CGRectMake(targetBtnFrame.origin.x, parentY, targetBtnFrame.size.width, targetBtnFrame.size.height);[animBtnDict setObject:CPViewAnimationFadeInEffect forKey:CPViewAnimationEffectKey];[btn setAlphaValue:0.0];
            }
            else
                startBtnFrame = CGRectMake(targetBtnFrame.origin.x, targetBtnFrame.origin.y - shiftOffset, targetBtnFrame.size.width, targetBtnFrame.size.height);

            [btn setFrame:startBtnFrame];[animBtnDict setObject:startBtnFrame forKey:CPViewAnimationStartFrameKey];
            [viewAnimations addObject:animBtnDict];
        }
    }

    [self _runAnimation:viewAnimations withGhosts:nil duration:aDuration];
}

- (void)_runAnimation:(CPArray)viewAnimations withGhosts:(CPArray)ghosts duration:(double)aDuration
{
    // Clean up interrupted animations
    if (_animationGhosts)
    {
        for (var i = 0; i < _animationGhosts.length; i++)
            [_animationGhosts[i] removeFromSuperview];
    }
    _animationGhosts = ghosts;

    if (viewAnimations.length > 0)
    {
        _rowsAnimation = [[CPViewAnimation alloc] initWithViewAnimations:viewAnimations];
        [_rowsAnimation setDuration:aDuration];
        [_rowsAnimation setAnimationCurve:CPAnimationEaseInOut];
        [_rowsAnimation setDelegate:self];
        [_rowsAnimation startAnimation];
    }
    else if (ghosts)
    {
        for (var i = 0; i < ghosts.length; i++)
            [ghosts[i] removeFromSuperview];
        _animationGhosts = nil;
    }
}

- (void)animationDidEnd:(CPViewAnimation)animation
{
    var animations = [animation viewAnimations];
    
    for (var i = 0; i < animations.length; i++)
    {
        var view = animations[i][CPViewAnimationTargetKey];
        if (!_animationGhosts || ![_animationGhosts containsObject:view])[view setAlphaValue:1.0]; 
    }

    if (_animationGhosts)
    {
        for (var i = 0; i < _animationGhosts.length; i++)
            [_animationGhosts[i] removeFromSuperview];
        _animationGhosts = nil;
    }

    [self setNeedsLayout];
}

/*!
    Reloads the data for an item.

    @param anItem - The item you want to reload.
*/
- (void)reloadItem:(id)anItem
{
    [self reloadItem:anItem reloadChildren:NO];
}

- (int)_numberOfRows
{
    return _itemsForRows ? _itemsForRows.length : 0;
}

/*!
    Reloads the data for a given item and optionally the children.

    @param anItem - The item you want to reload.
    @param shouldReloadChildren - Pass YES if you want to reload all the children, otherwise NO.
*/
- (void)reloadItem:(id)anItem reloadChildren:(BOOL)shouldReloadChildren
{
    if (_rowsAnimation && [_rowsAnimation isAnimating])
    {
        [_rowsAnimation stopAnimation];
        [self animationDidEnd:_rowsAnimation];
    }

    _pendingItemToClean = [];
    _itemAddedDuringLastLoading = [];

    var previousRowCount = _itemsForRows.length;

    if (!!shouldReloadChildren || !anItem)
        [self _loadItemInfoForItem:anItem intermediate:NO];
    else
        [self _reloadItem:anItem];

    [self _cleanPendingItem];

    // Safely update the table size and force a synchronous layout recalculation
    // BEFORE the views are reloaded, avoiding the clipping issue.
    if (_itemsForRows.length !== previousRowCount)
        [self noteNumberOfRowsChanged];

    [super _reloadDataViews];
}

- (void)_reloadItem:(id)anItem
{
    if (!anItem)
        return;

    // Get the existing info if it exists.
    var itemUID = [anItem UID],
        itemInfo = _itemInfosForItems[itemUID];

    // If we're not in the tree, then just bail.
    if (!itemInfo)
        return [];

    // See if the item itself can be swapped out.
    var parent = itemInfo.parent,
        parentItemInfo = parent ? _itemInfosForItems[[parent UID]] : _rootItemInfo,
        parentChildren = parentItemInfo.children,
        index = [parentChildren indexOfObjectIdenticalTo:anItem],
        newItem = [_outlineViewDataSource outlineView:self child:index ofItem:parent];

    if (anItem !== newItem)
    {
        _itemInfosForItems[[anItem UID]] = nil;
        _itemInfosForItems[[newItem UID]] = itemInfo;

        parentChildren[index] = newItem;
        _itemsForRows[itemInfo.row] = newItem;
    }

    itemInfo.isExpandable = [_outlineViewDataSource outlineView:self isItemExpandable:newItem];
    itemInfo.isExpanded = itemInfo.isExpandable && itemInfo.isExpanded;
    itemInfo.shouldShowOutlineDisclosureControl = [self _sendDelegateShouldShowOutlineDisclosureControlForItem:newItem];
}

- (void)_addPendingItemsFromPreviousItems:(CPArray)previousItems forItemInfo:(Object)itemInfo
{
    if (!itemInfo)
        return;

    var children = itemInfo.children;

    for (var i = [previousItems count] - 1; i >= 0; i--)
    {
        var item = previousItems[i],
            found = NO;

        // Use strict identity (===) instead of containsObject: (which triggers isEqual:)
        for (var j = 0, count = children.length; j < count; j++)
        {
            if (children[j] === item)
            {
                found = YES;
                break;
            }
        }

        if (!found)
            [self _addPendingItem:item];
    }
}

- (void)_addPendingItem:(id)anItem
{
    var itemInfo = _itemInfosForItems[[anItem UID]];

    if (!itemInfo)
        return;

    var children = itemInfo.children;

    // Fixed out-of-bounds index (was previously [children count])
    for (var i = children.length - 1; i >= 0; i--)
    {
        var child = children[i];
        [self _addPendingItem:child];
    }

    [_pendingItemToClean addObject:anItem];
}

- (void)_cleanPendingItem
{
    for (var i = [_pendingItemToClean count] - 1; i >= 0; i--)
    {
        var item = _pendingItemToClean[i];

        if (![_itemAddedDuringLastLoading containsObject:item])
            delete _itemInfosForItems[[item UID]];
    }

    _pendingItemToClean = [];
    _itemAddedDuringLastLoading = [];
}

- (CPArray)_loadItemInfoForItem:(id)anItem intermediate:(BOOL)isIntermediate
{
    if (!anItem)
    {
        var itemInfo = _rootItemInfo;
    }
    else
    {
        // Get the existing info if it exists.
        var itemUID = [anItem UID],
            itemInfo = _itemInfosForItems[itemUID];

        // If we're not in the tree, then just bail.
        if (!itemInfo)
            return [];

        itemInfo.isExpandable = [_outlineViewDataSource outlineView:self isItemExpandable:anItem];
        itemInfo.shouldShowOutlineDisclosureControl = [self _sendDelegateShouldShowOutlineDisclosureControlForItem:anItem];

        // If we were previously expanded, but now no longer expandable, "de-expand".
        // NOTE: we are *not* collapsing, thus no notification is posted.
        if (!itemInfo.isExpandable && itemInfo.isExpanded)
        {
            itemInfo.isExpanded = NO;
            itemInfo.children = [];
        }
    }

    // The root item does not count as a descendant.
    var weight = itemInfo.weight,
        descendants = anItem ? [anItem] : [];

    if (anItem)
        [_itemAddedDuringLastLoading addObject:anItem];

    if (itemInfo.isExpanded && [self _sendDataSourceShouldDeferDisplayingChildrenOfItem:anItem])
    {
        var index = 0,
            count = [_outlineViewDataSource outlineView:self numberOfChildrenOfItem:anItem],
            level = itemInfo.level + 1,
            previousChildren = itemInfo.children;

        itemInfo.children = [];

        for (; index < count; ++index)
        {
            var childItem = [_outlineViewDataSource outlineView:self child:index ofItem:anItem],
                childItemInfo = _itemInfosForItems[[childItem UID]];

            if (!childItemInfo)
            {
                childItemInfo = { isExpanded:NO, isExpandable:NO, shouldShowOutlineDisclosureControl:YES, children:[], weight:1 };
                _itemInfosForItems[[childItem UID]] = childItemInfo;
            }

            itemInfo.children[index] = childItem;

            var childDescendants = [self _loadItemInfoForItem:childItem intermediate:YES];

            childItemInfo.parent = anItem;
            childItemInfo.level = level;
            descendants = descendants.concat(childDescendants);
        }

        // Here we clean the itemInfos dictionary
        // Some items could have been removed at this point, we don't need to keep a ref of them anymore
        [self _addPendingItemsFromPreviousItems:previousChildren forItemInfo:itemInfo];
    }

    itemInfo.weight = descendants.length;

    if (!isIntermediate)
    {
        // row = -1 is the root item, so just go to row 0 since it is ignored.
        var index = MAX(itemInfo.row, 0);

        descendants.unshift(index, weight);

        _itemsForRows.splice.apply(_itemsForRows, descendants);

        var count = _itemsForRows.length;

        for (; index < count; ++index)
            _itemInfosForItems[[_itemsForRows[index] UID]].row = index;

        var deltaWeight = itemInfo.weight - weight;

        if (deltaWeight !== 0)
        {
            var parent = itemInfo.parent;

            while (parent)
            {
                var parentItemInfo = _itemInfosForItems[[parent UID]];

                parentItemInfo.weight += deltaWeight;
                parent = parentItemInfo.parent;
            }

            if (anItem)
                _rootItemInfo.weight += deltaWeight;
        }
    }

    return descendants;
}

/*!
    Sets the table column you want to display the disclosure button in. If you
    do not want an outline column pass nil.

    @param aTableColumn - The CPTableColumn you want to use for hierarchical data.
*/
- (void)setOutlineTableColumn:(CPTableColumn)aTableColumn
{
    if (_outlineTableColumn === aTableColumn)
        return;

    _outlineTableColumn = aTableColumn;

    // FIXME: efficiency.
    [self reloadData];
}

/*!
    Returns the table column used to display hierarchical data.

    @return CPTableColumn - The table column that displays the disclosure button.
*/
- (CPTableColumn)outlineTableColumn
{
    return _outlineTableColumn;
}

/*!
    Sets the number of pixels to indent an item at each indentation level.

    @param anIndentationWidth - the width of each indentation level.
*/
- (void)setIndentationPerLevel:(float)anIndentationWidth
{
    if (_indentationPerLevel === anIndentationWidth)
        return;

    _indentationPerLevel = anIndentationWidth;

    // FIXME: efficiency!!!!
    [self reloadData];
}

/*!
    Returns the width of an indentation level.

    @return float - the width of the indentation per level.
*/
- (float)indentationPerLevel
{
    return _indentationPerLevel;
}

/*!
    Sets the layout behavior of disclosure button. If you pass NO the
    disclosure button will always align itself to the left of the outline
    column.

    @param indentationMarkerShouldFollowDataView - Pass YES if the disclosure control should be indented along with the dataview, otherwise NO.
*/
- (void)setIndentationMarkerFollowsDataView:(BOOL)indentationMarkerShouldFollowDataView
{
    if (_indentationMarkerFollowsDataView === indentationMarkerShouldFollowDataView)
        return;

    _indentationMarkerFollowsDataView = indentationMarkerShouldFollowDataView;

    // !!!!
    [self reloadData];
}

/*!
    Returns the layout behavior of the disclosure buttons.

    @return BOOL - YES if the disclosure control indents itself with the
        dataview, otherwise NO if the control is always aligned to the left of
        the outline column
*/
- (BOOL)indentationMarkerFollowsDataView
{
    return _indentationMarkerFollowsDataView;
}

/*!
    Returns the parent item for a given item. If the item is a top level root object nil is returned.

    @param anItem - The item of the receiver.
    @return id - The parent item of anItem. If no parent exists (the item is a
        root item) nil is returned.
*/
- (id)parentForItem:(id)anItem
{
    if (!anItem)
        return nil;

    var itemInfo = _itemInfosForItems[[anItem UID]];

    if (!itemInfo)
        return nil;

    var parent = itemInfo.parent;

    // Check if the parent is the root item because we never return the actual root item
    if (parent && _itemInfosForItems[[parent UID]] === _rootItemInfo)
        parent = nil;

    return parent;
}

/*!
    @ignore

    Returns the frame of the dataview at the row given for the outline column.
*/
- (CGRect)_frameOfOutlineDataViewAtRow:(CPInteger)aRow
{
    var columnIndex = [[self tableColumns] indexOfObject:_outlineTableColumn],
        frame = [super frameOfDataViewAtColumn:columnIndex row:aRow],
        indentationWidth = ([self levelForRow:aRow] + 1) * [self indentationPerLevel];

    frame.origin.x += indentationWidth;
    frame.size.width -= indentationWidth;

    return frame;
}

/*!
    Returns the frame of the disclosure button for the outline column. If the
    item is not expandable a CGZeroRect is returned. Subclasses can return a
    CGZeroRect to prevent the disclosure control from being displayed.

    @param aRow - The row of the receiver
    @return CGRect - The rect of the disclosure button at aRow.
*/
- (CGRect)frameOfOutlineDisclosureControlAtRow:(CPInteger)aRow
{
    var theItem = [self itemAtRow:aRow];

    if (![self isExpandable:theItem] || ![self _shouldShowOutlineDisclosureControlForItem:theItem])
        return CGRectMakeZero();

    var dataViewFrame = [self _frameOfOutlineDataViewAtRow:aRow],
        disclosureWidth = CGRectGetWidth([_disclosureControlPrototype frame]),
        frame = CGRectMake(CGRectGetMinX(dataViewFrame) - disclosureWidth, CGRectGetMinY(dataViewFrame), disclosureWidth, CGRectGetHeight(dataViewFrame));

    return frame;
}

/*!
    @ignore
    Select or deselect rows, this is overridden because we need to change the color of the outline control.
*/
- (void)_setSelectedRowIndexes:(CPIndexSet)rows
{
    if (_disclosureControlsForRows.length)
    {
        var indexes = [_selectedRowIndexes copy],
            diff = _itemsForRows.length - _disclosureControlsForRows.length;

        if (diff > 0)
            [indexes removeIndexesInRange:CPMakeRange(_disclosureControlsForRows.length, diff)];

        [[_disclosureControlsForRows objectsAtIndexes:indexes] makeObjectsPerformSelector:@selector(unsetThemeState:) withObject:CPThemeStateSelected];
    }

    [super _setSelectedRowIndexes:rows];

    if (_disclosureControlsForRows.length)
    {
        var indexes = [_selectedRowIndexes copy],
            diff = _itemsForRows.length - _disclosureControlsForRows.length;

        if (diff > 0)
            [indexes removeIndexesInRange:CPMakeRange(_disclosureControlsForRows.length, diff)];

        [[_disclosureControlsForRows objectsAtIndexes:indexes] makeObjectsPerformSelector:@selector(setThemeState:) withObject:CPThemeStateSelected];
    }
}

/*!

    Sets the delegate for the outlineview.

    The following methods can be implemented:
    @param aDelegate - the delegate object you wish to set for the receiver.

    @section notifications User Interaction Notifications:

    Called when the user moves a column in the outlineview.
    @code - (void)outlineViewColumnDidMove:(CPNotification)notification; @endcode

    Called when the user resizes a column in the outlineview.
    @code - (void)outlineViewColumnDidResize:(CPNotification)notification; @endcode

    Called when the user collapses an item in the outlineview.
    @code - (void)outlineViewItemDidCollapse:(CPNotification)notification; @endcode

    Called when the user expands an item in the outlineview.
    @code - (void)outlineViewItemDidExpand:(CPNotification)notification; @endcode

    Called when the user collapses an item in the outlineview, but before the item is actually collapsed.
    @code - (void)outlineViewItemWillCollapse:(CPNotification)notification; @endcode

    Called when the used expands an item, but before the item is actually expanded.
    @code - (void)outlineViewItemWillExpand:(CPNotification)notification; @endcode

    Called when the user changes the selection of the outlineview.
    @code - (void)outlineViewSelectionDidChange:(CPNotification)notification; @endcode

    Called when the user changes the selection of the outlineview, but before the change is made.
    @code - (void)outlineViewSelectionIsChanging:(CPNotification)notification; @endcode

    @section expandingandcollapsing Expanding and collapsing items:

    Return YES if the item should be given permission to expand, otherwise NO.
    @code - (BOOL)outlineView:(CPOutlineView)outlineView shouldExpandItem:(id)item; @endcode

    Return YES if the item should be given permission to collapse, otherwise NO.
    @code - (BOOL)outlineView:(CPOutlineView)outlineView shouldCollapseItem:(id)item; @endcode

    @section selection Selection:
    Return YES to allow the selection of tableColumn, otherwise NO.
    @code- (BOOL)outlineView:(CPOutlineView)outlineView shouldSelectTableColumn:(CPTableColumn)tableColumn; @endcode

    Return YES to allow the selection of an item, otherwise NO.
    @code- (BOOL)outlineView:(CPOutlineView)outlineView shouldSelectItem:(id)item; @endcode

    Return YES to allow the selection of the outlineview to be changed, otherwise NO.
    @code - (BOOL)selectionShouldChangeInOutlineView:(CPOutlineView)outlineView; @endcode

    @section dataviews Displaying DataViews:

    Called when a dataView is about to be displayed. This gives you the ability to alter the dataView if needed.
    @code - (void)outlineView:(CPOutlineView)outlineView willDisplayView:(id)dataView forTableColumn:(CPTableColumn)tableColumn item:(id)item; @endcode

    @section editin Editing:

    Return YES to allow for editing of a dataview at given item and tableColumn, otherwise NO to prevent the edit.
    If the delegate does not implement this method, the outline view allows the edit.
    @code - (BOOL)outlineView:(CPOutlineView)outlineView shouldEditTableColumn:(CPTableColumn)tableColumn item:(id)item; @endcode

    @section groups Group Items:

    Implement this to indicate whether a given item should be rendered using the group item style.
    Return YES if the item is a group item, otherwise NO.
    @code - (BOOL)outlineView:(CPOutlineView)outlineView isGroupItem:(id)item; @endcode

    @section rowviews Row Views:

    Return a row view for the row of an item, or nil for a CPTableRowView of the outline view's own.
    @code - (CPTableRowView)outlineView:(CPOutlineView)outlineView rowViewForItem:(id)item; @endcode

    Called when the outline view has added a row view for a row.
    @code - (void)outlineView:(CPOutlineView)outlineView didAddRowView:(CPTableRowView)rowView forRow:(CPInteger)row; @endcode

    Called when the outline view has removed a row view from a row. The row is -1 for a row that no longer exists.
    @code - (void)outlineView:(CPOutlineView)outlineView didRemoveRowView:(CPTableRowView)rowView forRow:(CPInteger)row; @endcode


    @section variableitems Variable Item Heights

    Implement this method to get custom heights of rows based on the item.
    This delegate method will be passed your 'item' object and expects you to return an integer height.
    @note This should only be implemented if rows will be different heights, if you want to set a height for ALL of your rows see -setRowHeight:@endnote
    @code - (int)outlineView:(CPOutlineView)outlineView heightOfRowByItem:(id)anItem; @endcode

*/
- (void)setDelegate:(id <CPOutlineViewDelegate>)aDelegate
{
    if (_outlineViewDelegate === aDelegate)
        return;

    var defaultCenter = [CPNotificationCenter defaultCenter];

    if (_outlineViewDelegate)
    {
        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewColumnDidMove:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewColumnDidMoveNotification
                        object:self];

        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewColumnDidResize:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewColumnDidResizeNotification
                        object:self];

        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewSelectionDidChange:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewSelectionDidChangeNotification
                        object:self];

        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewSelectionIsChanging:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewSelectionIsChangingNotification
                        object:self];

        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemWillExpand:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewItemWillExpandNotification
                        object:self];

        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemDidExpand:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewItemDidExpandNotification
                        object:self];

        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemWillCollapse:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewItemWillCollapseNotification
                        object:self];

        if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemDidCollapse:)])
            [defaultCenter
                removeObserver:_outlineViewDelegate
                          name:CPOutlineViewItemDidCollapseNotification
                        object:self];
    }

    _outlineViewDelegate = aDelegate;
    _implementedOutlineViewDelegateMethods = 0;

    var delegateMethods = [
            CPOutlineViewDelegate_outlineView_dataViewForTableColumn_item_                       , @selector(outlineView:dataViewForTableColumn:item:),
            CPOutlineViewDelegate_outlineView_viewForTableColumn_item_                           , @selector(outlineView:viewForTableColumn:item:),
            CPOutlineViewDelegate_outlineView_didClickTableColumn_                               , @selector(outlineView:didClickTableColumn:),
            CPOutlineViewDelegate_outlineView_didDragTableColumn_                                , @selector(outlineView:didDragTableColumn:),
            CPOutlineViewDelegate_outlineView_heightOfRowByItem_                                 , @selector(outlineView:heightOfRowByItem:),
            CPOutlineViewDelegate_outlineView_isGroupItem_                                       , @selector(outlineView:isGroupItem:),
            CPOutlineViewDelegate_outlineView_mouseDownInHeaderOfTableColumn_                    , @selector(outlineView:mouseDownInHeaderOfTableColumn:),
            CPOutlineViewDelegate_outlineView_nextTypeSelectMatchFromItem_toItem_forString_      , @selector(outlineView:nextTypeSelectMatchFromItem:toItem:forString:),
            CPOutlineViewDelegate_outlineView_selectionIndexesForProposedSelection_              , @selector(outlineView:selectionIndexesForProposedSelection:),
            CPOutlineViewDelegate_outlineView_shouldCollapseItem_                                , @selector(outlineView:shouldCollapseItem:),
            CPOutlineViewDelegate_outlineView_shouldEditTableColumn_item_                        , @selector(outlineView:shouldEditTableColumn:item:),
            CPOutlineViewDelegate_outlineView_shouldExpandItem_                                  , @selector(outlineView:shouldExpandItem:),
            CPOutlineViewDelegate_outlineView_shouldReorderColumn_toColumn_                      , @selector(outlineView:shouldReorderColumn:toColumn:),
            CPOutlineViewDelegate_outlineView_shouldSelectItem_                                  , @selector(outlineView:shouldSelectItem:),
            CPOutlineViewDelegate_outlineView_shouldSelectTableColumn_                           , @selector(outlineView:shouldSelectTableColumn:),
            CPOutlineViewDelegate_outlineView_shouldShowOutlineDisclosureControlForItem_         , @selector(outlineView:shouldShowOutlineDisclosureControlForItem:),
            CPOutlineViewDelegate_outlineView_shouldShowViewExpansionForTableColumn_item_        , @selector(outlineView:shouldShowViewExpansionForTableColumn:item:),
            CPOutlineViewDelegate_outlineView_shouldTrackView_forTableColumn_item_               , @selector(outlineView:shouldTrackView:forTableColumn:item:),
            CPOutlineViewDelegate_outlineView_shouldTypeSelectForEvent_withCurrentSearchString_  , @selector(outlineView:shouldTypeSelectForEvent:withCurrentSearchString:),
            CPOutlineViewDelegate_outlineView_sizeToFitWidthOfColumn_                            , @selector(outlineView:sizeToFitWidthOfColumn:),
            CPOutlineViewDelegate_outlineView_toolTipForView_rect_tableColumn_item_mouseLocation_, @selector(outlineView:toolTipForView:rect:tableColumn:item:mouseLocation:),
            CPOutlineViewDelegate_outlineView_typeSelectStringForTableColumn_item_               , @selector(outlineView:typeSelectStringForTableColumn:item:),
            CPOutlineViewDelegate_outlineView_willDisplayOutlineView_forTableColumn_item_        , @selector(outlineView:willDisplayOutlineView:forTableColumn:item:),
            CPOutlineViewDelegate_outlineView_willDisplayView_forTableColumn_item_               , @selector(outlineView:willDisplayView:forTableColumn:item:),
            CPOutlineViewDelegate_outlineView_willRemoveView_forTableColumn_item_                , @selector(outlineView:willRemoveView:forTableColumn:item:),
            CPOutlineViewDelegate_selectionShouldChangeInOutlineView_                            , @selector(selectionShouldChangeInOutlineView:),
            CPOutlineViewDelegate_outlineView_menuForTableColumn_item_                           , @selector(outlineView:menuForTableColumn:item:),
            CPOutlineViewDelegate_outlineView_rowViewForItem_                                    , @selector(outlineView:rowViewForItem:),
            CPOutlineViewDelegate_outlineView_didAddRowView_forRow_                              , @selector(outlineView:didAddRowView:forRow:),
            CPOutlineViewDelegate_outlineView_didRemoveRowView_forRow_                           , @selector(outlineView:didRemoveRowView:forRow:)
        ],
        delegateCount = [delegateMethods count];

    for (var i = 0; i < delegateCount; i += 2)
    {
        var bitMask = delegateMethods[i],
            selector = delegateMethods[i + 1];

        if ([_outlineViewDelegate respondsToSelector:selector])
            _implementedOutlineViewDelegateMethods |= bitMask;
    }

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewColumnDidMove:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewColumnDidMove:)
            name:CPOutlineViewColumnDidMoveNotification
            object:self];

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewColumnDidResize:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewColumnDidMove:)
            name:CPOutlineViewColumnDidResizeNotification
            object:self];

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewSelectionDidChange:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewSelectionDidChange:)
            name:CPOutlineViewSelectionDidChangeNotification
            object:self];

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewSelectionIsChanging:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewSelectionIsChanging:)
            name:CPOutlineViewSelectionIsChangingNotification
            object:self];

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemWillExpand:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewItemWillExpand:)
            name:CPOutlineViewItemWillExpandNotification
            object:self];

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemDidExpand:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewItemDidExpand:)
            name:CPOutlineViewItemDidExpandNotification
            object:self];

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemWillCollapse:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewItemWillCollapse:)
            name:CPOutlineViewItemWillCollapseNotification
            object:self];

    if ([_outlineViewDelegate respondsToSelector:@selector(outlineViewItemDidCollapse:)])
        [defaultCenter
            addObserver:_outlineViewDelegate
            selector:@selector(outlineViewItemDidCollapse:)
            name:CPOutlineViewItemDidCollapseNotification
            object:self];

    [self _updateIsViewBased];

    if ([self _delegateRespondsToDataViewForTableColumn])
        CPLog.warn("outlineView:dataViewForTableColumn:item: is deprecated. You should use -outlineView:viewForTableColumn:item: where you can request the view with -makeViewWithIdentifier:owner:");
}

/*!
    Returns the delegate object for the outlineview.
*/
- (id)delegate
{
    return _outlineViewDelegate;
}

/*!
    Sets the prototype of the disclosure control. This is used if you want to
    set a special type of button, instead of the default triangle. The control
    must implement CPCoding.

    @param aControl - the control to be used to expand and collapse items.
*/
- (void)setDisclosureControlPrototype:(CPControl)aControl
{
    _disclosureControlPrototype = aControl;
    _disclosureControlData = nil;
    _disclosureControlQueue = [];

    // FIXME: really?
    [self reloadData];
}

/*!
    Reloads all the data of the outlineview.
*/
- (void)_reloadDataViews
{
    [self reloadItem:nil reloadChildren:YES];
}

/*!
    Adds a new table column to the receiver. If this is the first column added
    it will automatically be set to the outline column.

    Also see -setOutlineTableColumn:.

    @note This behavior deviates from cocoa slightly.

    @param CPTableColumn aTableColumn - The table column to add.
*/
- (void)addTableColumn:(CPTableColumn)aTableColumn
{
    [super addTableColumn:aTableColumn];

    if ([self numberOfColumns] === 1)
        _outlineTableColumn = aTableColumn;
}
/*!
    @ignore
*/
- (void)removeTableColumn:(CPTableColumn)aTableColumn
{
    if (aTableColumn === [self outlineTableColumn])
        CPLog("CPOutlineView cannot remove outlineTableColumn with removeTableColumn:. User setOutlineTableColumn: instead.");
    else
        [super removeTableColumn:aTableColumn];
}

- (void)_addDraggedDataView:(CPView)aDataView toView:(CPView)aSuperview forColumn:(CPInteger)column row:(CPInteger)row offset:(CGPoint)offset
{
    var control;

    [super _addDraggedDataView:aDataView toView:aSuperview forColumn:column row:row offset:offset];

    if (_tableColumns[column] === _outlineTableColumn && (control = _disclosureControlsForRows[row]))
    {
        var controlFrame = [self frameOfOutlineDisclosureControlAtRow:row];

        controlFrame.origin.x -= offset.x;
        controlFrame.origin.y -= offset.y;

        [control setFrame:controlFrame];
        [aSuperview addSubview:control];
    }
}

/*!
    @ignore
    We override this because we need a special behavior for the outline
    column.
*/
- (CGRect)frameOfDataViewAtColumn:(CPInteger)aColumn row:(CPInteger)aRow
{
    var tableColumn = [self tableColumns][aColumn];

    if (tableColumn === _outlineTableColumn)
        return [self _frameOfOutlineDataViewAtRow:aRow];

    return [super frameOfDataViewAtColumn:aColumn row:aRow];
}

- (void)_applyToolTipToDataView:(CPView)aDataView forTableColumn:(CPTableColumn)aTableColumn row:(CPInteger)aRow
{
    if (_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_toolTipForView_rect_tableColumn_item_mouseLocation_)
    {
        var item = [self itemAtRow:aRow],
            tooltip = [self _sendDelegateToolTipForView:aDataView rect:[aDataView frame] tableColumn:aTableColumn item:item mouseLocation:CGPointMakeZero()];

        [aDataView setToolTip:tooltip];
    }
    else
    {
        [super _applyToolTipToDataView:aDataView forTableColumn:aTableColumn row:aRow];
    }
}

/*!
    Retargets the drop item for the outlineview.

    To specify a drop on theItem, you specify item as theItem and index as
    CPOutlineViewDropOnItemIndex.

    To specify a drop between child 1 and 2 of theItem, you specify item as
    theItem and index as 2.

    To specify a drop on an item that can't be expanded theItem, you specify
    item as someOutlineItem and index as CPOutlineViewDropOnItemIndex.

    @param theItem - The item you want to retarget the drop on.
    @param theIndex - The index of the child item you want to retarget the drop between. Pass CPOutlineViewDropOnItemIndex if you want to drop on theItem.
*/
- (void)setDropItem:(id)theItem dropChildIndex:(int)theIndex
{
    if (_dropItem !== theItem && theIndex < 0 && [self isExpandable:theItem] && ![self isItemExpanded:theItem])
    {
        if (_dragHoverTimer)
            [_dragHoverTimer invalidate];

        var autoExpandCallBack = function()
        {
            if (_dropItem)
            {
                [self _blinkDropTargetRowView];
                [CPTimer scheduledTimerWithTimeInterval:.3 callback:[self expandItem:_dropItem] repeats:NO];
            }
        };

        _dragHoverTimer = [CPTimer scheduledTimerWithTimeInterval:.8 callback:autoExpandCallBack repeats:NO];
    }

    if (theIndex >= 0)
    {
        [_dragHoverTimer invalidate];
        _dragHoverTimer = nil;
    }

    _dropItem = theItem;
    _retargetedItem = theItem;
    _shouldRetargetItem = YES;

    _retargedChildIndex = theIndex;
    _shouldRetargetChildIndex = YES;

    // set CPTableView's _retargetedDropOperation and _retargetedDropRow based on retargetedItem and retargetedChildIndex
    _retargetedDropOperation = (_retargedChildIndex === CPOutlineViewDropOnItemIndex) ? CPTableViewDropOn : CPTableViewDropAbove;

    var retargetedItemInfo = (_retargetedItem != nil) ? _itemInfosForItems[[_retargetedItem UID]] : _rootItemInfo;

    if (_retargedChildIndex === [retargetedItemInfo.children count])
    {
        var retargetedChildItem = [retargetedItemInfo.children lastObject];
        _retargetedDropRow = [self rowForItem:retargetedChildItem] + 1;
    }
    else
    {
        var retargetedChildItem = (_retargedChildIndex !== CPOutlineViewDropOnItemIndex) ? retargetedItemInfo.children[_retargedChildIndex] : _retargetedItem;
        _retargetedDropRow = [self rowForItem:retargetedChildItem];
    }
}

/*!
    @ignore
*/
- (void)_draggingEnded
{
    [super _draggingEnded];
    _dropItem = nil;
    [_dragHoverTimer invalidate];
    _dragHoverTimer = nil;
}

/*!
    @ignore
*/
- (id)_parentItemForUpperRow:(CPInteger)theUpperRowIndex andLowerRow:(CPInteger)theLowerRowIndex atMouseOffset:(CGPoint)theOffset
{
    if (_shouldRetargetItem)
        return _retargetedItem;

    var lowerLevel = [self levelForRow:theLowerRowIndex],
        upperItem = [self itemAtRow:theUpperRowIndex],
        upperLevel = [self levelForItem:upperItem];

    // If the row above us has a higher level the item can be added to multiple parent items
    // Determine which one by looping through all possible parents and return the first
    // of which the indentation level is larger than the current x offset
    while (upperLevel > lowerLevel)
    {
        upperLevel = [self levelForItem:upperItem];

        // See if this item's indentation level matches the mouse offset
        if (theOffset.x > (upperLevel + 1) * [self indentationPerLevel])
            return [self parentForItem:upperItem];

        // Check the next parent
        upperItem = [self parentForItem:upperItem];
    }

    return [self parentForItem:[self itemAtRow:theLowerRowIndex]];
}

/*!
    @ignore
*/
- (CGRect)_rectForDropHighlightViewBetweenUpperRow:(CPInteger)theUpperRowIndex andLowerRow:(CPInteger)theLowerRowIndex offset:(CGPoint)theOffset
{
    // Call super and the update x to reflect the current indentation level
    var rect = [super _rectForDropHighlightViewBetweenUpperRow:theUpperRowIndex andLowerRow:theLowerRowIndex offset:theOffset],
        parentItem = [self _parentItemForUpperRow:theUpperRowIndex andLowerRow:theLowerRowIndex atMouseOffset:theOffset],
        level = [self levelForItem:parentItem];

    rect.origin.x = (level + 1) * [self indentationPerLevel];
    rect.size.width -= rect.origin.x; // This assumes that the x returned by super is zero

    return rect;
}

/*
    Returns the indentation of the feedback for a drop on aRow: the indentation of the row's
    item.
*/
- (float)_indentationForDropOperationOnRow:(CPInteger)aRow
{
    return [self levelForRow:aRow] * [self indentationPerLevel];
}

/*!
    @ignore
*/
- (CGRect)_rectForDropHighlightViewOnRow:(CPInteger)theRowIndex
{
    var rect = [super _rectForDropHighlightViewOnRow:theRowIndex];
    rect.size.height += 2.0;

    return rect;
}

/*!
    @ignore
    We need to move the disclosure control too.
*/
- (void)_layoutViewsForRowIndexes:(CPIndexSet)rowIndexes columnIndexes:(CPIndexSet)columnIndexes
{
    [self _enumerateViewsInRows:rowIndexes columns:columnIndexes usingBlock:function(view, row, column, stop)
    {
        var control;

        [view setFrame:[self frameOfDataViewAtColumn:column row:row]];

        if (_tableColumns[column] === _outlineTableColumn && (control = _disclosureControlsForRows[row]))
        {
            var frame = [self frameOfOutlineDisclosureControlAtRow:row];
            [control setFrame:frame];
        }
    }];

    [self setNeedsDisplay:YES];
}

/*!
    @ignore
*/
- (void)_loadDataViewsInRows:(CPIndexSet)rows columns:(CPIndexSet)columns
{
    [super _loadDataViewsInRows:rows columns:columns];

    var outlineColumn = [[self tableColumns] indexOfObjectIdenticalTo:[self outlineTableColumn]];

    if (![columns containsIndex:outlineColumn] || outlineColumn === _draggedColumnIndex)
        return;

    var rowArray = [];

    [rows getIndexes:rowArray maxCount:-1 inIndexRange:nil];

    var rowIndex = 0,
        rowsCount = rowArray.length;

    for (; rowIndex < rowsCount; ++rowIndex)
    {
        var row = rowArray[rowIndex],
            item = _itemsForRows[row],
            isExpandable = [self isExpandable:item];

        if (!isExpandable)
            continue;

        var disclosureControlFrame = [self frameOfOutlineDisclosureControlAtRow:row];

        if (CGRectIsEmpty(disclosureControlFrame))
            continue;

        var control = [self _dequeueDisclosureControl];

        _disclosureControlsForRows[row] = control;

        [control setState:[self isItemExpanded:item] ? CPOnState : CPOffState];
        var selector = [self isRowSelected:row] ? @"setThemeState:" : @"unsetThemeState:";
        [control performSelector:CPSelectorFromString(selector) withObject:CPThemeStateSelected];
        [control setFrame:disclosureControlFrame];

        [self addSubview:control];
    }
}

/*!
    @ignore
*/
- (void)_unloadDataViewsInRows:(CPIndexSet)rows columns:(CPIndexSet)columns
{
    [super _unloadDataViewsInRows:rows columns:columns];

    var outlineColumn = [[self tableColumns] indexOfObjectIdenticalTo:[self outlineTableColumn]];

    if (![columns containsIndex:outlineColumn])
        return;

    var rowArray = [];

    [rows getIndexes:rowArray maxCount:-1 inIndexRange:nil];

    var rowIndex = 0,
        rowsCount = rowArray.length;

    for (; rowIndex < rowsCount; ++rowIndex)
    {
        var row = rowArray[rowIndex],
            control = _disclosureControlsForRows[row];

        if (!control)
            continue;

        [control removeFromSuperview];

        [self _enqueueDisclosureControl:control];

        _disclosureControlsForRows[row] = nil;
    }
}

/*!
    @ignore
*/
- (void)_toggleFromDisclosureControl:(CPControl)aControl
{
    var controlFrame = [aControl frame],
        item = [self itemAtRow:[self rowAtPoint:CGPointMake(CGRectGetMinX(controlFrame), CGRectGetMidY(controlFrame))]];

    [self _performUserDisclosureOperation:function()
    {
        if ([self isItemExpanded:item])
            [self collapseItem:item];
        else
            [self expandItem:item expandChildren:([[CPApp currentEvent] modifierFlags] & CPAlternateKeyMask)];
    }];
}

/*!
    @ignore
*/
- (void)_enqueueDisclosureControl:(CPControl)aControl
{
    _disclosureControlQueue.push(aControl);
}

/*!
    @ignore
*/
- (CPControl)_dequeueDisclosureControl
{
    if (_disclosureControlQueue.length)
        return _disclosureControlQueue.pop();

    if (!_disclosureControlData)
        if (!_disclosureControlPrototype)
            return nil;
        else
            _disclosureControlData = [CPKeyedArchiver archivedDataWithRootObject:_disclosureControlPrototype];

    var disclosureControl = [CPKeyedUnarchiver unarchiveObjectWithData:_disclosureControlData];

    [disclosureControl setTarget:self];
    [disclosureControl setAction:@selector(_toggleFromDisclosureControl:)];

    return disclosureControl;
}

/*!
    @ignore
*/
- (void)_noteSelectionIsChanging
{
    if (!_coalesceSelectionNotificationState || _coalesceSelectionNotificationState === CPOutlineViewCoalesceSelectionNotificationStateOn)
    {
        [[CPNotificationCenter defaultCenter]
            postNotificationName:CPOutlineViewSelectionIsChangingNotification
                          object:self
                        userInfo:nil];
    }

    if (_coalesceSelectionNotificationState === CPOutlineViewCoalesceSelectionNotificationStateOn)
        _coalesceSelectionNotificationState = CPOutlineViewCoalesceSelectionNotificationStateDid;
}

/*!
    @ignore
*/
- (void)_noteSelectionDidChange
{
    if (!_coalesceSelectionNotificationState)
    {
        [[CPNotificationCenter defaultCenter]
            postNotificationName:CPOutlineViewSelectionDidChangeNotification
                          object:self
                        userInfo:nil];
    }

    if (_coalesceSelectionNotificationState === CPOutlineViewCoalesceSelectionNotificationStateOn)
        _coalesceSelectionNotificationState = CPOutlineViewCoalesceSelectionNotificationStateDid;
}

/*!
    @ignore
*/
- (void)_noteItemWillExpand:(id)item
{
    [[CPNotificationCenter defaultCenter]
        postNotificationName:CPOutlineViewItemWillExpandNotification
                      object:self
                    userInfo:@{ "CPObject": item }];
}

/*!
    @ignore
*/
- (void)_noteItemDidExpand:(id)item
{
    [[CPNotificationCenter defaultCenter]
        postNotificationName:CPOutlineViewItemDidExpandNotification
                      object:self
                    userInfo:@{ "CPObject": item }];
}

/*!
    @ignore
*/
- (void)_noteItemWillCollapse:(id)item
{
    [[CPNotificationCenter defaultCenter]
        postNotificationName:CPOutlineViewItemWillCollapseNotification
                      object:self
                    userInfo:@{ "CPObject": item }];
}

/*!
    @ignore
*/
- (void)_noteItemDidCollapse:(id)item
{
    [[CPNotificationCenter defaultCenter]
        postNotificationName:CPOutlineViewItemDidCollapseNotification
                      object:self
                    userInfo:@{ "CPObject": item }];
}

- (void)keyDown:(CPEvent)anEvent
{
    /*
        2026-12-07: A disabled outline view still expanded and collapsed items with the left and
        right arrow keys, which it handles before CPTableView's keyDown:. A disabled outline view
        now passes every key on, as a disabled table view does.
    */
    if (![self isEnabled])
        return [super keyDown:anEvent];

    var character = [anEvent charactersIgnoringModifiers],
        modifierFlags = [anEvent modifierFlags];

    // Check for the key events manually, as opposed to waiting for CPWindow to sent the actual action message
    // in _processKeyboardUIKey:, because we might not want to handle the arrow events.

    if (character !== CPRightArrowFunctionKey && character !== CPLeftArrowFunctionKey)
        return [super keyDown:anEvent];

    var rows = [self selectedRowIndexes],
        indexes = [],
        items = [];

    [rows getIndexes:indexes maxCount:-1 inIndexRange:nil];

    var i = 0,
        c = [indexes count];

    for (; i < c; i++)
        items.push([self itemAtRow:indexes[i]]);

    if (character === CPRightArrowFunctionKey)
    {
        [self _performUserDisclosureOperation:function()
        {
            for (var i = 0; i < c; i++)
                [self expandItem:items[i]];
        }];
    }
    else if (character === CPLeftArrowFunctionKey)
    {
        // When a single, collapsed item is selected and the left arrow key is pressed, the parent
        // should be selected if possible.
        if (c == 1)
        {
            var theItem = items[0];
            if (![self isItemExpanded:theItem])
            {
                var parent = [self parentForItem:theItem],
                    shouldSelect = parent && SELECTION_SHOULD_CHANGE(self) && SHOULD_SELECT_ITEM(self, parent);
                if (shouldSelect)
                {
                    var rowIndex = [self rowForItem:parent];
                    [self selectRowIndexes:[CPIndexSet indexSetWithIndex:rowIndex] byExtendingSelection:NO];
                    [self scrollRowToVisible:rowIndex];
                    return;
                }
            }
        }

        [self _performUserDisclosureOperation:function()
        {
            for (var i = 0; i < c; i++)
                [self collapseItem:items[i]];
        }];
    }

    [super keyDown:anEvent];
}

- (BOOL)_sendDelegateDeleteKeyPressed
{
    if ([[self delegate] respondsToSelector: @selector(outlineViewDeleteKeyPressed:)])
    {
        [[self delegate] outlineViewDeleteKeyPressed:self];
        return YES;
    }

    return NO;
}

- (BOOL)_sendDelegateShouldShowOutlineDisclosureControlForItem:(id)anItem
{
    if (!(_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_shouldShowOutlineDisclosureControlForItem_))
        return YES;

    return [_outlineViewDelegate outlineView:self shouldShowOutlineDisclosureControlForItem:anItem];
}

- (BOOL)_sendDataSourceShouldDeferDisplayingChildrenOfItem:(id)anItem
{
    if (!(_implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_shouldDeferDisplayingChildrenOfItem_))
        return YES;

    return [_outlineViewDataSource outlineView:self shouldDeferDisplayingChildrenOfItem:anItem];
}

- (CPView)_sendDelegateViewForTableColumn:(CPTableColumn)aTableColumn row:(CPInteger)aRow
{
    return [_outlineViewDelegate outlineView:self viewForTableColumn:aTableColumn item:[self itemAtRow:aRow]];
}

- (CPView)_sendDelegateDataViewForTableColumn:(CPTableColumn)aTableColumn row:(CPInteger)aRow
{
    return [_outlineViewDelegate outlineView:self dataViewForTableColumn:aTableColumn item:[self itemAtRow:aRow]];
}

- (BOOL)_dataSourceRespondsToObjectValueForTableColumn
{
    return _implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_objectValue_forTableColumn_byItem_;
}

/*
    The outline view is its own table data source and implements
    tableView:setObjectValue:forTableColumn:row: for every outline data source. The table's
    check therefore answered YES, and a double click started an edit, although the outline
    data source could not store the value.
*/
- (BOOL)_dataSourceRespondsToSetObjectValueForTableColumnRow
{
    return _implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_setObjectValue_forTableColumn_byItem_;
}

/*
    The outline view implements tableView:writeRowsWithIndexes:toPasteboard: for every outline
    data source, so the table's check answered YES. Every outline therefore selected a row on
    mouse-up instead of mouse-down, as only a table that can start a drag does.
*/
- (BOOL)_dataSourceRespondsToWriteRowsWithIndexesToPasteboard
{
    return _implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_writeItems_toPasteboard_;
}

/*
    The outline view implements tableView:validateDrop:proposedRow:proposedDropOperation: for
    every outline data source, so the table's check answered YES, and every outline accepted
    the preparation of a drop that its data source could not validate.
*/
- (BOOL)_dataSourceRespondsToValidateDropProposedRowProposedDropOperation
{
    return _implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_validateDrop_proposedItem_proposedChildIndex_;
}

- (BOOL)_delegateRespondsToViewForTableColumn
{
    return _implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_viewForTableColumn_item_;
}

- (BOOL)_delegateRespondsToDataViewForTableColumn
{
    return _implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_dataViewForTableColumn_item_;
}

- (id)_hitTest:(CPView)aView
{
    if ([aView isKindOfClass:[CPDisclosureButton class]])
        return aView;

    return [super _hitTest:aView];
}

- (BOOL)_delegateRespondsToShouldExpandItem
{
    return _implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_shouldExpandItem_;
}

- (BOOL)_delegateRespondsToShouldCollapseItem
{
    return _implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_shouldCollapseItem_;
}

/*!
    @ignore
    Return YES if the delegate implements outlineView:selectionIndexesForProposedSelection
*/
- (BOOL)_delegateRespondsToSelectionIndexesForProposedSelection
{
    return _implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_selectionIndexesForProposedSelection_;
}

/*!
    @ignore
    Return YES if the delegate implements outlineView:shouldSelectItem:
*/
- (BOOL)_delegateRespondsToShouldSelectRow
{
    return _implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_shouldSelectItem_;
}

/*** CPTableViewDataSource methods ***/

- (CPInteger)numberOfRowsInTableView:(CPTableView)anOutlineView
{
    return _itemsForRows.length;
}

- (id)tableView:(CPTableView)aTableView objectValueForTableColumn:(CPTableColumn)aTableColumn row:(CPInteger)aRow
{
    return [_outlineViewDataSource outlineView:self objectValueForTableColumn:aTableColumn byItem:_itemsForRows[aRow]];
}

- (void)tableView:(CPTableView)aTableView setObjectValue:(id)aValue forTableColumn:(CPTableColumn)aColumn row:(CPInteger)aRow
{
    if (!(_implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_setObjectValue_forTableColumn_byItem_))
        return;
    [_outlineViewDataSource outlineView:self setObjectValue:aValue forTableColumn:aColumn byItem:_itemsForRows[aRow]];
}

- (BOOL)tableView:(CPTableView)aTableColumn writeRowsWithIndexes:(CPIndexSet)theIndexes toPasteboard:(CPPasteboard)thePasteboard
{
    if (!(_implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_writeItems_toPasteboard_))
        return NO;

    var items = [],
        index = [theIndexes firstIndex];

    while (index !== CPNotFound)
    {
        [items addObject:[self itemAtRow:index]];
        index = [theIndexes indexGreaterThanIndex:index];
    }

    return [_outlineViewDataSource outlineView:self writeItems:items toPasteboard:thePasteboard];
}

- (int)_childIndexForDropOperation:(CPTableViewDropOperation)theDropOperation row:(CPInteger)theRow offset:(CGPoint)theOffset
{
    if (_shouldRetargetChildIndex)
        return _retargedChildIndex;

    var childIndex = CPNotFound;

    if (theDropOperation === CPTableViewDropAbove)
    {
        var parentItem = [self _parentItemForUpperRow:theRow - 1 andLowerRow:theRow atMouseOffset:theOffset],
            itemInfo = (parentItem != nil) ? _itemInfosForItems[[parentItem UID]] : _rootItemInfo,
            children = itemInfo.children;

        childIndex = [children indexOfObject:[self itemAtRow:theRow]];

        if (childIndex === CPNotFound)
            childIndex = children.length;
    }
    else if (theDropOperation === CPTableViewDropOn)
        childIndex = -1;

    return childIndex;
}

- (id)_parentItemForDropOperation:(CPTableViewDropOperation)theDropOperation row:(CPInteger)theRow offset:(CGPoint)theOffset
{
    if (theDropOperation === CPTableViewDropAbove)
        return [self _parentItemForUpperRow:theRow - 1 andLowerRow:theRow atMouseOffset:theOffset];

    return [self itemAtRow:theRow];
}

- (CPDragOperation)tableView:(CPTableView)aTableView validateDrop:(id /*< CPDraggingInfo >*/)theInfo
    proposedRow:(CPInteger)theRow proposedDropOperation:(CPTableViewDropOperation)theOperation
{
    if (!(_implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_validateDrop_proposedItem_proposedChildIndex_))
        return CPDragOperationNone;

    // Make sure the retargeted item and index are reset
    _retargetedItem = nil;
    _shouldRetargetItem = NO;

    _retargedChildIndex = nil;
    _shouldRetargetChildIndex = NO;

    var location = [self convertPoint:[theInfo draggingLocation] fromView:nil],
        parentItem = [self _parentItemForDropOperation:theOperation row:theRow offset:location],
        childIndex = [self _childIndexForDropOperation:theOperation row:theRow offset:location];

    return [_outlineViewDataSource outlineView:self validateDrop:theInfo proposedItem:parentItem proposedChildIndex:childIndex];
}

- (BOOL)tableView:(CPTableView)aTableView acceptDrop:(id /*<CPDraggingInfo>*/)theInfo row:(CPInteger)theRow dropOperation:(CPTableViewDropOperation)theOperation
{
    if (!(_implementedOutlineViewDataSourceMethods & CPOutlineViewDataSource_outlineView_acceptDrop_item_childIndex_))
        return NO;

    var location = [self convertPoint:[theInfo draggingLocation] fromView:nil],
        parentItem = [self _parentItemForDropOperation:theOperation row:theRow offset:location],
        childIndex = [self _childIndexForDropOperation:theOperation row:theRow offset:location];

    _retargetedItem = nil;
    _shouldRetargetItem = NO;

    _retargedChildIndex = nil;
    _shouldRetargetChildIndex = NO;

    return [_outlineViewDataSource outlineView:self acceptDrop:theInfo item:parentItem childIndex:childIndex];
}

- (void)tableView:(CPTableView)aTableView sortDescriptorsDidChange:(CPArray)oldSortDescriptors
{
    if ((_implementedOutlineViewDataSourceMethods &
         CPOutlineViewDataSource_outlineView_sortDescriptorsDidChange_))
    {
        [[self dataSource] outlineView:self sortDescriptorsDidChange:oldSortDescriptors];
    }
}

/*** CPTableViewDelegate methods ***/

/*!
    @ignore
*/
- (CPString)_sendDelegateToolTipForView:(id)aView rect:(CGRect)aRect tableColumn:(CPTableColumn)aTableColumn item:(id)anItem mouseLocation:(CGPoint)aPoint
{
    if (!(_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_toolTipForView_rect_tableColumn_item_mouseLocation_))
        return nil;

    return [_outlineViewDelegate outlineView:self toolTipForView:aView rect:aRect tableColumn:aTableColumn item:anItem mouseLocation:aPoint];
}

- (BOOL)tableView:(CPTableView)theTableView shouldSelectRow:(CPInteger)theRow
{
    return SHOULD_SELECT_ITEM(self, [self itemAtRow:theRow]);
}

- (BOOL)selectionShouldChangeInTableView:(CPTableView)theTableView
{
    return SELECTION_SHOULD_CHANGE(self);
}

- (BOOL)tableView:(CPTableView)aTableView shouldEditTableColumn:(CPTableColumn)aColumn row:(CPInteger)aRow
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_shouldEditTableColumn_item_))
        return [_outlineViewDelegate outlineView:self shouldEditTableColumn:aColumn item:[self itemAtRow:aRow]];

    /*
        A delegate without the method allows the edit, as in CPTableView. This method returned
        NO, so an outline view refused every edit unless its delegate implemented
        -outlineView:shouldEditTableColumn:item:, even with an editable column and a data
        source that stores values.
    */
    return YES;
}

- (float)tableView:(CPTableView)theTableView heightOfRow:(CPInteger)theRow
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_heightOfRowByItem_))
        return [_outlineViewDelegate outlineView:self heightOfRowByItem:[self itemAtRow:theRow]];

    return [theTableView rowHeight];
}

- (void)tableView:(CPTableView)aTableView willDisplayView:(id)aView forTableColumn:(CPTableColumn)aTableColumn row:(CPInteger)aRowIndex
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_willDisplayView_forTableColumn_item_))
    {
        var item = [self itemAtRow:aRowIndex];
        [_outlineViewDelegate outlineView:self willDisplayView:aView forTableColumn:aTableColumn item:item];
    }
}

- (void)tableView:(CPTableView)aTableView willRemoveView:(id)aView forTableColumn:(CPTableColumn)aTableColumn row:(CPInteger)aRowIndex
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_willRemoveView_forTableColumn_item_))
    {
        var item = [self itemAtRow:aRowIndex];
        [_outlineViewDelegate outlineView:self willRemoveView:aView forTableColumn:aTableColumn item:item];
    }
}

- (CPTableRowView)tableView:(CPTableView)aTableView rowViewForRow:(CPInteger)aRow
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_rowViewForItem_))
        return [_outlineViewDelegate outlineView:self rowViewForItem:[self itemAtRow:aRow]];

    return nil;
}

- (void)tableView:(CPTableView)aTableView didAddRowView:(CPTableRowView)aRowView forRow:(CPInteger)aRow
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_didAddRowView_forRow_))
        [_outlineViewDelegate outlineView:self didAddRowView:aRowView forRow:aRow];
}

- (void)tableView:(CPTableView)aTableView didRemoveRowView:(CPTableRowView)aRowView forRow:(CPInteger)aRow
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_didRemoveRowView_forRow_))
        [_outlineViewDelegate outlineView:self didRemoveRowView:aRowView forRow:aRow];
}

- (BOOL)tableView:(CPTableView)aTableView isGroupRow:(CPInteger)aRow
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_isGroupItem_))
        return [_outlineViewDelegate outlineView:self isGroupItem:[self itemAtRow:aRow]];

    return NO;
}

- (CPMenu)tableView:(CPTableView)aTableView menuForTableColumn:(CPTableColumn)aTableColumn row:(CPInteger)aRow
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_menuForTableColumn_item_))
    {
        var item = [self itemAtRow:aRow];
        return [_outlineViewDelegate outlineView:self menuForTableColumn:aTableColumn item:item]
    }

    // We reimplement CPView menuForEvent: because we can't call it directly. CPTableView implements menuForEvent:
    // to call this delegate method.
    return [self menu] || [[self class] defaultMenu];
}

- (CPIndexSet)tableView:(CPTableView)aTableView selectionIndexesForProposedSelection:(CPIndexSet)anIndexSet
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_selectionIndexesForProposedSelection_))
        return [_outlineViewDelegate outlineView:self selectionIndexesForProposedSelection:anIndexSet];

    return anIndexSet;
}

- (BOOL)tableView:(CPTableView)aTableView shouldSelectTableColumn:(CPTableColumn)aTableColumn
{
    if ((_implementedOutlineViewDelegateMethods & CPOutlineViewDelegate_outlineView_shouldSelectTableColumn_))
        return [_outlineViewDelegate outlineView:self shouldSelectTableColumn:aTableColumn];

    return YES;
}

@end

@implementation CPDisclosureButton : CPButton
{
    float           _angle;

    // Animation state tracking
    BOOL            _isAnimatingClone;
    CPInteger       _animatingRowIndex; 
    CPOutlineView   _parentOutlineView;
    
    DOMElement      _arrowElement;
    CPString        _lastColorCSS;
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        [self setBordered:NO];
        [self setWantsLayer:YES];
        [self setHighlightsBy:0];
        
        [self _setupDisclosureButton];
    }
    return self;
}

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        [self _setupDisclosureButton];
    }
    return self;
}

- (void)_setupDisclosureButton
{
    _isAnimatingClone = NO; // Default for real buttons

    if (CPDOMAvailable)
    {
        // Add a dedicated DOM element for the SVG arrow
        _arrowElement = document.createElement("div");
        _arrowElement.style.position = "absolute";
        _arrowElement.style.top = "0px";
        _arrowElement.style.left = "0px";
        _arrowElement.style.width = "100%";
        _arrowElement.style.height = "100%";
        _arrowElement.style.backgroundPosition = "center center";
        _arrowElement.style.backgroundRepeat = "no-repeat";
        // 24px maps the 24x24 viewBox to exact pixels, making the 10x5 path scale perfectly
        _arrowElement.style.backgroundSize = "24px 24px";
        _arrowElement.style.pointerEvents = "none";

        self._DOMElement.appendChild(_arrowElement);
    }
}

- (void)setAngle:(float)anAngle
{
    _angle = anAngle;
    
    // Rotate the DOM element directly using standard CSS transforms
    var deg = _angle * (180.0 / Math.PI);

    if (CPDOMAvailable)
    {
        _arrowElement.style.transform = "rotate(" + deg + "deg)";
    }

    [self display];
}

- (float)angle
{
    return _angle;
}

- (void)setState:(CPInteger)aState
{
    [super setState:aState];

    // Using setAngle immediately triggers the transform
    if ([self state] === CPOnState)
        [self setAngle:0.0];
    else
        [self setAngle:-PI_2];
}

- (void)stopTracking:(CGPoint)lastPoint at:(CGPoint)point mouseIsUp:(BOOL)mouseIsUp
{
    var bounds = [self bounds];

    if (CGRectContainsPoint(bounds, point))
    {
        var outlineView = [self superview],
            row = [outlineView rowForView:self];

        if ([outlineView isKindOfClass:[CPOutlineView class]] && row !== CPNotFound)
        {
            // 1. Tell OutlineView to suppress drawing of the real button
            [outlineView _noteDisclosureAnimationWillStartForRow:row];

            // 2. Create the clone
            var clone = [[CPDisclosureButton alloc] initWithFrame:[self frame]];
            
            [clone setWantsLayer:YES];
            [clone setThemeState:[self themeState]];
            [clone unsetThemeState:CPThemeStateHighlighted];
            [clone setHighlighted:NO];
            [clone setAngle:_angle];
            [clone setHitTests:NO];
            
            // 3. Mark this as a clone so drawRect knows to draw it
            clone._isAnimatingClone = YES;
            clone._animatingRowIndex = row;
            clone._parentOutlineView = outlineView;[outlineView addSubview:clone positioned:CPWindowAbove relativeTo:self];

            // 4. Calculate angles
            var isCurrentlyExpanded = ([self state] === CPOnState),
                targetAngle = isCurrentlyExpanded ? -PI_2 : 0.0;

            // 5. Setup Animation
            var anim = [CABasicAnimation animationWithKeyPath:@"angle"];
            [anim setFromValue:_angle];
            [anim setToValue:targetAngle];
            [anim setDuration:0.25];
            [anim setTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut]];

            [[clone layer] setDelegate:clone];
            [anim setDelegate:clone];
            
            [[clone layer] addAnimation:anim forKey:@"angle"];

            // Set final angle on clone to avoid flicker at end
            [clone setAngle:targetAngle];
        }
    }

    [super stopTracking:lastPoint at:point mouseIsUp:mouseIsUp];
}

- (void)animationDidStop:(CAAnimation)anim finished:(BOOL)flag
{
    // This runs on the CLONE
    if (_parentOutlineView)
        [_parentOutlineView _noteDisclosureAnimationDidStopForRow:_animatingRowIndex];

    [self removeFromSuperview];
}

- (void)drawRect:(CGRect)aRect
{
    /*
        Every statement below works on the arrow's DOM element, which exists only where a DOM
        is available.
    */
    if (!CPDOMAvailable)
        return;

    if (_arrowElement && _arrowElement.parentNode !== self._DOMElement)
        self._DOMElement.appendChild(_arrowElement);

    // If I am NOT the clone, I must check if my row is animating.
    // If it is animating, the clone is drawing on top of me, so I should be invisible.
    if (!_isAnimatingClone)
    {
        var outlineView = [self superview];
        if ([outlineView isKindOfClass:[CPOutlineView class]])
        {
            var row = [outlineView rowForView:self];
            if (row !== CPNotFound && [outlineView _isRowAnimatingDisclosure:row])
            {
                _arrowElement.style.display = "none";
                return; // Suppress the real button
            }
        }
    }

    _arrowElement.style.display = "block";

    var isSelected = [self hasThemeState:CPThemeStateSelected],
        isHighlighted = [self hasThemeState:CPThemeStateHighlighted],
        isKeyWindow = [self hasThemeState:CPThemeStateKeyWindow],
        isHUD = [self window] && ([[self window] styleMask] & CPHUDBackgroundWindowMask), 
        triangleColor = nil;

    // Establish the required color based on the state/outline selection
    if (isHUD)
    {
        triangleColor = isSelected ? [CPColor blackColor] : [CPColor whiteColor];

        if (isHighlighted)
            triangleColor = [triangleColor colorWithAlphaComponent:0.5];
    }
    else
    {
        if (isSelected)
            triangleColor = isKeyWindow ? [CPColor whiteColor] : [CPColor blackColor];
        else triangleColor = [CPColor colorWithCalibratedWhite:0.45 alpha: 1.0];

        if (isHighlighted)
        {
             if (isSelected && isKeyWindow)
                triangleColor = [CPColor colorWithCalibratedWhite:0.9 alpha: 1.0];

             else if (isSelected && !isKeyWindow)
                triangleColor = [CPColor colorWithCalibratedWhite:0.2 alpha: 1.0];
             else
                triangleColor = [CPColor colorWithCalibratedWhite:0.25 alpha: 1.0];
        }
    }

    var colorCSS = [triangleColor cssString];
    
    // Convert and inject the updated SVG only when the required color has changed 
    if (_lastColorCSS !== colorCSS)
    {
        _lastColorCSS = colorCSS;
        var svgString = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M7 10L12 15L17 10H7Z" fill="' + colorCSS + '"/></svg>';
        var b64 = window.btoa(svgString);

        _arrowElement.style.backgroundImage = "url('data:image/svg+xml;charset=utf-8;base64," + b64 + "')";
    }
}

@end

// MARK: -
// MARK: ConstraintBasedLayout
@implementation CPDisclosureButton (ConstraintBasedLayout)

- (CGSize)intrinsicContentSize
{
    return [self _alignmentRectSizeForFrameSize:CGSizeMake(10.0, 10.0)];
}

@end


var CPOutlineViewIndentationPerLevelKey = @"CPOutlineViewIndentationPerLevelKey",
    CPOutlineViewOutlineTableColumnKey = @"CPOutlineViewOutlineTableColumnKey",
    CPOutlineViewDataSourceKey = @"CPOutlineViewDataSourceKey",
    CPOutlineViewDelegateKey = @"CPOutlineViewDelegateKey";

@implementation CPOutlineView (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        // The root item has weight "0", thus represents the weight solely of its descendants.
        _rootItemInfo = { isExpanded:YES, isExpandable:NO, level:-1, row:-1, children:[], weight:0 };

        _itemsForRows = [];
        _itemInfosForItems = { };
        _disclosureControlsForRows = [];

        [self setIndentationMarkerFollowsDataView:YES];
        [self setDisclosureControlPrototype:[[CPDisclosureButton alloc] initWithFrame:CGRectMake(0.0, 0.0, 10.0, 10.0)]];

        _outlineTableColumn = [aCoder decodeObjectForKey:CPOutlineViewOutlineTableColumnKey];
        _indentationPerLevel = [aCoder decodeFloatForKey:CPOutlineViewIndentationPerLevelKey];

        [super setDataSource:self];
        [super setDelegate:self];

        // The setters record which optional methods each object implements.
        var dataSource = [aCoder decodeObjectForKey:CPOutlineViewDataSourceKey];

        if (dataSource)
            [self setDataSource:dataSource];

        [self setDelegate:[aCoder decodeObjectForKey:CPOutlineViewDelegateKey]];

        [self _updateIsViewBased];

        _animatingDisclosureRows = [CPIndexSet indexSet];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    // Make sure we don't encode our internal delegate and data source.
    var internalDelegate = _delegate,
        internalDataSource = _dataSource;
    _delegate = nil;
    _dataSource = nil;
    [super encodeWithCoder:aCoder];
    _delegate = internalDelegate;
    _dataSource = internalDataSource;

    [aCoder encodeObject:_outlineTableColumn forKey:CPOutlineViewOutlineTableColumnKey];
    [aCoder encodeFloat:_indentationPerLevel forKey:CPOutlineViewIndentationPerLevelKey];

    [aCoder encodeObject:_outlineViewDataSource forKey:CPOutlineViewDataSourceKey];
    [aCoder encodeObject:_outlineViewDelegate forKey:CPOutlineViewDelegateKey];
}

@end


var colorForDisclosureTriangle = function(isSelected, isHighlighted)
{
    return isSelected
        ? (isHighlighted
            ? [CPColor colorWithCalibratedWhite:0.9 alpha: 1.0]
            : [CPColor colorWithCalibratedWhite:1.0 alpha: 1.0])
        : (isHighlighted
            ? [CPColor colorWithCalibratedWhite:0.4 alpha: 1.0]
            : [CPColor colorWithCalibratedWhite:0.5 alpha: 1.0]);
};

@implementation CPOutlineView (CPBindings)

+ (void)initialize
{
    if (self !== [CPOutlineView class])
        return;

    [self exposeBinding:@"content"];
    [self exposeBinding:@"selectionIndexPaths"];
    [self exposeBinding:@"sortDescriptors"];
}

/*!
    Returns the currently selected index paths. 
    This allows the outline view to be KVC-compliant for `selectionIndexPaths`.
*/
- (CPArray)selectionIndexPaths
{
    var indexes = [self selectedRowIndexes],
        paths = [CPMutableArray array],
        index = [indexes firstIndex];
        
    while (index !== CPNotFound)
    {
        var item = [self itemAtRow:index];
        
        // Check if the item is a CPTreeNode proxy (which it will be when bound to CPTreeController)
        if ([item respondsToSelector:@selector(indexPath)])
            [paths addObject:[item indexPath]];
            
        index = [indexes indexGreaterThanIndex:index];
    }
    
    return paths;
}

@end


@implementation CPOutlineView (CPBinder)

- (id)content { return nil; }
- (void)setContent:(id)aContent { }
- (void)setSelectionIndexPaths:(CPArray)paths { }

+ (Class)_binderClassForBinding:(CPString)aBinding
{
    if (aBinding === @"content")
        return [_CPOutlineViewContentBinder class];
        
    if (aBinding === @"selectionIndexPaths")
        return [_CPOutlineViewSelectionIndexPathsBinder class];
        
    return [super _binderClassForBinding:aBinding];
}

@end


// --- Content Binder ---

/*!
    _CPOutlineViewContentBinder acts as the CPOutlineViewDataSource when the outline view 
    is bound to a CPTreeController's arrangedObjects.
*/
@implementation _CPOutlineViewContentBinder : CPBinder
{
    CPTreeNode _rootNode;
}

- (void)setValueFor:(CPString)aBinding
{
    var destination = [_info objectForKey:CPObservedObjectKey],
        keyPath = [_info objectForKey:CPObservedKeyPathKey],
        value = [destination valueForKeyPath:keyPath];

    if (!value || ![value isKindOfClass:[CPTreeNode class]])
        _rootNode = [[CPTreeNode alloc] initWithRepresentedObject:nil];
    else
        _rootNode = value;
        
    if ([_source dataSource] !== self)
        [_source setDataSource:self];
    else
        [_source reloadData];
}

- (CPTreeNode)rootNode
{
    return _rootNode;
}

// -- CPOutlineViewDataSource implementation --

- (id)outlineView:(CPOutlineView)outlineView child:(CPInteger)index ofItem:(id)item
{
    var node = item || _rootNode;
    return [[node childNodes] objectAtIndex:index];
}

- (BOOL)outlineView:(CPOutlineView)outlineView isItemExpandable:(id)item
{
    var node = item || _rootNode;
    return ![node isLeaf];
}

- (int)outlineView:(CPOutlineView)outlineView numberOfChildrenOfItem:(id)item
{
    var node = item || _rootNode;
    return [[node childNodes] count];
}

- (id)outlineView:(CPOutlineView)outlineView objectValueForTableColumn:(CPTableColumn)tableColumn byItem:(id)item
{
    var rep = [item respondsToSelector:@selector(representedObject)] ? [item representedObject] : item;

    // Dynamically fetch the value using the column's identifier (e.g., "name")
    if (rep && [tableColumn identifier] && [tableColumn identifier] !== @"")
        return [rep valueForKey:[tableColumn identifier]];

    return rep;
}

- (void)outlineView:(CPOutlineView)outlineView setObjectValue:(id)value forTableColumn:(CPTableColumn)tableColumn byItem:(id)item
{
    var rep = [item respondsToSelector:@selector(representedObject)] ?[item representedObject] : item;
    
    // Push the inline edit back to the model using the column's identifier
    if (rep && [tableColumn identifier] && [tableColumn identifier] !== @"")
        [rep setValue:value forKey:[tableColumn identifier]];
}

- (id)content
{
    // CPTableView internals probe the binder for its flat content to draw rows. 
    if (_source && _source._itemsForRows)
        return _source._itemsForRows;
        
    return [];
}

@end

// --- Selection Index Paths Binder ---

/*!
    _CPOutlineViewSelectionIndexPathsBinder listens for selection changes on the CPOutlineView 
    and translates the selected rows into CPIndexPaths to push to the CPTreeController.
    It also intercepts changes from the CPTreeController and auto-expands the tree to highlight them.
*/
@implementation _CPOutlineViewSelectionIndexPathsBinder : CPBinder
{
    BOOL _isSyncingFromModel;
}

- (id)initWithBinding:(CPString)aBinding name:(CPString)aName to:(id)aDestination keyPath:(CPString)aKeyPath options:(CPDictionary)options from:(id)aSource
{
    self = [super initWithBinding:aBinding name:aName to:aDestination keyPath:aKeyPath options:options from:aSource];

    [[CPNotificationCenter defaultCenter]
        addObserver:self 
           selector:@selector(outlineViewSelectionDidChange:) 
               name:CPOutlineViewSelectionDidChangeNotification 
             object:aSource];

    return self;
}

+ (void)unbind:(CPString)aBinding forObject:(id)anObject
{
    if (aBinding === "selectionIndexPaths")
        [[CPNotificationCenter defaultCenter]
            removeObserver:self
                      name:CPOutlineViewSelectionDidChangeNotification
                    object:anObject];

    [super unbind:aBinding forObject:anObject];
}

- (void)setValueFor:(CPString)aBinding
{
    // 1. SUPPRESS KVO AT THE VERY TOP to avoid circular updates when expanding parents
    _isSyncingFromModel = YES;

    var destination = [_info objectForKey:CPObservedObjectKey],
        keyPath = [_info objectForKey:CPObservedKeyPathKey],
        indexPaths = [destination valueForKeyPath:keyPath] || [],
        indexes = [CPMutableIndexSet indexSet];

    // 2. Fetch the root node directly from the CPTreeController (destination)
    var rootNode = [destination respondsToSelector:@selector(arrangedObjects)] ? [destination arrangedObjects] : nil;

    if (rootNode)
    {
        for (var i = 0, count = [indexPaths count]; i < count; i++)
        {
            var item = [rootNode descendantNodeAtIndexPath:[indexPaths objectAtIndex:i]];

            if (item)
            {
                var parentsToExpand = [CPMutableArray array],
                    parent = [item parentNode];
                    
                while (parent && parent !== rootNode)
                {
                    [parentsToExpand insertObject:parent atIndex:0];
                    parent = [parent parentNode];
                }
                
                for (var j = 0; j < [parentsToExpand count]; j++)
                    [_source expandItem:parentsToExpand[j]];
                
                var row = [_source rowForItem:item];

                if (row !== CPNotFound && row >= 0)
                    [indexes addIndex:row];
            }
        }
    }
    
    // Adjust the CPOutlineView selection
    [_source selectRowIndexes:indexes byExtendingSelection:NO];

    // 3. Re-enable KVO after adjustments are done
    _isSyncingFromModel = NO;
}

- (void)outlineViewSelectionDidChange:(CPNotification)note
{
    // We only want to push the change back if we aren't currently syncing down from the model
    if (_isSyncingFromModel)
        return;

    // In CPBinder, reverseSetValueFor: takes the name of the property on _source
    // it should fetch the updated value from. Since CPOutlineView has the selectionIndexPaths method:
    [self reverseSetValueFor:@"selectionIndexPaths"];
}

@end

