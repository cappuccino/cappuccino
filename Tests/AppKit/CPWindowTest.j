@import <AppKit/CPWindow.j>
@import <AppKit/CPMenuItem.j>
@import <AppKit/CPPanel.j>
@import <AppKit/_CPBorderlessWindowView.j>
@import <Foundation/CPURL.j>

@implementation CPWindowTest : OJTestCase
{
    CPWindow                _window @accessors(property=window);
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    _window = [[CPWindow alloc] initWithContentRect:CGRectMake(0.0, 0.0, 1024.0, 768.0)
                                          styleMask:CPWindowNotSizable];
}

- (void)testCanAllocWindow
{
    [self assertTrue:!![self window]];
}

- (void)testThatNilIsInitialFirstResponder
{
    [self assert:nil
          equals:[[self window] initialFirstResponder]
         message:@"The initial first responder must be null"];
}

- (void)testKeyViewLoop
{
    var contentView = [[self window] contentView],
        textField = [CPTextField textFieldWithStringValue:@"" placeholder:@"" width:100.0];

    [textField setFrame:CGRectMake(100.0, 100.0, 100.0, 26.0)];
    [contentView addSubview:textField];

    var nextTextField = [CPTextField textFieldWithStringValue:@"" placeholder:@"" width:100];
    [nextTextField setFrame:CGRectMake(100.0, 200.0, 100.0, 26.0)];
    [contentView addSubview:nextTextField];

    [[self window] recalculateKeyViewLoop];

    // Test nextKeyView
    [self assert:textField
          equals:[contentView nextKeyView]
         message:@"textField should be the next key view of contentView"];

    [self assert:nextTextField
          equals:[textField nextKeyView]
         message:@"nextTextField should be the next key view of textField"];

    [self assert:contentView
          equals:[nextTextField nextKeyView]
         message:@"contentView should be the next key view of nextTextField"];

    // Test previousKeyView
    [self assert:contentView
          equals:[textField previousKeyView]
         message:@"contentView should be the previous key view of textField"];

    [self assert:textField
          equals:[nextTextField previousKeyView]
         message:@"textField should be the previous key view of nextTextField"];

    [self assert:nextTextField
          equals:[contentView previousKeyView]
         message:@"nextTextField should be the previous key view of contentView"];
}

- (void)testValiKeyViewLoop
{
    var contentView = [[self window] contentView],
        textField = [CPTextField textFieldWithStringValue:@"" placeholder:@"" width:100.0];

    [textField setFrame:CGRectMake(100.0, 100.0, 100.0, 26.0)];
    [contentView addSubview:textField];
    [[self window] recalculateKeyViewLoop];

    var nextTextField = [CPTextField textFieldWithStringValue:@"" placeholder:@"" width:100];
    [nextTextField setFrame:CGRectMake(100.0, 200.0, 100.0, 26.0)];
    [contentView addSubview:nextTextField];
    [[self window] recalculateKeyViewLoop];

    // Test nextValidKeyView
    [self assert:textField
          equals:[contentView nextValidKeyView]
         message:@"textField should be the next valid key view of contentView"];

    [self assert:nextTextField
          equals:[textField nextValidKeyView]
         message:@"nextTextField should be the next valid key view of textField"];

    [self assert:textField
          equals:[nextTextField nextValidKeyView]
         message:@"textField should be the next key valid view of nextTextField"];

    // Test previousValidKeyView
    [self assert:nextTextField
          equals:[textField previousValidKeyView]
         message:@"nextTextField should be the previous valid key view of textField"];

    [self assert:textField
          equals:[nextTextField previousValidKeyView]
         message:@"textField should be the previous key valid view of nextTextField"];

    [self assert:nextTextField
          equals:[contentView previousValidKeyView]
         message:@"nextTextField should be the previous valid key view of contentView"];
}

- (void)testRepresentedFilename
{
    /*
        representedURL and representedFilename
        are drawn from the _representedURL variable.
    */
    var aURL = @"http://www.cappuccino-project.org";

    [[self window] setRepresentedURL:[CPURL URLWithString:aURL]];
    [self assertTrue:[[[self window] representedURL] class] === [CPURL class]];
    /*
        Test for Issue 1633
        Make sure that changing it via setRepresentedFilename doesn't change the type
    */
    [[self window] setRepresentedFilename:aURL];
    [self assertTrue:[[[self window] representedURL] class] === [CPURL class]];
}

- (void)testOrderingMethod
{
    [_window orderFront:self];
    [_window orderBack:self];
    [_window orderFront:self];
    [_window orderOut:self];
}

/*
    The zoom tests supply the standard frame through the delegate. Outside a browser,
    each window has its own platform window, whose usable area follows the window.
*/
- (CPWindow)resizableWindow
{
    return [[CPWindow alloc] initWithContentRect:CGRectMake(100.0, 100.0, 400.0, 300.0)
                                       styleMask:CPTitledWindowMask | CPResizableWindowMask];
}

