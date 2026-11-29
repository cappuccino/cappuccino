/*
 * AppController.j
 * ChildWindowsTest
 *
 * Created on November 29, 2026.
 * Copyright 2026.
 */

/*
    Autosize windows (autoresizing masks, no constraints) opened from a window using constraint based layout.

    The main window uses Auto Layout. Each button opens another kind of window whose content only uses autoresizing masks:
    panel, modal dialog, sheet, alerts, popovers, child window, menus, combo box and token field lists, tooltip, color panel.

    What to check for each case:
    1. The content is laid out with its autoresizing masks: the gray box is inset by 10 px from every edge, the text field
       spans the width at the top, the button stays in the bottom right corner. Resize the window when it is resizable.
    2. "Inspect windows" lists the windows of the application: only the main window should have a layout engine
       ("engine: YES"). An autosize window opened from the main window should not get one ("engine: no").
    3. The main window keeps its layout (the buttons and labels stay in place) after the other window is closed,
       and when it is resized while the other window is open.
*/

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

var AutosizeContentSize = CGSizeMake(320, 200);

@implementation AppController : CPObject
{
    CPWindow    theWindow;
    CPTextField statusLabel;
    CPView      lastRow;
    CPPopover   popover;
    CPPopover   resizingPopover;
    CPWindow    childWindow;
    CPWindow    modalWindow;
}

