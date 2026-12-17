/*
 * CPSliderCellTest.j
 * AppKit Tests
 *
 * Tests of CPSliderCell against the NSSliderCell and NSSlider contract in
 * canonical AppKit's headers, and the defaults that canonical AppKit gives
 * where Apple leaves them undocumented (macOS 27.3, by probe).
 */

@import <AppKit/AppKit.j>

@class _CPSliderCellTestTarget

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

// MARK: - Circular tick marks

- (void)testACircularSlidersTickMarksGoEvenlyRoundTheDial
{
    var cell = [[CPSliderCell alloc] init];

    [cell setSliderType:CPSliderTypeCircular];
    [cell setNumberOfTickMarks:4];

    [self assert:[0, 0.25, 0.5, 0.75] equals:[0, 1, 2, 3].map(function(i) { return [cell tickMarkValueAtIndex:i]; })];
    [self assert:0.0 equals:[cell closestTickMarkValueToValue:0.9] message:@"the largest value is the smallest again"];
}

// MARK: - Geometry

/*
    A slider 100 points wide and 19 high, as the cell's control view, with a
    bar 3 points thick, a knob 15 points square and tick marks 2 by 4: the
    bar is centred at y 8, and the knob travels 85 points.
*/
- (CPSliderCell)cellInSlider
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 100.0, 19.0)],
        cell = [[CPSliderCell alloc] init];

    [slider setValue:3.0 forThemeAttribute:@"track-width"];
    [slider setValue:CGSizeMake(15.0, 15.0) forThemeAttribute:@"knob-size"];
    [slider setValue:CGSizeMake(2.0, 4.0) forThemeAttribute:@"tick-mark-size"];
    [slider setValue:[CPColor grayColor] forThemeAttribute:@"knob-color"];
    [slider setValue:[CPColor lightGrayColor] forThemeAttribute:@"track-color"];
    [cell setControlView:slider];

    return cell;
}

- (void)assertRect:(CGRect)anExpected equals:(CGRect)anActual message:(CPString)aMessage
{
    [self assert:CGStringFromRect(anExpected) equals:CGStringFromRect(anActual) message:aMessage];
}

- (void)testTheBarIsCentredAcrossTheFrame
{
    [self assertRect:CGRectMake(0.0, 8.0, 100.0, 3.0) equals:[[self cellInSlider] barRectFlipped:YES] message:@"bar"];
}

- (void)testTheKnobTravelsAlongTheBar
{
    var cell = [self cellInSlider];

    [self assertRect:CGRectMake(0.0, 2.0, 15.0, 15.0) equals:[cell knobRectFlipped:YES] message:@"at the smallest value"];

    [cell setDoubleValue:1.0];

    [self assertRect:CGRectMake(85.0, 2.0, 15.0, 15.0) equals:[cell knobRectFlipped:YES] message:@"at the largest value"];
}

- (void)testAKnobOnATickMarkIsCentredOnTheMark
{
    var cell = [self cellInSlider];

    [cell setNumberOfTickMarks:5];
    [cell setAllowsTickMarkValuesOnly:YES];
    [cell setDoubleValue:0.5];

    [self assert:CGRectGetMidX([cell rectOfTickMarkAtIndex:2]) equals:CGRectGetMidX([cell knobRectFlipped:YES]) message:@"the knob's centre on a mark two points wide"];
}

- (void)testTheKnobThicknessIsTheThemesKnobSize
{
    [self assert:15.0 equals:[[self cellInSlider] knobThickness]];
}

- (void)testTheBarFillsFromTheNeutralValueToTheValue
{
    var cell = [self cellInSlider];

    [cell setDoubleValue:0.5];
    [self assertRect:CGRectMake(0.0, 8.0, 50.0, 3.0) equals:[cell _filledBarRect] message:@"from the smallest value"];

    [cell _setNeutralValue:0.75];
    [self assertRect:CGRectMake(50.0, 8.0, 25.0, 3.0) equals:[cell _filledBarRect] message:@"from the neutral value"];
}