- (void)assertWindow:(CPWindow)aWindow hasFrame:(CGRect)aFrame
{
    [self assertTrue:CGRectEqualToRect([aWindow frame], aFrame)
             message:@"expected " + CPStringFromRect(aFrame) + " but was " + CPStringFromRect([aWindow frame])];
}

- (void)testZoomTogglesBetweenTheStandardFrameAndTheUserFrame
{
    var window = [self resizableWindow],
        standardFrame = CGRectMake(20.0, 30.0, 640.0, 480.0),
        delegate = [[CPWindowTestZoomDelegate alloc] initWithStandardFrame:standardFrame],
        userFrame = [window frame];

    [window setDelegate:delegate];

    [window zoom:self];
    [self assertWindow:window hasFrame:standardFrame];
    [self assertTrue:[window isZoomed]];

    [window zoom:self];
    [self assertWindow:window hasFrame:userFrame];
    [self assertFalse:[window isZoomed]];
}

- (void)testZoomPassesTheUsableAreaAsTheDefaultFrame
{
    var window = [self resizableWindow],
        delegate = [[CPWindowTestZoomDelegate alloc] initWithStandardFrame:CGRectMake(20.0, 30.0, 640.0, 480.0)],
        usableFrame = [[window platformWindow] usableContentFrame];

    [window setDelegate:delegate];
    [window zoom:self];

    [self assertTrue:CGRectEqualToRect([delegate defaultFrame], usableFrame)
             message:@"expected " + CPStringFromRect(usableFrame) + " but was " + CPStringFromRect([delegate defaultFrame])];
}

- (void)testWindowShouldZoomCanRefuseTheStandardFrame
{
    var window = [self resizableWindow],
        standardFrame = CGRectMake(20.0, 30.0, 640.0, 480.0),
        delegate = [[CPWindowTestZoomDelegate alloc] initWithStandardFrame:standardFrame],
        userFrame = [window frame];

    [delegate setShouldZoom:NO];
    [window setDelegate:delegate];
    [window zoom:self];

    [self assertWindow:window hasFrame:userFrame];
    [self assertTrue:CGRectEqualToRect([delegate proposedFrame], standardFrame)];
}

- (void)testZoomKeepsTheStandardFrameWithinTheMaximumSize
{
    var window = [self resizableWindow];

    [window setMaxSize:CGSizeMake(500.0, 400.0)];
    [window setDelegate:[[CPWindowTestZoomDelegate alloc] initWithStandardFrame:CGRectMake(20.0, 30.0, 640.0, 480.0)]];
    [window zoom:self];

    [self assertWindow:window hasFrame:CGRectMake(20.0, 30.0, 500.0, 400.0)];
}

- (void)testZoomWithoutAUserFrameLeavesTheStandardFrame
{
    var window = [self resizableWindow],
        standardFrame = [window frame];

    [window setDelegate:[[CPWindowTestZoomDelegate alloc] initWithStandardFrame:standardFrame]];
    [window zoom:self];

    [self assertWindow:window hasFrame:standardFrame];
    [self assertTrue:[window isZoomed]];
}

- (void)testAWindowSubclassCanSupplyTheStandardFrame
{
    var window = [[CPWindowTestZoomingWindow alloc] initWithContentRect:CGRectMake(100.0, 100.0, 400.0, 300.0)
                                                              styleMask:CPTitledWindowMask | CPResizableWindowMask];

    [window zoom:self];

    [self assertWindow:window hasFrame:CPWindowTestZoomingWindowStandardFrame];
}

- (void)testPerformZoomZoomsOnlyAResizableWindow
{
    var standardFrame = CGRectMake(20.0, 30.0, 640.0, 480.0),
        resizableWindow = [self resizableWindow],
        fixedWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(100.0, 100.0, 400.0, 300.0) styleMask:CPTitledWindowMask],
        fixedFrame = [fixedWindow frame];

    [resizableWindow setDelegate:[[CPWindowTestZoomDelegate alloc] initWithStandardFrame:standardFrame]];
    [fixedWindow setDelegate:[[CPWindowTestZoomDelegate alloc] initWithStandardFrame:standardFrame]];

    [resizableWindow performZoom:self];
    [fixedWindow performZoom:self];

    [self assertWindow:resizableWindow hasFrame:standardFrame];
    [self assertWindow:fixedWindow hasFrame:fixedFrame];
}

- (void)testZoomItemsAreEnabledOnlyForAResizableWindow
{
    var resizableWindow = [self resizableWindow],
        fixedWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(100.0, 100.0, 400.0, 300.0) styleMask:CPTitledWindowMask];

    [@selector(performZoom:), @selector(zoom:)].forEach(function(anAction)
    {
        var item = [[CPMenuItem alloc] initWithTitle:@"Zoom" action:anAction keyEquivalent:@""];

        [self assertTrue:[resizableWindow validateUserInterfaceItem:item] message:CPStringFromSelector(anAction) + " in a resizable window"];
        [self assertFalse:[fixedWindow validateUserInterfaceItem:item] message:CPStringFromSelector(anAction) + " in a window that cannot resize"];
    });
}

