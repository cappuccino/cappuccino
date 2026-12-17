/* _CPDatePickerDayViewTextField.j
* AppKit
*
* Created by Alexandre Wilhelm
* Copyright 2012 <alexandre.wilhelmfr@gmail.com>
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

@import <Foundation/Foundation.j>

@import "CPTextField.j"

@implementation _CPDatePickerDayViewTextField : CPTextField

/*
    2026-12-17: _CPDatePickerDayViewTextField keeps the drawing it had
    before text fields drew through their cells, until it moves onto a
    cell of its own.
*/
+ (BOOL)_drawsWithCell
{
    return NO;
}

+ (CPString)defaultThemeClass
{
    return @"datePickerDayViewTextField";
}

+ (CPDictionary)themeAttributes
{
    return @{
             @"min-size": CGSizeMakeZero(),
             @"content-inset": CGInsetMakeZero(),
             @"text-color": [CPColor blackColor],
             @"text-shadow-color": [CPColor clearColor],
             @"text-shadow-offset": CGSizeMakeZero(),
             @"font": [CPNull null],
             @"vertical-alignment": CPCenterVerticalTextAlignment,
             @"alignment": CPCenterTextAlignment,
             };
}

@end

