/*
 *  CPCell+Attributes.j
 *  AppKit
 *
 *  Created by David Richardson on 2026-12-08.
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

@import "CPCellCore.j"

@class CPImage

@implementation CPCell (Attributes)

// MARK: - Cell attributes

/*!
    Returns the value of a cell attribute. CPCell answers CPCellDisabled,
    CPCellState, CPCellEditable, CPCellHighlighted, CPCellIsBordered and
    CPCellAllowsMixedState; it returns 0 for the other attributes, which
    belong to button cells.
*/
- (CPInteger)cellAttribute:(CPCellAttribute)anAttribute
{
    switch (anAttribute)
    {
        case CPCellDisabled:
            return _isEnabled ? 0 : 1;

        case CPCellState:
            return _state;

        case CPCellEditable:
            return _isEditable ? 1 : 0;

        case CPCellHighlighted:
            return _isHighlighted ? 1 : 0;

        case CPCellIsBordered:
            return _isBordered ? 1 : 0;

        case CPCellAllowsMixedState:
            return _allowsMixedState ? 1 : 0;
    }

    /*
        2026-12-08: Apple documents the other attributes for NSButton and
        NSButtonCell. A button cell overrides this method to answer them.
    */
    return 0;
}

/*!
    Sets the value of a cell attribute. CPCell sets CPCellDisabled,
    CPCellState, CPCellEditable, CPCellHighlighted, CPCellIsBordered and
    CPCellAllowsMixedState; it ignores the other attributes, which belong to
    button cells.
*/
- (void)setCellAttribute:(CPCellAttribute)anAttribute to:(CPInteger)aValue
{
    switch (anAttribute)
    {
        case CPCellDisabled:
            [self setEnabled:!aValue];
            break;

        case CPCellState:
            [self setState:aValue];
            break;

        case CPCellEditable:
            [self setEditable:!!aValue];
            break;

        case CPCellHighlighted:
            [self setHighlighted:!!aValue];
            break;

        case CPCellIsBordered:
            [self setBordered:!!aValue];
            break;

        case CPCellAllowsMixedState:
            [self setAllowsMixedState:!!aValue];
            break;
    }
}

// MARK: - Enabled, editable, selectable, scrollable

/*!
    Returns YES if the cell is enabled. A disabled cell cannot be
    highlighted, does not track the pointer and cannot be edited. Its state
    and other attributes can still be set.
*/
- (BOOL)isEnabled
{
    return _isEnabled;
}

/*!
    Sets whether the cell is enabled.
*/
- (void)setEnabled:(BOOL)shouldBeEnabled
{
    _isEnabled = !!shouldBeEnabled;
}

/*!
    Returns YES if the text of the cell can be edited.
*/
- (BOOL)isEditable
{
    return _isEditable;
}

/*!
    Sets whether the text of the cell can be edited. An editable cell is
    also selectable. When the cell stops being editable, it gets back the
    selectable setting that it had before it became editable.
*/
- (void)setEditable:(BOOL)shouldBeEditable
{
    shouldBeEditable = !!shouldBeEditable;

    if (shouldBeEditable === _isEditable)
        return;

    if (shouldBeEditable)
    {
        _wasSelectableBeforeEditable = _isSelectable;
        _isSelectable = YES;
    }
    else
        _isSelectable = _wasSelectableBeforeEditable;

    _isEditable = shouldBeEditable;
}

/*!
    Returns YES if the text of the cell can be selected.
*/
- (BOOL)isSelectable
{
    return _isSelectable;
}

/*!
    Sets whether the text of the cell can be selected. A cell that is not
    selectable is not editable either.
*/
- (void)setSelectable:(BOOL)shouldBeSelectable
{
    _isSelectable = !!shouldBeSelectable;

    if (!_isSelectable)
        _isEditable = NO;
}

/*!
    Returns YES if text that does not fit scrolls past the bounds of the
    cell.
*/
- (BOOL)isScrollable
{
    return _isScrollable;
}

/*!
    Sets whether text that does not fit scrolls past the bounds of the
    cell. A scrollable cell does not wrap its text.
*/
- (void)setScrollable:(BOOL)shouldBeScrollable
{
    _isScrollable = !!shouldBeScrollable;

    /*
        2026-12-08: Apple documents that a cell that wraps is not
        scrollable, so a scrollable cell stops wrapping. NO keeps the line
        break mode, as GNUstep does: Apple says a cell that is not
        scrollable wraps, but a forced wrap would remove a truncating mode
        that the cell was given.
    */
    if (_isScrollable)
        [self setWraps:NO];
}

