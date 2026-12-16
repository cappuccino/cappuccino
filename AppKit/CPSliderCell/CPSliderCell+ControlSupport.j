/*
 *  CPSliderCell+ControlSupport.j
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

@class CPColor

/*
    Settings that canonical AppKit declares only on NSSlider. The cell keeps
    them, so that CPSlider can forward every setting to its cell while the
    cell's public API stays that of NSSliderCell.
*/
@implementation CPSliderCell (ControlSupport)

/*
    The colour of the part of the bar between the neutral value and the
    current value, or nil for the theme's.
*/
- (void)_setTrackFillColor:(CPColor)aColor
{
    _trackFillColor = aColor;
}

- (CPColor)_trackFillColor
{
    return _trackFillColor;
}

/*
    The value from which the bar is filled. Apple documents that it is the
    smallest value until it is set.
*/
- (void)_setNeutralValue:(double)aValue
{
    _neutralValue = aValue;
    _hasNeutralValue = YES;
}

- (double)_neutralValue
{
    return _hasNeutralValue ? _neutralValue : [self minValue];
}

/*
    How strongly the filled part of the bar is tinted. Apple documents that
    automatic tints a slider without tick marks and leaves a slider with
    tick marks untinted.
*/
- (void)_setTintProminence:(CPTintProminence)aProminence
{
    _tintProminence = aProminence;
}

- (CPTintProminence)_tintProminence
{
    return _tintProminence;
}

@end
