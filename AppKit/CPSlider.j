/*
 * CPSlider.j
 * AppKit
 *
 * Created by Francisco Tolmasky.
 * Copyright 2009, 280 North, Inc.
 *
 * Adapted by Didier Korthoudt
 * Copyright 2018 <didier.korthoudt@uliege.be>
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

@import "CPControl.j"
@import "CPSlider_Constants.j"
@import "CPSliderCell.j"

/*!
    @ingroup appkit
    @class CPSlider

    A control that sets a value in a range by the position of a knob along a
    bar, or round a dial. It is a facade over its cell, a CPSliderCell, which
    holds the range, the value and the tick marks, draws the slider and
    tracks the pointer; the control's slider methods forward to the cell.
*/
/*
    2026-12-16: A new slider is canonical AppKit's: the range 0 to 1, the
    value 0, continuous. CPSlider before it moved onto its cell gave the
    range 0 to 100 and the value 50; an application that relied on that
    sets its range.
*/
@implementation CPSlider : CPControl
{
    CPSliderCell        _cell;
}

+ (CPString)defaultThemeClass
{
    return "slider";
}

+ (CPDictionary)themeAttributes
{
    return @{
             @"left-track-color": [CPNull null],
             @"knob-color": [CPNull null],
             @"knob-size": CGSizeMakeZero(),
             @"knob-offset": 0.0,
             @"track-width": 0.0,
             @"track-color": [CPNull null],
             @"direct-nib2cib-adjustment": NO,
             @"tick-mark-size": CGSizeMakeZero(),
             @"tick-mark-color": [CPNull null],
             @"tick-mark-margin": 0,
             @"top-margin": 0,
             @"bottom-margin": 0,
             @"ib-size": -1
        };
}

/*!
    Returns the class of the cell that a new slider uses: CPSliderCell.
*/
+ (Class)cellClass
{
    return [CPSliderCell class];
}

/*!
    Creates a continuous horizontal slider over the range 0 to 1, with the
    value 0.
*/
+ (CPSlider)sliderWithTarget:(id)aTarget action:(SEL)anAction
{
    return [self sliderWithValue:0.0 minValue:0.0 maxValue:1.0 target:aTarget action:anAction];
}

/*!
    Creates a continuous horizontal slider over a range, with a value.
*/
+ (CPSlider)sliderWithValue:(double)aValue minValue:(double)aMinValue maxValue:(double)aMaxValue target:(id)aTarget action:(SEL)anAction
{
    var slider = [[self alloc] initWithFrame:CGRectMake(0.0, 0.0, 104.0, 19.0)]; /* canonical AppKit's size */

    [slider setMinValue:aMinValue];
    [slider setMaxValue:aMaxValue];
    [slider setDoubleValue:aValue];
    [slider setTarget:aTarget];
    [slider setAction:anAction];
    [slider setContinuous:YES];

    return slider;
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
        [self setCell:[[[[self class] cellClass] alloc] init]];

    return self;
}

// MARK: - Cell

/*!
    Returns the cell of the slider.
*/
- (CPSliderCell)cell
{
    return _cell;
}

/*!
    Sets the cell of the slider. The cell takes the slider's target, action,
    enabled state and control size, and the slider takes the cell's value
    and action mask.
*/
- (void)setCell:(CPSliderCell)aCell
{
    if (_cell === aCell)
        return;

    if (_cell)
    {
        [_cell _cancelTracking];
        [self _removeCellDrawingElementsForCell:_cell];
    }

    _cell = aCell;

    [_cell setControlView:self];
    [_cell setTarget:[self target]];
    [_cell setAction:[self action]];
    [_cell setEnabled:[self isEnabled]];
    [self _setCellControlSize:[self controlSize]];
    [super sendActionOn:[self _cellActionMask]];

    _value = [_cell objectValue];

    [self setNeedsLayout];
}

/*
    The cell tells the slider that it changed: the slider takes its value,
    which the cell may have changed itself, and draws it again.
*/
- (void)updateCell:(CPCell)aCell
{
    _value = [_cell objectValue];

    [self setNeedsLayout];
    [self setNeedsDisplay:YES];
}

/*
    Returns the cell's action mask, which the cell gives only in exchange for
    a new one.
*/
- (int)_cellActionMask
{
    var mask = [_cell sendActionOn:CPLeftMouseUpMask];

    [_cell sendActionOn:mask];

    return mask;
}

// MARK: - Attributes that the cell shares

- (void)setTarget:(id)aTarget
{
    [super setTarget:aTarget];
    [_cell setTarget:aTarget];
}

- (void)setAction:(SEL)anAction
{
    [super setAction:anAction];
    [_cell setAction:anAction];
}

- (int)sendActionOn:(int)aMask
{
    [_cell sendActionOn:aMask];

    return [super sendActionOn:aMask];
}

