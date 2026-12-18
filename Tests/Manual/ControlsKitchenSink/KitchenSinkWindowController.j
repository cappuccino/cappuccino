/*
 * KitchenSinkWindowController.j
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

/*
    Owns one kitchen sink window and its tab view. HUD mode needs the HUD style mask, which is
    fixed when a window is created, so a change of HUD mode replaces the window and moves the tab
    view into the new window.

    The window's appearance is its own: Light, Dark, or Auto, which clears the window's
    appearance so that it follows the application. View > Appearance sets the application's
    appearance. Two windows can so show the light and the dark appearance side by side.

    A KitchenSinkToolbarController builds the toolbar. Its controls send their actions here.

    The tabs are a tab view without tabs and a tab row above it (KitchenSinkTabRow.j), a segmented
    control that shows a fixed number of tabs and offers the others in a menu. The tab view is set
    half the row's height down, and the row is centred on its top edge, where a tab view draws
    its own tabs.
*/

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

@import "KitchenSinkTabViewController.j"
@import "KitchenSinkToolbarController.j"
@import "KitchenSinkTabRow.j"
@import "ButtonsTabViewController.j"
@import "TextFieldsTabViewController.j"
@import "SlidersAndIndicatorsTabViewController.j"
@import "ColorWellsTabViewController.j"
@import "BoxesTabViewController.j"
@import "SegmentedTabViewController.j"
@import "SizesTabViewController.j"
@import "FilteringTabViewController.j"
@import "OutlineTabViewController.j"
@import "BrowserTabViewController.j"
@import "DatesTabViewController.j"
@import "LoremIpsum.j"
@import "TableExample.j"

/*
    The size of a new window. It fits the tab row with room for more tabs, and the tallest tab.
    A window with a saved frame keeps its saved size.
*/
KitchenSinkDefaultWindowSize = CGSizeMake(1060.0, 680.0);

var KitchenSinkSelectedTabKey           = @"KitchenSinkSelectedTab",
    KitchenSinkWindowStateKey           = @"KitchenSinkWindowState",
    KitchenSinkWindowAppearanceNames    = [CPAppearanceNameAqua, CPAppearanceNameDarkAqua, nil],
    KitchenSinkWindowAppearanceAuto     = 2;

@implementation KitchenSinkWindowController : CPWindowController
{
    BOOL                            _isHUD;
    BOOL                            _areControlsEnabled;
    int                             _appearanceChoice;
    CPTabView                       _tabView;
    KitchenSinkTabRow               _tabRow;
    CPArray                         _tabControllers;
    KitchenSinkToolbarController    _toolbarController;
}

- (id)initWithContentRect:(CGRect)aRect isHUD:(BOOL)isHUD enabled:(BOOL)isEnabled
{
    var styleMask = [self _styleMaskForHUD:isHUD],
        theWindow = [[CPWindow alloc] initWithContentRect:aRect styleMask:styleMask];

    self = [super initWithWindow:theWindow];

    if (self)
    {
        _isHUD = !!isHUD;
        _areControlsEnabled = !!isEnabled;
        _appearanceChoice = KitchenSinkWindowAppearanceAuto;
        _toolbarController = [[KitchenSinkToolbarController alloc] initWithWindowController:self];

        [self _configureWindow:theWindow];
        [self _buildTabs];
        [self _applyStateToTabs];
    }

    return self;
}

- (unsigned)_styleMaskForHUD:(BOOL)isHUD
{
    var mask = CPTitledWindowMask | CPClosableWindowMask | CPMiniaturizableWindowMask | CPResizableWindowMask;

    if (isHUD)
        mask |= CPHUDBackgroundWindowMask;

    return mask;
}

- (void)_updateWindowTitleForWindow:(CPWindow)aWindow
{
    var themeLabel = _isHUD ? @"HUD Theme" : @"Aristo3 Theme",
        stateLabel = _areControlsEnabled ? @"Enabled" : @"Disabled";

    [aWindow setTitle:[CPString stringWithFormat:@"%@ (%@)", themeLabel, stateLabel]];
}

- (void)_configureWindow:(CPWindow)aWindow
{
    [aWindow setMinSize:CGSizeMake(520.0, 420.0)];

    /*
        The views in the window change after it first becomes key: a tab's views enter the
        window only when the tab is selected. The window therefore rebuilds its key view loop from the views' positions whenever its views have
        changed, so Tab moves through the views of the tab on show.
    */
    [aWindow setAutorecalculatesKeyViewLoop:YES];

    [self _updateWindowTitleForWindow:aWindow];
    [self _applyAppearanceChoiceToWindow:aWindow];

    [aWindow setToolbar:[_toolbarController makeToolbarForHUD:_isHUD]];
}

