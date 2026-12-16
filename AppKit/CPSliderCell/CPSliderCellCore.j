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

@class CPColor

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

    The value, by probe:
    - The cell is a null cell, yet its numeric values are those of its
      value, which is always a number: a string is read as a number.
    - A value outside the range is set to the nearer end of the range. A new
      maximum below the value brings the value down to it; a new minimum
      above the value leaves the value where it is, and canonical AppKit
      does not reorder a minimum set above the maximum.
    - While the value is limited to the tick marks, a new value goes to the
      closest tick mark, and so does the value when the limit is set.
*/
@implementation CPSliderCell : CPActionCell
{
    double                  _minValue;
    double                  _maxValue;
    double                  _altIncrementValue;
    CPSliderType            _sliderType;

    /* YES or NO once set; nil while the control view's shape decides */
    BOOL                    _isVertical;

    CPInteger               _numberOfTickMarks;
    CPTickMarkPosition      _tickMarkPosition;
    BOOL                    _allowsTickMarkValuesOnly;

    /* Settings that canonical AppKit declares only on NSSlider */
    CPColor                 _trackFillColor;
    double                  _neutralValue;
    BOOL                    _hasNeutralValue;
    CPTintProminence        _tintProminence;

    /* The frame in which the cell last drew or tracked */
    CGRect                  _trackRect;

    /* The number of tick marks last drawn, so that extra ones are hidden */
    CPInteger               _drawnTickMarkCount;

    /* While tracking: where the pointer took the knob, from its centre, and
       whether the knob is held at a tick mark, and where */
    CGSize                  _dragOffset;
    BOOL                    _stickingOnTickMark;
    float                   _affinityPoint;
}

/*!
    Returns YES: a slider tracks the pointer until the release, wherever the
    pointer goes.
*/
+ (BOOL)prefersTrackingUntilMouseUp
{
    return YES;
}

// MARK: - Initializing a cell

/*!
    Initializes a slider cell with the range 0 to 1 and the value 0. It
    sends its action on the press, while dragging and on the release.
*/
- (id)init
{
    self = [super init];

    if (self)
    {
        _maxValue = 1.0;
        _sendActionMask = CPLeftMouseDownMask | CPLeftMouseDraggedMask | CPLeftMouseUpMask;
    }

    return self;
}

/*
    Sets the values that each initializer shares.
*/
- (void)_initCellDefaults
{
    [super _initCellDefaults];

    _minValue = 0.0;
    _maxValue = 0.0;
    _altIncrementValue = 0.0;
    _sliderType = CPSliderTypeLinear;
    _isVertical = nil;
    _numberOfTickMarks = 0;
    _tickMarkPosition = CPTickMarkPositionBelow;
    _allowsTickMarkValuesOnly = NO;

    _trackFillColor = nil;
    _neutralValue = 0.0;
    _hasNeutralValue = NO;
    _tintProminence = CPTintProminenceAutomatic;
    _trackRect = CGRectMakeZero();
    _drawnTickMarkCount = 0;
    _dragOffset = CGSizeMakeZero();
    _stickingOnTickMark = NO;
    _affinityPoint = 0.0;

    [super setObjectValue:0.0];
}

// MARK: - Value

/*
    Returns aValue as a number in the range, at the closest tick mark while
    the value is limited to the tick marks.
*/
- (double)_valueForProposedValue:(id)aValue
{
    var number = aValue;

    if (number && number.isa && [number respondsToSelector:@selector(doubleValue)])
        number = [number doubleValue];
    else if (typeof number !== "number")
        number = parseFloat(number);

    if (!isFinite(number))
        number = 0.0;

    number = MAX(_minValue, MIN(_maxValue, number));

    if (_allowsTickMarkValuesOnly)
        number = [self closestTickMarkValueToValue:number];

    return number;
}

/*!
    Sets the value, brought into the range and, while the value is limited
    to the tick marks, to the closest one.

    2026-12-16: A value that is not a number is read as one, and a value
    that cannot be read, nil included, is 0. Canonical AppKit's handling of
    nil is not measured.
*/
- (void)setObjectValue:(id)aValue
{
    [super setObjectValue:[self _valueForProposedValue:aValue]];
}

/*!
    Returns the value.
*/
- (double)doubleValue
{
    return _objectValue || 0.0;
}

- (float)floatValue
{
    return [self doubleValue];
}

