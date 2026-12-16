/*
 *  NSPathControl.j
 *  nib2cib
 *
 *  Created by David Richardson on 2026-12-16.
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

@import <AppKit/CPPathControl.j>

@import "NSCell.j"
@import "NSControl.j"

/*
    2026-12-16: Interface Builder archives the path control's settings in its
    NSPathCell (read from a xib compiled with ibtool): "NSPathStyle" (absent
    for the standard style), "NSAllowedTypes", "NSPlaceholderString",
    "NSBackgroundColor" when one is set, the path as an NSURL in
    "NSContents", and editability in the cell's flags. It also archives a
    component cell for each element of the path, in "NSPathComponentCells";
    the converted control makes its own from the URL, as setting a URL does,
    so they are not decoded. The cell's delegate is the control itself, and
    the control's drag types are those the control registers itself.
*/
@implementation CPPathControl (CPCoding)

/*
    CPPathControl is a facade over a CPPathCell. The converted control gets
    the defaults that -initWithFrame: gives and a new cell, set up through the
    control's methods from what NSPathCell holds.
*/
- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super NS_initWithCoder:aCoder];

    if (self)
    {
        [self _initPathControlDefaults];

        var cell = [[[[self class] cellClass] alloc] init];

        [cell setEditable:YES];
        [self setCell:cell];
    }

    return self;
}

- (void)NS_initWithCell:(NSCell)cell
{
    [self setPathStyle:[cell pathStyle]];

    /* The path, the font and the alignment, as for any control */
    [super NS_initWithCell:cell];

    [self setEditable:[cell isEditable]];
    [self setAllowedTypes:[cell allowedTypes]];
    [self setBackgroundColor:[cell backgroundColor]];

    var placeholder = [cell placeholder];

    if ([placeholder isKindOfClass:[CPAttributedString class]])
        [self setPlaceholderAttributedString:placeholder];
    else
        [self setPlaceholderString:placeholder];

    [self setEnabled:[cell isEnabled]];
}

@end

@implementation NSPathControl : CPPathControl
{
}

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [self NS_initWithCoder:aCoder];

    if (self)
        [self NS_initWithCell:[aCoder decodeObjectForKey:@"NSCell"]];

    return self;
}

- (Class)classForKeyedArchiver
{
    return [CPPathControl class];
}

@end

@implementation NSPathCell : NSActionCell
{
    CPPathStyle _pathStyle          @accessors(readonly, getter=pathStyle);
    CPArray     _allowedTypes       @accessors(readonly, getter=allowedTypes);
    id          _placeholder        @accessors(readonly, getter=placeholder);
    CPColor     _backgroundColor    @accessors(readonly, getter=backgroundColor);
}

- (id)initWithCoder:(CPCoder)aCoder
{
    if (self = [super initWithCoder:aCoder])
    {
        _pathStyle = [aCoder decodeIntForKey:@"NSPathStyle"];
        _allowedTypes = [aCoder decodeObjectForKey:@"NSAllowedTypes"];
        _placeholder = [aCoder decodeObjectForKey:@"NSPlaceholderString"];
        _backgroundColor = [aCoder decodeObjectForKey:@"NSBackgroundColor"];
    }

    return self;
}

@end
