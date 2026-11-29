/*
    CPCoding of the autolayout classes: CPLayoutConstraint, the anchors, CPLayoutPoint, CPLayoutRect and the
    autolayout state of CPView. The keys and the defaults (absent keys) follow CoreAutoLayout and AppKit.
*/

@import <AppKit/AppKit.j>
@import <AppKit/CPLayoutConstraintEngine.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation CodingIntrinsicView : CPView
{
    CGSize _size;
}

+ (id)viewWithIntrinsicSize:(CGSize)aSize
{
    var view = [[self alloc] initWithFrame:CGRectMakeZero()];
    view._size = aSize;
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];

    return view;
}

- (CGSize)intrinsicContentSize
{
    return _size;
}

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
        _size = [aCoder decodeSizeForKey:@"CodingIntrinsicSize"];

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];
    [aCoder encodeSize:_size forKey:@"CodingIntrinsicSize"];
}

@end

@implementation AutolayoutCodingTest : OJTestCase
{
    CPWindow theWindow;
    CPView   contentView;
}

- (void)setUp
{
    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 400, 300) styleMask:CPResizableWindowMask];
    contentView = [theWindow contentView];
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];
    [theWindow orderFront:self];
}

- (void)layout
{
    [[CPRunLoop mainRunLoop] performSelectors];
}

- (id)roundTrip:(id)anObject
{
    return [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:anObject]];
}

// The anchors archive their item conditionally (like Apple): the item is archived with them.
- (CPArray)roundTripAnchor:(CPLayoutAnchor)anAnchor withItem:(id)anItem
{
    return [self roundTrip:@[anItem, anAnchor]];
}

- (CPString)archiveString:(id)anObject
{
    return [[CPKeyedArchiver archivedDataWithRootObject:anObject] rawString];
}

// Adds the decoded constraints to the views, like the cib loading does.
- (void)finishLoading:(CPView)aView
{
    [aView _cibDidFinishLoadingWithOwner:nil];

    [[aView subviews] enumerateObjectsUsingBlock:function(aSubview)
    {
        [self finishLoading:aSubview];
    }];
}

- (CPView)archivedContainer
{
    var container = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 200, 100)],
        view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)];

    [view setIdentifier:@"view"];
    [container addSubview:view];

    return container;
}

- (CPView)subviewWithIdentifier:(CPString)anIdentifier inView:(CPView)aView
{
    return [[[aView subviews] filteredArrayUsingBlock:function(aSubview)
    {
        return [aSubview identifier] === anIdentifier;
    }] firstObject];
}

// MARK: CPLayoutConstraint

- (void)testConstraintRoundTripKeepsAllProperties
{
    var container = [self archivedContainer],
        view = [[container subviews] firstObject],
        constraint = [CPLayoutConstraint constraintWithItem:view attribute:CPLayoutAttributeLeft relatedBy:CPLayoutRelationGreaterThanOrEqual toItem:container attribute:CPLayoutAttributeLeft multiplier:2 constant:7];

    [constraint setPriority:750];
    [constraint setIdentifier:@"left"];
    [constraint setShouldBeArchived:YES];
    [container addConstraint:constraint];

    var decodedContainer = [self roundTrip:container],
        decodedView = [[decodedContainer subviews] firstObject];

    [self finishLoading:decodedContainer];

    var decoded = [[decodedContainer constraints] firstObject];

    XCTAssertTrue(decoded != nil);
    XCTAssertTrue([decoded firstItem] === decodedView);
    XCTAssertEqual([[decoded firstAnchor] attribute], [[view leftAnchor] attribute]);
    XCTAssertTrue([decoded secondItem] === decodedContainer);
    // -[CPLayoutConstraint initWithCoder:] used to reset the relation to CPLayoutRelationEqual.
    XCTAssertEqual([decoded relation], CPLayoutRelationGreaterThanOrEqual);
    XCTAssertEqual([decoded multiplier], 2);
    XCTAssertEqual([decoded constant], 7);
    XCTAssertEqual([decoded priority], 750);
    XCTAssertEqual([decoded identifier], @"left");
    XCTAssertTrue([decoded shouldBeArchived]);
    XCTAssertTrue([decoded isActive]);
}