/*
    The title bar height comes from the default theme. This theme fixes it, so that the
    test does not depend on the theme that another test leaves as the default.
*/
- (CPTheme)themeWithTitleBarHeight:(float)aHeight
{
    var theme = [[CPTheme alloc] initWithName:@"CPWindowTestTitleBar"],
        template = [[_CPStandardWindowView alloc] initWithFrame:CGRectMake(0.0, 0.0, 400.0, 300.0) styleMask:CPTitledWindowMask];

    [template setValue:aHeight forThemeAttribute:@"title-bar-height"];
    [theme takeThemeFromObject:template];

    return theme;
}

- (void)testDoubleClickInTheTitleBarZoomsTheWindow
{
    var defaultTheme = [CPTheme defaultTheme];

    [CPTheme setDefaultTheme:[self themeWithTitleBarHeight:32.0]];

    try
    {
        var window = [self resizableWindow],
            standardFrame = CGRectMake(20.0, 30.0, 640.0, 480.0),
            event = [CPEvent mouseEventWithType:CPLeftMouseDown
                                       location:CGPointMake(200.0, 16.0)
                                  modifierFlags:0
                                      timestamp:0
                                   windowNumber:[window windowNumber]
                                        context:nil
                                    eventNumber:0
                                     clickCount:2
                                       pressure:0];

        [window setDelegate:[[CPWindowTestZoomDelegate alloc] initWithStandardFrame:standardFrame]];
        [[window _windowView] mouseDown:event];

        [self assertWindow:window hasFrame:standardFrame];
    }
    finally
    {
        [CPTheme setDefaultTheme:defaultTheme];
    }
}

/*
    There is no DOM in the test runner, so ordering a window in or out does not change its
    visibility. The minimize tests start from a window marked visible.
*/
- (CPWindow)visibleWindowWithStyleMask:(unsigned)aStyleMask
{
    var window = [[CPWindow alloc] initWithContentRect:CGRectMake(100.0, 100.0, 400.0, 300.0) styleMask:aStyleMask];

    window._isVisible = YES;

    return window;
}

- (void)testDeminiaturizeRestoresAMinimizedWindow
{
    var window = [self visibleWindowWithStyleMask:CPTitledWindowMask | CPMiniaturizableWindowMask];

    [window miniaturize:self];
    [self assertTrue:[window isMiniaturized]];

    [window deminiaturize:self];
    [self assertFalse:[window isMiniaturized]];
}

- (void)testMinimizingAndRestoringPostNotificationsInOrder
{
    var window = [self visibleWindowWithStyleMask:CPTitledWindowMask | CPMiniaturizableWindowMask],
        center = [CPNotificationCenter defaultCenter],
        names = [],
        record = function(aNotification) { names.push([aNotification name]); },
        observers = [CPWindowWillMiniaturizeNotification, CPWindowDidMiniaturizeNotification, CPWindowDidDeminiaturizeNotification].map(function(aName)
        {
            return [center addObserverForName:aName object:window queue:nil usingBlock:record];
        });

    [window miniaturize:self];
    [window miniaturize:self];
    [window deminiaturize:self];

    observers.forEach(function(anObserver) { [center removeObserver:anObserver]; });

    [self assert:[CPWindowWillMiniaturizeNotification, CPWindowDidMiniaturizeNotification, CPWindowDidDeminiaturizeNotification] equals:names];
}

- (void)testRestoringAMinimizedWindowRestoresItsFirstResponder
{
    var window = [self visibleWindowWithStyleMask:CPTitledWindowMask | CPMiniaturizableWindowMask],
        responder = [[CPWindowTestResponderView alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 100.0)];

    /*
        The window is key before it is minimized, so that restoring it does not make it key
        for the first time, which would choose a first responder of its own.
    */
    [[window contentView] addSubview:responder];
    [window makeFirstResponder:responder];
    [window makeKeyWindow];

    [window miniaturize:self];
    [window deminiaturize:self];

    [self assert:responder equals:[window firstResponder]];
}

- (void)testPerformMiniaturizeMinimizesOnlyAMiniaturizableWindow
{
    var miniaturizableWindow = [self visibleWindowWithStyleMask:CPTitledWindowMask | CPMiniaturizableWindowMask],
        fixedWindow = [self visibleWindowWithStyleMask:CPTitledWindowMask];

    [miniaturizableWindow performMiniaturize:self];
    [fixedWindow performMiniaturize:self];

    [self assertTrue:[miniaturizableWindow isMiniaturized]];
    [self assertFalse:[fixedWindow isMiniaturized]];
}

