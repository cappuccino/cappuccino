/*
 * SlidersAndIndicatorsTabViewController.j
 * ControlsKitchenSink
 *
 * Copyright (c) 2026 Daniel Böhringer, David Richardson
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

@import "KitchenSinkTabViewController.j"
@import "KitchenSinkColumnsView.j"

/*
    The Sliders & Indicators tab shows the controls that set or show a value on a scale:
    horizontal, vertical and circular sliders; a discrete level indicator; spinning and bar
    progress indicators. The steppers drive the indicators through bindings, so the tab also
    checks value bindings between controls.

    Below the three sliders, a horizontal and a vertical slider with tick marks, over the
    range 0 to 100, and the controls that set them both: the number of intervals between
    marks (0 removes the marks, and switching between none and some must keep the sliders
    working), values
    limited to the marks, the marks inside or outside the pair the two sliders form, and
    continuous actions. Both sliders are bound to one value, so moving either
    moves the other. The value field shows each action a slider sends: while dragging when
    continuous, only on press and release when not.

    As in canonical AppKit, the first mark is at the minimum and the last at the maximum, so
    the marks stand (maximum - minimum) / (marks - 1) apart: 11 marks stand 10 apart, and 10
    marks stand 11.111 apart, putting the fourth at 33.333. The stepper therefore sets
    intervals, and the sliders take one more mark: 10 intervals give 11 marks, 10 apart.
    The ends of the range, the number of marks, the spacing and the value to three places
    are shown, so that every setting can be checked by eye.
*/

@implementation SlidersAndIndicatorsTabViewController : KitchenSinkTabViewController
{
    CPSlider        _plainVerticalSlider;
    CPSlider        _tickedSlider;
    CPSlider        _verticalTickedSlider;
    CPTextField     _intervalCountField;
    CPTextField     _tickCountField;
    CPTextField     _intervalField;
    CPTextField     _valueField;
    double          _tickedValue;
}

/*
    The value the two sliders with tick marks share: both are bound to it, so moving one
    moves the other, and the value field shows the one value they hold.
*/
- (double)tickedValue
{
    return _tickedValue;
}

- (void)setTickedValue:(double)aValue
{
    _tickedValue = aValue;
}

- (CPString)tabIdentifier
{
    return @"SlidersAndIndicators";
}

- (CPString)tabLabel
{
    return @"Sliders & Indicators";
}

