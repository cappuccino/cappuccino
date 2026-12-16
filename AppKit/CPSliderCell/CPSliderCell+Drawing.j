/*
 *  CPSliderCell+Drawing.j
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
    Drawing: the bar, the knob and the tick marks. A subclass overrides
    these methods to draw a part differently.
*/
@implementation CPSliderCell (Drawing)

/*!
    Draws the knob in aRect of the control view.
*/
- (void)drawKnob:(CGRect)aRect
{
}

/*!
    Draws the knob at the current value.
*/
- (void)drawKnob
{
}

/*!
    Draws the bar in aRect of the control view.
*/
- (void)drawBarInside:(CGRect)aRect flipped:(BOOL)isFlipped
{
}

/*!
    Draws the tick marks.
*/
- (void)drawTickMarks
{
}

@end