/*
    With 5 tick marks below the bar, the marks stand under the knob's centre
    at each of its 5 positions, and the bar moves up beside them.
*/
- (void)testTickMarksStandUnderTheKnobsCentres
{
    var cell = [self cellInSlider];

    [cell setMaxValue:10.0];
    [cell setNumberOfTickMarks:5];

    [self assertRect:CGRectMake(7.0, 15.0, 2.0, 4.0) equals:[cell rectOfTickMarkAtIndex:0] message:@"first"];
    [self assertRect:CGRectMake(28.0, 15.0, 2.0, 4.0) equals:[cell rectOfTickMarkAtIndex:1] message:@"second"];
    [self assertRect:CGRectMake(0.0, 6.0, 100.0, 3.0) equals:[cell barRectFlipped:YES] message:@"bar beside the tick marks"];
}

- (void)testThePointUnderTheKnobsTravelGivesTheValue
{
    var cell = [self cellInSlider];

    [self assert:0.5 equals:[cell _valueAtPoint:CGPointMake(50.0, 9.0)]];
    [self assert:0.0 equals:[cell _valueAtPoint:CGPointMake(-20.0, 9.0)]];
    [self assert:1.0 equals:[cell _valueAtPoint:CGPointMake(200.0, 9.0)]];
}

- (void)testTheTickMarkAtAPointIsTheClosest
{
    var cell = [self cellInSlider];

    [cell setMaxValue:10.0];
    [cell setNumberOfTickMarks:5];

    [self assert:1 equals:[cell indexOfTickMarkAtPoint:CGPointMake(30.0, 9.0)]];
}

- (void)testTheCellsSettingsChooseTheThemeStates
{
    var cell = [self cellInSlider],
        view = [cell controlView];

    [cell setNumberOfTickMarks:3];
    [cell setTickMarkPosition:CPTickMarkPositionAbove];

    var state = [cell _themeStateInView:view];

    [self assertTrue:state.hasThemeState(CPThemeStateTickedSlider)];
    [self assertTrue:state.hasThemeState(CPThemeStateAboveLeftTickedSlider)];
    [self assertFalse:state.hasThemeState(CPThemeStateVertical)];

    [cell setVertical:YES];

    [self assertTrue:[cell _themeStateInView:view].hasThemeState(CPThemeStateVertical)];
}

// MARK: - Drawing

- (void)testDrawingPlacesTheKnobAndRecordsTheTrackRect
{
    var cell = [self cellInSlider],
        view = [cell controlView];

    [cell setDoubleValue:1.0];
    [cell drawWithFrame:[view bounds] inView:view];

    var knob = [view _cellDrawingElement:@"knob" forCell:cell];

    [self assertNotNull:knob];
    [self assert:@"85px" equals:knob.style.left];
    [self assertRect:[view bounds] equals:[cell trackRect] message:@"track rect"];
}

- (void)testABarWithTickMarksIsNotFilledUnlessItsProminenceSaysSo
{
    var cell = [self cellInSlider];

    [self assertTrue:[cell _fillsBar] message:@"no tick marks"];

    [cell setNumberOfTickMarks:3];
    [self assertFalse:[cell _fillsBar] message:@"tick marks, automatic"];

    [cell _setTintProminence:CPTintProminencePrimary];
    [self assertTrue:[cell _fillsBar] message:@"tick marks, primary"];

    [cell _setTintProminence:CPTintProminenceNone];
    [cell setNumberOfTickMarks:0];
    [self assertFalse:[cell _fillsBar] message:@"no prominence"];
}

// MARK: - Tracking

- (CPEvent)event:(CPEventType)aType at:(float)x
{
    return [CPEvent mouseEventWithType:aType location:CGPointMake(x, 9.0) modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:0];
}