- (void)loadView
{
    var containerView = [[KitchenSinkColumnsView alloc] initWithFrame:CGRectMake(0.0, 0.0, 560.0, 460.0)],
        margin = 15.0,
        availableWidth = CGRectGetWidth([containerView bounds]),
        boxWidth = (availableWidth - (margin * 3.0)) / 2.0,
        innerX = 15.0,
        startY = 15.0,
        gapY = 32.0,
        controlWidth = boxWidth - (innerX * 2.0),
        fieldHeight = 25.0,
        boxTopY = 20.0;

    // --- Sliders ---
    var sliderBox = [[CPBox alloc] initWithFrame:CGRectMake(margin, boxTopY, boxWidth, 100.0)];
    [sliderBox setTitle:@"Sliders"];

    var sliderContent = [sliderBox contentView],
        currentY = startY + 5.0;

    /*
        The plain sliders and the sliders with tick marks are laid out alike, as a pair of
        scroll bars: the horizontal slider starts each pair's row and ends short of a column at
        the right, and the vertical slider runs down that column from the same row. Both
        vertical sliders share the column, and a gap separates the two pairs.
    */
    var verticalColumnWidth = 64.0,
        verticalX = innerX + controlWidth - 24.0,
        pairGap = 12.0;

    var tickSlider = [[CPSlider alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth - verticalColumnWidth, 24.0)];
    [tickSlider setToolTip:@"A horizontal slider."];
    [tickSlider setAutoresizingMask:CPViewWidthSizable];
    [sliderContent addSubview:tickSlider];

    var knob = [[CPSlider alloc] initWithFrame:CGRectMake(innerX, currentY + 25.0, 32.0, 32.0)];
    [knob setSliderType:CPCircularSlider];
    [knob setToolTip:@"CPCircularSlider (Knob)."];
    [sliderContent addSubview:knob];

    _plainVerticalSlider = [[CPSlider alloc] initWithFrame:CGRectMake(verticalX, currentY, 24.0, CGRectGetMaxY([knob frame]) - currentY)];
    [_plainVerticalSlider setToolTip:@"A vertical slider."];
    [_plainVerticalSlider setAutoresizingMask:CPViewMinXMargin];
    [sliderContent addSubview:_plainVerticalSlider];

    /* A new slider's value is 0, at the start of the bar; these start halfway */
    [tickSlider setDoubleValue:0.5];
    [_plainVerticalSlider setDoubleValue:0.5];
    [knob setDoubleValue:0.25];

    currentY = CGRectGetMaxY([_plainVerticalSlider frame]) + pairGap;

    // --- Tick marks ---

    var tickedTopY = currentY;

    _tickedSlider = [[CPSlider alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth - verticalColumnWidth, 24.0)];
    [_tickedSlider setMaxValue:100.0];
    [_tickedSlider setNumberOfTickMarks:11];
    [self setTickedValue:50.0];
    [_tickedSlider bind:CPValueBinding toObject:self withKeyPath:@"tickedValue" options:nil];
    [_tickedSlider setTarget:self];
    [_tickedSlider setAction:@selector(sliderMoved:)];
    [_tickedSlider setToolTip:@"A horizontal slider with tick marks, from 0 to 100."];
    [_tickedSlider setAutoresizingMask:CPViewWidthSizable];
    [sliderContent addSubview:_tickedSlider];

    /*
        The rows below the slider stand 12 points apart, and the texts of the stepper's row are
        centred on the stepper, so that no row crowds the slider or its neighbours.
    */
    var rowGap = 12.0,
        checkBoxPitch = 24.0;

    currentY += CGRectGetHeight([_tickedSlider frame]) + 2.0;

    /* The ends of the range, beneath the ends of the slider, so that a mark's value can be read */
    var minimumLabel = [CPTextField labelWithTitle:@"0"],
        maximumLabel = [CPTextField labelWithTitle:@"100"];

    [minimumLabel setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:minimumLabel];

    [maximumLabel setFrameOrigin:CGPointMake(CGRectGetMaxX([_tickedSlider frame]) - CGRectGetWidth([maximumLabel frame]), currentY)];
    [maximumLabel setAutoresizingMask:CPViewMinXMargin];
    [sliderContent addSubview:maximumLabel];

    currentY += CGRectGetHeight([minimumLabel frame]) + rowGap;

    /*
        The stepper sets the number of intervals the scale is divided into, the figure a
        person reasons in; the sliders take one more tick mark than intervals, since the first
        mark is at the minimum and the last at the maximum. The rows below show the number of
        marks given to the sliders, the spacing between marks and the value. Each row stands
        on its own, with its figure in line with the stepper, as the stepper's row leaves no
        room for them beside the vertical slider.
    */
    var intervalsLabel = [CPTextField labelWithTitle:@"Intervals:"],
        marksLabel = [CPTextField labelWithTitle:@"Tick marks:"],
        spacingLabel = [CPTextField labelWithTitle:@"Spacing:"],
        valueLabel = [CPTextField labelWithTitle:@"Value:"],
        figureX = innerX + 6.0 + MAX(CGRectGetWidth([intervalsLabel frame]), CGRectGetWidth([marksLabel frame]), CGRectGetWidth([spacingLabel frame]), CGRectGetWidth([valueLabel frame]));

    [intervalsLabel setFrameOrigin:CGPointMake(innerX, 0.0)];
    [sliderContent addSubview:intervalsLabel];

    var intervalsStepper = [[CPStepper alloc] initWithFrame:CGRectMake(figureX, currentY, 19.0, fieldHeight)];
    [intervalsStepper setMinValue:0.0];
    [intervalsStepper setMaxValue:10.0];
    [intervalsStepper setDoubleValue:10.0];
    [intervalsStepper setValueWraps:NO];
    [intervalsStepper setTarget:self];
    [intervalsStepper setAction:@selector(changeIntervalCount:)];
    [sliderContent addSubview:intervalsStepper];

    _intervalCountField = [CPTextField labelWithTitle:@"10"];
    [_intervalCountField setFrameOrigin:CGPointMake(CGRectGetMaxX([intervalsStepper frame]) + 6.0, 0.0)];
    [sliderContent addSubview:_intervalCountField];

    [intervalsLabel, _intervalCountField].forEach(function(aLabel)
    {
        [aLabel setFrameOrigin:CGPointMake(CGRectGetMinX([aLabel frame]), ROUND(CGRectGetMidY([intervalsStepper frame]) - CGRectGetHeight([aLabel frame]) / 2.0))];
    });

    currentY += fieldHeight + 4.0;

    [marksLabel setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:marksLabel];

    _tickCountField = [CPTextField labelWithTitle:@"11"];
    [_tickCountField setFrameOrigin:CGPointMake(figureX, currentY)];
    [sliderContent addSubview:_tickCountField];

    currentY += CGRectGetHeight([marksLabel frame]) + 4.0;

    [spacingLabel setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:spacingLabel];

    _intervalField = [CPTextField labelWithTitle:@"100.000"];
    [_intervalField setFrameOrigin:CGPointMake(figureX, currentY)];
    [sliderContent addSubview:_intervalField];

    currentY += CGRectGetHeight([spacingLabel frame]) + 4.0;

    [valueLabel setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:valueLabel];

    _valueField = [CPTextField labelWithTitle:@"100.000"];
    [_valueField setFrameOrigin:CGPointMake(figureX, currentY)];
    [sliderContent addSubview:_valueField];

    currentY += CGRectGetHeight([valueLabel frame]) + rowGap;

    var onlyMarks = [CPCheckBox checkBoxWithTitle:@"Values on tick marks only"];
    [onlyMarks setTarget:self];
    [onlyMarks setAction:@selector(toggleTickMarkValuesOnly:)];
    [onlyMarks sizeToFit];
    [onlyMarks setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:onlyMarks];
    currentY += checkBoxPitch;

    var marksOutside = [CPCheckBox checkBoxWithTitle:@"Tick marks outside"];
    [marksOutside setTarget:self];
    [marksOutside setAction:@selector(toggleTickMarksOutside:)];
    [marksOutside sizeToFit];
    [marksOutside setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:marksOutside];
    currentY += checkBoxPitch;

    var continuous = [CPCheckBox checkBoxWithTitle:@"Continuous"];
    [continuous setState:CPOnState];
    [continuous setTarget:self];
    [continuous setAction:@selector(toggleContinuous:)];
    [continuous sizeToFit];
    [continuous setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:continuous];

    /*
        The vertical slider with tick marks runs from the horizontal slider's row to the last
        check box, so that its marks are as far apart as a person can use, with the ends of its
        range beside it: the minimum at the bottom, as in canonical AppKit.
    */
    var verticalBottom = CGRectGetMaxY([continuous frame]),
        verticalTopLabel = [CPTextField labelWithTitle:@"100"],
        verticalBottomLabel = [CPTextField labelWithTitle:@"0"];

    _verticalTickedSlider = [[CPSlider alloc] initWithFrame:CGRectMake(verticalX, tickedTopY, 24.0, verticalBottom - tickedTopY)];
    [_verticalTickedSlider setVertical:YES];
    [_verticalTickedSlider setMaxValue:100.0];
    [_verticalTickedSlider setNumberOfTickMarks:11];
    [_verticalTickedSlider setTickMarkPosition:CPTickMarkPositionLeading];
    [_verticalTickedSlider bind:CPValueBinding toObject:self withKeyPath:@"tickedValue" options:nil];
    [_verticalTickedSlider setTarget:self];
    [_verticalTickedSlider setAction:@selector(sliderMoved:)];
    [_verticalTickedSlider setToolTip:@"A vertical slider with tick marks, from 0 to 100."];
    [_verticalTickedSlider setAutoresizingMask:CPViewMinXMargin];
    [sliderContent addSubview:_verticalTickedSlider];

    /* Each end label is centred on the end of the bar, half a knob in from the slider's end */
    var knobHalf = 8.0;

    [verticalTopLabel setFrameOrigin:CGPointMake(verticalX - 4.0 - CGRectGetWidth([verticalTopLabel frame]), ROUND(tickedTopY + knobHalf - CGRectGetHeight([verticalTopLabel frame]) / 2.0))];
    [verticalTopLabel setAutoresizingMask:CPViewMinXMargin];
    [sliderContent addSubview:verticalTopLabel];

    [verticalBottomLabel setFrameOrigin:CGPointMake(verticalX - 4.0 - CGRectGetWidth([verticalBottomLabel frame]), ROUND(verticalBottom - knobHalf - CGRectGetHeight([verticalBottomLabel frame]) / 2.0))];
    [verticalBottomLabel setAutoresizingMask:CPViewMinXMargin];
    [sliderContent addSubview:verticalBottomLabel];

    [self alignVerticalBars];
    [self showTickMarkFigures];

    currentY += CGRectGetHeight([continuous frame]) + rowGap;

    var sliderBoxHeight = currentY + 15.0;

    // --- Steppers and indicators ---
    var indicatorBox = [[CPBox alloc] initWithFrame:CGRectMake(margin + boxWidth + margin, boxTopY, boxWidth, 100.0)];
    [indicatorBox setTitle:@"Steppers and Indicators"];

    var indicatorContent = [indicatorBox contentView];
    currentY = startY;

    var stepperWidth = 19.0,
        alignRightX = innerX + controlWidth - stepperWidth,
        levelWidth = alignRightX - innerX - 5.0;

    var levelInd = [[CPLevelIndicator alloc] initWithFrame:CGRectMake(innerX, currentY + 2.0, levelWidth, 18.0)];
    [levelInd setMaxValue:5.0];
    [levelInd setDoubleValue:3.0];
    [levelInd setLevelIndicatorStyle:CPDiscreteCapacityLevelIndicatorStyle];
    [levelInd setToolTip:@"Visualizes a discrete level (3 out of 5)."];
    [levelInd setAutoresizingMask:CPViewWidthSizable];
    [indicatorContent addSubview:levelInd];

    var levelStepper = [[CPStepper alloc] initWithFrame:CGRectMake(alignRightX, currentY, stepperWidth, fieldHeight)];
    [levelStepper setMinValue:0.0];
    [levelStepper setMaxValue:5.0];
    [levelStepper setDoubleValue:3.0];
    [levelStepper setValueWraps:NO];
    [levelStepper setToolTip:@"Adjust the level indicator."];
    [levelStepper setAutoresizingMask:CPViewMinXMargin];
    [indicatorContent addSubview:levelStepper];
    [levelInd bind:CPValueBinding toObject:levelStepper withKeyPath:@"doubleValue" options:nil];
    currentY += gapY;

    var spinner = [[CPProgressIndicator alloc] initWithFrame:CGRectMake(innerX, currentY, 24.0, 24.0)];
    [spinner setStyle:CPProgressIndicatorSpinningStyle];
    [spinner setIndeterminate:YES];
    [spinner setControlSize:CPRegularControlSize];
    [spinner startAnimation:self];
    [spinner setToolTip:@"Indeterminate spinning indicator."];
    [indicatorContent addSubview:spinner];

    var circProg = [[CPProgressIndicator alloc] initWithFrame:CGRectMake(innerX + 40.0, currentY, 24.0, 24.0)];
    [circProg setStyle:CPProgressIndicatorSpinningStyle];
    [circProg setIndeterminate:NO];
    [circProg setControlSize:CPRegularControlSize];
    [circProg setDoubleValue:65.0];
    [circProg setMaxValue:100.0];
    [circProg setToolTip:@"Determinate circular progress."];
    [indicatorContent addSubview:circProg];

    var stepper = [[CPStepper alloc] initWithFrame:CGRectMake(alignRightX, currentY, stepperWidth, 27.0)];
    [stepper setValueWraps:NO];
    [stepper setAutorepeat:YES];
    [stepper setMinValue:0.0];
    [stepper setMaxValue:100.0];
    [stepper setDoubleValue:65.0];
    [stepper setAutoresizingMask:CPViewMinXMargin];
    [indicatorContent addSubview:stepper];

    [circProg bind:CPValueBinding toObject:stepper withKeyPath:@"doubleValue" options:nil];
    currentY += 35.0;

    var detProgress = [[CPProgressIndicator alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, 16.0)];
    [detProgress setStyle:CPProgressIndicatorBarStyle];
    [detProgress setIndeterminate:NO];
    [detProgress setMinValue:0.0];
    [detProgress setMaxValue:100.0];
    [detProgress bind:CPValueBinding toObject:stepper withKeyPath:@"doubleValue" options:nil];
    [detProgress setToolTip:@"Determinate progress bar."];
    [detProgress setAutoresizingMask:CPViewWidthSizable];
    [indicatorContent addSubview:detProgress];
    currentY += 20.0;

    var progressBar = [[CPProgressIndicator alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, 16.0)];
    [progressBar setStyle:CPProgressIndicatorBarStyle];
    [progressBar setIndeterminate:YES];
    [progressBar startAnimation:self];
    [progressBar setToolTip:@"Indeterminate progress bar."];
    [progressBar setAutoresizingMask:CPViewWidthSizable];
    [indicatorContent addSubview:progressBar];
    currentY += gapY;

    var boxHeight = MAX(sliderBoxHeight, currentY + 15.0);
    [sliderBox setFrameSize:CGSizeMake(boxWidth, boxHeight)];
    [indicatorBox setFrameSize:CGSizeMake(boxWidth, boxHeight)];

    [containerView setLeftColumn:sliderBox rightColumn:indicatorBox margin:margin];
    [self setView:containerView];
}

