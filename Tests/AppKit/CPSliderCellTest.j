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