/*
    Tracks a press at x in the cell's slider, the drags at each of xs, and a
    release at the last point.
*/
- (void)track:(CPSliderCell)aCell from:(float)x through:(CPArray)xs
{
    var view = [aCell controlView];

    [aCell trackMouse:[self event:CPLeftMouseDown at:x] inRect:[view bounds] ofView:view untilMouseUp:YES];

    for (var i = 0; i < xs.length; i++)
        [CPApp sendEvent:[self event:CPLeftMouseDragged at:xs[i]]];

    [CPApp sendEvent:[self event:CPLeftMouseUp at:xs.length ? xs[xs.length - 1] : x]];
}

- (CPSliderCell)trackedCellWithTarget:(_CPSliderCellTestTarget)aTarget
{
    var cell = [self cellInSlider];

    [cell setTarget:aTarget];
    [cell setAction:@selector(sliderAction:)];

    return cell;
}

- (void)testAPressOnTheBarMovesTheKnobThere
{
    var target = [_CPSliderCellTestTarget new],
        cell = [self trackedCellWithTarget:target];

    [self track:cell from:50.0 through:[]];

    [self assert:0.5 equals:[cell doubleValue]];
}

/*
    The knob is taken 4.5 points left of its centre, so a drag to 45.5 puts
    its centre at 50, the middle of its travel.
*/
- (void)testTheKnobKeepsWhereItWasTaken
{
    var cell = [self trackedCellWithTarget:[_CPSliderCellTestTarget new]];

    [self track:cell from:3.0 through:[20.0, 45.5]];

    [self assert:0.5 equals:[cell doubleValue]];
}

- (void)testAContinuousCellSendsItsActionOnPressDragAndRelease
{
    var target = [_CPSliderCellTestTarget new],
        cell = [self trackedCellWithTarget:target];

    [self track:cell from:50.0 through:[60.0, 70.0]];

    [self assert:4 equals:[target count] message:@"press, two drags, release"];
}

- (void)testTheValueFollowsThePointerEvenWithoutContinuity
{
    var target = [_CPSliderCellTestTarget new],
        cell = [self trackedCellWithTarget:target];

    [cell setContinuous:NO];
    [self track:cell from:20.0 through:[50.0]];

    [self assert:0.5 equals:[cell doubleValue]];
    [self assert:2 equals:[target count] message:@"press and release only"];
}

- (void)testWithTickMarkValuesOnlyTheValueGoesFromTickMarkToTickMark
{
    var cell = [self trackedCellWithTarget:[_CPSliderCellTestTarget new]];

    [cell setMaxValue:10.0];
    [cell setNumberOfTickMarks:5];
    [cell setAllowsTickMarkValuesOnly:YES];

    [self track:cell from:50.0 through:[33.0]];

    [self assert:2.5 equals:[cell doubleValue]];
}

- (void)testTheKnobIsHighlightedWhileTracked
{
    var cell = [self trackedCellWithTarget:[_CPSliderCellTestTarget new]],
        view = [cell controlView];

    [cell trackMouse:[self event:CPLeftMouseDown at:50.0] inRect:[view bounds] ofView:view untilMouseUp:YES];
    [self assertTrue:[cell isHighlighted]];

    [CPApp sendEvent:[self event:CPLeftMouseUp at:50.0]];
    [self assertFalse:[cell isHighlighted]];
}

- (void)testTheTargetIsToldWhenTheSliderFinishes
{
    var target = [_CPSliderCellTestTarget new],
        cell = [self trackedCellWithTarget:target];

    [self track:cell from:50.0 through:[]];

    [self assert:[cell controlView] same:[target finishedSender]];
}

- (void)testTrackingRecordsTheTrackRect
{
    var cell = [self trackedCellWithTarget:[_CPSliderCellTestTarget new]];

    [self track:cell from:50.0 through:[]];

    [self assertRect:CGRectMake(0.0, 0.0, 100.0, 19.0) equals:[cell trackRect] message:@"track rect"];
}

// MARK: - Vertical tick marks

