/*
 *  CPSliderCell+Geometry.j
 *  AppKit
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

@import "CPSliderCellCore.j"

/*
    Where the parts of a slider lie in its control view. The flipped
    argument says whether the view's y axis points down; a Cappuccino view's
    always does.
*/
@implementation CPSliderCell (Geometry)

/*!
    Returns the rectangle within which the knob moves, in the control view,
    as the cell last tracked or drew. It is empty before either.
*/
- (CGRect)trackRect
{
    return CGRectMakeZero();
}

/*!
    Returns the rectangle of the knob at the current value.
*/
- (CGRect)knobRectFlipped:(BOOL)isFlipped
{
    return CGRectMakeZero();
}

/*!
    Returns the rectangle of the bar.
*/
- (CGRect)barRectFlipped:(BOOL)isFlipped
{
    return CGRectMakeZero();
}

@end
