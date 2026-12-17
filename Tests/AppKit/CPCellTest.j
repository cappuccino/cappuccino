/*
 * CPCellTest.j
 * AppKit Tests
 *
 * Tests of CPCell against the NSCell contract in Apple's documentation.
 */

@import <AppKit/AppKit.j>

@implementation CPCellTest : OJTestCase
{
}

- (void)setUp
{
    /* Sets the global CPApp, which AppKit uses. */
    [[CPApplication alloc] init];
}

- (void)assertRaises:(CPString)aName in:(Function)aFunction
{
    var raised = nil;

    try
    {
        aFunction();
    }
    catch (anException)
    {
        raised = anException;
    }

    [self assertNotNull:raised message:@"expected " + aName];
    [self assert:aName equals:[raised name]];
}

- (CPImage)image
{
    return [[CPImage alloc] initWithContentsOfFile:@"cell.png" size:CGSizeMake(16.0, 16.0)];
}

- (id)roundTrip:(id)anObject
{
    return [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:anObject]];
}

// MARK: - Initialization

- (void)testInitMakesANullCellWithTheDefaults
{
    var cell = [[CPCell alloc] init];

    [self assert:CPNullCellType equals:[cell type]];
    [self assertNull:[cell objectValue]];
    [self assert:@"" equals:[cell stringValue]];
    [self assertTrue:[cell hasValidObjectValue]];
    [self assertNull:[cell font]];
    [self assertNull:[cell image]];
    [self assertNull:[cell formatter]];
    [self assertNull:[cell representedObject]];
    [self assertNull:[cell menu]];

    [self assert:CPOffState equals:[cell state]];
    [self assertFalse:[cell allowsMixedState]];

    [self assertTrue:[cell isEnabled]];
    [self assertFalse:[cell isEditable]];
    [self assertFalse:[cell isSelectable]];
    [self assertFalse:[cell isScrollable]];
    [self assertFalse:[cell isBordered]];
    [self assertFalse:[cell isBezeled]];
    [self assertFalse:[cell isHighlighted]];
    [self assertFalse:[cell isOpaque]];
    [self assertFalse:[cell isContinuous]];
    [self assertFalse:[cell sendsActionOnEndEditing]];

    [self assert:CPNaturalTextAlignment equals:[cell alignment]];
    [self assert:CPLineBreakByWordWrapping equals:[cell lineBreakMode]];
    [self assertTrue:[cell wraps]];
    [self assertFalse:[cell truncatesLastVisibleLine]];
    [self assertFalse:[cell usesSingleLineMode]];
    [self assert:CPWritingDirectionNatural equals:[cell baseWritingDirection]];
    [self assert:0 equals:[cell userInterfaceLayoutDirection]];
    [self assertFalse:[cell allowsEditingTextAttributes]];
    [self assertFalse:[cell importsGraphics]];

    [self assert:CPRegularControlSize equals:[cell controlSize]];
    [self assert:CPBackgroundStyleNormal equals:[cell backgroundStyle]];
    [self assert:CPBackgroundStyleNormal equals:[cell interiorBackgroundStyle]];
    [self assert:@"" equals:[cell keyEquivalent]];
    [self assertNull:[cell identifier]];

    [self assertTrue:[cell acceptsFirstResponder]];
    [self assertFalse:[cell refusesFirstResponder]];
    [self assertFalse:[cell showsFirstResponder]];
    [self assert:0 equals:[cell focusRingType]];
    [self assert:0 equals:[cell mouseDownFlags]];
    [self assertNull:[cell controlView]];
}

- (void)testInitSendsTheActionOnMouseUp
{
    var cell = [[CPCell alloc] init];

    [self assert:CPLeftMouseUpMask equals:[cell sendActionOn:CPLeftMouseDownMask]];
    [self assert:CPLeftMouseDownMask equals:[cell sendActionOn:CPLeftMouseUpMask]];
}

- (void)testInitTextCell
{
    var cell = [[CPCell alloc] initTextCell:@"Hello"];

    [self assert:CPTextCellType equals:[cell type]];
    [self assert:@"Hello" equals:[cell stringValue]];
    [self assert:@"Hello" equals:[cell objectValue]];
    [self assert:@"Hello" equals:[cell title]];
    [self assert:[CPFont systemFontOfSize:[CPFont systemFontSize]] equals:[cell font]];
    [self assertNull:[cell image]];
}

- (void)testInitImageCell
{
    var image = [self image],
        cell = [[CPCell alloc] initImageCell:image];

    [self assert:CPImageCellType equals:[cell type]];
    [self assert:image same:[cell image]];
    [self assertNull:[cell font]];
}

- (void)testInitImageCellWithNilSetsNoImage
{
    var cell = [[CPCell alloc] initImageCell:nil];

    [self assert:CPImageCellType equals:[cell type]];
    [self assertNull:[cell image]];
}

// MARK: - Type

