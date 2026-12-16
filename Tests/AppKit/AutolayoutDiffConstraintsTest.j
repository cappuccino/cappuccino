@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>

/*
    Tests for +[CPLayoutConstraint diffOld:withNew:toAdd:toRemove:matches:unchangedCount:]
    and -[CPLayoutConstraint _matching:] (CPView.j, DiffConstraintsAdditions).
*/
@implementation AutolayoutDiffConstraintsTest : OJTestCase
{
    CPView      container;
    CPView      view1;
    CPView      view2;

    CPIndexSet  toAdd;
    CPIndexSet  toRemove;
    CPArray     matches;
    CPInteger   unchangedCount;
}

- (void)setUp
{
    container = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
    view1 = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    view2 = [[CPView alloc] initWithFrame:CGRectMakeZero()];
    [container addSubview:view1];
    [container addSubview:view2];
}

- (void)diff:(CPArray)oldConstraints with:(CPArray)newConstraints
{
    toAdd = [CPMutableIndexSet indexSet];
    toRemove = [CPMutableIndexSet indexSet];
    matches = [CPMutableArray array];
    unchangedCount = -1;

    [CPLayoutConstraint diffOld:oldConstraints withNew:newConstraints toAdd:toAdd toRemove:toRemove matches:matches unchangedCount:@ref(unchangedCount)];
}

- (void)assertAdd:(CPArray)add remove:(CPArray)remove matches:(CPArray)expectedMatches
{
    [self assert:[self indexSet:add] equals:toAdd message:@"toAdd"];
    [self assert:[self indexSet:remove] equals:toRemove message:@"toRemove"];
    // Order of the [old, new] pairs is not significant: compare sorted string representations.
    [self assert:[self pairsDescription:expectedMatches] equals:[self pairsDescription:matches] message:@"matches"];
}

- (void)assertUnchangedCount:(CPInteger)expected
{
    [self assert:expected equals:unchangedCount message:@"unchangedCount"];
}

- (CPString)pairsDescription:(CPArray)pairs
{
    return pairs.map(function(pair) { return "[" + pair[0] + "," + pair[1] + "]"; }).sort().join(" ");
}

- (CPIndexSet)indexSet:(CPArray)indexes
{
    var set = [CPMutableIndexSet indexSet];
    [indexes enumerateObjectsUsingBlock:function(idx) { [set addIndex:idx]; }];
    return set;
}

// Helpers: build fresh (non identical) constraint objects
- (CPLayoutConstraint)leading:(float)constant
{
    return [[view1 leadingAnchor] constraintEqualToAnchor:[container leadingAnchor] constant:constant];
}

- (CPLayoutConstraint)top:(float)constant
{
    return [[view1 topAnchor] constraintEqualToAnchor:[container topAnchor] constant:constant];
}

- (CPLayoutConstraint)spacing:(float)constant
{
    return [[view2 leadingAnchor] constraintEqualToAnchor:[view1 trailingAnchor] constant:constant];
}

- (CPLayoutConstraint)width:(float)constant
{
    return [[view1 widthAnchor] constraintEqualToConstant:constant];
}

- (CPLayoutConstraint)constraint:(CPLayoutConstraint)aConstraint identifier:(CPString)anIdentifier priority:(CPLayoutPriority)aPriority
{
    [aConstraint setIdentifier:anIdentifier];
    [aConstraint setPriority:aPriority];
    return aConstraint;
}

#pragma mark -_matching:

- (void)testMatchesIdentical
{
    var c = [self leading:10];
    [self assert:_CPLayoutConstraintMatchIdentical|_CPLayoutConstraintMatchEqual equals:[c _matching:c]];
}

- (void)testMatchesNilOrOtherClass
{
    var c = [self leading:10];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[c _matching:nil]];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[c _matching:[CPObject new]]];
}

- (void)testMatchesEqual
{
    [self assert:_CPLayoutConstraintMatchEqual equals:[[self leading:10] _matching:[self leading:10]]];

    // identifier is ignored when everything else is equal
    var a = [self constraint:[self leading:10] identifier:@"a" priority:500],
        b = [self constraint:[self leading:10] identifier:@"b" priority:500];
    [self assert:_CPLayoutConstraintMatchEqual equals:[a _matching:b]];
}

- (void)testMatchesEqualConstantConstraint
{
    [self assert:_CPLayoutConstraintMatchEqual equals:[[self width:10] _matching:[self width:10]]];
}

