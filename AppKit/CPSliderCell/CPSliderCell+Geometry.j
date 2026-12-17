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

    2026-12-16: The measures are the theme's, and the arithmetic is that of
    CPSlider before it moved onto its cell, so that the slider looks as it
    did: the bar is centred across the frame, beside the tick marks when
    there are any; the knob travels along the bar with its centre over the
    value, and over the tick mark when values are limited to tick marks; a
    circular slider's knob goes round a circle inside the frame.
*/
@implementation CPSliderCell (Geometry)

/*
    Returns the frame the geometry is measured in: the frame the cell last
    drew or tracked in, or the control view's bounds before that.
*/
- (CGRect)_geometryFrame
{
    if (!CGRectIsEmpty(_trackRect))
        return _trackRect;

    var view = [self _themeView];

    return view ? [view bounds] : CGRectMakeZero();
}

- (id)_themeValue:(CPString)aName
{
    return [self _themeValueForAttribute:aName inView:[self _themeView]];
}

/*!
    Returns the rectangle within which the knob moves, in the control view,
    as the cell last tracked or drew. It is empty before either.
*/
- (CGRect)trackRect
{
    return CGRectMakeCopy(_trackRect);
}

/*!
    Returns the rectangle of the bar.
*/
- (CGRect)barRectFlipped:(BOOL)isFlipped
{
    var frame = [self _geometryFrame],
        bar = CGRectMakeCopy(frame),
        tickMarkMargin = [self _themeValue:@"tick-mark-margin"] || 0.0;

    if (_sliderType === CPSliderTypeCircular)
    {
        bar.size.width = MIN(CGRectGetWidth(frame), CGRectGetHeight(frame)) - tickMarkMargin * 2.0;
        bar.size.height = bar.size.width;
        bar.origin.x = CGRectGetMinX(frame) + tickMarkMargin;
        bar.origin.y = CGRectGetMinY(frame) + tickMarkMargin;

        return bar;
    }

    var trackWidth = [self _themeValue:@"track-width"] || 0.0,
        tickMarkSize = [self _themeValue:@"tick-mark-size"] || CGSizeMakeZero(),
        topMargin = [self _themeValue:@"top-margin"] || 0.0,
        bottomMargin = [self _themeValue:@"bottom-margin"] || 0.0,
        isTicked = _numberOfTickMarks > 0;

    if (trackWidth <= 0.0)
        return CGRectMakeZero();

    if ([self isVertical])
    {
        var usableWidth = CGRectGetWidth(frame) - topMargin - bottomMargin - (isTicked ? tickMarkSize.width + tickMarkMargin : 0.0);

        bar.origin.x = CGRectGetMinX(frame) + (usableWidth - trackWidth) / 2.0 + topMargin + ((isTicked && _tickMarkPosition === CPTickMarkPositionLeading) ? tickMarkSize.width + tickMarkMargin : 0.0);
        bar.size.width = trackWidth;
    }
    else
    {
        var usableHeight = CGRectGetHeight(frame) - topMargin - bottomMargin - (isTicked ? tickMarkSize.height + tickMarkMargin : 0.0);

        bar.origin.y = CGRectGetMinY(frame) + (usableHeight - trackWidth) / 2.0 + topMargin + ((isTicked && _tickMarkPosition === CPTickMarkPositionAbove) ? tickMarkSize.height + tickMarkMargin : 0.0);
        bar.size.height = trackWidth;
    }

    return bar;
}