- (void)testSetTypeTextGivesADefaultTitleAndTheSystemFont
{
    var cell = [[CPCell alloc] init];

    [cell setType:CPTextCellType];

    [self assert:CPTextCellType equals:[cell type]];
    [self assert:@"Cell" equals:[cell title]];
    [self assert:[CPFont systemFontOfSize:[CPFont systemFontSize]] equals:[cell font]];
}

- (void)testSetTypeTextOnATextCellKeepsTheTitle
{
    var cell = [[CPCell alloc] initTextCell:@"Kept"];

    [cell setType:CPTextCellType];

    [self assert:@"Kept" equals:[cell title]];
}

- (void)testSetTypeImageDoesNotChangeTheType
{
    var cell = [[CPCell alloc] initTextCell:@"Text"];

    [cell setType:CPImageCellType];

    [self assert:CPTextCellType equals:[cell type]];
}

- (void)testSetTypeNull
{
    var cell = [[CPCell alloc] initTextCell:@"Text"];

    [cell setType:CPNullCellType];

    [self assert:CPNullCellType equals:[cell type]];
    [self assertNull:[cell font]];
}

- (void)testAnImageMakesAnImageCell
{
    var image = [self image],
        cell = [[CPCell alloc] initTextCell:@"Text"];

    [cell setImage:image];

    [self assert:CPImageCellType equals:[cell type]];
    [self assert:image same:[cell image]];
    [self assertNull:[cell font]];
}

- (void)testANilImageDoesNotMakeAnImageCell
{
    var cell = [[CPCell alloc] initTextCell:@"Text"];

    [cell setImage:nil];

    [self assert:CPTextCellType equals:[cell type]];
}

- (void)testTheImageIsNilUnlessTheCellIsAnImageCell
{
    var cell = [[CPCell alloc] initImageCell:[self image]];

    [cell setType:CPTextCellType];

    [self assertNull:[cell image]];
}

- (void)testAFontMakesATextCell
{
    var font = [CPFont boldSystemFontOfSize:20.0],
        cell = [[CPCell alloc] initImageCell:[self image]];

    [cell setFont:font];

    [self assert:CPTextCellType equals:[cell type]];
    [self assert:font equals:[cell font]];
}

- (void)testAStringValueMakesATextCell
{
    var cell = [[CPCell alloc] init];

    [cell setStringValue:@"Now text"];

    [self assert:CPTextCellType equals:[cell type]];
    [self assert:@"Now text" equals:[cell stringValue]];
}

// MARK: - State

- (void)testTwoStatesTreatNonzeroAsOn
{
    var cell = [[CPCell alloc] init];

    [cell setState:5];
    [self assert:CPOnState equals:[cell state]];

    [cell setState:CPMixedState];
    [self assert:CPOnState equals:[cell state]];

    [cell setState:0];
    [self assert:CPOffState equals:[cell state]];
}

- (void)testThreeStatesTreatNegativeAsMixed
{
    var cell = [[CPCell alloc] init];

    [cell setAllowsMixedState:YES];

    [cell setState:-3];
    [self assert:CPMixedState equals:[cell state]];

    [cell setState:2];
    [self assert:CPOnState equals:[cell state]];

    [cell setState:0];
    [self assert:CPOffState equals:[cell state]];
}

- (void)testTwoStatesToggle
{
    var cell = [[CPCell alloc] init];

    [self assert:CPOnState equals:[cell nextState]];

    [cell setNextState];
    [self assert:CPOnState equals:[cell state]];
    [self assert:CPOffState equals:[cell nextState]];

    [cell setNextState];
    [self assert:CPOffState equals:[cell state]];
}

- (void)testThreeStatesCycleOnOffMixed
{
    var cell = [[CPCell alloc] init];

    [cell setAllowsMixedState:YES];
    [cell setState:CPOnState];

    [cell setNextState];
    [self assert:CPOffState equals:[cell state]];

    [cell setNextState];
    [self assert:CPMixedState equals:[cell state]];

    [cell setNextState];
    [self assert:CPOnState equals:[cell state]];
}

- (void)testLosingTheMixedStateGoesToOn
{
    var cell = [[CPCell alloc] init];

    [cell setAllowsMixedState:YES];
    [cell setState:CPMixedState];
    [cell setAllowsMixedState:NO];

    [self assert:CPOnState equals:[cell state]];
}

// MARK: - Values

- (void)testNumericValuesOfANumber
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setDoubleValue:3.75];

    [self assert:3.75 equals:[cell doubleValue]];
    [self assert:3.75 equals:[cell floatValue]];
    [self assert:3 equals:[cell integerValue]];
    [self assert:3 equals:[cell intValue]];
    [self assert:@"3.75" equals:[cell stringValue]];
    [self assert:3.75 equals:[cell objectValue]];
}

- (void)testIntegerSettersDiscardTheFraction
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setIntegerValue:3.9];
    [self assert:3 equals:[cell objectValue]];

    [cell setIntValue:-2.5];
    [self assert:-2 equals:[cell objectValue]];
}

