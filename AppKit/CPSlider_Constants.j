/*
 *  CPSlider_Constants.j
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

/*
    2026-12-16: The constants of canonical AppKit's NSSliderCell.h, with the
    same values, and the slider's theme states. They live in a file of their
    own because both CPSlider and CPSliderCell use them, and the control
    imports the cell: if the cell imported the control for the constants,
    the two files would import each other.
*/

@import "CPTheme.j"

/*!
    The shape of a slider.
*/
@typedef CPSliderType
/*! A straight bar, horizontal or vertical. */
CPSliderTypeLinear      = 0;
/*! A dial. */
CPSliderTypeCircular    = 1;

/* The names canonical AppKit used before macOS 10.12 */
CPLinearSlider          = CPSliderTypeLinear;
CPCircularSlider        = CPSliderTypeCircular;

/*!
    The side of the bar on which a slider draws its tick marks.
*/
@typedef CPTickMarkPosition
/*! Below a horizontal slider; on the trailing side of a vertical one. */
CPTickMarkPositionBelow     = 0;
/*! Above a horizontal slider; on the leading side of a vertical one. */
CPTickMarkPositionAbove     = 1;
CPTickMarkPositionLeading   = CPTickMarkPositionAbove;
CPTickMarkPositionTrailing  = CPTickMarkPositionBelow;

/* The theme states of a slider with tick marks, and of the side they are on */
CPThemeStateTickedSlider            = CPThemeState("ticked-slider");
CPThemeStateAboveLeftTickedSlider   = CPThemeState("above-left-ticked-slider");
CPThemeStateBelowRightTickedSlider  = CPThemeState("below-right-ticked-slider");