/*
    Returns the part of the bar between the neutral value and the current
    value, which a linear slider fills, or a zero rectangle.
*/
- (CGRect)_filledBarRect
{
    if (_sliderType === CPSliderTypeCircular)
        return CGRectMakeZero();

    var bar = [self barRectFlipped:YES],
        range = _maxValue - _minValue;

    if (CGRectIsEmpty(bar) || range <= 0.0)
        return CGRectMakeZero();

    var value = [self doubleValue],
        neutral = [self _neutralValue],
        from = (MIN(neutral, value) - _minValue) / range,
        to = (MAX(neutral, value) - _minValue) / range;

    if ([self isVertical])
        return CGRectMake(CGRectGetMinX(bar), CGRectGetMinY(bar) + (1.0 - to) * CGRectGetHeight(bar), CGRectGetWidth(bar), (to - from) * CGRectGetHeight(bar));

    return CGRectMake(CGRectGetMinX(bar) + from * CGRectGetWidth(bar), CGRectGetMinY(bar), (to - from) * CGRectGetWidth(bar), CGRectGetHeight(bar));
}

/*!
    Returns the rectangle of the knob at the current value.
*/
- (CGRect)knobRectFlipped:(BOOL)isFlipped
{
    var knobSize = [self _themeValue:@"knob-size"];

    if (!knobSize || knobSize.width <= 0.0 || knobSize.height <= 0.0)
        return CGRectMakeZero();

    var frame = [self _geometryFrame],
        bar = [self barRectFlipped:YES],
        knobOffset = [self _themeValue:@"knob-offset"] || 0.0,
        knob = CGRectMake(0.0, 0.0, knobSize.width, knobSize.height),
        value = [self doubleValue],
        range = _maxValue - _minValue,
        fraction = range > 0.0 ? (value - _minValue) / range : 0.0;

    if (CGRectIsEmpty(bar))
        bar = frame;

    if (_sliderType === CPSliderTypeCircular)
    {
        var angle = 3.0 * PI_2 - (1.0 - fraction) * PI2,
            radius = CGRectGetWidth(bar) / 2.0 - (knobOffset || 8.0);

        knob.origin.x = radius * COS(angle) + CGRectGetMidX(bar) - knobSize.width / 2.0;
        knob.origin.y = radius * SIN(angle) + CGRectGetMidY(bar) - knobSize.height / 2.0;

        return knob;
    }

    /*
        2026-12-16: A knob whose value is on a tick mark is centred on the mark's centre. It
        was placed from the mark's leading edge plus half a point, which centres it only on a
        mark one point wide, so a wider mark sat off the knob's point.
    */
    var tickIndex = (_allowsTickMarkValuesOnly && _numberOfTickMarks > 0) ? [self _indexOfTickMarkValue:value] : CPNotFound;

    if ([self isVertical])
    {
        knob.origin.x = CGRectGetMidX(bar) - knobSize.width / 2.0 + knobOffset;

        if (tickIndex !== CPNotFound)
            knob.origin.y = CGRectGetMidY([self _tickMarkRects][tickIndex]) - knobSize.height / 2.0;
        else
            knob.origin.y = CGRectGetMinY(frame) + ROUND((1.0 - fraction) * (CGRectGetHeight(bar) - knobSize.height));
    }
    else
    {
        if (tickIndex !== CPNotFound)
            knob.origin.x = CGRectGetMidX([self _tickMarkRects][tickIndex]) - knobSize.width / 2.0;
        else
            knob.origin.x = CGRectGetMinX(frame) + ROUND(fraction * (CGRectGetWidth(bar) - knobSize.width));

        knob.origin.y = CGRectGetMidY(bar) - knobSize.height / 2.0 + knobOffset;
    }

    return knob;
}

/*
    Returns the index of the tick mark with aValue, or CPNotFound.
*/
- (CPInteger)_indexOfTickMarkValue:(double)aValue
{
    for (var i = 0; i < _numberOfTickMarks; i++)
        if ([self tickMarkValueAtIndex:i] === aValue)
            return i;

    return CPNotFound;
}

