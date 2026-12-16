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

@import <Foundation/CPException.j>

@import "CPSliderCellCore.j"

/*
    Raises CPRangeException for an index that is not that of a tick mark, in
    the form of canonical AppKit's message (macOS 27.3).
*/
function _CPSliderCellRaiseTickMarkRange(aCell, aSelectorName, anIndex)
{
    [CPException raise:CPRangeException
                reason:@"*** -[" + class_getName([aCell class]) + @" " + aSelectorName + @"]: tick mark index " + anIndex + @" is beyond the 0-based range of tick marks (count " + MAX(0, [aCell numberOfTickMarks]) + @")"];
}

/*
    Tick marks: marks spaced evenly along the bar, from the smallest value to
    the largest. A slider can be limited to the values of its tick marks.

    2026-12-16: By probe (macOS 27.3): one tick mark stands at the middle of
    the range. The closest tick mark to a value halfway between two is the
    lower one, and a value outside the range goes to the nearer end. The
    count is kept as set, a negative one included, and counts as none.

    A circular slider's tick marks go evenly round the dial, the first at
    the smallest value; the largest value is the smallest again, so it has
    no mark of its own, and a value goes to the closest mark round the dial.
    Inferred from the dial, as the probe measured linear sliders only.
*/
@implementation CPSliderCell (TickMarks)

/*!
    Sets the number of tick marks, 0 for none.
*/
- (void)setNumberOfTickMarks:(CPInteger)aCount
{
    _numberOfTickMarks = aCount;

    if (_allowsTickMarkValuesOnly)
        [self setObjectValue:[self doubleValue]];
}

/*!
    Returns the number of tick marks.
*/
- (CPInteger)numberOfTickMarks
{
    return _numberOfTickMarks;
}

/*!
    Sets the side of the bar on which the tick marks are drawn.
*/
- (void)setTickMarkPosition:(CPTickMarkPosition)aPosition
{
    _tickMarkPosition = aPosition;
}

/*!
    Returns the side of the bar on which the tick marks are drawn.
*/
- (CPTickMarkPosition)tickMarkPosition
{
    return _tickMarkPosition;
}

/*!
    Sets whether the value is limited to the values of the tick marks.
*/
- (void)setAllowsTickMarkValuesOnly:(BOOL)shouldAllow
{
    _allowsTickMarkValuesOnly = !!shouldAllow;

    if (_allowsTickMarkValuesOnly)
        [self setObjectValue:[self doubleValue]];
}

/*!
    Returns YES if the value is limited to the values of the tick marks.
*/
- (BOOL)allowsTickMarkValuesOnly
{
    return _allowsTickMarkValuesOnly;
}

/*!
    Returns the value of the tick mark at anIndex.
    @throws CPRangeException if anIndex is not the index of a tick mark
*/
- (double)tickMarkValueAtIndex:(CPInteger)anIndex
{
    var count = _numberOfTickMarks;

    if (anIndex < 0 || anIndex >= count)
        _CPSliderCellRaiseTickMarkRange(self, @"tickMarkValueAtIndex:", anIndex);

    if (_sliderType === CPSliderTypeCircular)
        return _minValue + anIndex * (_maxValue - _minValue) / count;

    if (count === 1)
        return (_minValue + _maxValue) / 2.0;

    return _minValue + anIndex * (_maxValue - _minValue) / (count - 1);
}

/*!
    Returns the rectangle of the tick mark at anIndex, in the control view.
    @throws CPRangeException if anIndex is not the index of a tick mark
*/
- (CGRect)rectOfTickMarkAtIndex:(CPInteger)anIndex
{
    if (anIndex < 0 || anIndex >= _numberOfTickMarks)
        _CPSliderCellRaiseTickMarkRange(self, @"rectOfTickMarkAtIndex:", anIndex);

    return [self _tickMarkRects][anIndex];
}

/*!
    Returns the index of the tick mark at aPoint, in the control view, or
    CPNotFound if no tick mark is there.
*/
/*
    2026-12-16: Apple documents the closest tick mark to the point; the
    probe, on a slider not yet drawn, found none near any point, which the
    documentation does not allow, so the documentation decides.
*/
- (CPInteger)indexOfTickMarkAtPoint:(CGPoint)aPoint
{
    var count = _numberOfTickMarks;

    if (count <= 0)
        return CPNotFound;

    var value = [self closestTickMarkValueToValue:[self _valueAtPoint:aPoint]];

    for (var i = 0; i < count; i++)
        if ([self tickMarkValueAtIndex:i] === value)
            return i;

    return CPNotFound;
}

/*!
    Returns the value of the tick mark closest to aValue, or aValue itself
    if there are no tick marks.
*/
- (double)closestTickMarkValueToValue:(double)aValue
{
    var count = _numberOfTickMarks;

    if (count <= 0)
        return aValue;

    if (_sliderType === CPSliderTypeCircular)
    {
        var circularStep = (_maxValue - _minValue) / count;

        if (circularStep === 0.0)
            return _minValue;

        var circularIndex = Math.ceil((aValue - _minValue) / circularStep - 0.5) % count;

        return [self tickMarkValueAtIndex:circularIndex < 0 ? circularIndex + count : circularIndex];
    }

    if (count === 1)
        return [self tickMarkValueAtIndex:0];

    var step = (_maxValue - _minValue) / (count - 1);

    if (step === 0.0)
        return _minValue;

    /* Halfway between two tick marks goes to the lower one */
    var index = Math.ceil((aValue - _minValue) / step - 0.5);

    return [self tickMarkValueAtIndex:MAX(0, MIN(count - 1, index))];
}

@end