// --------------------------------------------------------------------------------
// Tick marks
// --------------------------------------------------------------------------------

- (void)sliderMoved:(id)sender
{
    [_valueField setStringValue:[CPString stringWithFormat:@"%.3f", [sender doubleValue]]];
}

/*
    Shows the number of intervals, the number of marks, the spacing between marks, and the
    value. With no marks there is no spacing, and it is left blank.
*/
- (void)showTickMarkFigures
{
    var count = [_tickedSlider numberOfTickMarks],
        range = [_tickedSlider maxValue] - [_tickedSlider minValue];

    [_intervalCountField setStringValue:String(MAX(count - 1, 0))];
    [_tickCountField setStringValue:String(count)];
    [_intervalField setStringValue:count < 2 ? @"" : [CPString stringWithFormat:@"%.3f", range / (count - 1)]];
    [self sliderMoved:_tickedSlider];
}

/*
    A vertical slider with tick marks moves its bar aside to make room for the marks, so the
    same frame would put its bar off the line of the plain vertical slider's bar. The slider
    with tick marks is moved sideways until the two bars line up, whenever its marks come,
    go or change sides.
*/
- (void)alignVerticalBars
{
    var plainBar = [[_plainVerticalSlider cell] barRectFlipped:YES],
        tickedBar = [[_verticalTickedSlider cell] barRectFlipped:YES],
        plainFrame = [_plainVerticalSlider frame];

    [_verticalTickedSlider setFrameOrigin:CGPointMake(CGRectGetMinX(plainFrame) + CGRectGetMidX(plainBar) - CGRectGetMidX(tickedBar), CGRectGetMinY([_verticalTickedSlider frame]))];
}

