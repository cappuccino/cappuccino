/*
    The theme values of the title bar (_CPTitleableWindowView).

    The title field and the background of the view are updated when their theme values may change: at init, when the
    theme or the theme state (key or main window) changes, and when a theme value is set. These tests build their
    themes in code, so they depend on no real theme.
*/

@import <AppKit/AppKit.j>

@implementation CPTitleableWindowViewThemeTest : OJTestCase
{
    CPWindow                theWindow;
    _CPTitleableWindowView  windowView;
    CPTextField             titleField;
    CPColor                 normalColor;
    CPColor                 keyColor;
    CPColor                 bezelColor;
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    normalColor = [CPColor grayColor];
    keyColor = [CPColor blackColor];
    bezelColor = [CPColor whiteColor];

    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 300, 200) styleMask:CPTitledWindowMask];
    windowView = [theWindow _windowView];
    titleField = windowView._titleField;
}

// A theme of the class of the window view, with a title color for the key window state.
- (CPTheme)themeNamed:(CPString)aName
{
    var theme = [[CPTheme alloc] initWithName:aName],
        template = [[[windowView class] alloc] initWithFrame:CGRectMake(0, 0, 100, 100) styleMask:CPTitledWindowMask];

    [template setValue:normalColor forThemeAttribute:@"title-text-color"];
    [template setValue:keyColor forThemeAttribute:@"title-text-color" inState:CPThemeStateKeyWindow];
    [template setValue:CPRightTextAlignment forThemeAttribute:@"title-alignment"];
    [template setValue:bezelColor forThemeAttribute:@"bezel-color"];
    [theme takeThemeFromObject:template];

    return theme;
}

- (void)testTheTitleAndTheBackgroundFollowANewTheme
{
    [self assertTrue:[windowView isKindOfClass:[_CPTitleableWindowView class]]];

    [windowView setTheme:[self themeNamed:@"titleable-window-view-theme"]];

    [self assert:normalColor equals:[titleField textColor]];
    [self assert:CPRightTextAlignment equals:[titleField alignment]];
    [self assert:bezelColor equals:[windowView backgroundColor]];
}

- (void)testTheTitleColorFollowsTheKeyWindowState
{
    [windowView setTheme:[self themeNamed:@"titleable-window-view-theme"]];

    [windowView setThemeState:CPThemeStateKeyWindow];
    [self assert:keyColor equals:[titleField textColor]];

    [windowView unsetThemeState:CPThemeStateKeyWindow];
    [self assert:normalColor equals:[titleField textColor]];
}

- (void)testTheValuesSetOnTheWindowViewAreAppliedToTheTitle
{
    var red = [CPColor redColor],
        blue = [CPColor blueColor],
        green = [CPColor greenColor];

    [windowView setValue:red forThemeAttribute:@"title-text-color"];
    [self assert:red equals:[titleField textColor]];

    [windowView setValue:[CPFont boldSystemFontOfSize:20] forThemeAttribute:@"title-font"];
    [self assertTrue:[titleField font] === [CPFont boldSystemFontOfSize:20]];

    // In the current state, then in states including the current one.
    [windowView setThemeState:CPThemeStateKeyWindow];
    [windowView setValue:blue forThemeAttribute:@"title-text-color" inState:CPThemeStateKeyWindow];
    [self assert:blue equals:[titleField textColor]];

    [windowView setValue:green forThemeAttribute:@"title-text-color" inStates:[CPThemeStateKeyWindow]];
    [self assert:green equals:[titleField textColor]];

    [windowView setValue:bezelColor forThemeAttribute:@"bezel-color"];
    [self assert:bezelColor equals:[windowView backgroundColor]];
}

@end
