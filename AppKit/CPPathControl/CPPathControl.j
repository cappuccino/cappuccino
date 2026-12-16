/*
 *  CPPathControl.j
 *  AppKit
 *
 *  Created by David Richardson on 2026-12-10.
 *  Copyright David Richardson 2026.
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


@import "CPControl.j"
@import "CPDragServer_Constants.j"
@import "CPPathControl_Constants.j"
@import "CPPathControlItem.j"
@import "CPPathComponentCell.j"
@import "CPPathCell.j"

@class CPAttributedString
@class CPColor
@class CPURL

/*!
    @ingroup appkit
    @class CPPathControl

    A control that shows a path, such as the location of a file or of an
    item in a hierarchy, as a row of components, each with an image and a
    title. A click on a component sends the action, with -clickedPathItem
    that component; the application decides what the click means. In the
    pop-up style the control shows the last component and offers the whole
    path in a menu.

    CPPathControl is a facade over its cell, a CPPathCell, as canonical
    AppKit's NSPathControl is over NSPathCell: the cell holds the path, and
    the control forwards to it. The control's items are views onto the
    cell's component cells.
*/
/*
    2026-12-10: The defaults are canonical AppKit's (macOS 27.3, by probe):
    the standard style, editable, no allowed types, no placeholder, no
    background colour, no items, no URL, no menu. The items, by probe: the
    control keeps a copy of the array it is given and the items themselves,
    and returns the same item for the same component each time; setting the
    items does not change the URL. A dragged component allows every
    operation within the application and none outside, until
    -setDraggingSourceOperationMask:forLocal: says otherwise.

    The menu of the pop-up style is the view's menu, which canonical
    AppKit's header redeclares for that style: CPView's -menu and -setMenu:
    serve.
*/
@implementation CPPathControl : CPControl
{
    CPPathCell                  _cell;
    id <CPPathControlDelegate>  _delegate;
    CPDragOperation             _localDraggingSourceOperationMask;
    CPDragOperation             _remoteDraggingSourceOperationMask;

    /* Reports the pointer's moves within the control, for the expansion */
    CPTrackingArea              _pointerTrackingArea;
}

/*!
    Returns the class of the cell that a new path control uses: CPPathCell.
*/
+ (Class)cellClass
{
    return [CPPathCell class];
}

+ (CPString)defaultThemeClass
{
    return @"path-control";
}

/*
    The measures of a component, which the cell reads from the control's
    theme: the space at its left and right, the size of its image, the
    space between image and title, the width of the separator after it, the
    separator's image, and the width a shortened component keeps. For the
    pop-up style: the control's height, the width after the last component
    that ends in the pop-up indicator, the indicator's distance from the
    right edge, its image, and how much further in the title is drawn. The
    focus ring's colour, which surrounds the whole control while it is
    first responder in the key window.
*/
+ (CPDictionary)themeAttributes
{
    return @{
            @"component-inset": CGInsetMakeZero(),
            @"image-size": CGSizeMake(16.0, 16.0),
            @"image-title-spacing": 0.0,
            @"separator-width": 0.0,
            @"separator-image": [CPNull null],
            @"minimum-component-width": 0.0,
            @"pop-up-min-size": [CPNull null],
            @"pop-up-indicator-width": 0.0,
            @"pop-up-indicator-margin": 0.0,
            @"pop-up-indicator-image": [CPNull null],
            @"pop-up-title-offset": 0.0,
            @"focus-ring-color": [CPNull null]
        };
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        [self _initPathControlDefaults];

        var cell = [[[[self class] cellClass] alloc] init];

        [cell setEditable:YES];
        [self setCell:cell];
    }

    return self;
}

- (void)_initPathControlDefaults
{
    _delegate = nil;
    _localDraggingSourceOperationMask = CPDragOperationEvery;
    _remoteDraggingSourceOperationMask = CPDragOperationNone;
}

// MARK: - Cell

/*!
    Returns the cell of the control.
*/
- (CPPathCell)cell
{
    return _cell;
}

/*!
    Sets the cell of the control. The cell takes the control's target,
    action, enabled state and control size.
*/
- (void)setCell:(CPPathCell)aCell
{
    if (_cell === aCell)
        return;

    if (_cell)
        [self _removeCellDrawingElementsForCell:_cell];

    _cell = aCell;

    [_cell setControlView:self];
    [_cell setTarget:[self target]];
    [_cell setAction:[self action]];
    [_cell setEnabled:[self isEnabled]];
    [self _setCellControlSize:[self controlSize]];

    [self setNeedsLayout];
}