- (void)testMinimizeButtonMinimizesTheWindow
{
    var window = [self visibleWindowWithStyleMask:CPTitledWindowMask | CPMiniaturizableWindowMask],
        button = [window _windowView]._minimizeButton;

    [button sendAction:[button action] to:[button target]];

    [self assertTrue:[window isMiniaturized]];
}

- (void)testMinimizeItemsAreEnabledOnlyForAMiniaturizableWindow
{
    var miniaturizableWindow = [self visibleWindowWithStyleMask:CPTitledWindowMask | CPMiniaturizableWindowMask],
        fixedWindow = [self visibleWindowWithStyleMask:CPTitledWindowMask];

    [@selector(performMiniaturize:), @selector(miniaturize:)].forEach(function(anAction)
    {
        var item = [[CPMenuItem alloc] initWithTitle:@"Minimize" action:anAction keyEquivalent:@""];

        [self assertTrue:[miniaturizableWindow validateUserInterfaceItem:item] message:CPStringFromSelector(anAction) + " in a miniaturizable window"];
        [self assertFalse:[fixedWindow validateUserInterfaceItem:item] message:CPStringFromSelector(anAction) + " in a window that cannot minimize"];
    });
}


/*
    The steps below run the end of a sheet without the timers of
    -[CPApplication beginSheet:modalForWindow:modalDelegate:didEndSelector:contextInfo:]: the test
    makes the sheet context that -_attachSheet:modalDelegate:didEndSelector:contextInfo: makes and
    calls -_cleanupSheetWindow, which the animation out calls last.
*/
- (CPWindow)_attachTestSheetTo:(CPWindow)aParent modalDelegate:(id)aDelegate
{
    var sheet = [[CPWindow alloc] initWithContentRect:CGRectMake(0.0, 0.0, 200.0, 100.0) styleMask:CPDocModalWindowMask];

    [sheet._windowView _enableSheet:YES inWindow:aParent];
    aParent._sheetContext = {
        "sheet": sheet,
        "modalDelegate": aDelegate,
        "endSelector": @selector(sheetDidEnd:returnCode:contextInfo:),
        "contextInfo": nil,
        "returnCode": 7,
        "opened": NO,
        "isAttached": NO,
        "isClosing": YES,
        "deferDidEndSelector": YES,
        "savedConstrains": sheet._constrainsToUsableScreen
    };

    return sheet;
}

/*
    As in AppKit, the window has no attached sheet when CPWindowDidEndSheetNotification arrives
    and when the deferred did-end selector runs.
*/
- (void)testTheWindowHasNoAttachedSheetWhenTheEndOfASheetIsReported
{
    var parent = [self window],
        observer = [_CPWindowTestSheetObserver new],
        sheet = [self _attachTestSheetTo:parent modalDelegate:observer];

    [observer setWindow:parent];
    [[CPNotificationCenter defaultCenter] addObserver:observer selector:@selector(windowDidEndSheet:) name:CPWindowDidEndSheetNotification object:parent];

    [parent _cleanupSheetWindow];

    [[CPNotificationCenter defaultCenter] removeObserver:observer];

    [self assertTrue:[observer notified] message:@"the end of the sheet is reported"];
    [self assertNull:[observer sheetAtNotification] message:@"no attached sheet at the notification"];
    [self assert:sheet same:[observer endedSheet] message:@"the did-end selector receives the sheet"];
    [self assert:7 equals:[observer returnCode]];
    [self assertNull:[observer sheetAtDidEnd] message:@"no attached sheet in the did-end selector"];
}

/*
    A sheet begun while another closes waits for it; when the first one is gone, the window
    attaches the waiting sheet.
*/
- (void)testASheetBegunWhileAnotherClosesIsAttachedWhenTheFirstEnds
{
    var parent = [self window],
        observer = [_CPWindowTestSheetObserver new],
        first = [self _attachTestSheetTo:parent modalDelegate:observer],
        second = [[CPWindow alloc] initWithContentRect:CGRectMake(0.0, 0.0, 200.0, 100.0) styleMask:CPDocModalWindowMask];

    [parent _attachSheet:second modalDelegate:nil didEndSelector:nil contextInfo:nil];

    [self assert:first same:[parent attachedSheet] message:@"the second sheet waits"];

    [parent _cleanupSheetWindow];

    [self assert:second same:[parent attachedSheet] message:@"the second sheet is attached"];

    /*
        -_attachSheet:... schedules the animation in on a timer. A closing context makes that
        timer do nothing after the test.
    */
    parent._sheetContext["isClosing"] = YES;
}

// MARK: - Undo and Redo items

