/*
 *  CPSliderCell+Drawing.j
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
    Draws aColor, plain or CSS-based, in the element named aName that aView
    keeps for aCell, over aFrame; hides the element when there is no colour
    or no frame.
*/
function _CPSliderCellDrawColor(aView, aCell, aName, aColor, aFrame)
{
    if (!aColor || !aFrame || CGRectIsEmpty(aFrame))
    {
        _CPCellHideElement([aView _cellDrawingElement:aName forCell:aCell]);
        return;
    }

    var element = [aView _cellDrawingElement:aName forCell:aCell tagName:@"div"];

    _CPCellRestoreCSSColor(element);
    _CPCellSetElementFrame(element, aFrame);

    if ([aColor isCSSBased])
    {
        element.style.background = "";
        element.style.border = "";
        _CPCellApplyCSSColor(element, aColor, aView);
    }
    else
        _CPCellApplyPlainColor(element, aColor, YES);
}

/*
    Drawing: the bar, the knob and the tick marks. A subclass overrides
    these methods to draw a part differently.

    2026-12-16: The colours are the theme's, as CPSlider drew them before it
    moved onto its cell: the bar in "track-color", the knob in "knob-color",
    the tick marks in "tick-mark-color", and the filled part of a linear
    bar in "left-track-color", or the track fill colour once one is set.
    Apple documents that automatic tint prominence fills the bar of a slider
    without tick marks and not that of one with them; no prominence fills
    nothing, and a primary or secondary one fills either. The filled part
    runs from the neutral value to the value.
*/
@implementation CPSliderCell (Drawing)

/*!
    Draws the bar, the tick marks and the knob in aFrame of aView.
*/
- (void)drawInteriorWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    if (!aView)
        return;

    _trackRect = CGRectMakeCopy(aFrame);

    var cell = self,
        previousDrawingValues = _CPViewBeginDrawing(aView);

    try
    {
        [self _performWithActiveView:aView function:function()
        {
            [cell drawBarInside:[cell barRectFlipped:YES] flipped:YES];
            [cell drawTickMarks];
            [cell drawKnob];
        }];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

/*!
    Draws the knob in aRect of the control view.
*/
- (void)drawKnob:(CGRect)aRect
{
    var view = [self _themeView];

    if (!view)
        return;

    _CPSliderCellDrawColor(view, self, @"knob", [self _themeValue:@"knob-color"], aRect);

    /*
        2026-12-16: The knob stays in front of the bar, its filled part and the tick marks. A
        view keeps a cell's elements in the order they were made, and the filled part or a tick
        mark made after the knob, when the value first left the minimum or the tick marks
        changed, covered the knob.
    */
    var knob = [view _cellDrawingElement:@"knob" forCell:self] || [view _cellDrawingElement:@"knob-css" forCell:self];

    if (knob)
        knob.style.zIndex = 1;
}

/*!
    Draws the knob at the current value.
*/
- (void)drawKnob
{
    [self drawKnob:[self knobRectFlipped:YES]];
}

/*!
    Draws the bar in aRect of the control view, and the filled part of it.
*/
- (void)drawBarInside:(CGRect)aRect flipped:(BOOL)isFlipped
{
    var view = [self _themeView];

    if (!view)
        return;

    _CPSliderCellDrawColor(view, self, @"bar", [self _themeValue:@"track-color"], aRect);
    _CPSliderCellDrawColor(view, self, @"bar-fill", [self _fillsBar] ? (_trackFillColor || [self _themeValue:@"left-track-color"]) : nil, [self _filledBarRect]);
}

/*
    Returns YES if the bar shows its filled part, by the tint prominence.
*/
- (BOOL)_fillsBar
{
    if (_sliderType === CPSliderTypeCircular)
        return NO;

    switch (_tintProminence)
    {
        case CPTintProminenceNone:
            return NO;

        case CPTintProminencePrimary:
        case CPTintProminenceSecondary:
            return YES;

        default:
            return _numberOfTickMarks <= 0;
    }
}

/*!
    Draws the tick marks.
*/
- (void)drawTickMarks
{
    var view = [self _themeView];

    if (!view)
        return;

    var rects = [self _tickMarkRects],
        color = [self _themeValue:@"tick-mark-color"],
        count = rects.length;

    for (var i = 0; i < count; i++)
        _CPSliderCellDrawColor(view, self, @"tick-mark-" + i, color, rects[i]);

    for (var i = count; i < _drawnTickMarkCount; i++)
        _CPCellHideElement([view _cellDrawingElement:@"tick-mark-" + i forCell:self]);

    _drawnTickMarkCount = count;
}

@end
