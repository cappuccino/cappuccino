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

    Below the three sliders, a slider with tick marks and the controls that set them: the
    number of marks (0 removes them, and switching between none and some must keep the
    slider working), values limited to the marks, the marks above or below the bar, and
    continuous actions. The value field shows each action the slider sends: while dragging
    when continuous, only on press and release when not.
*/

@implementation SlidersAndIndicatorsTabViewController : KitchenSinkTabViewController
{
    CPSlider        _tickedSlider;
    CPTextField     _tickCountField;
    CPTextField     _valueField;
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

    var tickSlider = [[CPSlider alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth - 40.0, 24.0)];
    [tickSlider setToolTip:@"A horizontal slider."];
    [tickSlider setAutoresizingMask:CPViewWidthSizable];
    [sliderContent addSubview:tickSlider];

    var vSlider = [[CPSlider alloc] initWithFrame:CGRectMake(innerX + controlWidth - 30.0, currentY - 5.0, 24.0, 60.0)];
    [vSlider setToolTip:@"A vertical slider."];
    [vSlider setAutoresizingMask:CPViewMinXMargin];
    [sliderContent addSubview:vSlider];

    var knob = [[CPSlider alloc] initWithFrame:CGRectMake(innerX, currentY + 25.0, 32.0, 32.0)];
    [knob setSliderType:CPCircularSlider];
    [knob setToolTip:@"CPCircularSlider (Knob)."];
    [sliderContent addSubview:knob];

    /* A new slider's value is 0, at the start of the bar; these start halfway */
    [tickSlider setDoubleValue:0.5];
    [vSlider setDoubleValue:0.5];
    [knob setDoubleValue:0.25];

    currentY += 60.0;

    // --- Tick marks ---
    _tickedSlider = [[CPSlider alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, 24.0)];
    [_tickedSlider setMaxValue:100.0];
    [_tickedSlider setNumberOfTickMarks:5];
    [_tickedSlider setDoubleValue:50.0];
    [_tickedSlider setTarget:self];
    [_tickedSlider setAction:@selector(sliderMoved:)];
    [_tickedSlider setAutoresizingMask:CPViewWidthSizable];
    [sliderContent addSubview:_tickedSlider];

    /*
        The rows below the slider stand 12 points apart, and the texts of the stepper's row are
        centred on the stepper, so that no row crowds the slider or its neighbours.
    */
    var rowGap = 12.0,
        checkBoxPitch = 24.0;

    currentY += CGRectGetHeight([_tickedSlider frame]) + rowGap;

    var marksLabel = [CPTextField labelWithTitle:@"Tick marks:"];
    [marksLabel setFrameOrigin:CGPointMake(innerX, 0.0)];
    [sliderContent addSubview:marksLabel];

    var marksStepper = [[CPStepper alloc] initWithFrame:CGRectMake(CGRectGetMaxX([marksLabel frame]) + 6.0, currentY, 19.0, fieldHeight)];
    [marksStepper setMinValue:0.0];
    [marksStepper setMaxValue:11.0];
    [marksStepper setDoubleValue:5.0];
    [marksStepper setValueWraps:NO];
    [marksStepper setTarget:self];
    [marksStepper setAction:@selector(changeTickMarkCount:)];
    [sliderContent addSubview:marksStepper];

    _tickCountField = [CPTextField labelWithTitle:@"11"];
    [_tickCountField setFrameOrigin:CGPointMake(CGRectGetMaxX([marksStepper frame]) + 6.0, 0.0)];
    [_tickCountField setStringValue:@"5"];
    [sliderContent addSubview:_tickCountField];

    var valueLabel = [CPTextField labelWithTitle:@"Value:"];
    [valueLabel setFrameOrigin:CGPointMake(CGRectGetMaxX([_tickCountField frame]) + 20.0, 0.0)];
    [sliderContent addSubview:valueLabel];

    _valueField = [CPTextField labelWithTitle:@"100.00"];
    [_valueField setFrameOrigin:CGPointMake(CGRectGetMaxX([valueLabel frame]) + 6.0, 0.0)];
    [_valueField setStringValue:@"50"];
    [sliderContent addSubview:_valueField];

    [marksLabel, _tickCountField, valueLabel, _valueField].forEach(function(aLabel)
    {
        [aLabel setFrameOrigin:CGPointMake(CGRectGetMinX([aLabel frame]), ROUND(CGRectGetMidY([marksStepper frame]) - CGRectGetHeight([aLabel frame]) / 2.0))];
    });

    currentY += fieldHeight + rowGap;

    var onlyMarks = [CPCheckBox checkBoxWithTitle:@"Values on tick marks only"];
    [onlyMarks setTarget:self];
    [onlyMarks setAction:@selector(toggleTickMarkValuesOnly:)];
    [onlyMarks sizeToFit];
    [onlyMarks setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:onlyMarks];
    currentY += checkBoxPitch;

    var marksAbove = [CPCheckBox checkBoxWithTitle:@"Tick marks above the bar"];
    [marksAbove setTarget:self];
    [marksAbove setAction:@selector(toggleTickMarksAbove:)];
    [marksAbove sizeToFit];
    [marksAbove setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:marksAbove];
    currentY += checkBoxPitch;

    var continuous = [CPCheckBox checkBoxWithTitle:@"Continuous"];
    [continuous setState:CPOnState];
    [continuous setTarget:self];
    [continuous setAction:@selector(toggleContinuous:)];
    [continuous sizeToFit];
    [continuous setFrameOrigin:CGPointMake(innerX, currentY)];
    [sliderContent addSubview:continuous];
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
    [_valueField setStringValue:[CPString stringWithFormat:@"%.1f", [sender doubleValue]]];
}

/*
    0 removes the tick marks. Switching between none and some raised before the slider moved
    onto its cell.
*/
- (void)changeTickMarkCount:(id)sender
{
    var count = [sender integerValue];

    [_tickedSlider setNumberOfTickMarks:count];
    [_tickCountField setStringValue:String(count)];
    [self sliderMoved:_tickedSlider];
}

- (void)toggleTickMarkValuesOnly:(id)sender
{
    [_tickedSlider setAllowsTickMarkValuesOnly:[sender state] === CPOnState];
    [self sliderMoved:_tickedSlider];
}

- (void)toggleTickMarksAbove:(id)sender
{
    [_tickedSlider setTickMarkPosition:[sender state] === CPOnState ? CPTickMarkPositionAbove : CPTickMarkPositionBelow];
}

- (void)toggleContinuous:(id)sender
{
    [_tickedSlider setContinuous:[sender state] === CPOnState];
}

@end