- (void)testNumericValuesOfAString
{
    var cell = [[CPCell alloc] initTextCell:@"12.5abc"];

    [self assert:12.5 equals:[cell doubleValue]];
    [self assert:12 equals:[cell integerValue]];

    [cell setStringValue:@"abc"];

    [self assert:0 equals:[cell doubleValue]];
    [self assert:0 equals:[cell integerValue]];
}

- (void)testNumericValuesAreZeroUnlessTheCellIsATextCell
{
    var cell = [[CPCell alloc] init];

    [cell setObjectValue:5];

    [self assert:5 equals:[cell objectValue]];
    [self assert:0 equals:[cell intValue]];
    [self assert:0 equals:[cell integerValue]];
    [self assert:0 equals:[cell floatValue]];
    [self assert:0 equals:[cell doubleValue]];
}

- (void)testANilStringBecomesEmpty
{
    var cell = [[CPCell alloc] initTextCell:@"Text"];

    [cell setStringValue:nil];

    [self assert:@"" equals:[cell stringValue]];
}

- (void)testANilObjectValueGivesAnEmptyString
{
    var cell = [[CPCell alloc] initTextCell:@"Text"];

    [cell setObjectValue:nil];

    [self assertNull:[cell objectValue]];
    [self assert:@"" equals:[cell stringValue]];
}

- (void)testTheStringOfAnObjectIsItsDescription
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setObjectValue:[_CPCellTestValue new]];

    [self assert:@"test value" equals:[cell stringValue]];
}

- (void)testTheAttributedStringValueIsKept
{
    var cell = [[CPCell alloc] init],
        string = [[CPAttributedString alloc] initWithString:@"Rich" attributes:@{}];

    [cell setAttributedStringValue:string];

    [self assert:CPTextCellType equals:[cell type]];
    [self assert:string same:[cell attributedStringValue]];
    [self assert:@"Rich" equals:[cell stringValue]];
}

- (void)testTheAttributedStringValueCarriesTheTextAttributes
{
    var cell = [[CPCell alloc] initTextCell:@"Plain"],
        font = [CPFont boldSystemFontOfSize:15.0];

    [cell setFont:font];
    [cell setAlignment:CPCenterTextAlignment];
    [cell setLineBreakMode:CPLineBreakByTruncatingTail];

    var string = [cell attributedStringValue],
        paragraphStyle = [string attribute:CPParagraphStyleAttributeName atIndex:0 effectiveRange:nil];

    [self assert:@"Plain" equals:[string string]];
    [self assert:font equals:[string attribute:CPFontAttributeName atIndex:0 effectiveRange:nil]];
    [self assert:CPCenterTextAlignment equals:[paragraphStyle alignment]];
    [self assert:CPLineBreakByTruncatingTail equals:[paragraphStyle lineBreakMode]];
    [self assert:[CPColor controlTextColor] equals:[string attribute:CPForegroundColorAttributeName atIndex:0 effectiveRange:nil]];

    [cell setEnabled:NO];
    string = [cell attributedStringValue];

    [self assert:[CPColor disabledControlTextColor] equals:[string attribute:CPForegroundColorAttributeName atIndex:0 effectiveRange:nil]];
}

// MARK: - Formatter

- (void)testAFormatterMakesTheObjectValueFromAString
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setFormatter:[_CPCellTestNumberFormatter new]];
    [cell setStringValue:@"42"];

    [self assertTrue:[cell hasValidObjectValue]];
    [self assert:42 equals:[cell objectValue]];
    [self assert:@"42" equals:[cell stringValue]];
}

- (void)testARejectedStringMakesTheValueInvalid
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setFormatter:[_CPCellTestNumberFormatter new]];
    [cell setStringValue:@"forty-two"];

    [self assertFalse:[cell hasValidObjectValue]];
    [self assertNull:[cell objectValue]];
    [self assert:@"forty-two" equals:[cell stringValue]];
}

- (void)testARejectedObjectMakesTheValueInvalid
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setFormatter:[_CPCellTestNumberFormatter new]];
    [cell setObjectValue:@"not a number"];

    [self assertFalse:[cell hasValidObjectValue]];
    [self assertNull:[cell objectValue]];
}

- (void)testANewFormatterReadsTheCurrentValue
{
    var cell = [[CPCell alloc] initTextCell:@"12"];

    [cell setFormatter:[_CPCellTestNumberFormatter new]];

    [self assertTrue:[cell hasValidObjectValue]];
    [self assert:12 equals:[cell objectValue]];
}

- (void)testANewFormatterThatCannotReadTheValueKeepsTheText
{
    var cell = [[CPCell alloc] initTextCell:@"twelve"];

    [cell setFormatter:[_CPCellTestNumberFormatter new]];

    [self assertFalse:[cell hasValidObjectValue]];
    [self assert:@"twelve" equals:[cell stringValue]];
}

// MARK: - Comparing and deriving