/*
    2026-12-16: The integer values are the value without its fraction, as
    C's conversion gives; Apple does not document them for a slider.
*/
- (CPInteger)integerValue
{
    return Math.trunc([self doubleValue]);
}

- (int)intValue
{
    return [self integerValue];
}

// MARK: - Continuity

/*!
    Sets whether the cell sends its action while the knob is dragged.
*/
/*
    2026-12-16: A slider cell is continuous when it sends its action while
    dragging; canonical AppKit's continuous cell sends it on the press,
    while dragging and on the release (macOS 27.3, by probe). CPCell's
    continuity, periodic actions, does not apply.
*/
- (void)setContinuous:(BOOL)shouldBeContinuous
{
    if (shouldBeContinuous)
        _sendActionMask |= CPLeftMouseDownMask | CPLeftMouseDraggedMask;
    else
        _sendActionMask &= ~CPLeftMouseDraggedMask;
}

/*!
    Returns YES if the cell sends its action while the knob is dragged.
*/
- (BOOL)isContinuous
{
    return (_sendActionMask & CPLeftMouseDraggedMask) !== 0;
}

// MARK: - Value range

/*!
    Sets the smallest value the slider can show.
*/
- (void)setMinValue:(double)aValue
{
    _minValue = aValue;
}

/*!
    Returns the smallest value the slider can show.
*/
- (double)minValue
{
    return _minValue;
}

/*!
    Sets the largest value the slider can show.
*/
- (void)setMaxValue:(double)aValue
{
    _maxValue = aValue;

    if ([self doubleValue] > aValue)
        [super setObjectValue:aValue];
}

/*!
    Returns the largest value the slider can show.
*/
- (double)maxValue
{
    return _maxValue;
}

/*!
    Sets the amount by which the value changes when the user drags the knob
    with the Option key down.
*/
- (void)setAltIncrementValue:(double)aValue
{
    _altIncrementValue = aValue;
}

/*!
    Returns the amount by which the value changes when the user drags the
    knob with the Option key down, or 0 if the Option key has no effect.
*/
- (double)altIncrementValue
{
    return _altIncrementValue;
}

// MARK: - Shape

/*!
    Sets whether the slider is linear or circular.
*/
- (void)setSliderType:(CPSliderType)aType
{
    _sliderType = aType;
}

/*!
    Returns whether the slider is linear or circular.
*/
- (CPSliderType)sliderType
{
    return _sliderType;
}

/*!
    Sets whether a linear slider is vertical.
*/
- (void)setVertical:(BOOL)isVertical
{
    _isVertical = !!isVertical;
}

/*!
    Returns YES if a linear slider is vertical: as set, or, until it is
    set, if the control view is taller than it is wide.
*/
- (BOOL)isVertical
{
    if (_isVertical !== nil && _isVertical !== undefined)
        return _isVertical;

    var view = [self controlView];

    if (!view)
        return NO;

    var size = [view frameSize];

    return size.height > size.width;
}

/*!
    Returns the thickness of the knob along the bar: the theme's knob size
    in the control view, or 20 points, canonical AppKit's thickness at the
    regular size, without a view.
*/
- (float)knobThickness
{
    var knobSize = [self _themeValueForAttribute:@"knob-size" inView:[self _themeView]];

    if (!knobSize || knobSize.width <= 0.0 || knobSize.height <= 0.0)
        return 20.0;

    return [self isVertical] ? knobSize.height : knobSize.width;
}

// MARK: - Theme state

/*
    The cell's own settings choose the slider's theme states, in place of
    those of the view: circular, vertical, with tick marks and the side they
    are on, as the control set them before it moved onto its cell.
*/
- (ThemeState)_themeStateInView:(CPView)aView
{
    var state = [super _themeStateInView:aView]
            .without(CPThemeStateVertical)
            .without(CPThemeStateCircular)
            .without(CPThemeStateTickedSlider)
            .without(CPThemeStateAboveLeftTickedSlider)
            .without(CPThemeStateBelowRightTickedSlider),
        isCircular = _sliderType === CPSliderTypeCircular;

    if (isCircular)
        state = state.and(CPThemeStateCircular);

    if ([self isVertical])
        state = state.and(CPThemeStateVertical);

    if (_numberOfTickMarks > 0)
    {
        state = state.and(CPThemeStateTickedSlider);

        if (!isCircular)
            state = state.and(_tickMarkPosition === CPTickMarkPositionAbove ? CPThemeStateAboveLeftTickedSlider : CPThemeStateBelowRightTickedSlider);
    }

    return state;
}

@end