/*
    A vertical slider 19 points wide and 100 high, as the cell's control
    view, with a bar 3 points thick, a knob 15 points square and tick marks
    4 points across and 2 along the bar, as a vertical slider's marks lie.
    The knob travels 85 points, and its centre runs from y 92.5 at the
    smallest value, at the bottom, to y 7.5 at the largest, at the top.
*/
- (CPSliderCell)cellInVerticalSlider
{
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(0.0, 0.0, 19.0, 100.0)],
        cell = [[CPSliderCell alloc] init];

    [slider setValue:3.0 forThemeAttribute:@"track-width"];
    [slider setValue:CGSizeMake(15.0, 15.0) forThemeAttribute:@"knob-size"];
    [slider setValue:CGSizeMake(4.0, 2.0) forThemeAttribute:@"tick-mark-size"];
    [slider setValue:[CPColor grayColor] forThemeAttribute:@"knob-color"];
    [slider setValue:[CPColor lightGrayColor] forThemeAttribute:@"track-color"];
    [cell setControlView:slider];
    [cell setVertical:YES];

    return cell;
}

- (CPEvent)event:(CPEventType)aType atPoint:(CGPoint)aPoint
{
    return [CPEvent mouseEventWithType:aType location:aPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:0];
}

/*
    Tracks a press at y on the bar of the cell's vertical slider, the drags
    at each of ys, and a release at the last point.
*/
- (void)track:(CPSliderCell)aCell fromY:(float)y throughYs:(CPArray)ys
{
    var view = [aCell controlView],
        x = CGRectGetMidX([aCell barRectFlipped:YES]);

    [aCell trackMouse:[self event:CPLeftMouseDown atPoint:CGPointMake(x, y)] inRect:[view bounds] ofView:view untilMouseUp:YES];

    for (var i = 0; i < ys.length; i++)
        [CPApp sendEvent:[self event:CPLeftMouseDragged atPoint:CGPointMake(x, ys[i])]];

    [CPApp sendEvent:[self event:CPLeftMouseUp atPoint:CGPointMake(x, ys.length ? ys[ys.length - 1] : y)]];
}

/*
    The bar moves aside to make room for the marks: to the left of marks on
    the trailing side, which is the default, and to the right of marks on
    the leading side.
*/
- (void)testAVerticalBarMovesAsideForItsTickMarks
{
    var cell = [self cellInVerticalSlider];

    [self assertRect:CGRectMake(8.0, 0.0, 3.0, 100.0) equals:[cell barRectFlipped:YES] message:@"no tick marks, centred"];

    [cell setNumberOfTickMarks:5];
    [self assertRect:CGRectMake(6.0, 0.0, 3.0, 100.0) equals:[cell barRectFlipped:YES] message:@"marks trailing"];

    [cell setTickMarkPosition:CPTickMarkPositionLeading];
    [self assertRect:CGRectMake(10.0, 0.0, 3.0, 100.0) equals:[cell barRectFlipped:YES] message:@"marks leading"];
}

/*
    The marks stand beside the knob's centre at each of its 5 positions, the
    first, with the smallest value, at the bottom: the second is centred at
    y 71, the fourth at y 29.
*/
- (void)testVerticalTickMarksStandBesideTheKnobsCentresFromTheBottomUp
{
    var cell = [self cellInVerticalSlider];

    [cell setMaxValue:10.0];
    [cell setNumberOfTickMarks:5];

    [self assertRect:CGRectMake(15.0, 70.0, 4.0, 2.0) equals:[cell rectOfTickMarkAtIndex:1] message:@"second, trailing"];
    [self assertRect:CGRectMake(15.0, 28.0, 4.0, 2.0) equals:[cell rectOfTickMarkAtIndex:3] message:@"fourth, trailing"];

    [cell setTickMarkPosition:CPTickMarkPositionLeading];

    [self assertRect:CGRectMake(0.0, 70.0, 4.0, 2.0) equals:[cell rectOfTickMarkAtIndex:1] message:@"second, leading"];
}