/*
    The Undo and Redo menu items take their titles from the undo manager: the bare command when
    there is nothing to undo or redo, and the command with the action name otherwise.
*/
- (void)testUndoAndRedoItemsNameTheChange
{
    var undoManager = [_window undoManager],
        undoItem = [[CPMenuItem alloc] initWithTitle:@"Undo" action:@selector(undo:) keyEquivalent:@""],
        redoItem = [[CPMenuItem alloc] initWithTitle:@"Redo" action:@selector(redo:) keyEquivalent:@""],
        target = [[_CPWindowTestUndoTarget alloc] initWithUndoManager:undoManager];

    [undoManager setGroupsByEvent:NO];
    [undoManager removeAllActions];

    [self assertFalse:[_window validateUserInterfaceItem:undoItem]];
    [self assert:@"Undo" equals:[undoItem title]];

    [undoManager beginUndoGrouping];
    [target removePerson:@"Person"];
    [undoManager setActionName:@"Delete"];
    [undoManager endUndoGrouping];

    [self assertTrue:[_window validateUserInterfaceItem:undoItem]];
    [self assert:@"Undo Delete" equals:[undoItem title]];
    [self assertFalse:[_window validateUserInterfaceItem:redoItem]];
    [self assert:@"Redo" equals:[redoItem title]];

    [_window undo:nil];

    [self assert:@[@"Person"] equals:[target people] message:@"the undo ran"];
    [self assertFalse:[_window validateUserInterfaceItem:undoItem]];
    [self assert:@"Undo" equals:[undoItem title]];
    [self assertTrue:[_window validateUserInterfaceItem:redoItem]];
    [self assert:@"Redo Delete" equals:[redoItem title]];
}

/*
    A titled window converts between its frame and its content rect through its window
    view. The two conversions must be inverses, or every conversion changes the content
    size. These tests use a titled window, whose window view draws a border and a divider.
*/
- (void)testATitledWindowGivesItsContentViewTheContentRectSize
{
    var window = [[CPWindow alloc] initWithContentRect:CGRectMake(196.0, 540.0, 480.0, 270.0)
                                             styleMask:CPTitledWindowMask | CPClosableWindowMask];

    [self assertTrue:CGSizeEqualToSize([[window contentView] frameSize], CGSizeMake(480.0, 270.0))
             message:@"content view size " + CPStringFromSize([[window contentView] frameSize]) + " should be {480, 270}"];
}

- (void)testATitledWindowConvertsAContentRectToAFrameAndBack
{
    var window = [[CPWindow alloc] initWithContentRect:CGRectMake(196.0, 540.0, 480.0, 270.0)
                                             styleMask:CPTitledWindowMask | CPClosableWindowMask],
        contentRect = CGRectMake(10.0, 20.0, 300.0, 200.0),
        roundTrip = [window contentRectForFrameRect:[window frameRectForContentRect:contentRect]];

    [self assertTrue:CGRectEqualToRect(roundTrip, contentRect)
             message:@"round trip " + CPStringFromRect(roundTrip) + " should be " + CPStringFromRect(contentRect)];
}

- (void)testAddingAToolbarToATitledWindowKeepsTheContentSize
{
    var window = [[CPWindow alloc] initWithContentRect:CGRectMake(196.0, 540.0, 480.0, 270.0)
                                             styleMask:CPTitledWindowMask | CPClosableWindowMask];

    [window setToolbar:[[CPToolbar alloc] initWithIdentifier:@"CPWindowTestToolbar"]];

    [self assertTrue:CGSizeEqualToSize([[window contentView] frameSize], CGSizeMake(480.0, 270.0))
             message:@"content view size " + CPStringFromSize([[window contentView] frameSize]) + " should be {480, 270}"];
}

/*
    A change of the toolbar's visibility that the user starts, with -toggleToolbarShown:,
    animates: the toolbar collapses toward its top edge and its items fade, the window frame
    follows, and the content view keeps its size throughout. A direct
    -setVisible:, a window that is not on screen and reduced motion make the change at once.
    The tests drive the animation by setting its progress. A twin window whose toolbar is
    hidden with -setVisible: gives the end state.
*/
- (CPWindow)visibleWindowWithToolbar
{
    var window = [[CPWindow alloc] initWithContentRect:CGRectMake(196.0, 540.0, 480.0, 270.0)
                                             styleMask:CPTitledWindowMask | CPClosableWindowMask];

    [window setToolbar:[[CPToolbar alloc] initWithIdentifier:@"CPWindowTestToolbar"]];

    /*
        The window is marked visible, as the minimize tests do. It is not kept inside the usable
        screen, whose size the test environment does not give.
    */
    window._isVisible = YES;
    window._constrainsToUsableScreen = NO;

    return window;
}

- (void)assertFrame:(CGRect)aFrame equals:(CGRect)anExpectedFrame message:(CPString)aMessage
{
    [self assertTrue:CGRectEqualToRect(aFrame, anExpectedFrame)
             message:aMessage + ": " + CPStringFromRect(aFrame) + " should be " + CPStringFromRect(anExpectedFrame)];
}