- (void)testCompareIgnoresCase
{
    var apple = [[CPCell alloc] initTextCell:@"apple"],
        banana = [[CPCell alloc] initTextCell:@"BANANA"],
        same = [[CPCell alloc] initTextCell:@"APPLE"];

    [self assert:CPOrderedAscending equals:[apple compare:banana]];
    [self assert:CPOrderedDescending equals:[banana compare:apple]];
    [self assert:CPOrderedSame equals:[apple compare:same]];
}

- (void)testCompareRaisesForAnObjectThatIsNotACell
{
    var cell = [[CPCell alloc] initTextCell:@"apple"];

    [self assertRaises:CPBadComparisonException in:function()
    {
        [cell compare:@"apple"];
    }];
}

- (void)testTakeValuesFromASender
{
    var sender = [[CPCell alloc] initTextCell:@"7.5"],
        cell = [[CPCell alloc] initTextCell:@""];

    [cell takeIntegerValueFrom:sender];
    [self assert:7 equals:[cell objectValue]];

    [cell takeIntValueFrom:sender];
    [self assert:7 equals:[cell objectValue]];

    [cell takeDoubleValueFrom:sender];
    [self assert:7.5 equals:[cell objectValue]];

    [cell takeFloatValueFrom:sender];
    [self assert:7.5 equals:[cell objectValue]];

    [cell takeStringValueFrom:sender];
    [self assert:@"7.5" equals:[cell objectValue]];

    [sender setObjectValue:9];
    [cell takeObjectValueFrom:sender];
    [self assert:9 equals:[cell objectValue]];
}

- (void)testRepresentedObject
{
    var cell = [[CPCell alloc] init],
        object = [CPObject new];

    [cell setRepresentedObject:object];

    [self assert:object same:[cell representedObject]];
}

// MARK: - Target and action

- (void)testACellHasNoTargetActionOrTag
{
    var cell = [[CPCell alloc] init];

    [self assertNull:[cell target]];
    [self assertNull:[cell action]];
    [self assert:-1 equals:[cell tag]];

    [self assertRaises:CPInternalInconsistencyException in:function() { [cell setTarget:self]; }];
    [self assertRaises:CPInternalInconsistencyException in:function() { [cell setAction:@selector(description)]; }];
    [self assertRaises:CPInternalInconsistencyException in:function() { [cell setTag:4]; }];
}

- (void)testContinuousSetsThePeriodicMaskOnly
{
    var cell = [[CPCell alloc] init];

    [cell setContinuous:YES];

    [self assertTrue:[cell isContinuous]];
    [self assert:(CPLeftMouseUpMask | CPPeriodicMask) equals:[cell sendActionOn:CPLeftMouseUpMask]];

    [cell sendActionOn:CPLeftMouseDraggedMask | CPPeriodicMask];
    [cell setContinuous:NO];

    [self assertFalse:[cell isContinuous]];
    [self assert:CPLeftMouseDraggedMask equals:[cell sendActionOn:CPLeftMouseUpMask]];
}

- (void)testSendsActionOnEndEditing
{
    var cell = [[CPCell alloc] init];

    [cell setSendsActionOnEndEditing:YES];

    [self assertTrue:[cell sendsActionOnEndEditing]];
}

- (void)testPerformClickGoesToTheNextState
{
    var cell = [[CPCell alloc] init];

    [cell performClick:nil];

    [self assert:CPOnState equals:[cell state]];
}

- (void)testPerformClickDoesNothingWhenDisabled
{
    var cell = [[CPCell alloc] init];

    [cell setEnabled:NO];
    [cell performClick:nil];

    [self assert:CPOffState equals:[cell state]];
}

// MARK: - Attributes

- (void)testCellAttributes
{
    var cell = [[CPCell alloc] init];

    [cell setCellAttribute:CPCellDisabled to:1];
    [self assertFalse:[cell isEnabled]];
    [self assert:1 equals:[cell cellAttribute:CPCellDisabled]];

    [cell setCellAttribute:CPCellAllowsMixedState to:1];
    [self assertTrue:[cell allowsMixedState]];
    [self assert:1 equals:[cell cellAttribute:CPCellAllowsMixedState]];

    [cell setCellAttribute:CPCellState to:-1];
    [self assert:CPMixedState equals:[cell state]];
    [self assert:CPMixedState equals:[cell cellAttribute:CPCellState]];

    [cell setCellAttribute:CPCellEditable to:1];
    [self assertTrue:[cell isEditable]];
    [self assert:1 equals:[cell cellAttribute:CPCellEditable]];

    [cell setCellAttribute:CPCellHighlighted to:1];
    [self assertTrue:[cell isHighlighted]];
    [self assert:1 equals:[cell cellAttribute:CPCellHighlighted]];

    [cell setCellAttribute:CPCellIsBordered to:1];
    [self assertTrue:[cell isBordered]];
    [self assert:1 equals:[cell cellAttribute:CPCellIsBordered]];

    [cell setCellAttribute:CPPushInCell to:1];
    [self assert:0 equals:[cell cellAttribute:CPPushInCell]];
}