/*
    The sliders take one more mark than intervals; 0 intervals removes the tick marks.
    Switching between none and some raised before the slider moved onto its cell.
*/
- (void)changeIntervalCount:(id)sender
{
    var intervals = [sender integerValue],
        count = intervals > 0 ? intervals + 1 : 0;

    [_tickedSlider setNumberOfTickMarks:count];
    [_verticalTickedSlider setNumberOfTickMarks:count];
    [self alignVerticalBars];
    [self showTickMarkFigures];
}

- (void)toggleTickMarkValuesOnly:(id)sender
{
    var valuesOnly = [sender state] === CPOnState;

    [_tickedSlider setAllowsTickMarkValuesOnly:valuesOnly];
    [_verticalTickedSlider setAllowsTickMarkValuesOnly:valuesOnly];
    [self sliderMoved:_tickedSlider];
}

/*
    The two sliders with tick marks stand as a pair of scroll bars, the horizontal one along
    the top and the vertical one down the right, so both sets of marks go to the same side
    of the pair. Inside, the marks are below the horizontal bar and to the left of the
    vertical one, its leading side; outside, above the horizontal bar and to the right of
    the vertical one, its trailing side.
*/
- (void)toggleTickMarksOutside:(id)sender
{
    var outside = [sender state] === CPOnState;

    [_tickedSlider setTickMarkPosition:outside ? CPTickMarkPositionAbove : CPTickMarkPositionBelow];
    [_verticalTickedSlider setTickMarkPosition:outside ? CPTickMarkPositionTrailing : CPTickMarkPositionLeading];
    [self alignVerticalBars];
}

- (void)toggleContinuous:(id)sender
{
    var continuous = [sender state] === CPOnState;

    [_tickedSlider setContinuous:continuous];
    [_verticalTickedSlider setContinuous:continuous];
}

@end
