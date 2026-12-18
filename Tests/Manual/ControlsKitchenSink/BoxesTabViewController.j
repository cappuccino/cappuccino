/*
 * BoxesTabViewController.j
 * ControlsKitchenSink
 *
 * Copyright (c) 2026 David Richardson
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
    The Boxes tab shows one box, on the left, and the settings that Interface Builder offers
    for a box, on the right: the box type, the border type, the title position, transparency,
    and the four values of a custom box, its fill colour, border colour, border width and
    corner radius. Every combination can be set, so that each is seen as the box draws it.

    As in canonical AppKit, the four values belong to a custom box alone, whatever its border
    type; the tab gives them to the box whenever it is custom. A box of another type takes
    them from the theme.
*/

@implementation BoxesTabViewController : KitchenSinkTabViewController
{
    CPBox           _box;
    CPPopUpButton   _boxTypeButton;
    CPPopUpButton   _borderTypeButton;
    CPPopUpButton   _titlePositionButton;
    CPCheckBox      _transparentCheckBox;
    CPColorWell     _fillColorWell;
    CPColorWell     _borderColorWell;
    CPStepper       _borderWidthStepper;
    CPTextField     _borderWidthField;
    CPStepper       _cornerRadiusStepper;
    CPTextField     _cornerRadiusField;
}

- (CPString)tabIdentifier
{
    return @"Boxes";
}

- (CPString)tabLabel
{
    return @"Boxes";
}

- (void)loadView
{
    var containerView = [[KitchenSinkColumnsView alloc] initWithFrame:CGRectMake(0.0, 0.0, 560.0, 460.0)],
        margin = 15.0,
        boxTopY = 20.0,
        columnWidth = (CGRectGetWidth([containerView bounds]) - margin * 3.0) / 2.0;

    // --- The box ---

    _box = [[CPBox alloc] initWithFrame:CGRectMake(margin, boxTopY, columnWidth, 260.0)];
    [_box setTitle:@"Title"];

    var contentLabel = [CPTextField labelWithTitle:@"Content view"];
    [contentLabel setFrameOrigin:CGPointMake(10.0, 10.0)];
    [[_box contentView] addSubview:contentLabel];

    // --- The settings ---

    var settingsBox = [[CPBox alloc] initWithFrame:CGRectMake(margin * 2.0 + columnWidth, boxTopY, columnWidth, 100.0)];
    [settingsBox setTitle:@"Settings"];
    [settingsBox setTitlePosition:CPAtTop];

    var settings = [settingsBox contentView],
        innerX = 15.0,
        labelWidth = 92.0,
        controlX = innerX + labelWidth,
        controlWidth = columnWidth - controlX - innerX,
        rowPitch = 32.0,
        currentY = 15.0;

    /* Each popup's items stand in the order of the constants' values, 0 upwards */
    _boxTypeButton = [self popUpWithTitles:[@"Primary", @"Secondary", @"Separator", @"Old style", @"Custom"] label:@"Box type:" inView:settings atY:currentY labelX:innerX controlX:controlX width:controlWidth];
    [_boxTypeButton selectItemAtIndex:CPBoxCustom];
    currentY += rowPitch;

    _borderTypeButton = [self popUpWithTitles:[@"None", @"Line", @"Bezel", @"Groove"] label:@"Border type:" inView:settings atY:currentY labelX:innerX controlX:controlX width:controlWidth];
    [_borderTypeButton selectItemAtIndex:CPBezelBorder];
    currentY += rowPitch;

    _titlePositionButton = [self popUpWithTitles:[@"No title", @"Above top", @"At top", @"Below top", @"Above bottom", @"At bottom", @"Below bottom"] label:@"Title:" inView:settings atY:currentY labelX:innerX controlX:controlX width:controlWidth];
    [_titlePositionButton selectItemAtIndex:CPAtTop];
    currentY += rowPitch;

    _transparentCheckBox = [CPCheckBox checkBoxWithTitle:@"Transparent"];
    [_transparentCheckBox setTarget:self];
    [_transparentCheckBox setAction:@selector(applySettings:)];
    [_transparentCheckBox sizeToFit];
    [_transparentCheckBox setFrameOrigin:CGPointMake(controlX, currentY)];
    [settings addSubview:_transparentCheckBox];
    currentY += rowPitch;

    /* The values of a custom box */
    _fillColorWell = [self colorWellWithColor:[CPColor colorWithRed:0.85 green:0.92 blue:1.0 alpha:1.0] label:@"Fill colour:" inView:settings atY:currentY labelX:innerX controlX:controlX];
    currentY += rowPitch;

    _borderColorWell = [self colorWellWithColor:[CPColor colorWithRed:0.2 green:0.4 blue:0.8 alpha:1.0] label:@"Border colour:" inView:settings atY:currentY labelX:innerX controlX:controlX];
    currentY += rowPitch;

    _borderWidthStepper = [self stepperWithValue:2.0 maximum:10.0 label:@"Border width:" inView:settings atY:currentY labelX:innerX controlX:controlX];
    _borderWidthField = [self valueFieldBesideStepper:_borderWidthStepper inView:settings];
    currentY += rowPitch;

    _cornerRadiusStepper = [self stepperWithValue:8.0 maximum:20.0 label:@"Corner radius:" inView:settings atY:currentY labelX:innerX controlX:controlX];
    _cornerRadiusField = [self valueFieldBesideStepper:_cornerRadiusStepper inView:settings];
    currentY += rowPitch;

    var settingsHeight = currentY + 30.0;

    [settingsBox setFrameSize:CGSizeMake(columnWidth, settingsHeight)];
    [_box setFrameSize:CGSizeMake(columnWidth, settingsHeight)];

    [self applySettings:nil];

    [containerView setLeftColumn:_box rightColumn:settingsBox margin:margin];
    [self setView:containerView];
}