- (void)testMatchesSameIdentifierDifferentConstant
{
    var a = [self constraint:[self leading:10] identifier:@"lead" priority:CPLayoutPriorityRequired],
        b = [self constraint:[self leading:20] identifier:@"lead" priority:CPLayoutPriorityRequired];
    [self assert:_CPLayoutConstraintMatchUpdateAllowed equals:[a _matching:b]];
}

- (void)testMatchesSameIdentifierDifferentConstantConstraint
{
    var a = [self constraint:[self width:10] identifier:@"w" priority:CPLayoutPriorityRequired],
        b = [self constraint:[self width:20] identifier:@"w" priority:CPLayoutPriorityRequired];
    [self assert:_CPLayoutConstraintMatchUpdateAllowed equals:[a _matching:b]];
}

- (void)testMatchesSameIdentifierDifferentOptionalPriority
{
    var a = [self constraint:[self leading:10] identifier:@"lead" priority:500],
        b = [self constraint:[self leading:20] identifier:@"lead" priority:750];
    [self assert:_CPLayoutConstraintMatchUpdateAllowed equals:[a _matching:b]];
}

- (void)testMatchesRequiredPriorityChangeDoesNotMatch
{
    // Switching from/to required priority can't be done with setPriority:
    var a = [self constraint:[self leading:10] identifier:@"lead" priority:CPLayoutPriorityRequired],
        b = [self constraint:[self leading:10] identifier:@"lead" priority:750];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[a _matching:b]];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[b _matching:a]];
}

- (void)testMatchesDifferentConstantWithoutIdentifier
{
    // The identifier is required to update a constraint in place.
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[[self leading:10] _matching:[self leading:20]]];
}

- (void)testMatchesDifferentOptionalPriorityWithoutIdentifier
{
    var a = [self constraint:[self leading:10] identifier:nil priority:500],
        b = [self constraint:[self leading:10] identifier:nil priority:750];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[a _matching:b]];
}

- (void)testMatchesDifferentIdentifiers
{
    // Identifiers are not ignored.
    var a = [self constraint:[self leading:10] identifier:@"a" priority:CPLayoutPriorityRequired],
        b = [self constraint:[self leading:20] identifier:@"b" priority:CPLayoutPriorityRequired];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[a _matching:b]];
}

- (void)testMatchesDifferentAnchorsRelationMultiplier
{
    var lead = [self constraint:[self leading:10] identifier:@"x" priority:CPLayoutPriorityRequired],
        top = [self constraint:[self top:10] identifier:@"x" priority:CPLayoutPriorityRequired],
        gte = [self constraint:[[view1 leadingAnchor] constraintGreaterThanOrEqualToAnchor:[container leadingAnchor] constant:10] identifier:@"x" priority:CPLayoutPriorityRequired],
        w1 = [[view1 widthAnchor] constraintEqualToAnchor:[container widthAnchor] multiplier:1],
        w2 = [[view1 widthAnchor] constraintEqualToAnchor:[container widthAnchor] multiplier:0.5];

    [self assert:_CPLayoutConstraintMatchNoMatch equals:[lead _matching:top]];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[lead _matching:gte]];
    [self assert:_CPLayoutConstraintMatchNoMatch equals:[w1 _matching:w2]];
}

#pragma mark +diffOld:withNew:...

- (void)testDiffBothNull
{
    [self diff:nil with:nil];
    [self assertAdd:[] remove:[] matches:[]];
}

- (void)testDiffOldNull
{
    [self diff:nil with:[[self leading:0], [self top:0]]];
    [self assertAdd:[0, 1] remove:[] matches:[]];
    [self assertUnchangedCount:0];
}

- (void)testDiffNewNull
{
    [self diff:[[self leading:0], [self top:0]] with:nil];
    [self assertAdd:[] remove:[0, 1] matches:[]];
    [self assertUnchangedCount:0];
}

- (void)testDiffOldEmpty
{
    [self diff:[] with:[[self leading:0], [self top:0]]];
    [self assertAdd:[0, 1] remove:[] matches:[]];
    [self assertUnchangedCount:0];
}

- (void)testDiffNewEmpty
{
    [self diff:[[self leading:0], [self top:0]] with:[]];
    [self assertAdd:[] remove:[0, 1] matches:[]];
    [self assertUnchangedCount:0];
}

- (void)testDiffIdenticalObjects
{
    var a = [self leading:0],
        b = [self top:0];

    [self diff:[a, b] with:[a, b]];
    [self assertAdd:[] remove:[] matches:[]];
    [self assertUnchangedCount:2];
}

