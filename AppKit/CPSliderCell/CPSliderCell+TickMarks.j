/*
 *  CPSliderCell+TickMarks.j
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
    Tick marks: marks spaced evenly along the bar, from the smallest value to
    the largest. A slider can be limited to the values of its tick marks.
*/
@implementation CPSliderCell (TickMarks)

/*!
    Sets the number of tick marks, 0 for none.
*/
- (void)setNumberOfTickMarks:(CPInteger)aCount
{
}

/*!
    Returns the number of tick marks.
*/
- (CPInteger)numberOfTickMarks
{
    return 0;
}

/*!
    Sets the side of the bar on which the tick marks are drawn.
*/
- (void)setTickMarkPosition:(CPTickMarkPosition)aPosition
{
}

/*!
    Returns the side of the bar on which the tick marks are drawn.
*/
- (CPTickMarkPosition)tickMarkPosition
{
    return CPTickMarkPositionBelow;
}

/*!
    Sets whether the value is limited to the values of the tick marks.
*/
- (void)setAllowsTickMarkValuesOnly:(BOOL)shouldAllow
{
}

/*!
    Returns YES if the value is limited to the values of the tick marks.
*/
- (BOOL)allowsTickMarkValuesOnly
{
    return NO;
}

/*!
    Returns the value of the tick mark at anIndex.
    @throws CPRangeException if anIndex is not the index of a tick mark
*/
- (double)tickMarkValueAtIndex:(CPInteger)anIndex
{
    return 0.0;
}

/*!
    Returns the rectangle of the tick mark at anIndex, in the control view.
    @throws CPRangeException if anIndex is not the index of a tick mark
*/
- (CGRect)rectOfTickMarkAtIndex:(CPInteger)anIndex
{
    return CGRectMakeZero();
}

/*!
    Returns the index of the tick mark at aPoint, in the control view, or
    CPNotFound if no tick mark is there.
*/
- (CPInteger)indexOfTickMarkAtPoint:(CGPoint)aPoint
{
    return CPNotFound;
}

/*!
    Returns the value of the tick mark closest to aValue, or aValue itself
    if there are no tick marks.
*/
- (double)closestTickMarkValueToValue:(double)aValue
{
    return aValue;
}

@end
