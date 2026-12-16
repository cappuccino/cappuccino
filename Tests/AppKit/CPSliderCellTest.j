/*
 * CPSliderCellTest.j
 * AppKit Tests
 *
 * Tests of CPSliderCell against the NSSliderCell and NSSlider contract in
 * canonical AppKit's headers, and the defaults that canonical AppKit gives
 * where Apple leaves them undocumented (macOS 27.3, by probe).
 */

@import <AppKit/AppKit.j>

@implementation CPSliderCellTest : OJTestCase
{
}

- (void)setUp
{
    /* Sets the global CPApp, which AppKit uses. */
    [[CPApplication alloc] init];
}

- (CPException)exceptionIn:(Function)aFunction
{
    try
    {
        aFunction();
    }
    catch (anException)
    {
        return anException;
    }

    return nil;
}

/*
    A cell with the range 0 to 10.
*/
- (CPSliderCell)cellToTen
{
    var cell = [[CPSliderCell alloc] init];

    [cell setMaxValue:10.0];

    return cell;
}

// MARK: - Constants and class

- (void)testTheSliderTypesHaveCanonicalValues
{
    [self assert:0 equals:CPSliderTypeLinear];
    [self assert:1 equals:CPSliderTypeCircular];
    [self assert:CPSliderTypeLinear equals:CPLinearSlider];
    [self assert:CPSliderTypeCircular equals:CPCircularSlider];
}

- (void)testTheTickMarkPositionsHaveCanonicalValues
{
    [self assert:0 equals:CPTickMarkPositionBelow];
    [self assert:1 equals:CPTickMarkPositionAbove];
    [self assert:CPTickMarkPositionAbove equals:CPTickMarkPositionLeading];
    [self assert:CPTickMarkPositionBelow equals:CPTickMarkPositionTrailing];
}

- (void)testTheTintProminencesHaveCanonicalValues
{
    [self assert:0 equals:CPTintProminenceAutomatic];
    [self assert:1 equals:CPTintProminenceNone];
    [self assert:2 equals:CPTintProminencePrimary];
    [self assert:3 equals:CPTintProminenceSecondary];
}

- (void)testASliderCellIsAnActionCell
{
    [self assertTrue:[[[CPSliderCell alloc] init] isKindOfClass:CPActionCell]];
}

- (void)testASliderCellTracksUntilTheRelease
{
    [self assertTrue:[CPSliderCell prefersTrackingUntilMouseUp]];
}

// MARK: - Defaults

- (void)testANewSliderCellHasCanonicalDefaults
{
    var cell = [[CPSliderCell alloc] init];

    [self assert:0.0 equals:[cell minValue]];
    [self assert:1.0 equals:[cell maxValue]];
    [self assert:0.0 equals:[cell altIncrementValue]];
    [self assert:CPSliderTypeLinear equals:[cell sliderType]];
    [self assertFalse:[cell isVertical]];
    [self assert:20.0 equals:[cell knobThickness]];
}

- (void)testANewSliderCellHasNoTickMarks
{
    var cell = [[CPSliderCell alloc] init];

    [self assert:0 equals:[cell numberOfTickMarks]];
    [self assert:CPTickMarkPositionBelow equals:[cell tickMarkPosition]];
    [self assertFalse:[cell allowsTickMarkValuesOnly]];
}

- (void)testWithoutTickMarksTheClosestTickMarkValueIsTheValueItself
{
    [self assert:0.33 equals:[[[CPSliderCell alloc] init] closestTickMarkValueToValue:0.33]];
}

- (void)testWithoutTickMarksNoPointIsOnATickMark
{
    [self assert:CPNotFound equals:[[[CPSliderCell alloc] init] indexOfTickMarkAtPoint:CGPointMake(10.0, 10.0)]];
}

- (void)testTheTrackRectIsEmptyBeforeTheCellTracksOrDraws
{
    [self assertTrue:CGRectIsEmpty([[[CPSliderCell alloc] init] trackRect])];
}

- (void)testANewSliderCellIsAContinuousNullCell
{
    var cell = [[CPSliderCell alloc] init];

    [self assert:CPNullCellType equals:[cell type]];
    [self assertTrue:[cell isContinuous]];
    [self assert:(CPLeftMouseDownMask | CPLeftMouseDraggedMask | CPLeftMouseUpMask) equals:[cell sendActionOn:CPLeftMouseUpMask]];
}

- (void)testATextSliderCellHasAnEmptyRangeAndIsNotContinuous
{
    var cell = [[CPSliderCell alloc] initTextCell:@"x"];

    [self assert:0.0 equals:[cell maxValue]];
    [self assertFalse:[cell isContinuous]];
}

