/*
 * ButtonsTabViewController.j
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
    The Buttons tab shows the button family: push buttons in three bezel styles, check boxes in
    the on, off and mixed states, a radio group, and pop-up and pull-down buttons (CPPopUpButton
    is a button). Each push button opens a window of a different kind, so the tab also checks
    alerts, HUD alerts, popovers and sheets.
*/

/*
    The content of the popover that the gradient button shows.
*/
@implementation ButtonsPopoverContentController : CPViewController
{
}

- (void)loadView
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 100.0)],
        label = [[CPTextField alloc] initWithFrame:CGRectMake(20.0, 20.0, 160.0, 60.0)];

    [label setStringValue:@"This is a standard CPPopover with transient behavior."];
    [label setFont:[CPFont systemFontOfSize:12.0]];
    [label setLineBreakMode:CPLineBreakByWordWrapping];

    [view addSubview:label];
    [self setView:view];
}

@end

@implementation ButtonsTabViewController : KitchenSinkTabViewController
{
    CPPopover           _popover;
    CPCheckBox          _mixedCheckBox;
    CPSegmentedControl  _mixedStateControl;
}

/*
    An independent control sets the mixed check box's state, Off, On or Mixed, so that each
    state's drawing can be checked by eye against the state that was set; the check box's own
    clicks move the control's selection to the state they reach.
*/
- (void)setMixedCheckBoxState:(id)sender
{
    [_mixedCheckBox setState:[CPOffState, CPOnState, CPMixedState][[sender selectedSegment]]];
}

- (void)mixedCheckBoxClicked:(id)sender
{
    var state = [sender state];

    [_mixedStateControl setSelectedSegment:state === CPMixedState ? 2 : state === CPOnState ? 1 : 0];
}

- (CPString)tabIdentifier
{
    return @"Buttons";
}

