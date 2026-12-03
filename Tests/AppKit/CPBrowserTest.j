@import <AppKit/AppKit.j>

@import "BuiltThemes.j"

@class CPBrowserDelegate

@implementation CPBrowserTest : OJTestCase
{
    CPBrowser   browser;
    CPBrowserDelegate delegate;
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    browser = [[CPBrowser alloc] initWithFrame:CGRectMake(0, 0, 500, 300)];
    delegate = [CPBrowserDelegate new];
    [delegate setEntries:[".1", ".1.1", ".1.2", ".1.2.1", ".1.2.2", ".2", ".3", ".3.1"]];
    [browser setDelegate:delegate];
}

/*!
    Verify that the items are loaded into rows in their proper columns.
*/
- (void)testRows
{
    [self assert:".1" equals:[browser itemAtRow:0 inColumn:0]];
    [self assert:".2" equals:[browser itemAtRow:1 inColumn:0]];
    [self assert:".3" equals:[browser itemAtRow:2 inColumn:0]];

    // Only one column so far.
    [self assert:nil equals:[browser itemAtRow:0 inColumn:1]];

    // Drill down.
    [browser selectRowIndexes:[CPIndexSet indexSetWithIndex:0] inColumn:0];
    [browser addColumn];
    [self assert:".1.1" equals:[browser itemAtRow:0 inColumn:1]];
    [self assert:".1.2" equals:[browser itemAtRow:1 inColumn:1]];
}

/*
    The columns fill the visible height of the browser's scroll view. Where the theme
    gives a scroll view without a border a content inset, the visible height is the
    clip view's height, which is less than the browser's height.
*/
- (void)testTheColumnsFillTheVisibleHeightWhereTheScrollViewHasAContentInset
{
    var theme = BuiltThemeWithValue(@"Aristo3", CPScrollView, @"content-inset-no-border", CGInsetMake(1.0, 1.0, 1.0, 1.0)),
        previousTheme = [CPTheme defaultTheme];

    [self assertNotNull:theme message:@"The built blends hold no Aristo3 theme. Build the themes first."];
    [CPTheme setDefaultTheme:theme];

    try
    {
        var insetBrowser = [[CPBrowser alloc] initWithFrame:CGRectMake(0, 0, 500, 300)];

        [insetBrowser setDelegate:delegate];

        var scrollView = insetBrowser._horizontalScrollView,
            visibleHeight = CGRectGetHeight([[scrollView contentView] bounds]);

        [self assert:298 equals:visibleHeight message:@"The clip view leaves the content inset free"];
        [self assert:visibleHeight equals:CGRectGetHeight([[scrollView documentView] frame]) message:@"The content view has the visible height"];
        [self assert:visibleHeight equals:CGRectGetHeight([[[insetBrowser tableViewInColumn:0] enclosingScrollView] frame]) message:@"The column has the visible height"];
    }
    finally
    {
        [CPTheme setDefaultTheme:previousTheme];
    }
}

- (void)testCoding
{
    // This should preferably not crash.
    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:browser]];

    // This basic test will serve to verify that the decoded object is not broken.
    browser = decoded;
    [self testRows];
}

@end

@implementation CPBrowserDelegate : CPObject
{
    CPArray entries @accessors;
}

- (CPArray)childrenOfPrefix:(CPString)theItem
{
    if (!theItem)
        theItem = "";

    var matcher = new RegExp("^" + theItem + "\\.\\d$"),
        children = [];
    for (var i = 0; i < entries.length; i++)
        if (matcher.exec(entries[i]))
            children.push(entries[i]);

    return children;
}

- (id)browser:(id)aBrowser numberOfChildrenOfItem:(id)theItem
{
    return [[self childrenOfPrefix:theItem] count];
}

- (id)browser:(id)aBrowser child:(int)theIndex ofItem:(id)theItem
{
    return [self childrenOfPrefix:theItem][theIndex];
}

- (id)browser:(id)aBrowser objectValueForItem:(id)theItem
{
    return theItem;
}

- (id)browser:(id)aBrowser isLeafItem:(id)theItem
{
    return ![[self childrenOfPrefix:theItem] count];
}

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super init];

    if (self)
    {
        entries = [aCoder decodeObjectForKey:"entries"];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [aCoder encodeObject:entries forKey:"entries"];
}

@end