- (void)testContinuityIsTheActionWhileDragging
{
    var cell = [[CPSliderCell alloc] init];

    [cell setContinuous:NO];
    [self assertFalse:[cell isContinuous]];
    [self assert:0 equals:[cell sendActionOn:CPLeftMouseUpMask] & CPLeftMouseDraggedMask];

    [cell setContinuous:YES];
    [self assertTrue:[cell isContinuous]];
}

// MARK: - Value

- (void)testTheValueIsANumberEvenInANullCell
{
    var cell = [[CPSliderCell alloc] init];

    [cell setDoubleValue:0.25];

    [self assert:0.25 equals:[cell doubleValue]];
    [self assert:0.25 equals:[cell objectValue]];
}

- (void)testAValueOutsideTheRangeGoesToTheNearerEnd
{
    var cell = [[CPSliderCell alloc] init];

    [cell setDoubleValue:5.0];
    [self assert:1.0 equals:[cell doubleValue]];

    [cell setDoubleValue:-5.0];
    [self assert:0.0 equals:[cell doubleValue]];
}

- (void)testANewMaximumBelowTheValueBringsTheValueDown
{
    var cell = [self cellToTen];

    [cell setDoubleValue:8.0];
    [cell setMaxValue:4.0];

    [self assert:4.0 equals:[cell doubleValue]];
}

/*
    By probe: a new minimum above the value leaves the value, and a minimum
    above the maximum is kept as set; a value then set goes to the minimum.
*/
- (void)testANewMinimumAboveTheValueLeavesTheValue
{
    var cell = [self cellToTen];

    [cell setDoubleValue:8.0];
    [cell setMaxValue:4.0];
    [cell setMinValue:6.0];

    [self assert:6.0 equals:[cell minValue]];
    [self assert:4.0 equals:[cell maxValue]];
    [self assert:4.0 equals:[cell doubleValue]];

    [cell setObjectValue:@"3"];
    [self assert:6.0 equals:[cell doubleValue]];
}

- (void)testAStringValueIsReadAsANumber
{
    var cell = [self cellToTen];

    [cell setObjectValue:@"3.5"];

    [self assert:3.5 equals:[cell doubleValue]];
    [self assert:3 equals:[cell integerValue]];
}

// MARK: - Shape

- (void)testAnUnsetCellIsVerticalInATallView
{
    var cell = [[CPSliderCell alloc] init];

    [cell setControlView:[[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 24.0, 200.0)]];
    [self assertTrue:[cell isVertical]];

    [cell setControlView:[[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 24.0)]];
    [self assertFalse:[cell isVertical]];
}

- (void)testASetVerticalOverridesTheViewsShape
{
    var cell = [[CPSliderCell alloc] init];

    [cell setControlView:[[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 24.0, 200.0)]];
    [cell setVertical:NO];

    [self assertFalse:[cell isVertical]];
}

// MARK: - Tick marks

- (void)testTickMarksAreSpacedEvenlyOverTheRange
{
    var cell = [self cellToTen];

    [cell setNumberOfTickMarks:5];

    [self assert:[0, 2.5, 5, 7.5, 10] equals:[0, 1, 2, 3, 4].map(function(i) { return [cell tickMarkValueAtIndex:i]; })];
}

- (void)testOneTickMarkStandsAtTheMiddle
{
    var cell = [self cellToTen];

    [cell setNumberOfTickMarks:1];

    [self assert:5.0 equals:[cell tickMarkValueAtIndex:0]];
    [self assert:5.0 equals:[cell closestTickMarkValueToValue:9.0]];
}

- (void)testTheClosestTickMarkGoesLowerAtHalfwayAndToTheNearerEnd
{
    var cell = [self cellToTen];

    [cell setNumberOfTickMarks:5];

    [self assert:2.5 equals:[cell closestTickMarkValueToValue:3.3]];
    [self assert:2.5 equals:[cell closestTickMarkValueToValue:3.75]];
    [self assert:0.0 equals:[cell closestTickMarkValueToValue:-2.0]];
    [self assert:10.0 equals:[cell closestTickMarkValueToValue:12.0]];
}

- (void)testAnIndexThatIsNotATickMarkRaises
{
    var cell = [self cellToTen],
        exception = [self exceptionIn:function() { [cell tickMarkValueAtIndex:0]; }];

    [self assert:CPRangeException equals:[exception name]];
    [self assert:@"*** -[CPSliderCell tickMarkValueAtIndex:]: tick mark index 0 is beyond the 0-based range of tick marks (count 0)" equals:[exception reason]];

    [cell setNumberOfTickMarks:5];

    [self assert:CPRangeException equals:[[self exceptionIn:function() { [cell tickMarkValueAtIndex:5]; }] name]];
    [self assert:CPRangeException equals:[[self exceptionIn:function() { [cell tickMarkValueAtIndex:-1]; }] name]];
    [self assert:CPRangeException equals:[[self exceptionIn:function() { [cell rectOfTickMarkAtIndex:5]; }] name]];
}