- (void)_buildTabs
{
    var window = [self window],
        contentView = [window contentView],
        bounds = [contentView bounds];

    _tabView = [[CPTabView alloc] initWithFrame:bounds];
    [_tabView setTabViewType:CPNoTabsBezelBorder];

    _tabControllers = [
        [[ButtonsTabViewController alloc] init],
        [[TextFieldsTabViewController alloc] init],
        [[SlidersAndIndicatorsTabViewController alloc] init],
        [[ColorWellsTabViewController alloc] init],
        [[BoxesTabViewController alloc] init],
        [[SegmentedTabViewController alloc] init],
        [[SizesTabViewController alloc] init],
        [[FilteringTabViewController alloc] init],
        [[OutlineTabViewController alloc] init],
        [[BrowserTabViewController alloc] init],
        [[DatesTabViewController alloc] init]
    ];

    var count = [_tabControllers count];

    for (var i = 0; i < count; i++)
    {
        var controller = _tabControllers[i],
            item = [[CPTabViewItem alloc] initWithIdentifier:[controller tabIdentifier]],
            view = [controller view];

        [view setFrame:[_tabView bounds]];
        [view setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

        [item setLabel:[controller tabLabel]];
        [item setView:view];
        [_tabView addTabViewItem:item];
    }

    /*
        The tab last selected in any window is kept in the user defaults, and a new window opens
        at it, so a reload returns to the tab under test.
    */
    var savedIdentifier = [[CPUserDefaults standardUserDefaults] objectForKey:KitchenSinkSelectedTabKey];

    if (savedIdentifier && [_tabView indexOfTabViewItemWithIdentifier:savedIdentifier] !== CPNotFound)
        [_tabView selectTabViewItemWithIdentifier:savedIdentifier];

    [_tabView setDelegate:self];

    _tabRow = [[KitchenSinkTabRow alloc] initWithTabView:_tabView];
    [self _installTabsInView:contentView];
}

/*
    Places the tab view and the tab row in aView, which is the window's content view: the tab
    view fills it below half the row's height, and the row is centred on the tab view's top edge,
    above it.
*/
- (void)_installTabsInView:(CPView)aView
{
    var bounds = [aView bounds],
        row = [_tabRow control],
        rowHeight = CGRectGetHeight([row frame]),
        top = FLOOR(rowHeight / 2.0);

    [_tabView setFrame:CGRectMake(0.0, top, CGRectGetWidth(bounds), CGRectGetHeight(bounds) - top)];
    [_tabView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [aView addSubview:_tabView];

    [row setFrameOrigin:CGPointMake(FLOOR((CGRectGetWidth(bounds) - CGRectGetWidth([row frame])) / 2.0), 0.0)];
    [aView addSubview:row];
}

- (void)tabView:(CPTabView)aTabView didSelectTabViewItem:(CPTabViewItem)anItem
{
    [[CPUserDefaults standardUserDefaults] setObject:[anItem identifier] forKey:KitchenSinkSelectedTabKey];
    [_tabRow tabViewDidSelectItem];
}

- (void)_applyStateToTabs
{
    var count = [_tabControllers count];

    for (var i = 0; i < count; i++)
    {
        var controller = _tabControllers[i];
        [controller setControlsEnabled:_areControlsEnabled];
        [controller synchronizeDependentControlStates];
    }
}

- (void)_recreateWindowForHUD:(BOOL)isHUD
{
    var oldWindow = [self window],
        frame = oldWindow ? [oldWindow frame] : CGRectMake(50.0, 50.0, KitchenSinkDefaultWindowSize.width, KitchenSinkDefaultWindowSize.height),
        wasVisible = oldWindow ? [oldWindow isVisible] : YES,
        styleMask = [self _styleMaskForHUD:isHUD],
        newWindow = [[CPWindow alloc] initWithContentRect:frame styleMask:styleMask];

    if (_tabView)
    {
        [_tabView removeFromSuperview];
        [[_tabRow control] removeFromSuperview];
    }

    [self _configureWindow:newWindow];

    /*
        2026-12-07: The old window's frame was given to initWithContentRect: as a content rect.
        The frame includes the title bar and the toolbar, so each replacement window grew by their
        height. Setting the frame after the toolbar is in place keeps the outer frame, and the
        content area takes the title bar and toolbar heights of the new style.
    */
    [newWindow setFrame:frame];
    [self setWindow:newWindow];

    if (_tabView)
        [self _installTabsInView:[newWindow contentView]];

    [self _applyStateToTabs];

    if (wasVisible)
        [newWindow makeKeyAndOrderFront:self];

    if (oldWindow)
    {
        [oldWindow orderOut:self];
        [oldWindow close];
    }
}

// --------------------------------------------------------------------------------
// State Toggles & Menu Validation
// --------------------------------------------------------------------------------

- (BOOL)isHUD
{
    return _isHUD;
}

- (void)setHUD:(BOOL)flag
{
    var nextHUD = !!flag;

    if (_isHUD === nextHUD)
        return;

    _isHUD = nextHUD;
    [self _recreateWindowForHUD:_isHUD];
    [self _saveState];
}

- (BOOL)areControlsEnabled
{
    return _areControlsEnabled;
}

- (void)setControlsEnabled:(BOOL)flag
{
    var nextEnabled = !!flag;

    if (_areControlsEnabled === nextEnabled)
        return;

    _areControlsEnabled = nextEnabled;
    [self _updateWindowTitleForWindow:[self window]];
    [_toolbarController controlsEnabledDidChange];
    [self _saveState];

    var count = [_tabControllers count];
    for (var i = 0; i < count; i++)
    {
        [_tabControllers[i] setControlsEnabled:_areControlsEnabled];
        [_tabControllers[i] synchronizeDependentControlStates];
    }
}

- (IBAction)toggleControlsEnabled:(id)sender
{
    [self setControlsEnabled:!_areControlsEnabled];
}

- (IBAction)toggleHUDMode:(id)sender
{
    [self setHUD:!_isHUD];
}

// --------------------------------------------------------------------------------
// Edit Menu Actions
// --------------------------------------------------------------------------------

/*
    The Edit menu's insert items act on the text view that is the first responder, as in the
    TextEditor application. They reach this controller through the responder chain, because a
    text view does not implement them.
*/
- (CPTextView)_firstResponderTextView
{
    var responder = [[self window] firstResponder];

    return [responder isKindOfClass:[CPTextView class]] ? responder : nil;
}

- (IBAction)insertLoremIpsum:(id)sender
{
    [[self _firstResponderTextView] insertText:[LoremIpsum text]];
}

- (IBAction)insertTableExample:(id)sender
{
    [[self _firstResponderTextView] insertText:[TableExample attributedString]];
}

/*
    Reset Text Contents goes to the controller of the selected tab, if it has text to reset.
*/
- (id)_selectedTabController
{
    var identifier = [[_tabView selectedTabViewItem] identifier],
        count = [_tabControllers count];

    for (var i = 0; i < count; i++)
        if ([_tabControllers[i] tabIdentifier] === identifier)
            return _tabControllers[i];

    return nil;
}

- (IBAction)resetText:(id)sender
{
    [[self _selectedTabController] resetText:sender];
}

- (BOOL)validateMenuItem:(CPMenuItem)aMenuItem
{
    var action = [aMenuItem action];

    if (action === @selector(insertLoremIpsum:) || action === @selector(insertTableExample:))
    {
        var textView = [self _firstResponderTextView];

        return !!textView && [textView isEditable] && (action === @selector(insertLoremIpsum:) || [textView isRichText]);
    }

    if (action === @selector(resetText:))
        return [[self _selectedTabController] respondsToSelector:@selector(resetText:)];

    if (action === @selector(toggleControlsEnabled:))
    {
        [aMenuItem setState:_areControlsEnabled ? CPOnState : CPOffState];
        return YES;
    }

    if (action === @selector(toggleHUDMode:))
    {
        [aMenuItem setState:_isHUD ? CPOnState : CPOffState];
        return YES;
    }

    return YES;
}

// --------------------------------------------------------------------------------
// Toolbar Actions
// --------------------------------------------------------------------------------

/*
    The Style control's action. Segment 1 is HUD. The change replaces the window, so the control
    that sent this action closes with its window.
*/
- (void)chooseWindowStyle:(id)sender
{
    [self setHUD:[sender selectedTag] === 1];
}

/*
    The Controls switch's action. On enables the controls.
*/
- (void)chooseControlsEnabled:(id)sender
{
    [self setControlsEnabled:[sender state] === CPOnState];
}

- (int)appearanceChoice
{
    return _appearanceChoice;
}

- (void)chooseWindowAppearance:(id)sender
{
    [self setAppearanceChoice:[sender selectedTag]];
}

- (void)setAppearanceChoice:(int)aChoice
{
    _appearanceChoice = aChoice;
    [self _applyAppearanceChoiceToWindow:[self window]];
    [_toolbarController appearanceChoiceDidChange];
    [self _saveState];
}

// --------------------------------------------------------------------------------
// Saved State
// --------------------------------------------------------------------------------

/*
    The window that holds the frame autosave name keeps its state in the user defaults as well
    as its frame: HUD mode, whether its controls are enabled, and its appearance choice. The
    application opens its first window with that state, so a reload returns to the window as
    it was. Other windows keep no state.
*/
+ (CPDictionary)savedState
{
    return [[CPUserDefaults standardUserDefaults] objectForKey:KitchenSinkWindowStateKey];
}

- (void)_saveState
{
    if (![self windowFrameAutosaveName])
        return;

    var state = @{
        @"isHUD": _isHUD,
        @"areControlsEnabled": _areControlsEnabled,
        @"appearanceChoice": _appearanceChoice
    };

    [[CPUserDefaults standardUserDefaults] setObject:state forKey:KitchenSinkWindowStateKey];
}

/*
    Auto has no appearance name. The window's appearance is then nil, so the window takes the
    application's appearance.
*/
- (void)_applyAppearanceChoiceToWindow:(CPWindow)aWindow
{
    var name = KitchenSinkWindowAppearanceNames[_appearanceChoice];

    [aWindow setAppearance:name ? [CPAppearance appearanceNamed:name] : nil];
}

@end