- (void)testTogglingTheToolbarAnimatesTheWindowFrame
{
    [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:NO];

    try
    {
        var window = [self visibleWindowWithToolbar],
            twin = [self visibleWindowWithToolbar],
            startFrame = CGRectMakeCopy([window frame]),
            contentSize = CGSizeMakeCopy([[window contentView] frameSize]),
            toolbarView = [[window toolbar] _toolbarView];

        [[twin toolbar] setVisible:NO];
        [window toggleToolbarShown:nil];

        [self assertFalse:[[window toolbar] isVisible] message:@"the toolbar is hidden at once"];
        [self assertTrue:[window._toolbarAnimation isAnimating] message:@"an animation runs"];
        [self assertFrame:[window frame] equals:startFrame message:@"before the first step, the window frame"];

        [window._toolbarAnimation setCurrentProgress:0.5];

        var height = CGRectGetHeight([window frame]);

        [self assertTrue:height < CGRectGetHeight(startFrame) && height > CGRectGetHeight([twin frame])
                 message:@"half way, the window height " + height + " lies between " + CGRectGetHeight([twin frame]) + " and " + CGRectGetHeight(startFrame)];
        [self assertTrue:CGSizeEqualToSize([[window contentView] frameSize], contentSize)
                 message:@"half way, the content view size " + CPStringFromSize([[window contentView] frameSize]) + " should be " + CPStringFromSize(contentSize)];
        [self assertFalse:[toolbarView isHidden] message:@"half way, the toolbar view shows"];

        [window._toolbarAnimation setCurrentProgress:1.0];

        [self assertFrame:[window frame] equals:[twin frame] message:@"at the end, the window frame"];
        [self assertFrame:[[window contentView] frame] equals:[[twin contentView] frame] message:@"at the end, the content view frame"];
        [self assertTrue:[toolbarView isHidden] message:@"at the end, the toolbar view is hidden"];
        [self assertFalse:!!window._toolbarAnimation message:@"at the end, no animation remains"];
    }
    finally
    {
        [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:nil];
    }
}

- (void)testShowingTheToolbarAnimatesBackToTheFrameItHadWithTheToolbar
{
    [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:NO];

    try
    {
        var window = [self visibleWindowWithToolbar],
            frameWithToolbar = CGRectMakeCopy([window frame]),
            contentFrame = CGRectMakeCopy([[window contentView] frame]);

        [[window toolbar] setVisible:NO];
        [window toggleToolbarShown:nil];

        [self assertTrue:[[window toolbar] isVisible] message:@"the toolbar is visible at once"];

        [window._toolbarAnimation setCurrentProgress:1.0];

        [self assertFrame:[window frame] equals:frameWithToolbar message:@"the window frame"];
        [self assertFrame:[[window contentView] frame] equals:contentFrame message:@"the content view frame"];
        [self assertFalse:[[[window toolbar] _toolbarView] isHidden] message:@"the toolbar view shows"];
    }
    finally
    {
        [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:nil];
    }
}

- (void)testTogglingTheToolbarAgainDuringTheAnimationReversesItFromWhereItIs
{
    [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:NO];

    try
    {
        var window = [self visibleWindowWithToolbar],
            startFrame = CGRectMakeCopy([window frame]),
            contentSize = CGSizeMakeCopy([[window contentView] frameSize]);

        [window toggleToolbarShown:nil];
        [window._toolbarAnimation setCurrentProgress:0.5];

        var midFrame = CGRectMakeCopy([window frame]);

        [window toggleToolbarShown:nil];

        [self assertFrame:[window frame] equals:midFrame message:@"after the second toggle, the window frame"];
        [self assertFrame:[window._toolbarAnimation startFrame] equals:midFrame message:@"the second animation starts from"];

        [window._toolbarAnimation setCurrentProgress:1.0];

        [self assertFrame:[window frame] equals:startFrame message:@"at the end, the window frame"];
        [self assertTrue:CGSizeEqualToSize([[window contentView] frameSize], contentSize)
                 message:@"at the end, the content view size " + CPStringFromSize([[window contentView] frameSize]) + " should be " + CPStringFromSize(contentSize)];
    }
    finally
    {
        [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:nil];
    }
}

- (void)assertToolbarChangeIsImmediateInWindow:(CPWindow)aWindow afterToggle:(Function)aToggle message:(CPString)aMessage
{
    var startHeight = CGRectGetHeight([aWindow frame]);

    aToggle();

    [self assertFalse:!!aWindow._toolbarAnimation message:aMessage + ": no animation runs"];
    [self assertTrue:CGRectGetHeight([aWindow frame]) < startHeight message:aMessage + ": the window is shorter at once"];
    [self assertTrue:[[[aWindow toolbar] _toolbarView] isHidden] message:aMessage + ": the toolbar view is hidden at once"];
}

- (void)testSettingTheToolbarVisibilityDirectlyDoesNotAnimate
{
    [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:NO];

    try
    {
        var window = [self visibleWindowWithToolbar];

        [self assertToolbarChangeIsImmediateInWindow:window afterToggle:function() { [[window toolbar] setVisible:NO]; } message:@"-setVisible:"];
    }
    finally
    {
        [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:nil];
    }
}