/*
    The cell tells the control that it changed: the control draws it again.
*/
- (void)updateCell:(CPCell)aCell
{
    [self setNeedsLayout];
    [self setNeedsDisplay:YES];
}

/*
    The control draws its cell when it lays out, as CPCell's drawing model
    asks: the cell keeps its drawing elements in the control.
*/
- (void)layoutSubviews
{
    [_cell drawWithFrame:[self bounds] inView:self];
}

/*
    A press is tracked by the cell, which sends the action on the release.
*/
- (void)mouseDown:(CPEvent)anEvent
{
    if (![self isEnabled])
        return;

    [_cell trackMouse:anEvent inRect:[self bounds] ofView:self untilMouseUp:[[_cell class] prefersTrackingUntilMouseUp]];
}

/*
    The cell's tracking ended; it tracks until the release, so the control
    has nothing left to track.
*/
- (void)_cell:(CPCell)aCell didStopTrackingWithResult:(BOOL)aResult mouseIsUp:(BOOL)mouseIsUp
{
}

// MARK: - Pointer

/*
    2026-12-16: The cell expands the shortened component under the pointer.
    CPControl's tracking area reports the pointer entering and leaving the
    control; one more, over the visible control, reports its moves within.
    Apple's header says the control calls the cell from tracking areas; one
    area that reports moves serves as one per component would, and follows a
    change of layout without being rebuilt. Both are active in the key
    window; canonical AppKit's choice is not documented.
*/
- (void)updateTrackingAreas
{
    if (_pointerTrackingArea)
        [self removeTrackingArea:_pointerTrackingArea];

    _pointerTrackingArea = [[CPTrackingArea alloc] initWithRect:CGRectMakeZero()
                                                        options:CPTrackingMouseMoved | CPTrackingActiveInKeyWindow | CPTrackingInVisibleRect
                                                          owner:self
                                                       userInfo:nil];
    [self addTrackingArea:_pointerTrackingArea];

    [super updateTrackingAreas];
}

- (void)mouseEntered:(CPEvent)anEvent
{
    [super mouseEntered:anEvent];
    [_cell mouseEntered:anEvent withFrame:[self bounds] inView:self];
}

- (void)mouseMoved:(CPEvent)anEvent
{
    [_cell mouseEntered:anEvent withFrame:[self bounds] inView:self];
}

/*
    As CPControl does, a report of the pointer leaving that comes while it is
    still within the bounds is ignored: subviews send such reports too.
*/
- (void)mouseExited:(CPEvent)anEvent
{
    [super mouseExited:anEvent];

    if (!CGRectContainsPoint([self bounds], [self convertPoint:[anEvent locationInWindow] fromView:nil]))
        [_cell mouseExited:anEvent withFrame:[self bounds] inView:self];
}

// MARK: - Keyboard

/*
    2026-12-16: The keyboard, after canonical AppKit (macOS 27.3, by hand
    probe, with keyboard navigation on):
    - The control takes focus, in either style; the focus ring surrounds the
      whole control, not one component.
    - In the standard style, Space sends the action with no clicked item.
      The arrow keys do not move between components, and Return does
      nothing.
    - In the pop-up style, Space opens the menu, which the keyboard then
      operates; a choice sends the action with the chosen component as the
      clicked item. The arrow keys and Escape do nothing while the menu is
      closed.
    Canonical AppKit lets the control take focus only while keyboard
    navigation is on, a system setting a browser does not expose; the
    control takes focus whenever it is enabled, as CPSwitch does.
*/

/*!
    Returns YES if the control is enabled and its cell does not refuse
    first responder status.
*/
- (BOOL)acceptsFirstResponder
{
    return [self isEnabled] && [_cell acceptsFirstResponder];
}

- (void)keyDown:(CPEvent)anEvent
{
    if ([anEvent charactersIgnoringModifiers] !== CPSpaceFunctionKey || ![self isEnabled])
    {
        [super keyDown:anEvent];
        return;
    }

    if ([_cell pathStyle] === CPPathStylePopUp)
        [_cell _popUpMenuWithFrame:[self bounds] inView:self];
    else
        [self sendAction:[self action] to:[self target]];
}

/*!
    Resizes the control to show every component at its natural width, with
    the height of the theme for the control size.
*/
- (void)sizeToFit
{
    var size = [_cell cellSize];

    [self setFrameSize:CGSizeMake(size.width, size.height > 0.0 ? size.height : CGRectGetHeight([self frame]))];
}