// MARK: - Border and appearance

/*!
    Returns YES if the cell draws a plain border.
*/
- (BOOL)isBordered
{
    return _isBordered;
}

/*!
    Sets whether the cell draws a plain border. A cell has a plain border
    or a bezel, not both: a border removes the bezel.
*/
/*
    2026-12-17: Only a border that is turned on removes the bezel, as in
    canonical AppKit's NSCell. Problem: turning the border off also turned
    the bezel off, so a cell set up as bezeled, then told it has no border,
    lost its bezel. Cause: the bezel was cleared whatever the new value.
*/
- (void)setBordered:(BOOL)shouldBeBordered
{
    _isBordered = !!shouldBeBordered;

    if (_isBordered)
        _isBezeled = NO;
}

/*!
    Returns YES if the cell draws a bezel.
*/
- (BOOL)isBezeled
{
    return _isBezeled;
}

/*!
    Sets whether the cell draws a bezel. A cell has a plain border or a
    bezel, not both: a bezel removes the plain border.
*/
/*
    2026-12-17: Only a bezel that is turned on removes the border, as in
    canonical AppKit's NSCell. Problem: turning the bezel off also turned
    the border off, so a cell set up as bordered, then told it has no
    bezel, as nib2cib does for a bordered field, lost its border. Cause:
    the border was cleared whatever the new value.
*/
- (void)setBezeled:(BOOL)shouldBeBezeled
{
    _isBezeled = !!shouldBeBezeled;

    if (_isBezeled)
        _isBordered = NO;
}

/*!
    Returns YES if the cell is completely opaque. CPCell returns NO.
*/
- (BOOL)isOpaque
{
    return NO;
}

/*!
    Returns YES if the cell draws with a highlighted appearance.
*/
- (BOOL)isHighlighted
{
    return _isHighlighted;
}

/*!
    Sets whether the cell draws with a highlighted appearance. CPCell draws
    no highlight; subclasses do.
*/
- (void)setHighlighted:(BOOL)shouldBeHighlighted
{
    _isHighlighted = !!shouldBeHighlighted;
}

/*!
    Returns YES if the cell handles undo of its edits itself.
*/
- (BOOL)allowsUndo
{
    return _allowsUndo;
}

/*!
    Sets whether the cell handles undo of its edits itself. Subclasses set
    this to state their preference.
*/
- (void)setAllowsUndo:(BOOL)shouldAllowUndo
{
    _allowsUndo = !!shouldAllowUndo;
}

// MARK: - Title and image

/*!
    Returns the title of the cell: its string value.
*/
- (CPString)title
{
    return [self stringValue];
}

/*!
    Sets the title of the cell: its string value.
*/
- (void)setTitle:(CPString)aTitle
{
    [self setStringValue:aTitle];
}

/*!
    Returns the image of the cell, or nil if the cell is not an image cell.
*/
- (CPImage)image
{
    return _type === CPImageCellType ? _image : nil;
}

/*!
    Sets the image of the cell. An image that is not nil makes the cell an
    image cell.
*/
- (void)setImage:(CPImage)anImage
{
    if (anImage)
        _type = CPImageCellType;

    _image = anImage;
}

// MARK: - Size and background

/*!
    Returns the control size of the cell.
*/
- (CPControlSize)controlSize
{
    return _controlSize;
}

/*!
    Sets the control size of the cell. This does not change the font.
*/
- (void)setControlSize:(CPControlSize)aSize
{
    _controlSize = aSize;
}

/*!
    Returns the style of the surface on which the cell is drawn.
*/
- (CPBackgroundStyle)backgroundStyle
{
    return _backgroundStyle;
}

/*!
    Sets the style of the surface on which the cell is drawn. A control
    usually sets it before it draws the cell.
*/
- (void)setBackgroundStyle:(CPBackgroundStyle)aStyle
{
    _backgroundStyle = aStyle;
}

/*!
    Returns the style of the surface on which the interior of the cell is
    drawn. CPCell returns -backgroundStyle; a cell that draws a bezel
    overrides this.
*/
- (CPBackgroundStyle)interiorBackgroundStyle
{
    return [self backgroundStyle];
}

// MARK: - Key equivalent and identifier

/*!
    Returns the key equivalent of the cell. CPCell returns an empty string.
*/
- (CPString)keyEquivalent
{
    return @"";
}

/*!
    Returns the identifier of the cell.
*/
- (CPString)identifier
{
    return _identifier;
}

/*!
    Sets the identifier of the cell.
*/
- (void)setIdentifier:(CPString)anIdentifier
{
    _identifier = anIdentifier;
}

@end