- (void)testConstraintDefaultValuesAreNotArchived
{
    var container = [self archivedContainer],
        view = [[container subviews] firstObject],
        constraint = [[view widthAnchor] constraintEqualToAnchor:[container widthAnchor]];

    var archive = [self archiveString:constraint];

    XCTAssertTrue([archive rangeOfString:@"CPRelationKey"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPMultiplierKey"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPConstantKey"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPPriorityKey"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPLayoutIdentifierKey"].location === CPNotFound);
    // Like Apple, shouldBeArchived is always archived.
    XCTAssertTrue([archive rangeOfString:@"CPShouldBeArchivedKey"].location !== CPNotFound);

    var decoded = [self roundTrip:constraint];

    XCTAssertEqual([decoded relation], CPLayoutRelationEqual);
    XCTAssertEqual([decoded multiplier], 1);
    XCTAssertEqual([decoded constant], 0);
    XCTAssertEqual([decoded priority], CPLayoutPriorityRequired);
    XCTAssertTrue([decoded identifier] == nil);
    XCTAssertFalse([decoded shouldBeArchived]);
    XCTAssertFalse([decoded isActive]);
}

- (void)testConstraintWithoutSecondItem
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        constraint = [[view widthAnchor] constraintEqualToConstant:42];

    var archive = [self archiveString:constraint];

    XCTAssertTrue([archive rangeOfString:@"CPSecondItemKey"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPSecondAnchorKey"].location === CPNotFound);

    var decoded = [self roundTrip:constraint];

    XCTAssertTrue([decoded secondAnchor] == nil);
    XCTAssertEqual([decoded constant], 42);
}

// The symbolic constants can only be decoded: the ivar is set directly.
- (CPLayoutConstraint)spaceConstraintFrom:(CPView)aView to:(CPView)otherView multiplier:(float)aMultiplier
{
    var constraint = [[aView leftAnchor] constraintEqualToAnchor:[otherView rightAnchor]];

    constraint._symbolicConstant = @"NSSpace";

    if (aMultiplier !== 1)
        [constraint setSymbolicConstantMultiplier:aMultiplier];

    return constraint;
}

- (void)testSymbolicConstantMultiplier
{
    var container = [self archivedContainer],
        view = [[container subviews] firstObject],
        other = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)];

    [container addSubview:other];

    // Like Apple, the multiplier can only be set with a symbolic constant.
    var plain = [[view leftAnchor] constraintEqualToAnchor:[other rightAnchor]];
    [self assertThrows:function() { [plain setSymbolicConstantMultiplier:2]; }];
    XCTAssertEqual([plain symbolicConstantMultiplier], 1);

    // NSSpace between siblings is 8, multiplied by the symbolic constant multiplier.
    var constraint = [self spaceConstraintFrom:view to:other multiplier:2];
    [constraint setShouldBeArchived:YES];
    [container addConstraint:constraint];
    XCTAssertEqual([constraint constant], 16);

    [constraint setSymbolicConstantMultiplier:3];
    XCTAssertEqual([constraint constant], 24);

    var archive = [self archiveString:container];
    XCTAssertTrue([archive rangeOfString:@"CPSymbolicConstantMultiplierKey"].location !== CPNotFound);

    var decodedContainer = [self roundTrip:container];
    [self finishLoading:decodedContainer];

    var decoded = [[decodedContainer constraints] firstObject];
    XCTAssertEqual([decoded symbolicConstant], @"NSSpace");
    XCTAssertEqual([decoded symbolicConstantMultiplier], 3);
    XCTAssertEqual([decoded constant], 24);

    // Default multiplier: not archived, 1 when decoded.
    var defaultConstraint = [self spaceConstraintFrom:view to:other multiplier:1];
    XCTAssertTrue([[self archiveString:defaultConstraint] rangeOfString:@"CPSymbolicConstantMultiplierKey"].location === CPNotFound);
    XCTAssertEqual([[self roundTrip:defaultConstraint] symbolicConstantMultiplier], 1);
}

