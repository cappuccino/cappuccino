/*
 *  CPSliderCell+Coding.j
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

var CPSliderCellMinValueKey                 = @"CPSliderCellMinValueKey",
    CPSliderCellMaxValueKey                 = @"CPSliderCellMaxValueKey",
    CPSliderCellAltIncrementValueKey        = @"CPSliderCellAltIncrementValueKey",
    CPSliderCellSliderTypeKey               = @"CPSliderCellSliderTypeKey",
    CPSliderCellIsVerticalKey               = @"CPSliderCellIsVerticalKey",
    CPSliderCellNumberOfTickMarksKey        = @"CPSliderCellNumberOfTickMarksKey",
    CPSliderCellTickMarkPositionKey         = @"CPSliderCellTickMarkPositionKey",
    CPSliderCellAllowsTickMarkValuesOnlyKey = @"CPSliderCellAllowsTickMarkValuesOnlyKey",
    CPSliderCellTrackFillColorKey           = @"CPSliderCellTrackFillColorKey",
    CPSliderCellNeutralValueKey             = @"CPSliderCellNeutralValueKey",
    CPSliderCellTintProminenceKey           = @"CPSliderCellTintProminenceKey";

/*
    Coding keeps every setting. The vertical setting is archived only once
    it is set, so that a decoded cell still takes it from its control view's
    shape until then; the neutral value likewise.
*/
@implementation CPSliderCell (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _minValue = [aCoder decodeDoubleForKey:CPSliderCellMinValueKey];
        _maxValue = [aCoder decodeDoubleForKey:CPSliderCellMaxValueKey];
        _altIncrementValue = [aCoder decodeDoubleForKey:CPSliderCellAltIncrementValueKey];
        _sliderType = [aCoder decodeIntForKey:CPSliderCellSliderTypeKey];
        _isVertical = [aCoder containsValueForKey:CPSliderCellIsVerticalKey] ? [aCoder decodeBoolForKey:CPSliderCellIsVerticalKey] : nil;
        _numberOfTickMarks = [aCoder decodeIntForKey:CPSliderCellNumberOfTickMarksKey];
        _tickMarkPosition = [aCoder decodeIntForKey:CPSliderCellTickMarkPositionKey];
        _allowsTickMarkValuesOnly = [aCoder decodeBoolForKey:CPSliderCellAllowsTickMarkValuesOnlyKey];
        _trackFillColor = [aCoder decodeObjectForKey:CPSliderCellTrackFillColorKey];
        _hasNeutralValue = [aCoder containsValueForKey:CPSliderCellNeutralValueKey];
        _neutralValue = _hasNeutralValue ? [aCoder decodeDoubleForKey:CPSliderCellNeutralValueKey] : 0.0;
        _tintProminence = [aCoder decodeIntForKey:CPSliderCellTintProminenceKey];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeDouble:_minValue forKey:CPSliderCellMinValueKey];
    [aCoder encodeDouble:_maxValue forKey:CPSliderCellMaxValueKey];
    [aCoder encodeDouble:_altIncrementValue forKey:CPSliderCellAltIncrementValueKey];
    [aCoder encodeInt:_sliderType forKey:CPSliderCellSliderTypeKey];

    if (_isVertical !== nil && _isVertical !== undefined)
        [aCoder encodeBool:_isVertical forKey:CPSliderCellIsVerticalKey];

    [aCoder encodeInt:_numberOfTickMarks forKey:CPSliderCellNumberOfTickMarksKey];
    [aCoder encodeInt:_tickMarkPosition forKey:CPSliderCellTickMarkPositionKey];
    [aCoder encodeBool:_allowsTickMarkValuesOnly forKey:CPSliderCellAllowsTickMarkValuesOnlyKey];

    if (_trackFillColor)
        [aCoder encodeObject:_trackFillColor forKey:CPSliderCellTrackFillColorKey];

    if (_hasNeutralValue)
        [aCoder encodeDouble:_neutralValue forKey:CPSliderCellNeutralValueKey];

    [aCoder encodeInt:_tintProminence forKey:CPSliderCellTintProminenceKey];
}

@end
