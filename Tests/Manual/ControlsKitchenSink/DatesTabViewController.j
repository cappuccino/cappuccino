/*
 * DatesTabViewController.j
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

@implementation DatesTabViewController : KitchenSinkTabViewController
{
    CPDatePicker    _targetDatePicker;
    CPDatePicker    _minDatePicker;
    CPDatePicker    _maxDatePicker;
    CPCheckBox      _minDateCheckBox;
    CPCheckBox      _maxDateCheckBox;
    CPPopUpButton   _dateElementsBtn;
    CPPopUpButton   _timeElementsBtn;
    CPPopUpButton   _tzPopUpButton;
}

- (CPString)tabIdentifier
{
    return @"Dates";
}

- (CPString)tabLabel
{
    return @"Dates";
}

- (void)loadView
{
    var containerView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 560.0, 460.0)],
        bounds = [containerView bounds],
        scrollView = [[CPScrollView alloc] initWithFrame:bounds];

    [scrollView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [scrollView setAutohidesScrollers:YES];

    var contentWidth = CGRectGetWidth(bounds),
        margin = 20.0,
        innerWidth = contentWidth - (2.0 * margin),
        docView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, contentWidth, 600.0)];

    [docView setAutoresizingMask:CPViewWidthSizable];

    var currentY = margin;

    // --- TARGET BOX ---
    var targetBoxHeight = 300.0,
        targetBox = [[CPBox alloc] initWithFrame:CGRectMake(margin, currentY, innerWidth, targetBoxHeight)];

    [targetBox setTitle:@"Date Picker & Settings"];
    [targetBox setAutoresizingMask:CPViewWidthSizable];
    [docView addSubview:targetBox];

    var tContent = [targetBox contentView],
        topRowY = 15.0;

    var lblStyle = [CPTextField labelWithTitle:@"Style:"];
    [lblStyle setFrameOrigin:CGPointMake(margin, topRowY + 3.0)];
    [tContent addSubview:lblStyle];

    var stylePop = [[CPPopUpButton alloc] initWithFrame:CGRectMake(margin + 45.0, topRowY, 140.0, 24.0)];
    [stylePop addItemWithTitle:@"Text Field"];
    [stylePop addItemWithTitle:@"Stepper & Field"];
    [stylePop addItemWithTitle:@"Clock & Calendar"];
    [stylePop selectItemAtIndex:1];
    [stylePop setTarget:self];
    [stylePop setAction:@selector(changePickerStyle:)];
    [stylePop setToolTip:@"Change the visual style of the main picker below."];
    [tContent addSubview:stylePop];

    var lblZone = [CPTextField labelWithTitle:@"Zone:"];
    [lblZone setFrameOrigin:CGPointMake(margin + 210.0, topRowY + 3.0)];
    [tContent addSubview:lblZone];

    _tzPopUpButton = [[CPPopUpButton alloc] initWithFrame:CGRectMake(margin + 250.0, topRowY, 160.0, 24.0)];
    var knownZones = [CPTimeZone knownTimeZoneNames];
    [_tzPopUpButton addItemsWithTitles:knownZones];

    if ([knownZones count] > 0)
        [_tzPopUpButton selectItemAtIndex:0];

    [_tzPopUpButton setTarget:self];
    [_tzPopUpButton setAction:@selector(changeTimeZone:)];
    [_tzPopUpButton setToolTip:@"Select the time zone for the picker."];
    [tContent addSubview:_tzPopUpButton];

    var pickerY = topRowY + 40.0;
    _targetDatePicker = [[CPDatePicker alloc] initWithFrame:CGRectMake(10.0, pickerY, 200.0, 28.0)];
    [_targetDatePicker setDatePickerStyle:CPTextFieldAndStepperDatePickerStyle];
    [_targetDatePicker setDateValue:[CPDate date]];
    [_targetDatePicker setBordered:YES];
    [_targetDatePicker setBezeled:YES];
    [_targetDatePicker setDrawsBackground:YES];
    [_targetDatePicker setToolTip:@"The main Date Picker instance."];

    if ([knownZones count] > 0)
        [_targetDatePicker setTimeZone:[CPTimeZone timeZoneWithName:[knownZones objectAtIndex:0]]];

    [tContent addSubview:_targetDatePicker];

    var lblY = targetBoxHeight - 45.0,
        valLabel = [CPTextField labelWithTitle:@"Selected Value:"];
    [valLabel setFrameOrigin:CGPointMake(margin, lblY + 3.0)];
    [tContent addSubview:valLabel];

    var valDisplay = [[CPTextField alloc] initWithFrame:CGRectMake(margin + 110.0, lblY, 200.0, 24.0)];
    [valDisplay setEditable:NO];
    [valDisplay bind:CPValueBinding toObject:_targetDatePicker withKeyPath:@"dateValue" options:nil];
    [tContent addSubview:valDisplay];

    currentY += targetBoxHeight + margin;

    // --- CONFIGURATION BOX ---
    var configHeight = 220.0,
        configBox = [[CPBox alloc] initWithFrame:CGRectMake(margin, currentY, innerWidth, configHeight)];

    [configBox setTitle:@"Constraints & Layout"];
    [configBox setAutoresizingMask:CPViewWidthSizable];
    [docView addSubview:configBox];

    var cContent = [configBox contentView],
        cY = 15.0,
        cX = margin;

    var lblElem = [CPTextField labelWithTitle:@"Elements:"];
    [lblElem setFrameOrigin:CGPointMake(cX, cY + 3.0)];
    [cContent addSubview:lblElem];

    _dateElementsBtn = [[CPPopUpButton alloc] initWithFrame:CGRectMake(cX + 70.0, cY, 100.0, 24.0)];
    [_dateElementsBtn addItemWithTitle:@"No Date"];   [[_dateElementsBtn lastItem] setTag:0];
    [_dateElementsBtn addItemWithTitle:@"Yr/Mo"];     [[_dateElementsBtn lastItem] setTag:1];
    [_dateElementsBtn addItemWithTitle:@"Yr/Mo/Day"]; [[_dateElementsBtn lastItem] setTag:2];
    [_dateElementsBtn selectItemAtIndex:2];
    [_dateElementsBtn setTarget:self];
    [_dateElementsBtn setAction:@selector(updateElements:)];
    [_dateElementsBtn setToolTip:@"Choose which date components are visible."];
    [cContent addSubview:_dateElementsBtn];

    _timeElementsBtn = [[CPPopUpButton alloc] initWithFrame:CGRectMake(cX + 180.0, cY, 110.0, 24.0)];
    [_timeElementsBtn addItemWithTitle:@"No Time"];    [[_timeElementsBtn lastItem] setTag:0];
    [_timeElementsBtn addItemWithTitle:@"Hr/Min"];     [[_timeElementsBtn lastItem] setTag:1];
    [_timeElementsBtn addItemWithTitle:@"Hr/Min/Sec"]; [[_timeElementsBtn lastItem] setTag:2];
    [_timeElementsBtn selectItemAtIndex:0];
    [_timeElementsBtn setTarget:self];
    [_timeElementsBtn setAction:@selector(updateElements:)];
    [_timeElementsBtn setToolTip:@"Choose which time components are visible."];
    [cContent addSubview:_timeElementsBtn];
    cY += 40.0;

    /* A separator, as Interface Builder makes one: a separator box five points high, with no title */
    var sep = [[CPBox alloc] initWithFrame:CGRectMake(cX, cY - 2.0, innerWidth - (2.0 * cX), 5.0)];
    [sep setBoxType:CPBoxSeparator];
    [cContent addSubview:sep];
    cY += 15.0;

    _minDateCheckBox = [CPCheckBox checkBoxWithTitle:@"Min Date Constraint"];
    [_minDateCheckBox setFrameOrigin:CGPointMake(cX, cY)];
    [_minDateCheckBox setTarget:self];
    [_minDateCheckBox setAction:@selector(toggleMinDate:)];
    [_minDateCheckBox setToolTip:@"Enable minimum date constraint."];
    [cContent addSubview:_minDateCheckBox];
    cY += 25.0;

    _minDatePicker = [[CPDatePicker alloc] initWithFrame:CGRectMake(cX + 20.0, cY, 200.0, 27.0)];
    [_minDatePicker setDateValue:[CPDate dateWithTimeIntervalSinceNow:-86400.0 * 7.0]];
    [_minDatePicker setEnabled:NO];
    [_minDatePicker setTarget:self];
    [_minDatePicker setAction:@selector(updateMinDate:)];
    [_minDatePicker setToolTip:@"Set the minimum allowed date."];
    [cContent addSubview:_minDatePicker];
    cY += 40.0;

    _maxDateCheckBox = [CPCheckBox checkBoxWithTitle:@"Max Date Constraint"];
    [_maxDateCheckBox setFrameOrigin:CGPointMake(cX, cY)];
    [_maxDateCheckBox setTarget:self];
    [_maxDateCheckBox setAction:@selector(toggleMaxDate:)];
    [_maxDateCheckBox setToolTip:@"Enable maximum date constraint."];
    [cContent addSubview:_maxDateCheckBox];
    cY += 25.0;

    _maxDatePicker = [[CPDatePicker alloc] initWithFrame:CGRectMake(cX + 20.0, cY, 200.0, 27.0)];
    [_maxDatePicker setDateValue:[CPDate dateWithTimeIntervalSinceNow:86400.0 * 7.0]];
    [_maxDatePicker setEnabled:NO];
    [_maxDatePicker setTarget:self];
    [_maxDatePicker setAction:@selector(updateMaxDate:)];
    [_maxDatePicker setToolTip:@"Set the maximum allowed date."];
    [cContent addSubview:_maxDatePicker];
    cY += 40.0;

    currentY += configHeight + margin;

    [docView setFrameSize:CGSizeMake(contentWidth, currentY)];
    [scrollView setDocumentView:docView];
    [containerView addSubview:scrollView];

    [self setView:containerView];
}