// MARK: - Attributes that the cell shares

- (void)setTarget:(id)aTarget
{
    [super setTarget:aTarget];
    [_cell setTarget:aTarget];
}

- (void)setAction:(SEL)anAction
{
    [super setAction:anAction];
    [_cell setAction:anAction];
}

- (int)sendActionOn:(int)aMask
{
    [_cell sendActionOn:aMask];

    return [super sendActionOn:aMask];
}

- (void)setEnabled:(BOOL)isEnabled
{
    [super setEnabled:isEnabled];
    [_cell setEnabled:isEnabled];
}

- (void)setControlSize:(CPControlSize)aControlSize
{
    [super setControlSize:aControlSize];
    [self _setCellControlSize:aControlSize];
}

/*
    Gives the cell the control size. CPControl's initializer passes a theme
    state where a control size belongs; the cell takes CPRegularControlSize
    for it, as CPSegmentedControl's cell does.
*/
- (void)_setCellControlSize:(CPControlSize)aControlSize
{
    [_cell setControlSize:(typeof aControlSize === "number") ? aControlSize : CPRegularControlSize];
}

/*!
    Returns the path: a URL, a string, or nil.
*/
- (id)objectValue
{
    return [_cell objectValue];
}

/*!
    Sets the path from a URL or a string, or clears it for nil.
    @throws CPInvalidArgumentException for any other value
*/
- (void)setObjectValue:(id)anObject
{
    [_cell setObjectValue:anObject];
}

// MARK: - Path

/*!
    Returns the URL of the path, or nil.
*/
- (CPURL)URL
{
    return [_cell URL];
}

/*!
    Sets the path to the components of aURL, replacing the items with one
    for each component.
*/
- (void)setURL:(CPURL)aURL
{
    [_cell setURL:aURL];
}

/*!
    Returns the items the control shows, one for each component of the
    path. The array is a copy; the items in it are the control's own, and a
    change to one shows in the control.
*/
- (CPArray)pathItems
{
    return [_cell pathComponentCells].map(function(aCell)
    {
        return [CPPathControlItem _itemForPathComponentCell:aCell];
    });
}

/*!
    Sets the items the control shows. The control keeps a copy of the array
    and the items themselves. It does not change the URL.
*/
- (void)setPathItems:(CPArray)someItems
{
    [_cell setPathComponentCells:(someItems || []).map(function(anItem)
    {
        return [anItem _pathComponentCell];
    })];
}

/*!
    Returns the item that was clicked, or nil. It is valid while the action
    or the double action is sent.
*/
- (CPPathControlItem)clickedPathItem
{
    var cell = [_cell clickedPathComponentCell];

    return cell ? [CPPathControlItem _itemForPathComponentCell:cell] : nil;
}

// MARK: - Style and behaviour

/*!
    Returns how the control shows its path. The default is
    CPPathStyleStandard.
*/
- (CPPathStyle)pathStyle
{
    return [_cell pathStyle];
}

- (void)setPathStyle:(CPPathStyle)aStyle
{
    [_cell setPathStyle:aStyle];
}

/*!
    Returns YES if a drop, or a choice in the pop-up style's menu, can
    change the path. The default is YES.
*/
- (BOOL)isEditable
{
    return [_cell isEditable];
}

- (void)setEditable:(BOOL)shouldBeEditable
{
    [_cell setEditable:shouldBeEditable];
}

/*!
    Returns the file types that may be dropped while the control is
    editable, or nil for every type.
*/
- (CPArray)allowedTypes
{
    return [_cell allowedTypes];
}

- (void)setAllowedTypes:(CPArray)someTypes
{
    [_cell setAllowedTypes:someTypes];
}

/*!
    Returns the action sent when a component is double-clicked.
*/
- (SEL)doubleAction
{
    return [_cell doubleAction];
}

- (void)setDoubleAction:(SEL)anAction
{
    [_cell setDoubleAction:anAction];
}

/*!
    Returns the delegate of the control.
*/
- (id <CPPathControlDelegate>)delegate
{
    return _delegate;
}

- (void)setDelegate:(id <CPPathControlDelegate>)aDelegate
{
    _delegate = aDelegate;
}