// An anchor without item and attribute (here a composite anchor) is archived as an anchor object.
- (void)testConstraintWithCompositeAnchor
{
    var container = [self archivedContainer],
        view = [[container subviews] firstObject],
        halfWidth = [[container leftAnchor] anchorByOffsettingWithDimension:[container widthAnchor] multiplier:0.5 constant:3],
        constraint = [[view leftAnchor] constraintEqualToAnchor:halfWidth];

    [constraint setShouldBeArchived:YES];
    [container addConstraint:constraint];
    [container addConstraint:[[view topAnchor] constraintEqualToAnchor:[container topAnchor]]];

    var archive = [self archiveString:constraint];
    XCTAssertTrue([archive rangeOfString:@"CPSecondAnchorKey"].location !== CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPFirstItemKey"].location !== CPNotFound);

    var decodedContainer = [self roundTrip:container],
        decodedView = [[decodedContainer subviews] firstObject];

    [self finishLoading:decodedContainer];

    var decoded = [[decodedContainer constraints] firstObject],
        secondAnchor = [decoded secondAnchor];

    XCTAssertTrue([secondAnchor isKindOfClass:[CPCompositeLayoutXAxisAnchor class]]);
    XCTAssertEqual([secondAnchor dimensionMultiplier], 0.5);
    XCTAssertEqual([secondAnchor constant], 3);
    XCTAssertTrue([[secondAnchor axisAnchor] _referenceItem] === decodedContainer);
    XCTAssertTrue([[secondAnchor dimension] _referenceItem] === decodedContainer);

    // Only the constraint with shouldBeArchived was archived.
    XCTAssertEqual([[decodedContainer constraints] count], 1);

    [decodedContainer setTranslatesAutoresizingMaskIntoConstraints:YES];
    [decodedView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[[decodedView topAnchor] constraintEqualToAnchor:[decodedContainer topAnchor]] setActive:YES];
    [contentView addSubview:decodedContainer];
    [self layout];

    XCTAssertEqual(CGRectGetMinX([decodedView frame]), 103);
}

// MARK: Anchors

- (void)testCompositeAxisAnchorDefaults
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        withoutDimension = [[CPCompositeLayoutXAxisAnchor alloc] initWithAnchor:[view leftAnchor] plusDimension:nil times:1 plus:0 name:nil];

    var archive = [self archiveString:withoutDimension];
    XCTAssertTrue([archive rangeOfString:@"CPLayoutAnchorSecondChildAnchorKey"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPLayoutAnchorMultiplierKey"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPLayoutAnchorConstantKey"].location === CPNotFound);

    var decoded = [self roundTrip:withoutDimension];

    XCTAssertTrue([decoded dimension] == nil);
    XCTAssertEqual([decoded dimensionMultiplier], 0);
    XCTAssertEqual([decoded constant], 0);

    var withDimension = [[view leftAnchor] anchorByOffsettingWithDimension:[view widthAnchor] multiplier:1 constant:0];

    archive = [self archiveString:withDimension];
    XCTAssertTrue([archive rangeOfString:@"CPLayoutAnchorMultiplierKey"].location === CPNotFound);

    decoded = [self roundTrip:withDimension];
    XCTAssertEqual([decoded dimensionMultiplier], 1);
}

- (void)testDimensionAnchorsRoundTrip
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        arithmetic = [[view widthAnchor] anchorByMultiplyingByConstant:3],
        composite = [[view widthAnchor] anchorBySubtractingDimension:[view heightAnchor]],
        distance = [[view leftAnchor] anchorWithOffsetToAnchor:[view rightAnchor]];

    var decodedArithmetic = [self roundTrip:arithmetic];
    XCTAssertTrue([decodedArithmetic isKindOfClass:[CPArithmeticLayoutDimension class]]);
    XCTAssertEqual(decodedArithmetic._multiplier, 3);
    XCTAssertEqual(decodedArithmetic._constant, 0);
    XCTAssertEqual([decodedArithmetic._rootLayoutDimension attribute], CPLayoutAttributeWidth);

    var decodedComposite = [self roundTrip:composite];
    XCTAssertTrue([decodedComposite isKindOfClass:[CPCompositeLayoutDimension class]]);
    XCTAssertEqual([decodedComposite secondLayoutDimensionMultiplier], -1);
    XCTAssertEqual([[decodedComposite firstLayoutDimension] attribute], CPLayoutAttributeWidth);
    XCTAssertEqual([[decodedComposite secondLayoutDimension] attribute], CPLayoutAttributeHeight);

    var decoded = [self roundTripAnchor:distance withItem:view],
        decodedView = decoded[0],
        decodedDistance = decoded[1];

    XCTAssertTrue([decodedDistance isKindOfClass:[CPDistanceLayoutDimension class]]);
    XCTAssertTrue([decodedDistance item] === decodedView);
    XCTAssertEqual([[decodedDistance minAnchor] attribute], [[view leftAnchor] attribute]);
    XCTAssertTrue([[decodedDistance minAnchor] item] === decodedView);
    XCTAssertEqual([[decodedDistance maxAnchor] attribute], [[view rightAnchor] attribute]);
}