// --------------------------------------------------------------------------------
// Building the settings
// --------------------------------------------------------------------------------

- (CPTextField)addLabel:(CPString)aTitle inView:(CPView)aView atY:(float)y x:(float)x centredOn:(CPView)aControl
{
    var label = [CPTextField labelWithTitle:aTitle];

    [label setFrameOrigin:CGPointMake(x, ROUND(CGRectGetMidY([aControl frame]) - CGRectGetHeight([label frame]) / 2.0))];
    [aView addSubview:label];

    return label;
}

- (CPPopUpButton)popUpWithTitles:(CPArray)titles label:(CPString)aLabel inView:(CPView)aView atY:(float)y labelX:(float)labelX controlX:(float)controlX width:(float)aWidth
{
    var button = [[CPPopUpButton alloc] initWithFrame:CGRectMake(controlX, y, aWidth, 24.0) pullsDown:NO];

    [button addItemsWithTitles:titles];
    [button setTarget:self];
    [button setAction:@selector(applySettings:)];
    [button setAutoresizingMask:CPViewWidthSizable];
    [aView addSubview:button];
    [self addLabel:aLabel inView:aView atY:y x:labelX centredOn:button];

    return button;
}

- (CPColorWell)colorWellWithColor:(CPColor)aColor label:(CPString)aLabel inView:(CPView)aView atY:(float)y labelX:(float)labelX controlX:(float)controlX
{
    var well = [[CPColorWell alloc] initWithFrame:CGRectMake(controlX, y, 44.0, 24.0)];

    [well setColor:aColor];
    [well setTarget:self];
    [well setAction:@selector(applySettings:)];
    [aView addSubview:well];
    [self addLabel:aLabel inView:aView atY:y x:labelX centredOn:well];

    return well;
}

- (CPStepper)stepperWithValue:(float)aValue maximum:(float)aMaximum label:(CPString)aLabel inView:(CPView)aView atY:(float)y labelX:(float)labelX controlX:(float)controlX
{
    var stepper = [[CPStepper alloc] initWithFrame:CGRectMake(controlX, y, 19.0, 25.0)];

    [stepper setMinValue:0.0];
    [stepper setMaxValue:aMaximum];
    [stepper setDoubleValue:aValue];
    [stepper setValueWraps:NO];
    [stepper setTarget:self];
    [stepper setAction:@selector(applySettings:)];
    [aView addSubview:stepper];
    [self addLabel:aLabel inView:aView atY:y x:labelX centredOn:stepper];

    return stepper;
}

- (CPTextField)valueFieldBesideStepper:(CPStepper)aStepper inView:(CPView)aView
{
    var field = [CPTextField labelWithTitle:@"20"],
        frame = [aStepper frame];

    [field setFrameOrigin:CGPointMake(CGRectGetMaxX(frame) + 6.0, ROUND(CGRectGetMidY(frame) - CGRectGetHeight([field frame]) / 2.0))];
    [aView addSubview:field];

    return field;
}

// --------------------------------------------------------------------------------
// Applying the settings
// --------------------------------------------------------------------------------

/*
    Gives the box every setting. The four values of a custom box go to the box only while it
    is custom, as canonical AppKit makes them valid for a custom box alone.
*/
- (void)applySettings:(id)sender
{
    var boxType = [_boxTypeButton indexOfSelectedItem];

    [_box setBoxType:boxType];
    [_box setBorderType:[_borderTypeButton indexOfSelectedItem]];
    [_box setTitlePosition:[_titlePositionButton indexOfSelectedItem]];
    [_box setTransparent:[_transparentCheckBox state] === CPOnState];

    [_borderWidthField setStringValue:String([_borderWidthStepper integerValue])];
    [_cornerRadiusField setStringValue:String([_cornerRadiusStepper integerValue])];

    var isCustom = boxType === CPBoxCustom;

    [_fillColorWell setEnabled:isCustom];
    [_borderColorWell setEnabled:isCustom];
    [_borderWidthStepper setEnabled:isCustom];
    [_cornerRadiusStepper setEnabled:isCustom];

    if (isCustom)
    {
        [_box setFillColor:[_fillColorWell color]];
        [_box setBorderColor:[_borderColorWell color]];
        [_box setBorderWidth:[_borderWidthStepper doubleValue]];
        [_box setCornerRadius:[_cornerRadiusStepper doubleValue]];
    }

    [_box setNeedsDisplay:YES];
}

@end