- (void)testEditableMakesSelectableAndRestoresIt
{
    var cell = [[CPCell alloc] init];

    [cell setEditable:YES];
    [self assertTrue:[cell isSelectable]];

    [cell setEditable:NO];
    [self assertFalse:[cell isSelectable]];

    [cell setSelectable:YES];
    [cell setEditable:YES];
    [cell setEditable:NO];
    [self assertTrue:[cell isSelectable]];
}

- (void)testNotSelectableIsNotEditable
{
    var cell = [[CPCell alloc] init];

    [cell setEditable:YES];
    [cell setSelectable:NO];

    [self assertFalse:[cell isEditable]];
    [self assertFalse:[cell isSelectable]];

    [cell setSelectable:YES];

    [self assertFalse:[cell isEditable]];
}

- (void)testScrollableDoesNotWrap
{
    var cell = [[CPCell alloc] init];

    [cell setScrollable:YES];

    [self assertTrue:[cell isScrollable]];
    [self assertFalse:[cell wraps]];
    [self assert:CPLineBreakByClipping equals:[cell lineBreakMode]];

    [cell setWraps:YES];

    [self assertFalse:[cell isScrollable]];
    [self assert:CPLineBreakByWordWrapping equals:[cell lineBreakMode]];
}

- (void)testNotWrappingKeepsATruncatingMode
{
    var cell = [[CPCell alloc] init];

    [cell setLineBreakMode:CPLineBreakByTruncatingTail];
    [cell setWraps:NO];

    [self assert:CPLineBreakByTruncatingTail equals:[cell lineBreakMode]];
}

- (void)testCharWrappingWraps
{
    var cell = [[CPCell alloc] init];

    [cell setLineBreakMode:CPLineBreakByCharWrapping];

    [self assertTrue:[cell wraps]];
}

- (void)testABorderAndABezelExcludeEachOther
{
    var cell = [[CPCell alloc] init];

    [cell setBezeled:YES];
    [cell setBordered:YES];

    [self assertTrue:[cell isBordered]];
    [self assertFalse:[cell isBezeled]];

    [cell setBezeled:YES];

    [self assertTrue:[cell isBezeled]];
    [self assertFalse:[cell isBordered]];

    /* Turning the border off leaves the bezel, as in canonical AppKit. */
    [cell setBordered:NO];

    [self assertFalse:[cell isBordered]];
    [self assertTrue:[cell isBezeled]];
}

- (void)testTurningTheBezelOffLeavesTheBorder
{
    var cell = [[CPCell alloc] init];

    /* The order in which nib2cib sets up a bordered field. */
    [cell setBordered:YES];
    [cell setBezeled:NO];

    [self assertTrue:[cell isBordered]];
    [self assertFalse:[cell isBezeled]];
}

- (void)testTheTitleIsTheStringValue
{
    var cell = [[CPCell alloc] init];

    [cell setTitle:@"Title"];

    [self assert:@"Title" equals:[cell stringValue]];
    [self assert:CPTextCellType equals:[cell type]];
}

- (void)testTheControlSizeDoesNotChangeTheFont
{
    var cell = [[CPCell alloc] initTextCell:@"Text"],
        font = [cell font];

    [cell setControlSize:CPSmallControlSize];

    [self assert:CPSmallControlSize equals:[cell controlSize]];
    [self assert:font equals:[cell font]];
}

- (void)testTheInteriorBackgroundStyleFollowsTheBackgroundStyle
{
    var cell = [[CPCell alloc] init];

    [cell setBackgroundStyle:CPBackgroundStyleEmphasized];

    [self assert:CPBackgroundStyleEmphasized equals:[cell backgroundStyle]];
    [self assert:CPBackgroundStyleEmphasized equals:[cell interiorBackgroundStyle]];
}

- (void)testSimpleAttributes
{
    var cell = [[CPCell alloc] init];

    [cell setAllowsUndo:YES];
    [cell setIdentifier:@"identifier"];
    [cell setTruncatesLastVisibleLine:YES];
    [cell setUsesSingleLineMode:YES];
    [cell setBaseWritingDirection:CPWritingDirectionRightToLeft];
    [cell setUserInterfaceLayoutDirection:1];
    [cell setAlignment:CPRightTextAlignment];

    [self assertTrue:[cell allowsUndo]];
    [self assert:@"identifier" equals:[cell identifier]];
    [self assertTrue:[cell truncatesLastVisibleLine]];
    [self assertTrue:[cell usesSingleLineMode]];
    [self assert:CPWritingDirectionRightToLeft equals:[cell baseWritingDirection]];
    [self assert:1 equals:[cell userInterfaceLayoutDirection]];
    [self assert:CPRightTextAlignment equals:[cell alignment]];
}

