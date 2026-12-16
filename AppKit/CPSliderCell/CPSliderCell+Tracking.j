/*
 *  CPSliderCell+Tracking.j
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

/* How far, in points, the pointer can move from a tick mark the knob is held at */
var CPSliderCellTickMarkAffinity = 5.0;

/*
    Tracking: a press on the knob drags it, keeping the knob where it was
    taken; a press on the bar moves the knob there and drags it from there.
    The value follows the pointer while it moves, whether or not the cell is
    continuous; continuity only decides when the action is sent, which
    CPCell does by the cell's action mask.

    2026-12-16: The rules are those of CPSlider before it moved onto its
    cell, so the slider behaves as it did:
    - While values are limited to tick marks, the value goes from tick mark
      to tick mark.
    - Otherwise, a linear slider with tick marks more than 8 points apart
      holds the knob at a tick mark that it reaches, until the pointer moves
      more than 5 points away.
    - The pointer is kept within the frame of a linear slider.
    Canonical AppKit's Option-drag by the alt increment is not implemented:
    CPSlider never did, and its author found it of no use in Cocoa.
*/
@implementation CPSliderCell (Tracking)

/*!
    Tracks a press in cellFrame of aView, recording cellFrame as the track
    rect.
*/
- (BOOL)trackMouse:(CPEvent)anEvent inRect:(CGRect)cellFrame ofView:(CPView)aView untilMouseUp:(BOOL)untilMouseUp
{
    _trackRect = CGRectMakeCopy(cellFrame);

    return [super trackMouse:anEvent inRect:cellFrame ofView:aView untilMouseUp:untilMouseUp];
}

/*!
    Starts tracking at aPoint: takes the knob there, or moves it there from
    the bar. Returns YES, so that the value follows the pointer.
*/
- (BOOL)startTrackingAt:(CGPoint)aPoint inView:(CPView)aView
{
    var knob = [self knobRectFlipped:YES];

    _stickingOnTickMark = NO;

    if (CGRectContainsPoint(knob, aPoint))
        _dragOffset = CGSizeMake(CGRectGetMidX(knob) - aPoint.x, CGRectGetMidY(knob) - aPoint.y);
    else
    {
        _dragOffset = CGSizeMakeZero();
        [self setObjectValue:[self _valueAtPoint:aPoint]];
    }

    [self setHighlighted:YES];

    return YES;
}

/*!
    Moves the value with the pointer. Returns YES, so that it goes on doing
    so until the release.
*/
- (BOOL)continueTracking:(CGPoint)lastPoint at:(CGPoint)aPoint inView:(CPView)aView
{
    var frame = [self _geometryFrame],
        isCircular = _sliderType === CPSliderTypeCircular,
        point = CGPointMake(aPoint.x + _dragOffset.width, aPoint.y + _dragOffset.height);

    if (!isCircular)
        point = CGPointMake(MAX(CGRectGetMinX(frame), MIN(CGRectGetMaxX(frame) - 1.0, point.x)),
                            MAX(CGRectGetMinY(frame), MIN(CGRectGetMaxY(frame) - 1.0, point.y)));

    if (_allowsTickMarkValuesOnly || isCircular || ![self _canHoldKnobAtTickMarks])
    {
        [self setObjectValue:[self _valueAtPoint:point]];
        return YES;
    }

    var isVertical = [self isVertical],
        position = isVertical ? point.y : point.x,
        index = [self indexOfTickMarkAtPoint:point],
        tickRect = [self _tickMarkRects][index],
        tickPosition = isVertical ? CGRectGetMidY(tickRect) : CGRectGetMidX(tickRect);

    if (position === tickPosition)
    {
        /* The knob reaches a tick mark: hold it there */
        [self setObjectValue:[self tickMarkValueAtIndex:index]];
        _stickingOnTickMark = YES;
        _affinityPoint = position;
    }
    else if (!_stickingOnTickMark || ABS(position - _affinityPoint) > CPSliderCellTickMarkAffinity)
    {
        _stickingOnTickMark = NO;
        [self setObjectValue:[self _valueAtPoint:point]];
    }

    return YES;
}

/*
    Returns YES if a linear slider's tick marks are far enough apart for the
    knob to be held at them.
*/
- (BOOL)_canHoldKnobAtTickMarks
{
    if (_numberOfTickMarks < 2)
        return NO;

    var frame = [self _geometryFrame],
        knobSize = [self _themeValue:@"knob-size"] || CGSizeMakeZero(),
        travel = [self isVertical] ? CGRectGetHeight(frame) - knobSize.height : CGRectGetWidth(frame) - knobSize.width;

    return travel / (_numberOfTickMarks - 1) > CPSliderCellTickMarkAffinity + 3.0;
}

/*!
    Stops tracking: the knob is no longer highlighted.

    2026-12-16: The target is sent -sliderDidFinish:, with the control view
    as the sender, if it implements it: an extension of CPSlider's with no
    counterpart in canonical AppKit, kept for applications that use it.
*/
- (void)stopTracking:(CGPoint)lastPoint at:(CGPoint)aPoint inView:(CPView)aView mouseIsUp:(BOOL)mouseIsUp
{
    [self setHighlighted:NO];

    var target = [self target];

    if ([target respondsToSelector:@selector(sliderDidFinish:)])
        [target sliderDidFinish:aView];
}

@end
