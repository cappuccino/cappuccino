/*
 *  CPSliderCell.j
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
    CPSliderCell is divided by responsibility, as CPCell is.
    CPSliderCellCore.j holds the class, its value range and its shape; each
    other file holds a category and imports CPSliderCellCore.j. This file
    imports them all, so an import of CPSliderCell.j brings the complete
    class.
*/

@import "CPSliderCellCore.j"
@import "CPSliderCell+TickMarks.j"
@import "CPSliderCell+Geometry.j"
@import "CPSliderCell+Drawing.j"
@import "CPSliderCell+Tracking.j"
@import "CPSliderCell+ControlSupport.j"
@import "CPSliderCell+Coding.j"