/*
    Returns the rectangles of the tick marks, in the control view.
*/
- (CPArray)_tickMarkRects
{
    var count = _numberOfTickMarks,
        rects = [];

    if (count <= 0)
        return rects;

    var frame = [self _geometryFrame],
        size = [self _themeValue:@"tick-mark-size"] || CGSizeMakeZero(),
        topMargin = [self _themeValue:@"top-margin"] || 0.0,
        bottomMargin = [self _themeValue:@"bottom-margin"] || 0.0,
        knobSize = [self _themeValue:@"knob-size"] || CGSizeMakeZero(),
        width = size.width,
        height = size.height,
        minX = CGRectGetMinX(frame),
        minY = CGRectGetMinY(frame),
        frameWidth = CGRectGetWidth(frame),
        frameHeight = CGRectGetHeight(frame);

    if (_sliderType === CPSliderTypeCircular)
    {
        var centreX = frameWidth / 2.0,
            centreY = frameHeight / 2.0,
            radius = centreX - width / 2.0;

        for (var i = 0; i < count; i++)
        {
            var angle = PI_2 - PI2 * i / count;

            rects.push(CGRectMake(minX + ROUND(radius * COS(angle) + centreX - width / 2.0), minY + ROUND(radius * SIN(-angle) + centreY - height / 2.0), width, height));
        }

        return rects;
    }

    if ([self isVertical])
    {
        var x = minX + ((_tickMarkPosition === CPTickMarkPositionLeading) ? topMargin : frameWidth - width - bottomMargin),
            halfHeight = (height - 1.0) / 2.0;

        if (count === 1)
            return [CGRectMake(x, minY + ROUND((frameHeight - height) / 2.0 - halfHeight), width, height)];

        var deltaY = (frameHeight - knobSize.height) / (count - 1);

        for (var i = 0; i < count; i++)
            rects.push(CGRectMake(x, minY + ROUND((knobSize.height - 1.0) / 2.0 + (count - 1 - i) * deltaY - halfHeight), width, height));

        return rects;
    }

    var y = minY + ((_tickMarkPosition === CPTickMarkPositionAbove) ? topMargin : frameHeight - height - bottomMargin),
        halfWidth = (width - 1.0) / 2.0;

    if (count === 1)
        return [CGRectMake(minX + ROUND((frameWidth - width) / 2.0 - halfWidth), y, width, height)];

    var deltaX = (frameWidth - knobSize.width) / (count - 1);

    for (var i = 0; i < count; i++)
        rects.push(CGRectMake(minX + ROUND((knobSize.width - 1.0) / 2.0 + i * deltaX - halfWidth), y, width, height));

    return rects;
}

/*
    Returns the value at aPoint in the control view: along the knob's travel
    for a linear slider, round the dial for a circular one.
*/
- (double)_valueAtPoint:(CGPoint)aPoint
{
    var bar = [self barRectFlipped:YES],
        knobSize = [self _themeValue:@"knob-size"] || CGSizeMakeZero(),
        range = _maxValue - _minValue;

    if (CGRectIsEmpty(bar))
        bar = [self _geometryFrame];

    if (_sliderType === CPSliderTypeCircular)
    {
        var dx = aPoint.x - CGRectGetMidX(bar),
            dy = CGRectGetMidY(bar) - aPoint.y,
            turn = 1.0 + (((-3.0 * PI_2 - ATAN2(dy, dx)) % PI2) / PI2);

        return _minValue + (turn % 1.0) * range;
    }

    if ([self isVertical])
    {
        var top = CGRectGetMinY(bar) + knobSize.height / 2.0,
            travel = CGRectGetHeight(bar) - knobSize.height;

        return travel > 0.0 ? _minValue + MAX(0.0, MIN(1.0, (top + travel - aPoint.y) / travel)) * range : _minValue;
    }

    var left = CGRectGetMinX(bar) + knobSize.width / 2.0,
        travelWidth = CGRectGetWidth(bar) - knobSize.width;

    return travelWidth > 0.0 ? _minValue + MAX(0.0, MIN(1.0, (aPoint.x - left) / travelWidth)) * range : _minValue;
}

@end
