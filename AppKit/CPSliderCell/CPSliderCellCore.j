/*
 *  CPSliderCellCore.j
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

@import "CPActionCell.j"
@import "CPSlider_Constants.j"

/*!
    @ingroup appkit
    @class CPSliderCell

    The cell of a slider. It holds the range of values, the shape of the
    slider and its tick marks, tracks the pointer on the knob and the bar,
    and draws the bar, the knob and the tick marks into the control view.
    CPSlider is a facade over it: the control's slider methods forward to
    the cell.
*/
/*
    2026-12-16: The defaults that Apple leaves undocumented are those of
    canonical AppKit (macOS 27.3, by probe):
    - -init makes a null cell with the range 0 to 1 and the value 0. It is
      continuous: it sends its action on the press, while dragging and on
      the release. -initTextCell: gives the range 0 to 0 and a cell that is
      not continuous.
    - The alt increment is 0; there are no tick marks, they would go below
      the bar, and any value is allowed.
    - The knob is 20 points thick at the regular size.
    - A cell decides whether it is vertical from its control view's shape,
      before it is drawn: a view taller than it is wide is vertical.
*/
@implementation CPSliderCell : CPActionCell
{
}

/*!
    Returns YES: a slider tracks the pointer until the release, wherever the
    pointer goes.
*/
+ (BOOL)prefersTrackingUntilMouseUp
{
    return YES;
}

// MARK: - Value range

/*!
    Sets the smallest value the slider can show.
*/
- (void)setMinValue:(double)aValue
{
}

/*!
    Returns the smallest value the slider can show.
*/
- (double)minValue
{
    return 0.0;
}

/*!
    Sets the largest value the slider can show.
*/
- (void)setMaxValue:(double)aValue
{
}

/*!
    Returns the largest value the slider can show.
*/
- (double)maxValue
{
    return 1.0;
}

/*!
    Sets the amount by which the value changes when the user drags the knob
    with the Option key down.
*/
- (void)setAltIncrementValue:(double)aValue
{
}

/*!
    Returns the amount by which the value changes when the user drags the
    knob with the Option key down, or 0 if the Option key has no effect.
*/
- (double)altIncrementValue
{
    return 0.0;
}

// MARK: - Shape

/*!
    Sets whether the slider is linear or circular.
*/
- (void)setSliderType:(CPSliderType)aType
{
}

/*!
    Returns whether the slider is linear or circular.
*/
- (CPSliderType)sliderType
{
    return CPSliderTypeLinear;
}

/*!
    Sets whether a linear slider is vertical.
*/
- (void)setVertical:(BOOL)isVertical
{
}

/*!
    Returns YES if a linear slider is vertical.
*/
- (BOOL)isVertical
{
    return NO;
}

/*!
    Returns the thickness of the knob along the bar.
*/
- (float)knobThickness
{
    return 20.0;
}

@end
