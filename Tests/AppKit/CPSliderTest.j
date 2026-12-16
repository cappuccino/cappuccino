@import <AppKit/AppKit.j>

@implementation CPSliderTest : OJTestCase
{
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];
}

- (void)testIsContinuous
{
    // While normally testing simple instance variables is a waste of time,
    // the 'Continuous' flag is stored in a special way.
    var slider = [[CPSlider alloc] initWithFrame:CGRectMakeZero()];

    [slider setContinuous:NO];
    [self assertFalse:[slider isContinuous]];

    [slider setContinuous:YES];
    [self assertTrue:[slider isContinuous]];
}

- (void)testEncoding
{
    // Previously, the isContinuous state has not been properly preserved through cpcoding.
    var slider = [[CPSlider alloc] initWithFrame:CGRectMakeZero()];

    [slider setContinuous:NO];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:slider]];
    [self assert:[slider isContinuous] equals:[decoded isContinuous] message:@"a decoded slider should preserve isContinuous (NO case)"];

    [slider setContinuous:YES];
    decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:slider]];
    [self assert:[slider isContinuous] equals:[decoded isContinuous] message:@"a decoded slider should preserve isContinuous (YES case)"];
}

// MARK: - The facade

- (void)testASliderIsAFacadeOverASliderCell
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)];

    [self assert:[CPSliderCell class] equals:[CPSlider cellClass]];
    [self assertTrue:[[slider cell] isKindOfClass:CPSliderCell]];
    [self assert:slider same:[[slider cell] controlView]];
}

/*
    A new slider is canonical AppKit's: the range 0 to 1, the value 0,
    continuous.
*/
- (void)testANewSliderHasCanonicalDefaults
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)];

    [self assert:0.0 equals:[slider minValue]];
    [self assert:1.0 equals:[slider maxValue]];
    [self assert:0.0 equals:[slider doubleValue]];
    [self assertTrue:[slider isContinuous]];
    [self assert:CPSliderTypeLinear equals:[slider sliderType]];
}

- (void)testTheValueIsTheCellsAndStaysInTheRange
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)];

    [slider setMaxValue:10.0];
    [slider setDoubleValue:12.0];

    [self assert:10.0 equals:[slider doubleValue]];
    [self assert:10.0 equals:[[slider cell] doubleValue]];
    [self assert:10 equals:[slider intValue]];
}

- (void)testAValueTheCellChangesReachesTheSlider
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)];

    [slider setMaxValue:10.0];
    [slider setDoubleValue:8.0];
    [slider setMaxValue:4.0];

    [self assert:4.0 equals:[slider doubleValue]];
}

- (void)testTheSlidersSettingsAreTheCells
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)],
        cell = [slider cell],
        color = [CPColor redColor];

    [slider setNumberOfTickMarks:5];
    [slider setTickMarkPosition:CPTickMarkPositionAbove];
    [slider setAllowsTickMarkValuesOnly:YES];
    [slider setSliderType:CPSliderTypeCircular];
    [slider setTrackFillColor:color];
    [slider setNeutralValue:0.5];
    [slider setTintProminence:CPTintProminenceSecondary];

    [self assert:5 equals:[cell numberOfTickMarks]];
    [self assert:CPTickMarkPositionAbove equals:[cell tickMarkPosition]];
    [self assertTrue:[cell allowsTickMarkValuesOnly]];
    [self assert:CPSliderTypeCircular equals:[cell sliderType]];
    [self assert:color same:[slider trackFillColor]];
    [self assert:0.5 equals:[slider neutralValue]];
    [self assert:CPTintProminenceSecondary equals:[slider tintProminence]];
}

- (void)testTheSlidersTargetActionAndEnabledStateReachTheCell
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)],
        target = [CPObject new];

    [slider setTarget:target];
    [slider setAction:@selector(description)];
    [slider setEnabled:NO];

    [self assert:target same:[[slider cell] target]];
    [self assert:@selector(description) equals:[[slider cell] action]];
    [self assertFalse:[[slider cell] isEnabled]];
}

/*
    Switching a slider between having tick marks and having none raised: the
    slider's former drawing removed its parts with a method that never
    existed.
*/
- (void)testASliderCanSwitchBetweenTickMarksAndNone
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)];

    [slider setNumberOfTickMarks:5];
    [slider layoutSubviews];
    [slider setNumberOfTickMarks:0];
    [slider layoutSubviews];
    [slider setNumberOfTickMarks:3];
    [slider layoutSubviews];

    [self assert:3 equals:[slider numberOfTickMarks]];
}

- (void)testASliderIsVerticalWhenTallerThanWide
{
    [self assertTrue:[[[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 19.0, 100.0)] isVertical]];
    [self assertFalse:[[[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)] isVertical]];
}

- (void)testCodingKeepsTheCellsSettings
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)];

    [slider setMaxValue:10.0];
    [slider setDoubleValue:7.5];
    [slider setNumberOfTickMarks:5];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:slider]];

    [self assert:10.0 equals:[decoded maxValue]];
    [self assert:7.5 equals:[decoded doubleValue]];
    [self assert:5 equals:[decoded numberOfTickMarks]];
    [self assert:decoded same:[[decoded cell] controlView]];
}

- (void)testTheConvenienceConstructorsGiveTheirRange
{
    var slider = [CPSlider sliderWithValue:3.0 minValue:1.0 maxValue:5.0 target:nil action:nil];

    [self assert:1.0 equals:[slider minValue]];
    [self assert:5.0 equals:[slider maxValue]];
    [self assert:3.0 equals:[slider doubleValue]];
    [self assertTrue:[slider isContinuous]];

    [self assert:1.0 equals:[[CPSlider sliderWithTarget:nil action:nil] maxValue]];
}

@end