- (void)synchronizeDependentControlStates
{
    if (_minDatePicker && _minDateCheckBox)
        [_minDatePicker setEnabled:([_minDateCheckBox state] === CPOnState)];

    if (_maxDatePicker && _maxDateCheckBox)
        [_maxDatePicker setEnabled:([_maxDateCheckBox state] === CPOnState)];
}

// --------------------------------------------------------------------------------
// Actions
// --------------------------------------------------------------------------------

- (void)changeTimeZone:(id)sender
{
    var idx = [sender indexOfSelectedItem],
        zones = [CPTimeZone knownTimeZoneNames];

    if (idx >= 0 && idx < [zones count])
        [_targetDatePicker setTimeZone:[CPTimeZone timeZoneWithName:[zones objectAtIndex:idx]]];
}

- (void)changePickerStyle:(id)sender
{
    var idx = [sender indexOfSelectedItem],
        style = CPTextFieldDatePickerStyle;

    if (idx === 1)
        style = CPTextFieldAndStepperDatePickerStyle;
    else if (idx === 2)
        style = CPClockAndCalendarDatePickerStyle;

    [_targetDatePicker setDatePickerStyle:style];
}

- (void)updateElements:(id)sender
{
    var elemDate = [[_dateElementsBtn selectedItem] tag],
        elemTime = [[_timeElementsBtn selectedItem] tag],
        mask = 0;

    if (elemDate === 1) mask |= CPYearMonthDatePickerElementFlag;
    if (elemDate === 2) mask |= CPYearMonthDayDatePickerElementFlag;

    if (elemTime === 1) mask |= CPHourMinuteDatePickerElementFlag;
    if (elemTime === 2) mask |= CPHourMinuteSecondDatePickerElementFlag;

    [_targetDatePicker setDatePickerElements:mask];
}

- (void)toggleMinDate:(id)sender
{
    var isOn = ([sender state] === CPOnState);
    [_minDatePicker setEnabled:isOn];
    [_targetDatePicker setMinDate:isOn ? [_minDatePicker dateValue] : nil];
}

- (void)updateMinDate:(id)sender
{
    if ([_minDatePicker isEnabled])
        [_targetDatePicker setMinDate:[_minDatePicker dateValue]];
}

- (void)toggleMaxDate:(id)sender
{
    var isOn = ([sender state] === CPOnState);
    [_maxDatePicker setEnabled:isOn];
    [_targetDatePicker setMaxDate:isOn ? [_maxDatePicker dateValue] : nil];
}

- (void)updateMaxDate:(id)sender
{
    if ([_maxDatePicker isEnabled])
        [_targetDatePicker setMaxDate:[_maxDatePicker dateValue]];
}

@end