- (void)testTogglingTheToolbarOfAWindowThatIsNotOnScreenDoesNotAnimate
{
    [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:NO];

    try
    {
        var window = [self visibleWindowWithToolbar];

        window._isVisible = NO;

        [self assertToolbarChangeIsImmediateInWindow:window afterToggle:function() { [window toggleToolbarShown:nil]; } message:@"a window not on screen"];
    }
    finally
    {
        [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:nil];
    }
}

- (void)testUnderReducedMotionTogglingTheToolbarDoesNotAnimate
{
    [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:YES];

    try
    {
        var window = [self visibleWindowWithToolbar];

        [self assertToolbarChangeIsImmediateInWindow:window afterToggle:function() { [window toggleToolbarShown:nil]; } message:@"reduced motion"];
    }
    finally
    {
        [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:nil];
    }
}

/*
    The toolbar collapses toward its top edge as it hides, and its items fade out in proportion
    to the height it still shows. At the end it is opaque again, and hidden.
*/
- (void)testTheToolbarItemsFadeAsTheToolbarCollapses
{
    [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:NO];

    try
    {
        var window = [self visibleWindowWithToolbar],
            windowView = [window _windowView],
            toolbarView = [[window toolbar] _toolbarView],
            toolbarHeight = CGRectGetHeight([toolbarView frame]);

        [window toggleToolbarShown:nil];
        [window._toolbarAnimation setCurrentProgress:0.5];

        var shownHeight = [windowView _visibleToolbarHeight];

        [self assertTrue:shownHeight > 0.0 && shownHeight < toolbarHeight
                 message:@"half way, the shown toolbar height " + shownHeight + " lies between 0 and " + toolbarHeight];
        [self assert:shownHeight / toolbarHeight equals:[toolbarView alphaValue] message:@"half way, the toolbar view's alpha"];

        [window._toolbarAnimation setCurrentProgress:1.0];

        [self assert:1.0 equals:[toolbarView alphaValue] message:@"at the end, the toolbar view's alpha"];
    }
    finally
    {
        [[CPWorkspace sharedWorkspace] _setSystemReduceMotionOverride:nil];
    }
}

/*
    The content view lies inside the frame border that the theme draws, below the title bar
    and the 1-point divider. Under a theme with Aristo3's window values (a 31-point title bar
    and a 1-point frame border), and under the same theme with no border, a content rect
    converted to a frame and back is unchanged, and the content view has the size of the
    content rect the window was made with.
*/
- (CPTheme)themeWithTitleBarHeight:(float)aHeight frameBorderWidth:(float)aWidth
{
    var theme = [[CPTheme alloc] initWithName:@"CPWindowTestWindowValues"],
        template = [[_CPStandardWindowView alloc] initWithFrame:CGRectMake(0.0, 0.0, 400.0, 300.0) styleMask:CPTitledWindowMask];

    [template setValue:aHeight forThemeAttribute:@"title-bar-height"];
    [template setValue:aWidth forThemeAttribute:@"frame-border-width"];
    [theme takeThemeFromObject:template];

    return theme;
}

- (void)assertContentViewFrame:(CGRect)anExpectedFrame underThemeWithFrameBorderWidth:(float)aWidth
{
    var defaultTheme = [CPTheme defaultTheme];

    [CPTheme setDefaultTheme:[self themeWithTitleBarHeight:31.0 frameBorderWidth:aWidth]];

    try
    {
        var window = [[CPWindow alloc] initWithContentRect:CGRectMake(196.0, 540.0, 480.0, 270.0)
                                                 styleMask:CPTitledWindowMask | CPClosableWindowMask],
            contentRect = CGRectMake(10.0, 20.0, 300.0, 200.0),
            roundTrip = [window contentRectForFrameRect:[window frameRectForContentRect:contentRect]],
            contentFrame = [[window contentView] frame];

        [self assertTrue:CGRectEqualToRect(roundTrip, contentRect)
                 message:@"border " + aWidth + ": round trip " + CPStringFromRect(roundTrip) + " should be " + CPStringFromRect(contentRect)];
        [self assertTrue:CGRectEqualToRect(contentFrame, anExpectedFrame)
                 message:@"border " + aWidth + ": content view frame " + CPStringFromRect(contentFrame) + " should be " + CPStringFromRect(anExpectedFrame)];
    }
    finally
    {
        [CPTheme setDefaultTheme:defaultTheme];
    }
}

- (void)testATitledWindowPlacesItsContentViewInsideTheThemeFrameBorder
{
    [self assertContentViewFrame:CGRectMake(1.0, 32.0, 480.0, 270.0) underThemeWithFrameBorderWidth:1.0];
}