- (void)testNamedAnchorRoundTrip
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        named = [CPLayoutXAxisAnchor anchorNamed:@"guide" inItem:view];

    var decoded = [self roundTrip:named];

    XCTAssertEqual([decoded _name], @"guide");
    XCTAssertEqual([decoded attribute], CPLayoutAttributeNotAnAttribute);
}

// MARK: CPLayoutPoint, CPLayoutRect

- (void)testLayoutPointAndRectRoundTrip
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        point = [CPLayoutPoint layoutPointWithXAxisAnchor:[view leftAnchor] yAxisAnchor:[view topAnchor]],
        rect = [CPLayoutRect layoutRectWithName:@"rect" inItem:view];

    var decodedPoint = [self roundTrip:point];
    XCTAssertEqual([[decodedPoint xAxisAnchor] attribute], [[view leftAnchor] attribute]);
    XCTAssertEqual([[decodedPoint yAxisAnchor] attribute], [[view topAnchor] attribute]);

    var decodedRect = [self roundTrip:rect];
    XCTAssertEqual([decodedRect name], @"rect");
    XCTAssertEqual([[decodedRect leadingAnchor] _name], @"_leading");
    XCTAssertEqual([[decodedRect heightAnchor] _name], @"_height");
}

// MARK: CPView

// The constraints added at runtime are archived (only those with shouldBeArchived), not the content size constraints.
- (void)testViewArchivesItsConstraintsAfterLoading
{
    var container = [self archivedContainer],
        view = [[container subviews] firstObject],
        archived = [[view leftAnchor] constraintEqualToAnchor:[container leftAnchor] constant:10],
        notArchived = [[view topAnchor] constraintEqualToAnchor:[container topAnchor] constant:20];

    [archived setShouldBeArchived:YES];
    [archived setActive:YES];
    [notArchived setActive:YES];
    [contentView addSubview:container];
    [self layout];

    var decodedContainer = [self roundTrip:container],
        decodedView = [[decodedContainer subviews] firstObject];

    [self finishLoading:decodedContainer];

    var constraints = [decodedContainer constraints];
    XCTAssertEqual([constraints count], 1);
    XCTAssertEqual([[constraints firstObject] constant], 10);

    // A second round trip after loading: the constraints are no longer in _internalConstraints.
    var decodedAgain = [self roundTrip:decodedContainer];
    [self finishLoading:decodedAgain];

    XCTAssertEqual([[decodedAgain constraints] count], 1);
    XCTAssertEqual([[[decodedAgain subviews] firstObject] contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], [decodedView contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal]);
}

- (void)testViewPrioritiesAndTranslatesAutoresizingMask
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        archive = [self archiveString:view];

    // Default priorities are not archived.
    XCTAssertTrue([archive rangeOfString:@"CPHuggingPriority"].location === CPNotFound);
    XCTAssertTrue([archive rangeOfString:@"CPAntiCompressionPriority"].location === CPNotFound);

    [view setContentHuggingPriority:1 forOrientation:CPLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:999 forOrientation:CPLayoutConstraintOrientationVertical];

    var decoded = [self roundTrip:view];

    XCTAssertFalse([decoded translatesAutoresizingMaskIntoConstraints]);
    XCTAssertEqual([decoded contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], 1);
    XCTAssertEqual([decoded contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical], [view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical]);
    XCTAssertEqual([decoded contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], 999);

    var translating = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    XCTAssertTrue([[self roundTrip:translating] translatesAutoresizingMaskIntoConstraints]);
}

@end
