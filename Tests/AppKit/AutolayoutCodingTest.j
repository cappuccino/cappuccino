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

    OJTAssertTrue(decoded != nil);
    OJTAssertTrue([decoded firstItem] === decodedView);
    OJTAssertEqual([[decoded firstAnchor] attribute], [[view leftAnchor] attribute]);
    OJTAssertTrue([decoded secondItem] === decodedContainer);
    // -[CPLayoutConstraint initWithCoder:] used to reset the relation to CPLayoutRelationEqual.
    OJTAssertEqual([decoded relation], CPLayoutRelationGreaterThanOrEqual);
    OJTAssertEqual([decoded multiplier], 2);
    OJTAssertEqual([decoded constant], 7);
    OJTAssertEqual([decoded priority], 750);
    OJTAssertEqual([decoded identifier], @"left");
    OJTAssertTrue([decoded shouldBeArchived]);
    OJTAssertTrue([decoded isActive]);
}

- (void)testConstraintDefaultValuesAreNotArchived
{
    var container = [self archivedContainer],
        view = [[container subviews] firstObject],
        constraint = [[view widthAnchor] constraintEqualToAnchor:[container widthAnchor]];

    var archive = [self archiveString:constraint];

    OJTAssertTrue([archive rangeOfString:@"CPRelationKey"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPMultiplierKey"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPConstantKey"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPPriorityKey"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPLayoutIdentifierKey"].location === CPNotFound);
    // Like Apple, shouldBeArchived is always archived.
    OJTAssertTrue([archive rangeOfString:@"CPShouldBeArchivedKey"].location !== CPNotFound);

    var decoded = [self roundTrip:constraint];

    OJTAssertEqual([decoded relation], CPLayoutRelationEqual);
    OJTAssertEqual([decoded multiplier], 1);
    OJTAssertEqual([decoded constant], 0);
    OJTAssertEqual([decoded priority], CPLayoutPriorityRequired);
    OJTAssertTrue([decoded identifier] == nil);
    OJTAssertFalse([decoded shouldBeArchived]);
    OJTAssertFalse([decoded isActive]);
}

- (void)testConstraintWithoutSecondItem
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        constraint = [[view widthAnchor] constraintEqualToConstant:42];

    var archive = [self archiveString:constraint];

    OJTAssertTrue([archive rangeOfString:@"CPSecondItemKey"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPSecondAnchorKey"].location === CPNotFound);

    var decoded = [self roundTrip:constraint];

    OJTAssertTrue([decoded secondAnchor] == nil);
    OJTAssertEqual([decoded constant], 42);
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
    OJTAssertEqual([plain symbolicConstantMultiplier], 1);

    // NSSpace between siblings is 8, multiplied by the symbolic constant multiplier.
    var constraint = [self spaceConstraintFrom:view to:other multiplier:2];
    [constraint setShouldBeArchived:YES];
    [container addConstraint:constraint];
    OJTAssertEqual([constraint constant], 16);

    [constraint setSymbolicConstantMultiplier:3];
    OJTAssertEqual([constraint constant], 24);

    var archive = [self archiveString:container];
    OJTAssertTrue([archive rangeOfString:@"CPSymbolicConstantMultiplierKey"].location !== CPNotFound);

    var decodedContainer = [self roundTrip:container];
    [self finishLoading:decodedContainer];

    var decoded = [[decodedContainer constraints] firstObject];
    OJTAssertEqual([decoded symbolicConstant], @"NSSpace");
    OJTAssertEqual([decoded symbolicConstantMultiplier], 3);
    OJTAssertEqual([decoded constant], 24);

    // Default multiplier: not archived, 1 when decoded.
    var defaultConstraint = [self spaceConstraintFrom:view to:other multiplier:1];
    OJTAssertTrue([[self archiveString:defaultConstraint] rangeOfString:@"CPSymbolicConstantMultiplierKey"].location === CPNotFound);
    OJTAssertEqual([[self roundTrip:defaultConstraint] symbolicConstantMultiplier], 1);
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
    OJTAssertTrue([archive rangeOfString:@"CPSecondAnchorKey"].location !== CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPFirstItemKey"].location !== CPNotFound);

    var decodedContainer = [self roundTrip:container],
        decodedView = [[decodedContainer subviews] firstObject];

    [self finishLoading:decodedContainer];

    var decoded = [[decodedContainer constraints] firstObject],
        secondAnchor = [decoded secondAnchor];

    OJTAssertTrue([secondAnchor isKindOfClass:[CPCompositeLayoutXAxisAnchor class]]);
    OJTAssertEqual([secondAnchor dimensionMultiplier], 0.5);
    OJTAssertEqual([secondAnchor constant], 3);
    OJTAssertTrue([[secondAnchor axisAnchor] _referenceItem] === decodedContainer);
    OJTAssertTrue([[secondAnchor dimension] _referenceItem] === decodedContainer);

    // Only the constraint with shouldBeArchived was archived.
    OJTAssertEqual([[decodedContainer constraints] count], 1);

    [decodedContainer setTranslatesAutoresizingMaskIntoConstraints:YES];
    [decodedView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[[decodedView topAnchor] constraintEqualToAnchor:[decodedContainer topAnchor]] setActive:YES];
    [contentView addSubview:decodedContainer];
    [self layout];

    OJTAssertEqual(CGRectGetMinX([decodedView frame]), 103);
}

// MARK: Anchors

- (void)testCompositeAxisAnchorDefaults
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        withoutDimension = [[CPCompositeLayoutXAxisAnchor alloc] initWithAnchor:[view leftAnchor] plusDimension:nil times:1 plus:0 name:nil];

    var archive = [self archiveString:withoutDimension];
    OJTAssertTrue([archive rangeOfString:@"CPLayoutAnchorSecondChildAnchorKey"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPLayoutAnchorMultiplierKey"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPLayoutAnchorConstantKey"].location === CPNotFound);

    var decoded = [self roundTrip:withoutDimension];

    OJTAssertTrue([decoded dimension] == nil);
    OJTAssertEqual([decoded dimensionMultiplier], 0);
    OJTAssertEqual([decoded constant], 0);

    var withDimension = [[view leftAnchor] anchorByOffsettingWithDimension:[view widthAnchor] multiplier:1 constant:0];

    archive = [self archiveString:withDimension];
    OJTAssertTrue([archive rangeOfString:@"CPLayoutAnchorMultiplierKey"].location === CPNotFound);

    decoded = [self roundTrip:withDimension];
    OJTAssertEqual([decoded dimensionMultiplier], 1);
}

- (void)testDimensionAnchorsRoundTrip
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        arithmetic = [[view widthAnchor] anchorByMultiplyingByConstant:3],
        composite = [[view widthAnchor] anchorBySubtractingDimension:[view heightAnchor]],
        distance = [[view leftAnchor] anchorWithOffsetToAnchor:[view rightAnchor]];

    var decodedArithmetic = [self roundTrip:arithmetic];
    OJTAssertTrue([decodedArithmetic isKindOfClass:[CPArithmeticLayoutDimension class]]);
    OJTAssertEqual(decodedArithmetic._multiplier, 3);
    OJTAssertEqual(decodedArithmetic._constant, 0);
    OJTAssertEqual([decodedArithmetic._rootLayoutDimension attribute], CPLayoutAttributeWidth);

    var decodedComposite = [self roundTrip:composite];
    OJTAssertTrue([decodedComposite isKindOfClass:[CPCompositeLayoutDimension class]]);
    OJTAssertEqual([decodedComposite secondLayoutDimensionMultiplier], -1);
    OJTAssertEqual([[decodedComposite firstLayoutDimension] attribute], CPLayoutAttributeWidth);
    OJTAssertEqual([[decodedComposite secondLayoutDimension] attribute], CPLayoutAttributeHeight);

    var decoded = [self roundTripAnchor:distance withItem:view],
        decodedView = decoded[0],
        decodedDistance = decoded[1];

    OJTAssertTrue([decodedDistance isKindOfClass:[CPDistanceLayoutDimension class]]);
    OJTAssertTrue([decodedDistance item] === decodedView);
    OJTAssertEqual([[decodedDistance minAnchor] attribute], [[view leftAnchor] attribute]);
    OJTAssertTrue([[decodedDistance minAnchor] item] === decodedView);
    OJTAssertEqual([[decodedDistance maxAnchor] attribute], [[view rightAnchor] attribute]);
}