- (void)testEditingTextAttributesAndImportingGraphics
{
    var cell = [[CPCell alloc] init];

    [cell setImportsGraphics:YES];

    [self assertTrue:[cell importsGraphics]];
    [self assertTrue:[cell allowsEditingTextAttributes]];

    [cell setAllowsEditingTextAttributes:NO];

    [self assertFalse:[cell allowsEditingTextAttributes]];
    [self assertFalse:[cell importsGraphics]];
}

// MARK: - Tracking

- (void)testTrackingContinuesOnlyForContinuousOrDraggedActions
{
    var cell = [[CPCell alloc] init],
        view = [[CPView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];

    [self assertFalse:[cell startTrackingAt:CGPointMakeZero() inView:view]];
    [self assertFalse:[cell continueTracking:CGPointMakeZero() at:CGPointMakeZero() inView:view]];

    [cell setContinuous:YES];

    [self assertTrue:[cell startTrackingAt:CGPointMakeZero() inView:view]];
    [self assertTrue:[cell continueTracking:CGPointMakeZero() at:CGPointMakeZero() inView:view]];

    [cell sendActionOn:CPLeftMouseDraggedMask];

    [self assertTrue:[cell startTrackingAt:CGPointMakeZero() inView:view]];
    [self assertTrue:[cell continueTracking:CGPointMakeZero() at:CGPointMakeZero() inView:view]];
}

- (void)testPeriodicDelay
{
    var cell = [[CPCell alloc] init],
        delay = 0,
        interval = 0;

    [cell getPeriodicDelay:@ref(delay) interval:@ref(interval)];

    [self assert:0.2 equals:delay];
    [self assert:0.025 equals:interval];
}

- (void)testTrackingUntilMouseUpIsNotPreferred
{
    [self assertFalse:[CPCell prefersTrackingUntilMouseUp]];
}

// MARK: - Menu

- (void)testMenu
{
    var cell = [[CPCell alloc] init],
        menu = [[CPMenu alloc] initWithTitle:@"Menu"];

    [self assertNull:[CPCell defaultMenu]];

    [cell setMenu:menu];

    [self assert:menu same:[cell menu]];
    [self assert:menu same:[cell menuForEvent:nil inRect:CGRectMakeZero() ofView:nil]];
}

- (void)testANewCellGetsTheDefaultMenuOfItsClass
{
    var cell = [[_CPCellTestMenuCell alloc] initTextCell:@"Text"];

    [self assert:@"Default" equals:[[cell menu] title]];
}

// MARK: - Keyboard and focus

- (void)testFirstResponder
{
    var cell = [[CPCell alloc] init];

    [cell setEnabled:NO];
    [self assertFalse:[cell acceptsFirstResponder]];

    [cell setEnabled:YES];
    [cell setRefusesFirstResponder:YES];
    [self assertTrue:[cell refusesFirstResponder]];
    [self assertFalse:[cell acceptsFirstResponder]];

    [cell setShowsFirstResponder:YES];
    [self assertTrue:[cell showsFirstResponder]];
}

- (void)testFocusRing
{
    var cell = [[CPCell alloc] init];

    [self assert:0 equals:[CPCell defaultFocusRingType]];

    [cell setFocusRingType:1];

    [self assert:1 equals:[cell focusRingType]];
    [self assertTrue:CGRectIsEmpty([cell focusRingMaskBoundsForFrame:CGRectMake(0, 0, 20, 20) inView:nil])];
}

// MARK: - Drawing and geometry

- (void)testHighlightAsksTheViewToLayOutAgain
{
    var cell = [[CPCell alloc] init],
        view = [[_CPCellTestView alloc] initWithFrame:CGRectMake(0, 0, 100, 20)],
        frame = CGRectMake(10, 0, 30, 20);

    [view reset];
    [cell highlight:YES withFrame:frame inView:view];

    [self assertTrue:[cell isHighlighted]];
    [self assert:1 equals:[view layoutRequests]];

    [cell highlight:YES withFrame:frame inView:view];

    [self assert:1 equals:[view layoutRequests]];

    [cell highlight:NO withFrame:frame inView:view];

    [self assertFalse:[cell isHighlighted]];
    [self assert:2 equals:[view layoutRequests]];
}

- (void)testHighlightWithoutAViewIsSafe
{
    var cell = [[CPCell alloc] init];

    [self assertNoThrow:function() { [cell highlight:YES withFrame:CGRectMakeZero() inView:nil]; }];
    [self assertTrue:[cell isHighlighted]];
}

- (void)testADisabledCellCannotBeHighlighted
{
    var cell = [[CPCell alloc] init],
        view = [[_CPCellTestView alloc] initWithFrame:CGRectMake(0, 0, 100, 20)];

    [cell setEnabled:NO];
    [view reset];
    [cell highlight:YES withFrame:[view bounds] inView:view];

    [self assertFalse:[cell isHighlighted]];
    [self assert:0 equals:[view layoutRequests]];
}

- (void)testTheExpansionFrameDrawsWithTheFrame
{
    var cell = [[_CPCellTestDrawingCell alloc] init],
        frame = CGRectMake(0, 0, 50, 10);

    [cell drawWithExpansionFrame:frame inView:nil];

    [self assert:1 equals:[cell drawnFrames].length];
    [self assertTrue:CGRectEqualToRect(frame, [cell drawnFrames][0])];
}

- (void)testDefaultsOfTheDrawingAndEditingHooks
{
    var cell = [[CPCell alloc] init];

    [self assert:[CPColor selectedControlColor] equals:[cell highlightColorWithFrame:CGRectMakeZero() inView:nil]];
    [self assertTrue:CGRectIsEmpty([cell expansionFrameWithFrame:CGRectMake(0, 0, 10, 10) inView:nil])];
    [self assertNull:[cell fieldEditorForView:nil]];
    [self assertFalse:[cell wantsNotificationForMarkedText]];
}

// MARK: - Copying

- (void)testACopyHasTheSameValuesAndNoRepresentedObject
{
    var cell = [[CPCell alloc] initTextCell:@"Original"];

    [cell setAllowsMixedState:YES];
    [cell setState:CPMixedState];
    [cell setAlignment:CPCenterTextAlignment];
    [cell setEnabled:NO];
    [cell setRepresentedObject:[CPObject new]];
    [cell setFormatter:[_CPCellTestNumberFormatter new]];

    var copy = [cell copy];

    [self assert:cell notSame:copy];
    [self assert:[cell class] equals:[copy class]];
    [self assert:[cell UID] notEqual:[copy UID]];
    [self assert:CPMixedState equals:[copy state]];
    [self assert:CPCenterTextAlignment equals:[copy alignment]];
    [self assertFalse:[copy isEnabled]];
    [self assert:[cell formatter] same:[copy formatter]];
    [self assert:[cell font] same:[copy font]];
    [self assertNull:[copy representedObject]];
    [self assertNotNull:[cell representedObject]];
}

- (void)testACopyIsIndependent
{
    var cell = [[CPCell alloc] initTextCell:@"Original"],
        copy = [cell copy];

    [copy setStringValue:@"Changed"];

    [self assert:@"Original" equals:[cell stringValue]];
    [self assert:@"Changed" equals:[copy stringValue]];
}

- (void)testACopyOfASubclassCopiesItsInstanceVariables
{
    var cell = [[_CPCellTestDrawingCell alloc] init];

    [cell drawWithFrame:CGRectMakeZero() inView:nil];

    [self assert:[cell drawnFrames] same:[[cell copy] drawnFrames]];
}

// MARK: - Coding

- (void)testCodingKeepsTheDefaults
{
    var decoded = [self roundTrip:[[CPCell alloc] init]];

    [self assert:CPNullCellType equals:[decoded type]];
    [self assertTrue:[decoded isEnabled]];
    [self assertTrue:[decoded hasValidObjectValue]];
    [self assert:CPNaturalTextAlignment equals:[decoded alignment]];
    [self assert:CPLineBreakByWordWrapping equals:[decoded lineBreakMode]];
    [self assert:CPLeftMouseUpMask equals:[decoded sendActionOn:0]];
}

- (void)testCodingKeepsEachAttribute
{
    var cell = [[CPCell alloc] initTextCell:@"Archived"],
        font = [CPFont boldSystemFontOfSize:17.0];

    [cell setFont:font];
    [cell setAllowsMixedState:YES];
    [cell setState:CPMixedState];
    [cell sendActionOn:CPLeftMouseDownMask | CPPeriodicMask];
    [cell setSendsActionOnEndEditing:YES];
    [cell setEnabled:NO];
    [cell setSelectable:YES];
    [cell setEditable:YES];
    [cell setScrollable:YES];
    [cell setBezeled:YES];
    [cell setHighlighted:YES];
    [cell setAllowsUndo:YES];
    [cell setControlSize:CPMiniControlSize];
    [cell setBackgroundStyle:CPBackgroundStyleLowered];
    [cell setIdentifier:@"cell"];
    [cell setAlignment:CPJustifiedTextAlignment];
    [cell setLineBreakMode:CPLineBreakByTruncatingMiddle];
    [cell setTruncatesLastVisibleLine:YES];
    [cell setUsesSingleLineMode:YES];
    [cell setBaseWritingDirection:CPWritingDirectionRightToLeft];
    [cell setUserInterfaceLayoutDirection:1];
    [cell setImportsGraphics:YES];
    [cell setMenu:[[CPMenu alloc] initWithTitle:@"Archived menu"]];
    [cell setRefusesFirstResponder:YES];
    [cell setShowsFirstResponder:YES];
    [cell setFocusRingType:2];
    [cell setRepresentedObject:@"not archived"];

    var decoded = [self roundTrip:cell];

    [self assert:CPTextCellType equals:[decoded type]];
    [self assert:@"Archived" equals:[decoded stringValue]];
    [self assert:@"Archived" equals:[decoded objectValue]];
    [self assert:font equals:[decoded font]];
    [self assertTrue:[decoded allowsMixedState]];
    [self assert:CPMixedState equals:[decoded state]];
    [self assert:(CPLeftMouseDownMask | CPPeriodicMask) equals:[decoded sendActionOn:0]];
    [self assertTrue:[decoded sendsActionOnEndEditing]];
    [self assertFalse:[decoded isEnabled]];
    [self assertTrue:[decoded isEditable]];
    [self assertTrue:[decoded isSelectable]];
    [self assertTrue:[decoded isScrollable]];
    [self assertTrue:[decoded isBezeled]];
    [self assertFalse:[decoded isBordered]];
    [self assertTrue:[decoded isHighlighted]];
    [self assertTrue:[decoded allowsUndo]];
    [self assert:CPMiniControlSize equals:[decoded controlSize]];
    [self assert:CPBackgroundStyleLowered equals:[decoded backgroundStyle]];
    [self assert:@"cell" equals:[decoded identifier]];
    [self assert:CPJustifiedTextAlignment equals:[decoded alignment]];
    [self assert:CPLineBreakByTruncatingMiddle equals:[decoded lineBreakMode]];
    [self assertTrue:[decoded truncatesLastVisibleLine]];
    [self assertTrue:[decoded usesSingleLineMode]];
    [self assert:CPWritingDirectionRightToLeft equals:[decoded baseWritingDirection]];
    [self assert:1 equals:[decoded userInterfaceLayoutDirection]];
    [self assertTrue:[decoded importsGraphics]];
    [self assertTrue:[decoded allowsEditingTextAttributes]];
    [self assert:@"Archived menu" equals:[[decoded menu] title]];
    [self assertTrue:[decoded refusesFirstResponder]];
    [self assertTrue:[decoded showsFirstResponder]];
    [self assert:2 equals:[decoded focusRingType]];
    [self assertNull:[decoded representedObject]];

    /* The selectable setting from before the cell became editable is kept. */
    [decoded setEditable:NO];
    [self assertTrue:[decoded isSelectable]];
}

- (void)testCodingKeepsAnImage
{
    var decoded = [self roundTrip:[[CPCell alloc] initImageCell:[self image]]];

    [self assert:CPImageCellType equals:[decoded type]];
    [self assert:@"cell.png" equals:[[decoded image] filename]];
}

- (void)testCodingKeepsAnInvalidValue
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setFormatter:[_CPCellTestNumberFormatter new]];
    [cell setStringValue:@"rejected"];

    var decoded = [self roundTrip:cell];

    [self assertNotNull:[decoded formatter]];
    [self assertFalse:[decoded hasValidObjectValue]];
    [self assertNull:[decoded objectValue]];
    [self assert:@"rejected" equals:[decoded stringValue]];
}