- (void)testANegativeCountIsKeptAndCountsAsNone
{
    var cell = [self cellToTen];

    [cell setNumberOfTickMarks:-1];

    [self assert:-1 equals:[cell numberOfTickMarks]];
    [self assert:3.3 equals:[cell closestTickMarkValueToValue:3.3]];
}

- (void)testLimitingToTickMarksMovesTheValueToTheClosest
{
    var cell = [self cellToTen];

    [cell setNumberOfTickMarks:5];
    [cell setDoubleValue:3.3];
    [cell setAllowsTickMarkValuesOnly:YES];

    [self assert:2.5 equals:[cell doubleValue]];

    [cell setDoubleValue:6.1];

    [self assert:5.0 equals:[cell doubleValue]];
}

/*
    A slider switched between having tick marks and having none keeps
    working; the control's former drawing raised when it switched.
*/
- (void)testTickMarksCanBeSwitchedOnAndOff
{
    var cell = [self cellToTen];

    [cell setNumberOfTickMarks:5];
    [cell setNumberOfTickMarks:0];
    [cell setNumberOfTickMarks:3];

    [self assert:3 equals:[cell numberOfTickMarks]];
    [self assert:5.0 equals:[cell tickMarkValueAtIndex:1]];
}

// MARK: - Coding and copying

- (void)testCodingKeepsEverySetting
{
    var cell = [self cellToTen];

    [cell setMinValue:2.0];
    [cell setAltIncrementValue:0.5];
    [cell setSliderType:CPSliderTypeCircular];
    [cell setNumberOfTickMarks:4];
    [cell setTickMarkPosition:CPTickMarkPositionAbove];
    [cell setAllowsTickMarkValuesOnly:YES];
    [cell setDoubleValue:6.0];
    [cell _setNeutralValue:4.0];
    [cell _setTintProminence:CPTintProminencePrimary];
    [cell setContinuous:NO];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:cell]];

    [self assert:2.0 equals:[decoded minValue]];
    [self assert:10.0 equals:[decoded maxValue]];
    [self assert:0.5 equals:[decoded altIncrementValue]];
    [self assert:CPSliderTypeCircular equals:[decoded sliderType]];
    [self assert:4 equals:[decoded numberOfTickMarks]];
    [self assert:CPTickMarkPositionAbove equals:[decoded tickMarkPosition]];
    [self assertTrue:[decoded allowsTickMarkValuesOnly]];
    [self assert:[cell doubleValue] equals:[decoded doubleValue]];
    [self assert:4.0 equals:[decoded _neutralValue]];
    [self assert:CPTintProminencePrimary equals:[decoded _tintProminence]];
    [self assertFalse:[decoded isContinuous]];
}

- (void)testAnUnsetVerticalSettingStaysUnsetThroughCoding
{
    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:[[CPSliderCell alloc] init]]];

    [decoded setControlView:[[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 24.0, 200.0)]];

    [self assertTrue:[decoded isVertical]];
    [self assert:[decoded minValue] equals:[decoded _neutralValue]];
}

- (void)testACopyKeepsTheSettings
{
    var cell = [self cellToTen];

    [cell setNumberOfTickMarks:5];
    [cell setDoubleValue:7.5];

    var copy = [cell copy];

    [self assert:10.0 equals:[copy maxValue]];
    [self assert:5 equals:[copy numberOfTickMarks]];
    [self assert:7.5 equals:[copy doubleValue]];
}

- (void)testTheSettingsCanonicalAppKitKeepsOnTheSliderAreKept
{
    var cell = [self cellToTen],
        color = [CPColor redColor];

    [cell _setTrackFillColor:color];
    [cell _setNeutralValue:3.0];
    [cell _setTintProminence:CPTintProminenceSecondary];

    [self assert:color same:[cell _trackFillColor]];
    [self assert:3.0 equals:[cell _neutralValue]];
    [self assert:CPTintProminenceSecondary equals:[cell _tintProminence]];
}

/*
    Apple documents that the neutral value is the smallest value until it is
    set, and that automatic tint prominence is the default.
*/
- (void)testTheSettingsCanonicalAppKitKeepsOnTheSliderHaveDocumentedDefaults
{
    var cell = [[CPSliderCell alloc] init];

    [self assertNull:[cell _trackFillColor]];
    [self assert:[cell minValue] equals:[cell _neutralValue]];
    [self assert:CPTintProminenceAutomatic equals:[cell _tintProminence]];
}

@end