/*!
    Sets whether the slider sends its action while the knob is dragged.
*/
- (void)setContinuous:(BOOL)shouldBeContinuous
{
    [_cell setContinuous:shouldBeContinuous];
    [super sendActionOn:[self _cellActionMask]];
}

/*!
    Returns YES if the slider sends its action while the knob is dragged.
*/
- (BOOL)isContinuous
{
    return [_cell isContinuous];
}

- (void)setEnabled:(BOOL)isEnabled
{
    [super setEnabled:isEnabled];
    [_cell setEnabled:isEnabled];
}

- (void)setControlSize:(CPControlSize)aControlSize
{
    [super setControlSize:aControlSize];
    [self _setCellControlSize:aControlSize];
}

/*
    Gives the cell the control size. CPControl's initializer passes a theme
    state where a CPControlSize belongs; the cell takes only a CPControlSize.
*/
- (void)_setCellControlSize:(CPControlSize)aControlSize
{
    [_cell setControlSize:(typeof aControlSize === "number") ? aControlSize : CPRegularControlSize];
}

// MARK: - Value

/*!
    Sets the value, which the cell brings into the range and, while values
    are limited to the tick marks, to the closest one.
*/
- (void)setObjectValue:(id)aValue
{
    [self willChangeValueForKey:@"objectValue"];
    [_cell setObjectValue:aValue];
    _value = [_cell objectValue];
    [self didChangeValueForKey:@"objectValue"];

    [self setNeedsLayout];
    [self setNeedsDisplay:YES];
}

/*!
    Sets the smallest value of the range.
*/
- (void)setMinValue:(double)aValue
{
    [_cell setMinValue:aValue];
}

- (double)minValue
{
    return [_cell minValue];
}

/*!
    Sets the largest value of the range; a value above it comes down to it.
*/
- (void)setMaxValue:(double)aValue
{
    [_cell setMaxValue:aValue];
}

- (double)maxValue
{
    return [_cell maxValue];
}

/*!
    Sets the value from which the bar is filled. Until it is set, it is the
    smallest value.
*/
- (void)setNeutralValue:(double)aValue
{
    [_cell _setNeutralValue:aValue];
    [self setNeedsLayout];
}

- (double)neutralValue
{
    return [_cell _neutralValue];
}

- (void)setAltIncrementValue:(double)aValue
{
    [_cell setAltIncrementValue:aValue];
}

- (double)altIncrementValue
{
    return [_cell altIncrementValue];
}

// MARK: - Shape and look

- (void)setSliderType:(CPSliderType)aType
{
    [_cell setSliderType:aType];
    [self setNeedsLayout];
}

- (CPSliderType)sliderType
{
    return [_cell sliderType];
}

- (void)setVertical:(BOOL)isVertical
{
    [_cell setVertical:isVertical];
    [self setNeedsLayout];
}

/*!
    Returns YES if the slider is vertical: as set, or, until it is set, if
    it is taller than it is wide.
*/
- (BOOL)isVertical
{
    return [_cell isVertical];
}

- (float)knobThickness
{
    return [_cell knobThickness];
}

/*!
    Sets the colour of the filled part of the bar, or nil for the theme's.
*/
- (void)setTrackFillColor:(CPColor)aColor
{
    [_cell _setTrackFillColor:aColor];
    [self setNeedsLayout];
}

- (CPColor)trackFillColor
{
    return [_cell _trackFillColor];
}

/*!
    Sets how strongly the filled part of the bar is tinted.
*/
- (void)setTintProminence:(CPTintProminence)aProminence
{
    [_cell _setTintProminence:aProminence];
    [self setNeedsLayout];
}

- (CPTintProminence)tintProminence
{
    return [_cell _tintProminence];
}

// MARK: - Tick marks

- (void)setNumberOfTickMarks:(CPInteger)aCount
{
    [_cell setNumberOfTickMarks:aCount];
    [self setNeedsLayout];
}

- (CPInteger)numberOfTickMarks
{
    return [_cell numberOfTickMarks];
}

- (void)setTickMarkPosition:(CPTickMarkPosition)aPosition
{
    [_cell setTickMarkPosition:aPosition];
    [self setNeedsLayout];
}

- (CPTickMarkPosition)tickMarkPosition
{
    return [_cell tickMarkPosition];
}

- (void)setAllowsTickMarkValuesOnly:(BOOL)shouldAllow
{
    [_cell setAllowsTickMarkValuesOnly:shouldAllow];
    [self setNeedsLayout];
}

- (BOOL)allowsTickMarkValuesOnly
{
    return [_cell allowsTickMarkValuesOnly];
}

- (double)tickMarkValueAtIndex:(CPInteger)anIndex
{
    return [_cell tickMarkValueAtIndex:anIndex];
}

- (CGRect)rectOfTickMarkAtIndex:(CPInteger)anIndex
{
    return [_cell rectOfTickMarkAtIndex:anIndex];
}