- (void)testCodingKeepsAFormattedValue
{
    var cell = [[CPCell alloc] initTextCell:@""];

    [cell setFormatter:[_CPCellTestNumberFormatter new]];
    [cell setStringValue:@"64"];

    var decoded = [self roundTrip:cell];

    [self assertTrue:[decoded hasValidObjectValue]];
    [self assert:64 equals:[decoded objectValue]];
    [self assert:@"64" equals:[decoded stringValue]];
}

@end

/*
    A formatter that reads and writes integers only.
*/
@implementation _CPCellTestNumberFormatter : CPFormatter

- (CPString)stringForObjectValue:(id)anObject
{
    return typeof anObject === "number" ? String(anObject) : nil;
}

- (BOOL)getObjectValue:(idRef)anObjectRef forString:(CPString)aString errorDescription:(CPStringRef)anErrorRef
{
    if (!/^-?\d+$/.test(aString))
        return NO;

    @deref(anObjectRef) = parseInt(aString, 10);

    return YES;
}

@end

/*
    An object that is not a string and has no string value.
*/
@implementation _CPCellTestValue : CPObject

- (CPString)description
{
    return @"test value";
}

@end

/*
    A view that counts the requests to lay it out again.
*/
@implementation _CPCellTestView : CPView
{
    int     _layoutRequests;
    BOOL    _isCounting;
}

- (void)reset
{
    _layoutRequests = 0;
    _isCounting = YES;
}

- (int)layoutRequests
{
    return _layoutRequests || 0;
}

- (void)setNeedsLayout
{
    if (_isCounting)
        _layoutRequests = (_layoutRequests || 0) + 1;

    [super setNeedsLayout];
}

@end

/*
    A cell that records the frames it draws.
*/
@implementation _CPCellTestDrawingCell : CPCell
{
    CPArray _drawnFrames;
}

- (CPArray)drawnFrames
{
    return _drawnFrames;
}

- (void)drawWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    if (!_drawnFrames)
        _drawnFrames = [];

    _drawnFrames.push(aFrame);
}

@end

/*
    A cell class with a default menu.
*/
@implementation _CPCellTestMenuCell : CPCell

+ (CPMenu)defaultMenu
{
    return [[CPMenu alloc] initWithTitle:@"Default"];
}

@end