- (void)testATitledWindowWithNoFrameBorderInsetsItsContentViewForNone
{
    [self assertContentViewFrame:CGRectMake(0.0, 32.0, 480.0, 270.0) underThemeWithFrameBorderWidth:0.0];
}

/*
    A theme need not set every attribute. Where it sets no title bar height, a titled
    window uses the default its window view class declares: 32 points for the standard
    window view. The content view starts below the title bar and the 1-point divider, and,
    with no frame border (the default width is 0), at the left edge.
*/
- (void)testATitledWindowUsesTheDefaultTitleBarHeightWhenTheThemeSetsNone
{
    var defaultTheme = [CPTheme defaultTheme];

    [CPTheme setDefaultTheme:[[CPTheme alloc] initWithName:@"CPWindowTestNoTitleBarHeight"]];

    try
    {
        var window = [[CPWindow alloc] initWithContentRect:CGRectMake(196.0, 540.0, 480.0, 270.0)
                                                 styleMask:CPTitledWindowMask | CPClosableWindowMask],
            contentFrame = [[window contentView] frame];

        [self assert:32 equals:[_CPStandardWindowView titleBarHeight]];
        [self assertTrue:CGRectEqualToRect(contentFrame, CGRectMake(0.0, 33.0, 480.0, 270.0))
                 message:@"content view frame " + CPStringFromRect(contentFrame) + " should be {{0, 33}, {480, 270}}"];
    }
    finally
    {
        [CPTheme setDefaultTheme:defaultTheme];
    }
}

@end

/*
    A view that accepts first responder status.
*/
@implementation CPWindowTestResponderView : CPView

- (BOOL)acceptsFirstResponder
{
    return YES;
}

@end

/*
    Supplies a fixed standard frame and records the frames the window passes to it.
*/
@implementation CPWindowTestZoomDelegate : CPObject
{
    CGRect  _standardFrame;
    CGRect  _defaultFrame   @accessors(readonly, property=defaultFrame);
    CGRect  _proposedFrame  @accessors(readonly, property=proposedFrame);
    BOOL    _shouldZoom     @accessors(property=shouldZoom);
}

- (id)initWithStandardFrame:(CGRect)aFrame
{
    self = [super init];

    if (self)
    {
        _standardFrame = CGRectMakeCopy(aFrame);
        _shouldZoom = YES;
    }

    return self;
}

- (CGRect)windowWillUseStandardFrame:(CPWindow)aWindow defaultFrame:(CGRect)aFrame
{
    _defaultFrame = CGRectMakeCopy(aFrame);

    return CGRectMakeCopy(_standardFrame);
}

- (BOOL)windowShouldZoom:(CPWindow)aWindow toFrame:(CGRect)aFrame
{
    _proposedFrame = CGRectMakeCopy(aFrame);

    return _shouldZoom;
}

@end

var CPWindowTestZoomingWindowStandardFrame = CGRectMake(40.0, 50.0, 600.0, 450.0);

/*
    Supplies its own standard frame, as a window subclass may in Cocoa.
*/
@implementation CPWindowTestZoomingWindow : CPWindow

- (CGRect)windowWillUseStandardFrame:(CPWindow)aWindow defaultFrame:(CGRect)aFrame
{
    return CGRectMakeCopy(CPWindowTestZoomingWindowStandardFrame);
}

@end

/*
    Records what the window reports when a sheet ends.
*/
@implementation _CPWindowTestSheetObserver : CPObject
{
    CPWindow    window              @accessors;
    BOOL        notified            @accessors(readonly);
    CPWindow    sheetAtNotification @accessors(readonly);
    CPWindow    endedSheet          @accessors(readonly);
    int         returnCode          @accessors(readonly);
    CPWindow    sheetAtDidEnd       @accessors(readonly);
}

- (void)windowDidEndSheet:(CPNotification)aNotification
{
    notified = YES;
    sheetAtNotification = [window attachedSheet];
}

- (void)sheetDidEnd:(CPWindow)aSheet returnCode:(int)aCode contextInfo:(id)aContext
{
    endedSheet = aSheet;
    returnCode = aCode;
    sheetAtDidEnd = [window attachedSheet];
}

@end

/*
    Holds a list of people and registers the inverse of each change, so an undo leaves a redo.
*/
@implementation _CPWindowTestUndoTarget : CPObject
{
    CPUndoManager   _undoManager;
    CPArray         _people @accessors(getter=people);
}

- (id)initWithUndoManager:(CPUndoManager)anUndoManager
{
    if (self = [super init])
    {
        _undoManager = anUndoManager;
        _people = [];
    }

    return self;
}

- (void)removePerson:(CPString)aPerson
{
    [_people removeObject:aPerson];
    [[_undoManager prepareWithInvocationTarget:self] addPerson:aPerson];
}

- (void)addPerson:(CPString)aPerson
{
    [_people addObject:aPerson];
    [[_undoManager prepareWithInvocationTarget:self] removePerson:aPerson];
}

@end