- (CPInteger)indexOfTickMarkAtPoint:(CGPoint)aPoint
{
    return [_cell indexOfTickMarkAtPoint:aPoint];
}

- (double)closestTickMarkValueToValue:(double)aValue
{
    return [_cell closestTickMarkValueToValue:aValue];
}

// MARK: - Drawing and tracking

- (void)layoutSubviews
{
    [_cell drawWithFrame:[self bounds] inView:self];
}

- (void)setFrameSize:(CGSize)aSize
{
    [super setFrameSize:aSize];
    [self setNeedsLayout];
}

- (void)mouseDown:(CPEvent)anEvent
{
    if (![self isEnabled])
        return;

    [_cell trackMouse:anEvent inRect:[self bounds] ofView:self untilMouseUp:[[_cell class] prefersTrackingUntilMouseUp]];
}

/*
    The cell's tracking ended. It tracks until the release, so the slider has
    nothing left to track.
*/
- (void)_cell:(CPCell)aCell didStopTrackingWithResult:(BOOL)aResult mouseIsUp:(BOOL)mouseIsUp
{
}

- (void)viewWillMoveToWindow:(CPWindow)aWindow
{
    [_cell _cancelTracking];
    [super viewWillMoveToWindow:aWindow];
}

/*
    With several objects bound to the value, the slider takes the first
    object's value, or 1 when they differ: Cappuccino's binding support.
*/
- (void)takeValueFromKeyPath:(CPString)aKeyPath ofObjects:(CPArray)objects
{
    var count = objects.length,
        value = [objects[0] valueForKeyPath:aKeyPath];

    [self setObjectValue:value];

    while (count-- > 1)
        if (value !== ([objects[count] valueForKeyPath:aKeyPath]))
            return [self setFloatValue:1.0];
}

@end

/*
    2026-12-16: The methods below are CPSlider's from before it moved onto its
    cell. Canonical AppKit has none of them; they stay so that applications
    that call or override them keep working. The geometry comes from the
    cell; the slider has no ephemeral subviews and tracks through its cell.
*/
@implementation CPSlider (Compatibility)

- (CGRect)trackRectForBounds:(CGRect)bounds
{
    return [_cell barRectFlipped:YES];
}

- (CGRect)knobRectForBounds:(CGRect)bounds
{
    return [_cell knobRectFlipped:YES];
}

- (CGRect)leftTrackRectForBounds:(CGRect)bounds
{
    return [_cell _filledBarRect];
}

- (CGRect)rightTrackRectForBounds:(CGRect)bounds
{
    var bar = [_cell barRectFlipped:YES],
        filled = [_cell _filledBarRect];

    if (CGRectIsEmpty(filled))
        return bar;

    if ([self isVertical])
        return CGRectMake(CGRectGetMinX(bar), CGRectGetMinY(bar), CGRectGetWidth(bar), CGRectGetMinY(filled) - CGRectGetMinY(bar));

    return CGRectMake(CGRectGetMaxX(filled), CGRectGetMinY(bar), CGRectGetMaxX(bar) - CGRectGetMaxX(filled), CGRectGetHeight(bar));
}

- (CGRect)rectForEphemeralSubviewNamed:(CPString)aName
{
    return [super rectForEphemeralSubviewNamed:aName];
}

- (CPView)createEphemeralSubviewNamed:(CPString)aName
{
    return [super createEphemeralSubviewNamed:aName];
}

- (void)drawRect:(CGRect)aRect
{
}

- (BOOL)tracksMouseOutsideOfFrame
{
    return YES;
}

- (BOOL)startTrackingAt:(CGPoint)aPoint
{
    return YES;
}

- (BOOL)continueTracking:(CGPoint)lastPoint at:(CGPoint)aPoint
{
    return YES;
}

- (void)stopTracking:(CGPoint)lastPoint at:(CGPoint)aPoint mouseIsUp:(BOOL)mouseIsUp
{
}

@end

var CPSliderCellKey = @"CPSliderCellKey";

/*
    2026-12-16: The slider archives its cell, which holds the range, the value
    and the tick marks, as canonical AppKit's control does. Archives of the
    earlier form, which held them in the slider, are not read: a cib is a
    build product, rebuilt with the current nib2cib.
*/
@implementation CPSlider (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
        [self setCell:[aCoder decodeObjectForKey:CPSliderCellKey] || [[[[self class] cellClass] alloc] init]];

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_cell forKey:CPSliderCellKey];
}

@end

@implementation CPSlider (Deprecated)

- (id)value
{
    CPLog.warn("[CPSlider value] is deprecated, use doubleValue or objectValue instead.");

    return [self doubleValue];
}

- (void)setValue:(id)aValue
{
    CPLog.warn("[CPSlider setValue:] is deprecated, use setDoubleValue: or setObjectValue: instead.");

    [self setObjectValue:aValue];
}

@end