- (void)testDiffEqualObjects
{
    [self diff:[[self leading:0], [self top:0], [self width:10]] with:[[self width:10], [self top:0], [self leading:0]]];
    [self assertAdd:[] remove:[] matches:[]];
    [self assertUnchangedCount:3];
}

- (void)testDiffAddAndRemove
{
    // old: leading, top        new: top, spacing
    [self diff:[[self leading:0], [self top:0]] with:[[self top:0], [self spacing:8]]];
    [self assertAdd:[1] remove:[0] matches:[]];
    [self assertUnchangedCount:1];
}

- (void)testDiffConstantChangeWithoutIdentifierIsMatch
{
    [self diff:[[self leading:0]] with:[[self leading:5]]];
    [self assertAdd:[0] remove:[0] matches:[]];
    [self assertUnchangedCount:0];
}

- (void)testDiffConstantChangeWithIdentifierIsMatch
{
    var oldCs = [[self top:0], [self constraint:[self leading:0] identifier:@"lead" priority:CPLayoutPriorityRequired]],
        newCs = [[self constraint:[self leading:5] identifier:@"lead" priority:CPLayoutPriorityRequired], [self top:0]];

    [self diff:oldCs with:newCs];
    [self assertAdd:[] remove:[] matches:[[1, 0]]];
    [self assertUnchangedCount:1];
}

- (void)testDiffPriorityChangeWithIdentifierIsMatch
{
    var oldCs = [[self constraint:[self spacing:8] identifier:@"sp" priority:250]],
        newCs = [[self constraint:[self spacing:8] identifier:@"sp" priority:750]];

    [self diff:oldCs with:newCs];
    [self assertAdd:[] remove:[] matches:[[0, 0]]];
    [self assertUnchangedCount:0];
}

- (void)testDiffRequiredPriorityChangeIsRemoveAdd
{
    var oldCs = [[self constraint:[self spacing:8] identifier:@"sp" priority:CPLayoutPriorityRequired]],
        newCs = [[self constraint:[self spacing:8] identifier:@"sp" priority:750]];

    [self diff:oldCs with:newCs];
    [self assertAdd:[0] remove:[0] matches:[]];
    [self assertUnchangedCount:0];
}

- (void)testDiffMixed
{
    var oldCs = [
            [self leading:0],                                                                // 0 unchanged (new 3)
            [self top:0],                                                                    // 1 removed
            [self constraint:[self spacing:8] identifier:@"sp" priority:CPLayoutPriorityRequired], // 2 constant change (new 0)
            [self constraint:[self width:10] identifier:@"w" priority:250]                  // 3 priority change (new 2)
        ],
        newCs = [
            [self constraint:[self spacing:12] identifier:@"sp" priority:CPLayoutPriorityRequired], // 0 match old 2
            [[view2 topAnchor] constraintEqualToAnchor:[container topAnchor]],                // 1 added
            [self constraint:[self width:10] identifier:@"w" priority:500],                  // 2 match old 3
            [self leading:0]                                                                  // 3 unchanged
        ];

    [self diff:oldCs with:newCs];
    [self assertAdd:[1] remove:[1] matches:[[2, 0], [3, 2]]];
    [self assertUnchangedCount:1];
}

- (void)testDiffMatchesCrossedPairs
{
    // old[0] <-> new[1] and old[1] <-> new[0]: each pair must link the right constraints.
    var oldCs = [
            [self constraint:[self leading:0] identifier:@"lead" priority:CPLayoutPriorityRequired],
            [self constraint:[self top:0] identifier:@"top" priority:CPLayoutPriorityRequired]
        ],
        newCs = [
            [self constraint:[self top:5] identifier:@"top" priority:CPLayoutPriorityRequired],
            [self constraint:[self leading:5] identifier:@"lead" priority:CPLayoutPriorityRequired]
        ];

    [self diff:oldCs with:newCs];
    [self assertAdd:[] remove:[] matches:[[0, 1], [1, 0]]];
    [self assertUnchangedCount:0];

    [matches enumerateObjectsUsingBlock:function(pair) {
        [self assert:_CPLayoutConstraintMatchUpdateAllowed equals:[[oldCs objectAtIndex:pair[0]] _matching:[newCs objectAtIndex:pair[1]]] message:@"old " + pair[0] + " paired with new " + pair[1]];
    }];
}

- (void)testDiffDuplicateOldConstraints
{
    // Two equal old constraints and a single equal new one: counts must stay consistent.
    [self diff:[[self leading:0], [self leading:0]] with:[[self leading:0]]];
    [self assertAdd:[] remove:[1] matches:[]];
    [self assertUnchangedCount:1];
}

@end