/*
    A knob on a mark is centred on the mark along the bar, and on the bar
    across it, on whichever side the marks stand.
*/
- (void)testAVerticalKnobOnATickMarkIsCentredOnTheMarkAndTheBar
{
    var cell = [self cellInVerticalSlider];

    [cell setNumberOfTickMarks:5];
    [cell setAllowsTickMarkValuesOnly:YES];
    [cell setDoubleValue:0.5];

    [self assert:CGRectGetMidY([cell rectOfTickMarkAtIndex:2]) equals:CGRectGetMidY([cell knobRectFlipped:YES]) message:@"along the bar"];
    [self assert:CGRectGetMidX([cell barRectFlipped:YES]) equals:CGRectGetMidX([cell knobRectFlipped:YES]) message:@"across the bar, marks trailing"];

    [cell setTickMarkPosition:CPTickMarkPositionLeading];

    [self assert:CGRectGetMidX([cell barRectFlipped:YES]) equals:CGRectGetMidX([cell knobRectFlipped:YES]) message:@"across the bar, marks leading"];
}

- (void)testTheVerticalTickMarkAtAPointIsTheClosest
{
    var cell = [self cellInVerticalSlider];

    [cell setMaxValue:10.0];
    [cell setNumberOfTickMarks:5];

    [self assert:1 equals:[cell indexOfTickMarkAtPoint:CGPointMake(7.5, 71.25)] message:@"the second mark from the bottom"];
}

/*
    A press a quarter of the way up the knob's travel gives a quarter of the
    range: the smallest value is at the bottom.
*/
- (void)testAPressOnAVerticalBarMovesTheKnobThere
{
    var cell = [self cellInVerticalSlider];

    [cell setTarget:[_CPSliderCellTestTarget new]];
    [cell setAction:@selector(sliderAction:)];
    [self track:cell fromY:71.25 throughYs:[]];

    [self assert:0.25 equals:[cell doubleValue]];
}

/*
    From the middle mark, a drag to y 33, where the value is 7, takes the
    knob to the closest mark, 7.5.
*/
- (void)testWithTickMarkValuesOnlyAVerticalValueGoesFromTickMarkToTickMark
{
    var cell = [self cellInVerticalSlider];

    [cell setTarget:[_CPSliderCellTestTarget new]];
    [cell setAction:@selector(sliderAction:)];
    [cell setMaxValue:10.0];
    [cell setNumberOfTickMarks:5];
    [cell setAllowsTickMarkValuesOnly:YES];

    [self track:cell fromY:50.0 throughYs:[33.0]];

    [self assert:7.5 equals:[cell doubleValue]];
}

/*
    A vertical slider's marks on the leading side, the left, take the theme
    state of marks above; on the trailing side, the right, that of marks
    below.
*/
- (void)testAVerticalSlidersTickMarkSideChoosesTheThemeState
{
    var cell = [self cellInVerticalSlider],
        view = [cell controlView];

    [cell setNumberOfTickMarks:3];
    [cell setTickMarkPosition:CPTickMarkPositionLeading];

    var state = [cell _themeStateInView:view];

    [self assertTrue:state.hasThemeState(CPThemeStateVertical) message:@"vertical"];
    [self assertTrue:state.hasThemeState(CPThemeStateTickedSlider) message:@"ticked"];
    [self assertTrue:state.hasThemeState(CPThemeStateAboveLeftTickedSlider) message:@"leading is above and left"];
    [self assertFalse:state.hasThemeState(CPThemeStateBelowRightTickedSlider) message:@"leading is not below and right"];

    [cell setTickMarkPosition:CPTickMarkPositionTrailing];
    state = [cell _themeStateInView:view];

    [self assertTrue:state.hasThemeState(CPThemeStateBelowRightTickedSlider) message:@"trailing is below and right"];
    [self assertFalse:state.hasThemeState(CPThemeStateAboveLeftTickedSlider) message:@"trailing is not above and left"];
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

@implementation _CPSliderCellTestTarget : CPObject
{
    int     _count          @accessors(readonly, property=count);
    id      _finishedSender @accessors(readonly, property=finishedSender);
}

- (void)sliderAction:(id)aSender
{
    _count = (_count || 0) + 1;
}

- (void)sliderDidFinish:(id)aSender
{
    _finishedSender = aSender;
}

@end
