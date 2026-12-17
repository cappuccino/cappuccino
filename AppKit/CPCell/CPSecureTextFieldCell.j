/*
 *  CPSecureTextFieldCell.j
 *  AppKit
 *
 *  Created by David Richardson on 2026-12-17.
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

@import "CPTextFieldCell.j"

/*
    The character drawn in place of each character of the text.

    2026-12-17: CPSecureTextField draws U+2022 BULLET; the cell draws the
    same, so that a secure field looks the same when it moves to the cell.
*/
var CPSecureTextFieldCellBullet = "•";

/*!
    @ingroup appkit
    @class CPSecureTextFieldCell

    A text field cell that hides its text, as canonical AppKit's
    NSSecureTextFieldCell does: it draws a bullet for each character, or
    no characters at all, while its value stays the text itself.
*/
/*
    2026-12-17: The cell draws and measures the bullets in place of the
    text, so its size follows the bullets that it shows. The placeholder
    shows while the cell is empty, as in any text field cell. Canonical
    AppKit also gives the cell a secure field editor; the field editor
    comes when editing moves onto the cell.
*/
@implementation CPSecureTextFieldCell : CPTextFieldCell
{
    BOOL    _echosBullets;
}

/*
    Sets the values that each initializer shares.
*/
- (void)_initCellDefaults
{
    [super _initCellDefaults];

    _echosBullets = YES;
}

/*!
    Returns YES if the cell draws a bullet for each character of its text,
    and NO if it draws no characters. The default is YES.
*/
- (BOOL)echosBullets
{
    return _echosBullets;
}

- (void)setEchosBullets:(BOOL)flag
{
    _echosBullets = !!flag;
    [self _updateControlView];
}

/*
    The title is the placeholder while the cell is empty, and otherwise a
    bullet for each character of the text, or nothing.
*/
- (CPString)_titleString
{
    if ([self _showsPlaceholder])
        return [super _titleString];

    if (!_echosBullets)
        return @"";

    var length = ([self stringValue] || @"").length;

    return Array(length + 1).join(CPSecureTextFieldCellBullet);
}

@end

var CPSecureTextFieldCellEchosBulletsKey = @"CPSecureTextFieldCellEchosBulletsKey";

@implementation CPSecureTextFieldCell (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
        _echosBullets = [aCoder containsValueForKey:CPSecureTextFieldCellEchosBulletsKey] ? [aCoder decodeBoolForKey:CPSecureTextFieldCellEchosBulletsKey] : YES;

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeBool:_echosBullets forKey:CPSecureTextFieldCellEchosBulletsKey];
}

@end