- (void)applicationDidFinishLaunching:(CPNotification)aNotification
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(40, 40, 760, 640) styleMask:CPTitledWindowMask | CPResizableWindowMask];
    [theWindow setTitle:@"Auto Layout window"];

    var contentView = [theWindow contentView];
    [contentView setIdentifier:@"contentView"];
    // The constraints below engage Auto Layout in this window (like Apple).

    var title = [CPTextField labelWithTitle:@"Autosize windows opened from this Auto Layout window. Click \"Inspect windows\" after each case."];
    [title setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:title];
    [[[title leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20] setActive:YES];
    [[[title topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:15] setActive:YES];
    lastRow = title;

    [self addRow:@"Panel" action:@selector(openPanel:) help:@"CPPanel, resizable, ordered front (not modal)."];
    [self addRow:@"Modal dialog" action:@selector(openModalDialog:) help:@"-[CPApplication runModalForWindow:], close it with OK."];
    [self addRow:@"Sheet" action:@selector(openSheet:) help:@"-[CPApplication beginSheet:modalForWindow:…] on this window."];
    [self addRow:@"Alert (modal)" action:@selector(openModalAlert:) help:@"CPAlert -runModal with an autoresizing accessory view."];
    [self addRow:@"Alert (sheet)" action:@selector(openSheetAlert:) help:@"CPAlert -beginSheetModalForWindow: on this window."];
    [self addRow:@"Popover" action:@selector(openPopover:) help:@"CPPopover (transient) relative to the button."];
    [self addRow:@"Resizing popover" action:@selector(openResizingPopover:) help:@"The content size of the popover changes after 1 s, then after 2 s."];
    [self addRow:@"Child window" action:@selector(openChildWindow:) help:@"-addChildWindow:ordered:. Move this window: the child window follows."];

    var popUpButton = [[CPPopUpButton alloc] initWithFrame:CGRectMake(0, 0, 200, 25) pullsDown:NO];
    [popUpButton addItemsWithTitles:@[@"Pop up menu", @"Second item", @"Third item with a long title"]];
    [self addRowWithControl:popUpButton help:@"Menu window (_CPMenuWindow) of a pop up button."];

    var menuView = [[MenuView alloc] initWithFrame:CGRectMake(0, 0, 200, 25)];
    [menuView setMenu:[self contextMenu]];
    [self addRowWithControl:menuView help:@"Right click: context menu (+[CPMenu popUpContextMenu:withEvent:forView:])."];

    var comboBox = [[CPComboBox alloc] initWithFrame:CGRectMake(0, 0, 200, 29)];
    [comboBox addItemsWithObjectValues:@[@"Alpha", @"Beta", @"Gamma", @"Delta", @"Epsilon", @"Zeta", @"Eta", @"Theta"]];
    [comboBox setNumberOfVisibleItems:5];
    [self addRowWithControl:comboBox help:@"List window of a combo box: click the arrow."];

    var tokenField = [[CPTokenField alloc] initWithFrame:CGRectMake(0, 0, 200, 29)];
    [tokenField setDelegate:self];
    [tokenField setPlaceholderString:@"Type a, b or c"];
    [self addRowWithControl:tokenField help:@"Autocompletion window of a token field: type a letter."];

    var toolTipButton = [CPButton buttonWithTitle:@"Tooltip"];
    [toolTipButton setToolTip:@"Tooltip window (_CPToolTip) of a view of an Auto Layout window."];
    [self addRowWithControl:toolTipButton help:@"Hover the button: tooltip window."];

    var colorWell = [[CPColorWell alloc] initWithFrame:CGRectMake(0, 0, 200, 25)];
    [self addRowWithControl:colorWell help:@"Click the color well: shared color panel (CPColorPanel)."];

    [self addRow:@"Inspect windows" action:@selector(inspectWindows:) help:@"Lists the windows: class, visible, layout engine, frame of the content view."];

    statusLabel = [CPTextField labelWithTitle:@""];
    [statusLabel setTranslatesAutoresizingMaskIntoConstraints:NO];
    [statusLabel setLineBreakMode:CPLineBreakByWordWrapping];
    [statusLabel setFont:[CPFont fontWithName:@"Menlo, Courier" size:11]];
    [statusLabel setAlignment:CPLeftTextAlignment];
    [statusLabel setVerticalAlignment:CPTopVerticalTextAlignment];
    [contentView addSubview:statusLabel];
    [[[statusLabel leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20] setActive:YES];
    [[[statusLabel rightAnchor] constraintEqualToAnchor:[contentView rightAnchor] constant:-20] setActive:YES];
    [[[statusLabel topAnchor] constraintEqualToAnchor:[lastRow bottomAnchor] constant:15] setActive:YES];
    [[[statusLabel bottomAnchor] constraintEqualToAnchor:[contentView bottomAnchor] constant:-15] setActive:YES];

    [theWindow orderFront:self];
}

// MARK: Rows of the main window (Auto Layout)

- (void)addRow:(CPString)aTitle action:(SEL)anAction help:(CPString)aHelp
{
    var button = [CPButton buttonWithTitle:aTitle];
    [button setTarget:self];
    [button setAction:anAction];

    [self addRowWithControl:button help:aHelp];
}

- (void)addRowWithControl:(CPView)aControl help:(CPString)aHelp
{
    var contentView = [theWindow contentView],
        label = [CPTextField labelWithTitle:aHelp];

    [aControl setTranslatesAutoresizingMaskIntoConstraints:NO];
    [label setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:aControl];
    [contentView addSubview:label];

    [[[aControl leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:20] setActive:YES];
    [[[aControl widthAnchor] constraintEqualToConstant:200] setActive:YES];
    [[[aControl topAnchor] constraintEqualToAnchor:[lastRow bottomAnchor] constant:8] setActive:YES];
    [[[label leftAnchor] constraintEqualToAnchor:[aControl rightAnchor] constant:12] setActive:YES];
    [[[label rightAnchor] constraintLessThanOrEqualToAnchor:[contentView rightAnchor] constant:-20] setActive:YES];
    [[[label centerYAnchor] constraintEqualToAnchor:[aControl centerYAnchor]] setActive:YES];

    lastRow = aControl;
}

// MARK: Autosize content

/*
    A view of size aSize using only autoresizing masks: a text field at the top (flexible width), a gray box inset
    by 10 px (flexible width and height) and a button in the bottom right corner (flexible left and top margins).
*/
- (CPView)autosizeContentViewWithSize:(CGSize)aSize title:(CPString)aTitle target:(id)aTarget action:(SEL)anAction
{
    var view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, aSize.width, aSize.height)];
    [view setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [self fillAutosizeView:view title:aTitle target:aTarget action:anAction];

    return view;
}

- (void)fillAutosizeView:(CPView)aView title:(CPString)aTitle target:(id)aTarget action:(SEL)anAction
{
    var bounds = [aView bounds],
        width = CGRectGetWidth(bounds),
        height = CGRectGetHeight(bounds);

    var box = [[CPView alloc] initWithFrame:CGRectMake(10, 10, width - 20, height - 20)];
    [box setBackgroundColor:[CPColor colorWithWhite:0.85 alpha:1]];
    [box setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [aView addSubview:box];

    var textField = [CPTextField textFieldWithStringValue:aTitle placeholder:@"" width:width - 40];
    [textField setFrameOrigin:CGPointMake(20, 20)];
    [textField setAutoresizingMask:CPViewWidthSizable];
    [aView addSubview:textField];

    if (anAction)
    {
        var button = [CPButton buttonWithTitle:@"OK"];
        [button setFrameOrigin:CGPointMake(width - CGRectGetWidth([button frame]) - 20, height - CGRectGetHeight([button frame]) - 20)];
        [button setAutoresizingMask:CPViewMinXMargin | CPViewMinYMargin];
        [button setTarget:aTarget];
        [button setAction:anAction];
        [aView addSubview:button];
    }
}

- (CPWindow)autosizeWindowWithStyleMask:(unsigned)aMask title:(CPString)aTitle closeAction:(SEL)anAction
{
    var window = [[CPPanel alloc] initWithContentRect:CGRectMake(0, 0, AutosizeContentSize.width, AutosizeContentSize.height) styleMask:aMask];
    [window setTitle:aTitle];
    [self fillAutosizeView:[window contentView] title:aTitle target:self action:anAction];

    return window;
}

// MARK: Cases

- (void)openPanel:(id)sender
{
    var panel = [self autosizeWindowWithStyleMask:CPTitledWindowMask | CPClosableWindowMask | CPResizableWindowMask title:@"Panel" closeAction:@selector(closeKeyWindow:)];
    [panel setMinSize:CGSizeMake(200, 150)];
    [panel center];
    [panel makeKeyAndOrderFront:self];
    [self inspectWindowsLater];
}

- (void)closeKeyWindow:(id)sender
{
    [[sender window] close];
}

- (void)openModalDialog:(id)sender
{
    modalWindow = [self autosizeWindowWithStyleMask:CPTitledWindowMask | CPResizableWindowMask title:@"Modal dialog" closeAction:@selector(stopModalDialog:)];
    [modalWindow center];
    [self inspectWindowsLater];
    [CPApp runModalForWindow:modalWindow];
}

- (void)stopModalDialog:(id)sender
{
    [CPApp stopModal];
    [modalWindow close];
    modalWindow = nil;
}

- (void)openSheet:(id)sender
{
    var sheet = [self autosizeWindowWithStyleMask:CPDocModalWindowMask | CPResizableWindowMask title:@"Sheet" closeAction:@selector(endSheet:)];
    [CPApp beginSheet:sheet modalForWindow:theWindow modalDelegate:self didEndSelector:@selector(sheetDidEnd:returnCode:contextInfo:) contextInfo:nil];
    [self inspectWindowsLater];
}

- (void)endSheet:(id)sender
{
    [CPApp endSheet:[sender window] returnCode:0];
}

- (void)sheetDidEnd:(CPWindow)aSheet returnCode:(int)aCode contextInfo:(id)contextInfo
{
    [aSheet orderOut:self];
    [self inspectWindowsLater];
}

- (CPAlert)alertWithTitle:(CPString)aTitle
{
    var alert = [CPAlert new];
    [alert setMessageText:aTitle];
    [alert setInformativeText:@"The accessory view below uses autoresizing masks."];
    [alert addButtonWithTitle:@"OK"];
    [alert addButtonWithTitle:@"Cancel"];
    [alert setAccessoryView:[self autosizeContentViewWithSize:CGSizeMake(260, 80) title:@"Accessory view" target:nil action:nil]];

    return alert;
}

- (void)openModalAlert:(id)sender
{
    [self inspectWindowsLater];
    [[self alertWithTitle:@"Modal alert"] runModalWithDidEndBlock:function(alert, returnCode)
    {
        [self inspectWindowsLater];
    }];
}

- (void)openSheetAlert:(id)sender
{
    [[self alertWithTitle:@"Sheet alert"] beginSheetModalForWindow:theWindow didEndBlock:function(alert, returnCode)
    {
        [self inspectWindowsLater];
    }];
    [self inspectWindowsLater];
}

- (CPPopover)popoverWithTitle:(CPString)aTitle
{
    var controller = [CPViewController new];
    [controller setView:[self autosizeContentViewWithSize:AutosizeContentSize title:aTitle target:self action:@selector(closePopovers:)]];

    var aPopover = [CPPopover new];
    [aPopover setContentViewController:controller];
    [aPopover setBehavior:CPPopoverBehaviorTransient];

    return aPopover;
}

- (void)openPopover:(id)sender
{
    if (!popover)
        popover = [self popoverWithTitle:@"Popover"];

    [popover showRelativeToRect:nil ofView:sender preferredEdge:CPMaxXEdge];
    [self inspectWindowsLater];
}

- (void)openResizingPopover:(id)sender
{
    if (!resizingPopover)
        resizingPopover = [self popoverWithTitle:@"Resizing popover"];

    [resizingPopover setContentSize:AutosizeContentSize];
    [resizingPopover showRelativeToRect:nil ofView:sender preferredEdge:CPMaxXEdge];

    setTimeout(function()
    {
        [resizingPopover setContentSize:CGSizeMake(420, 260)];
        [[CPRunLoop currentRunLoop] limitDateForMode:CPDefaultRunLoopMode];
    }, 1000);

    setTimeout(function()
    {
        [resizingPopover setContentSize:CGSizeMake(240, 150)];
        [[CPRunLoop currentRunLoop] limitDateForMode:CPDefaultRunLoopMode];
        [self inspectWindows:nil];
    }, 2000);
}

- (void)closePopovers:(id)sender
{
    [popover close];
    [resizingPopover close];
}

- (void)openChildWindow:(id)sender
{
    if (!childWindow)
    {
        childWindow = [self autosizeWindowWithStyleMask:CPTitledWindowMask | CPResizableWindowMask title:@"Child window" closeAction:@selector(closeChildWindow:)];
        var frame = [theWindow frame];
        [childWindow setFrameOrigin:CGPointMake(CGRectGetMaxX(frame) - 340, CGRectGetMinY(frame) + 60)];
    }

    [theWindow addChildWindow:childWindow ordered:CPWindowAbove];
    [childWindow orderFront:self];
    [self inspectWindowsLater];
}

- (void)closeChildWindow:(id)sender
{
    [theWindow removeChildWindow:childWindow];
    [childWindow orderOut:self];
    [self inspectWindowsLater];
}

- (CPMenu)contextMenu
{
    var menu = [[CPMenu alloc] initWithTitle:@"Context menu"];
    [menu addItemWithTitle:@"First item" action:nil keyEquivalent:@""];
    [menu addItemWithTitle:@"Second item with a longer title" action:nil keyEquivalent:@""];
    [menu addItem:[CPMenuItem separatorItem]];
    [menu addItemWithTitle:@"Inspect windows" action:@selector(inspectWindows:) keyEquivalent:@""];
    [[menu itemArray] makeObjectsPerformSelector:@selector(setTarget:) withObject:self];

    return menu;
}

// MARK: CPTokenField delegate

- (CPArray)tokenField:(CPTokenField)aTokenField completionsForSubstring:(CPString)aSubstring indexOfToken:(CPInteger)aTokenIndex indexOfSelectedItem:(CPInteger)aSelectedIndex
{
    var words = @[@"apple", @"apricot", @"avocado", @"banana", @"blueberry", @"cherry", @"coconut"];

    return [words filteredArrayUsingPredicate:[CPPredicate predicateWithFormat:@"SELF BEGINSWITH[c] %@", aSubstring]];
}

// MARK: Inspection

- (void)inspectWindowsLater
{
    setTimeout(function()
    {
        [self inspectWindows:nil];
        [[CPRunLoop currentRunLoop] limitDateForMode:CPDefaultRunLoopMode];
    }, 500);
}

- (void)inspectWindows:(id)sender
{
    var lines = [];

    [[CPApp windows] enumerateObjectsUsingBlock:function(aWindow, idx)
    {
        if (![aWindow isVisible])
            return;

        var engine = [aWindow _layoutEngineIfExists],
            contentFrame = [[aWindow contentView] frame];

        lines.push([CPString stringWithFormat:@"%@ \"%@\" engine: %@ content: %@%@",
                    [aWindow className],
                    [aWindow title] || @"",
                    engine ? @"YES" : @"no",
                    CPStringFromRect(contentFrame),
                    (aWindow === theWindow) ? @"  (main window)" : @""]);
    }];

    var text = @"Visible windows:\n" + lines.join(@"\n");
    [statusLabel setStringValue:text];
    CPLog.info(text);
}

@end

/*
    Shows its menu on right click (-[CPView menuForEvent:] returns -menu).
*/
@implementation MenuView : CPView

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        [self setBackgroundColor:[CPColor colorWithWhite:0.9 alpha:1]];

        var label = [CPTextField labelWithTitle:@"Right click here"];
        [label setCenter:CGPointMake(CGRectGetMidX([self bounds]), CGRectGetMidY([self bounds]))];
        [label setAutoresizingMask:CPViewMinXMargin | CPViewMaxXMargin | CPViewMinYMargin | CPViewMaxYMargin];
        [self addSubview:label];
    }

    return self;
}

@end