- (CPString)tabLabel
{
    return @"Buttons";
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

    // --- Push buttons ---
    var pushBox = [[CPBox alloc] initWithFrame:CGRectMake(margin, boxTopY, boxWidth, 100.0)];
    [pushBox setTitle:@"Push Buttons"];

    var pushContent = [pushBox contentView],
        currentY = startY;

    var pushButton = [[CPButton alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [pushButton setTitle:@"Push Button (Ctx Aware)"];
    [pushButton setBezelStyle:CPRoundedBezelStyle];
    [pushButton setToolTip:@"Opens a standard CPAlert, or a HUD alert when HUD mode is active."];
    [pushButton setTarget:self];
    [pushButton setAction:@selector(performPushButtonAction:)];
    [pushButton setAutoresizingMask:CPViewWidthSizable];
    [pushContent addSubview:pushButton];
    currentY += gapY;

    var gradientButton = [[CPButton alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [gradientButton setTitle:@"Gradient (Popover)"];
    [gradientButton setBezelStyle:CPSmallSquareBezelStyle];
    [gradientButton setToolTip:@"Shows a transient CPPopover anchored to this button."];
    [gradientButton setTarget:self];
    [gradientButton setAction:@selector(showPopover:)];
    [gradientButton setAutoresizingMask:CPViewWidthSizable];
    [pushContent addSubview:gradientButton];
    currentY += gapY;

    var roundRectButton = [[CPButton alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [roundRectButton setTitle:@"Round (Sheet Alert)"];
    [roundRectButton setBezelStyle:CPRoundRectBezelStyle];
    [roundRectButton setToolTip:@"Demonstrates a document-modal sheet alert attached to the window."];
    [roundRectButton setTarget:self];
    [roundRectButton setAction:@selector(showSheetAlert:)];
    [roundRectButton setAutoresizingMask:CPViewWidthSizable];
    [pushContent addSubview:roundRectButton];
    currentY += gapY;

    var pushBoxHeight = currentY + 15.0;

    // --- Check boxes, radio buttons and pop-up buttons ---
    var choiceBox = [[CPBox alloc] initWithFrame:CGRectMake(margin + boxWidth + margin, boxTopY, boxWidth, 100.0)];
    [choiceBox setTitle:@"Check Boxes, Radios and Pop-Ups"];

    var choiceContent = [choiceBox contentView];
    currentY = startY;

    /*
        One check box shows all three states. It allows the mixed state, so that a click cycles
        it from mixed to on, off and mixed again, as in canonical AppKit, and the segmented
        control beside it sets each state directly. Without allowsMixedState it was put in the
        mixed state but toggled between on and off once clicked; two further check boxes showed
        on and off fixed in place, which the control now covers.
    */
    var cbBoth = [CPCheckBox checkBoxWithTitle:@"Check box"];
    [cbBoth setFrameOrigin:CGPointMake(innerX, currentY)];
    [cbBoth setAllowsMixedState:YES];
    [cbBoth setState:CPMixedState];
    [cbBoth setToolTip:@"A checkbox that allows the mixed state: a click cycles it through mixed, on and off."];
    [cbBoth setTarget:self];
    [cbBoth setAction:@selector(mixedCheckBoxClicked:)];
    [choiceContent addSubview:cbBoth];
    _mixedCheckBox = cbBoth;

    /* The independent control that sets the check box's state, on the check box's row, beside it */
    _mixedStateControl = [[CPSegmentedControl alloc] initWithFrame:CGRectMake(CGRectGetMaxX([cbBoth frame]) + 12.0, currentY, 0.0, 24.0)];
    [_mixedStateControl setSegmentCount:3];
    [_mixedStateControl setLabel:@"Off" forSegment:0];
    [_mixedStateControl setLabel:@"On" forSegment:1];
    [_mixedStateControl setLabel:@"Mixed" forSegment:2];
    [_mixedStateControl setTarget:self];
    [_mixedStateControl setAction:@selector(setMixedCheckBoxState:)];
    [_mixedStateControl setToolTip:@"Sets the checkbox's state: off, on or mixed."];
    [_mixedStateControl sizeToFit];
    [_mixedStateControl setFrameOrigin:CGPointMake(CGRectGetMinX([_mixedStateControl frame]), ROUND(CGRectGetMidY([cbBoth frame]) - CGRectGetHeight([_mixedStateControl frame]) / 2.0))];
    [choiceContent addSubview:_mixedStateControl];
    [self mixedCheckBoxClicked:cbBoth];
    currentY += gapY;

    var radio1 = [CPRadio radioWithTitle:@"Radio A"];
    [radio1 setFrameOrigin:CGPointMake(innerX, currentY)];
    [radio1 setState:CPOnState];
    [radio1 setToolTip:@"Radio Group Option A."];
    [radio1 setTarget:self];
    [radio1 setAction:@selector(dummyAction:)];
    [choiceContent addSubview:radio1];

    var radio2 = [CPRadio radioWithTitle:@"Radio B"];
    [radio2 setFrameOrigin:CGPointMake(innerX + 80.0, currentY)];
    [radio2 setToolTip:@"Radio Group Option B."];
    [radio2 setTarget:self];
    [radio2 setAction:@selector(dummyAction:)];
    [choiceContent addSubview:radio2];
    currentY += gapY + 5.0;

    var pullDown = [[CPPopUpButton alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight) pullsDown:YES];
    [pullDown addItemWithTitle:@"Pull Down Menu"];
    [pullDown addItemWithTitle:@"Action A"];
    [pullDown addItemWithTitle:@"Action B"];
    [pullDown setToolTip:@"A Pull Down menu executes actions."];
    [pullDown setAutoresizingMask:CPViewWidthSizable];
    [choiceContent addSubview:pullDown];
    currentY += gapY;

    var popUp = [[CPPopUpButton alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight) pullsDown:NO];
    [popUp addItemWithTitle:@"PopUp Item 1"];
    [popUp addItemWithTitle:@"PopUp Item 2"];
    [popUp setToolTip:@"A Pop Up Button is for selection."];
    [popUp setAutoresizingMask:CPViewWidthSizable];
    [choiceContent addSubview:popUp];
    currentY += gapY;

    var boxHeight = MAX(pushBoxHeight, currentY + 15.0);
    [pushBox setFrameSize:CGSizeMake(boxWidth, boxHeight)];
    [choiceBox setFrameSize:CGSizeMake(boxWidth, boxHeight)];

    [containerView setLeftColumn:pushBox rightColumn:choiceBox margin:margin];
    [self setView:containerView];
}

// --------------------------------------------------------------------------------
// Actions
// --------------------------------------------------------------------------------

- (void)dummyAction:(id)sender
{
}

- (void)performPushButtonAction:(id)sender
{
    if ([self isHUD])
        [self showHUDAlert:sender];
    else
        [self showStandardAlert:sender];
}

- (void)showStandardAlert:(id)sender
{
    var alert = [[CPAlert alloc] init];
    [alert setTitle:@"Standard Alert"];
    [alert setMessageText:@"Informational Alert"];
    [alert setInformativeText:@"This is a standard CPAlert with CPInformationalAlertStyle."];
    [alert setAlertStyle:CPInformationalAlertStyle];
    [alert addButtonWithTitle:@"OK"];
    [alert runModal];
}

- (void)showHUDAlert:(id)sender
{
    var alert = [[CPAlert alloc] init];
    [alert setTitle:@"HUD Alert"];
    [alert setMessageText:@"Critical HUD Alert"];
    [alert setInformativeText:@"This alert uses CPCriticalAlertStyle with the HUD theme."];
    [alert setAlertStyle:CPCriticalAlertStyle];
    [alert setTheme:[CPTheme defaultHudTheme]];
    [alert addButtonWithTitle:@"Destroy"];
    [alert addButtonWithTitle:@"Cancel"];
    [alert runModal];
}

- (void)showSheetAlert:(id)sender
{
    var alert = [[CPAlert alloc] init];
    [alert setMessageText:@"Document Warning"];
    [alert setInformativeText:@"This is a document-modal sheet attached to the parent window."];
    [alert setAlertStyle:CPWarningAlertStyle];
    [alert addButtonWithTitle:@"Save"];
    [alert addButtonWithTitle:@"Cancel"];

    if ([self isHUD])
        [alert setTheme:[CPTheme defaultHudTheme]];

    [alert beginSheetModalForWindow:[[self view] window]
                      modalDelegate:self
                     didEndSelector:@selector(alertDidEnd:returnCode:contextInfo:)
                        contextInfo:@"SheetContext"];
}

- (void)alertDidEnd:(CPAlert)anAlert returnCode:(CPInteger)returnCode contextInfo:(id)context
{
    CPLog.info(@"Alert ended. Return Code: %d. Context: %@", returnCode, context);
}

- (void)showPopover:(id)sender
{
    if (!_popover)
    {
        _popover = [[CPPopover alloc] init];
        [_popover setContentViewController:[[ButtonsPopoverContentController alloc] init]];
        [_popover setBehavior:CPPopoverBehaviorTransient];
    }

    [_popover showRelativeToRect:[sender bounds] ofView:sender preferredEdge:CPMinYEdge];
}

@end