/*
    The cell tells the control before it shows the pop-up style's menu or
    the open panel of "Choose…", and the control tells its delegate. The
    cell's own delegate is told by the cell, and stays the application's to
    set.
*/
- (void)_pathCell:(CPPathCell)aCell willPopUpMenu:(CPMenu)aMenu
{
    if ([_delegate respondsToSelector:@selector(pathControl:willPopUpMenu:)])
        [_delegate pathControl:self willPopUpMenu:aMenu];
}

- (void)_pathCell:(CPPathCell)aCell willDisplayOpenPanel:(CPOpenPanel)anOpenPanel
{
    if ([_delegate respondsToSelector:@selector(pathControl:willDisplayOpenPanel:)])
        [_delegate pathControl:self willDisplayOpenPanel:anOpenPanel];
}

/*!
    Sets which drag operations a component dragged out of the control
    allows, within the application (isLocal YES) or outside it. Canonical
    AppKit allows every operation within the application and none outside.
*/
- (void)setDraggingSourceOperationMask:(CPDragOperation)aMask forLocal:(BOOL)isLocal
{
    if (isLocal)
        _localDraggingSourceOperationMask = aMask;
    else
        _remoteDraggingSourceOperationMask = aMask;
}

/*!
    Returns the drag operations a component dragged out of the control
    allows, within the application or outside it.
*/
- (CPDragOperation)draggingSourceOperationMaskForLocal:(BOOL)isLocal
{
    return isLocal ? _localDraggingSourceOperationMask : _remoteDraggingSourceOperationMask;
}

// MARK: - Appearance

/*!
    Returns the colour drawn behind the path, or nil for none.
*/
- (CPColor)backgroundColor
{
    return [_cell backgroundColor];
}

- (void)setBackgroundColor:(CPColor)aColor
{
    [_cell setBackgroundColor:aColor];
}

/*!
    Returns the text shown while the path has no components.
*/
- (CPString)placeholderString
{
    return [_cell placeholderString];
}

- (void)setPlaceholderString:(CPString)aString
{
    [_cell setPlaceholderString:aString];
}

/*!
    Returns the attributed text shown while the path has no components.
*/
- (CPAttributedString)placeholderAttributedString
{
    return [_cell placeholderAttributedString];
}

- (void)setPlaceholderAttributedString:(CPAttributedString)anAttributedString
{
    [_cell setPlaceholderAttributedString:anAttributedString];
}

@end

/*
    Canonical AppKit deprecated these in 10.14 in favour of the items; they
    are kept for compatibility.
*/
@implementation CPPathControl (CPDeprecated)

/*!
    Returns the component cell that was clicked, or nil. Deprecated: use
    -clickedPathItem.
*/
- (CPPathComponentCell)clickedPathComponentCell
{
    return [_cell clickedPathComponentCell];
}

/*!
    Returns the component cells. Deprecated: use -pathItems.
*/
- (CPArray)pathComponentCells
{
    return [_cell pathComponentCells];
}

/*!
    Sets the component cells. Deprecated: use -setPathItems:.
*/
- (void)setPathComponentCells:(CPArray)someCells
{
    [_cell setPathComponentCells:someCells];
}

@end

var CPPathControlCellKey                    = @"CPPathControlCellKey",
    CPPathControlDelegateKey                = @"CPPathControlDelegateKey",
    CPPathControlLocalDragMaskKey           = @"CPPathControlLocalDraggingSourceOperationMaskKey",
    CPPathControlRemoteDragMaskKey          = @"CPPathControlRemoteDraggingSourceOperationMaskKey";

@implementation CPPathControl (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        [self _initPathControlDefaults];

        _delegate = [aCoder decodeObjectForKey:CPPathControlDelegateKey];

        if ([aCoder containsValueForKey:CPPathControlLocalDragMaskKey])
            _localDraggingSourceOperationMask = [aCoder decodeIntForKey:CPPathControlLocalDragMaskKey];

        if ([aCoder containsValueForKey:CPPathControlRemoteDragMaskKey])
            _remoteDraggingSourceOperationMask = [aCoder decodeIntForKey:CPPathControlRemoteDragMaskKey];

        [self setCell:[aCoder decodeObjectForKey:CPPathControlCellKey] || [[[[self class] cellClass] alloc] init]];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_cell forKey:CPPathControlCellKey];

    if (_delegate)
        [aCoder encodeConditionalObject:_delegate forKey:CPPathControlDelegateKey];

    [aCoder encodeInt:_localDraggingSourceOperationMask forKey:CPPathControlLocalDragMaskKey];
    [aCoder encodeInt:_remoteDraggingSourceOperationMask forKey:CPPathControlRemoteDragMaskKey];
}

@end