- (void)testNamedAnchorRoundTrip
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        named = [CPLayoutXAxisAnchor anchorNamed:@"guide" inItem:view];

    var decoded = [self roundTrip:named];

    OJTAssertEqual([decoded _name], @"guide");
    OJTAssertEqual([decoded attribute], CPLayoutAttributeNotAnAttribute);
}

// MARK: CPLayoutPoint, CPLayoutRect

- (void)testLayoutPointAndRectRoundTrip
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        point = [CPLayoutPoint layoutPointWithXAxisAnchor:[view leftAnchor] yAxisAnchor:[view topAnchor]],
        rect = [CPLayoutRect layoutRectWithName:@"rect" inItem:view];

    var decodedPoint = [self roundTrip:point];
    OJTAssertEqual([[decodedPoint xAxisAnchor] attribute], [[view leftAnchor] attribute]);
    OJTAssertEqual([[decodedPoint yAxisAnchor] attribute], [[view topAnchor] attribute]);

    var decodedRect = [self roundTrip:rect];
    OJTAssertEqual([decodedRect name], @"rect");
    OJTAssertEqual([[decodedRect leadingAnchor] _name], @"_leading");
    OJTAssertEqual([[decodedRect heightAnchor] _name], @"_height");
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
    OJTAssertEqual([constraints count], 1);
    OJTAssertEqual([[constraints firstObject] constant], 10);

    // A second round trip after loading: the constraints are no longer in _internalConstraints.
    var decodedAgain = [self roundTrip:decodedContainer];
    [self finishLoading:decodedAgain];

    OJTAssertEqual([[decodedAgain constraints] count], 1);
    OJTAssertEqual([[[decodedAgain subviews] firstObject] contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], [decodedView contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal]);
}

- (void)testViewPrioritiesAndTranslatesAutoresizingMask
{
    var view = [CodingIntrinsicView viewWithIntrinsicSize:CGSizeMake(30, 10)],
        archive = [self archiveString:view];

    // Default priorities are not archived.
    OJTAssertTrue([archive rangeOfString:@"CPHuggingPriority"].location === CPNotFound);
    OJTAssertTrue([archive rangeOfString:@"CPAntiCompressionPriority"].location === CPNotFound);

    [view setContentHuggingPriority:1 forOrientation:CPLayoutConstraintOrientationHorizontal];
    [view setContentCompressionResistancePriority:999 forOrientation:CPLayoutConstraintOrientationVertical];

    var decoded = [self roundTrip:view];

    OJTAssertFalse([decoded translatesAutoresizingMaskIntoConstraints]);
    OJTAssertEqual([decoded contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationHorizontal], 1);
    OJTAssertEqual([decoded contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical], [view contentHuggingPriorityForOrientation:CPLayoutConstraintOrientationVertical]);
    OJTAssertEqual([decoded contentCompressionResistancePriorityForOrientation:CPLayoutConstraintOrientationVertical], 999);

    var translating = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    OJTAssertTrue([[self roundTrip:translating] translatesAutoresizingMaskIntoConstraints]);
}

@end
