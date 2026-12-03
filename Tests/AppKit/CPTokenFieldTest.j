@import <AppKit/AppKit.j>

@import "BuiltThemes.j"

@class TestDelegateTokenField

@implementation CPTokenFieldTest : OJTestCase
{
    CPWindow                _theWindow;
    CPTokenField            _tokenField;
    TestDelegateTokenField  _delegate;

}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    _theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0.0, 0.0, 1024.0, 768.0)
                                             styleMask:CPWindowNotSizable];

    _tokenField = [CPTokenField new];
    _delegate = [TestDelegateTokenField new];

    [_tokenField setDelegate:_delegate];

    [[_theWindow contentView] addSubview:_tokenField];
}

- (void)tearDown
{

}

// MARK: -
// MARK: Test creation

- (void)testArchiving
{
    var tokenField = [CPTokenField new];
    [tokenField setCompletionDelay:5.0];
    [tokenField setTokenizingCharacterSet:[CPCharacterSet characterSetWithCharactersInString:@","]];

    var archived = [CPKeyedArchiver archivedDataWithRootObject:tokenField],
        unarchived = [CPKeyedUnarchiver unarchiveObjectWithData:archived];

    [self assert:[unarchived completionDelay] equals:5.0];
    [self assert:[unarchived tokenizingCharacterSet] equals:[CPCharacterSet characterSetWithCharactersInString:@","]];
}

- (void)testCreate
{
    var aWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0.0, 0.0, 1024.0, 768.0) styleMask:CPWindowNotSizable],
        tokenField = [[CPTokenField alloc] initWithFrame:CGRectMake(10, 10, 100, 28)];

    // This shouldn't crash.
    [[aWindow contentView] addSubview:tokenField];
}


/*
    The tokens wrap at the visible width of the token scroll view. Where the theme gives
    a scroll view without a border a content inset, the visible width is the clip
    view's width, so the document view must not be wider.
*/
- (void)testTheDocumentViewHasTheVisibleWidthWhereTheScrollViewHasAContentInset
{
    var theme = BuiltThemeWithValue(@"Aristo3", CPScrollView, @"content-inset-no-border", CGInsetMake(1.0, 1.0, 1.0, 1.0)),
        previousTheme = [CPTheme defaultTheme];

    [self assertNotNull:theme message:@"The built blends hold no Aristo3 theme. Build the themes first."];
    [CPTheme setDefaultTheme:theme];

    try
    {
        /*
            2026-12-03: the token field was added to the window from -setUp, which was made
            before the default theme changed and so has the theme without the inset. The
            test passed only because the scroll view read its inset from the default theme,
            not from its own. The window is now made under the theme with the inset, so the
            token field inherits that theme.
        */
        var window = [[CPWindow alloc] initWithContentRect:CGRectMake(0.0, 0.0, 1024.0, 768.0) styleMask:CPWindowNotSizable],
            tokenField = [[CPTokenField alloc] initWithFrame:CGRectMake(10, 10, 100, 28)];

        [[window contentView] addSubview:tokenField];
        [self assertTrue:[tokenField._tokenScrollView theme] === theme message:@"precondition: the token scroll view has the theme with the inset"];
        [tokenField setNeedsLayout];
        [tokenField layoutIfNeeded];

        var scrollView = tokenField._tokenScrollView,
            visibleWidth = CGRectGetWidth([[scrollView contentView] bounds]);

        [self assert:CGRectGetWidth([scrollView bounds]) - 2 equals:visibleWidth message:@"The clip view leaves the content inset free"];
        [self assert:visibleWidth equals:CGRectGetWidth([[scrollView documentView] frame]) message:@"The document view has the visible width"];
    }
    finally
    {
        [CPTheme setDefaultTheme:previousTheme];
    }
}

// MARK: -
// MARK: Test objectValue and stringValue

/*!
    This is totally different than cocoa
*/
- (void)testSetObjectValueWithString
{
    [_tokenField setObjectValue:@"Alexandre"];
    [self assert:[_tokenField stringValue] equals:""];
}

- (void)testObjectValueWithArrayOfStrings
{
    [_tokenField setObjectValue:[@"Alexandre", @"Antoine"]];
    [self assert:[_tokenField objectValue] equals:[@"Alexandre", @"Antoine"]];
}

- (void)testStringValueWithArrayOfStrings
{
    [_tokenField setObjectValue:[@"Alexandre", @"Antoine"]];
    [self assert:[_tokenField stringValue] equals:@"Alexandre,Antoine"];
}


// MARK: -
// MARK: Delegate methods

- (void)testDelegateDisplayStringForRepresentedObject
{
    [_tokenField setObjectValue:[@"Alexandre", @"Antoine"]];
    [self assert:[_delegate representedObjects] equals:[@"Alexandre", @"Antoine"]];
}

// MARK: -
// MARK: Appearance

/*
    The shared input element takes the token field's text colour when the field becomes first
    responder, outside layout, where the drawing appearance is the application's. The colour
    resolves in the field's appearance. The field holds a token: an empty field holds the
    placeholder state, which takes the placeholder's colour.
*/
- (void)testTheInputElementTextColorResolvesInTheFieldAppearance
{
    [_tokenField setObjectValue:[@"Alexandre"]];
    [_tokenField setAppearance:[CPAppearance appearanceNamed:CPAppearanceNameDarkAqua]];
    [_tokenField setTextColor:[[CPTokenFieldTestDynamicColor alloc] _initDynamicColor]];

    [self assert:CPAppearanceNameAqua equals:[[CPAppearance currentDrawingAppearance] name]];
    [self assert:[[CPColor whiteColor] cssString] equals:[_tokenField _inputElementTextColorCSSString]];
}

@end

/*
    A colour that is white in a dark appearance and black in every other.
*/
@implementation CPTokenFieldTestDynamicColor : _CPDynamicColor

- (CPColor)_valueInAppearance:(CPAppearance)anAppearance
{
    return [anAppearance name] === CPAppearanceNameDarkAqua ? [CPColor whiteColor] : [CPColor blackColor];
}

- (_CPDynamicColor)_dynamicCopy
{
    return [[CPTokenFieldTestDynamicColor alloc] _initDynamicColor];
}

@end

@implementation TestDelegateTokenField : CPObject <CPTokenFieldDelegate>
{
    CPArray _representedObjects @accessors(property=representedObjects);
}

- (id)init
{
    if (self = [super init])
    {
        _representedObjects = [];
    }

    return self;
}

- (CPString)tokenField:(CPTokenField)tokenField displayStringForRepresentedObject:(id)representedObject
{
    [_representedObjects addObject:representedObject];
    return representedObject;
}

@end
