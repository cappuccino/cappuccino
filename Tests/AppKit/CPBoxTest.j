/*
 *  CPBoxTest.j
 *  AppKit
 *
 *  Created by David Richardson on 31/10/2026.
 *  Copyright David Richardson 2026.
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA
 */

@import <AppKit/AppKit.j>

/*
    A box that is archived and read back must keep its content view, its title and
    its internal views, and the content view must remain inside the box.
*/
@implementation CPBoxTest : OJTestCase
{
    CPBox       box;
    CPView      contentView;
    Function    logWarning;
    CPArray     warnings;
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    warnings = [];
    logWarning = CPLog.warn;

    CPLog.warn = function(aMessage)
    {
        warnings.push(String(aMessage));
    };

    box = [[CPBox alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 100.0)];
    contentView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 60.0, 40.0)];

    [contentView addSubview:[[CPView alloc] initWithFrame:CGRectMake(3.0, 5.0, 20.0, 10.0)]];
    [box setContentView:contentView];
}

- (void)tearDown
{
    CPLog.warn = logWarning;
}

- (CPBox)archivedBox
{
    return [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:box]];
}

- (void)testArchivingKeepsTheContentView
{
    var decodedContentView = [[self archivedBox] contentView];

    [self assertNotNull:decodedContentView];
    [self assert:1 equals:[[decodedContentView subviews] count]];
    [self assertTrue:CGRectEqualToRect([contentView frame], [decodedContentView frame])];
}

- (void)testArchivingKeepsTheContentViewInsideTheBox
{
    var decodedBox = [self archivedBox],
        boxView = [[decodedBox contentView] superview];

    [self assertNotNull:boxView];
    [self assert:decodedBox equals:[boxView superview]];
    [self assertTrue:[[decodedBox subviews] containsObject:boxView]];
}

- (void)testArchivingLeavesTheBoxUnchanged
{
    var subviews = [box subviews];

    [self archivedBox];

    [self assert:subviews equals:[box subviews]];
    [self assert:contentView equals:[box contentView]];
}

- (void)testArchivingKeepsTheTitle
{
    [box setTitle:@"Title"];
    [box setTitlePosition:CPAtTop];

    var decodedBox = [self archivedBox];

    [self assert:@"Title" equals:[decodedBox title]];
    [self assert:CPAtTop equals:[decodedBox titlePosition]];
}

/*
    As in canonical AppKit, a new box has the title "Title" at the top, so a title set in
    code shows without its position being set.
*/
- (void)testANewBoxHasATitleAtTheTop
{
    var newBox = [[CPBox alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 100.0)];

    [self assert:@"Title" equals:[newBox title] message:@"the title"];
    [self assert:CPAtTop equals:[newBox titlePosition] message:@"the position"];
    [self assert:newBox same:[[newBox titleView] superview] message:@"the title view is shown"];

    [newBox setTitle:@"Settings"];

    [self assert:@"Settings" equals:[[newBox titleView] stringValue] message:@"a title set in code shows"];
}

- (void)testUntitledBoxDecodesWithoutAWarning
{
    [box setTitlePosition:CPNoTitle];
    [self archivedBox];

    [self assert:[] equals:warnings];
}

// MARK: - Fill of a custom box

/*
    As in AppKit, a custom box has no fill unless one was set: fillColor is clear by default for
    NSBoxCustom. A primary box keeps the theme's fill.
*/
- (void)testACustomBoxWithoutAFillHasNoFill
{
    [box setBoxType:CPBoxCustom];
    [box setBorderType:CPNoBorder];

    [self assertTrue:[[box fillColor] isEqual:[CPColor clearColor]] message:@"a custom box without a fill has the clear colour"];
}

- (void)testACustomBoxWithALineBorderAndNoFillHasNoFill
{
    [box setBoxType:CPBoxCustom];
    [box setBorderType:CPLineBorder];

    [self assertTrue:[[box fillColor] isEqual:[CPColor clearColor]] message:@"a custom box with a line border and no fill has the clear colour"];
}

- (void)testACustomBoxKeepsAFillThatWasSet
{
    [box setBoxType:CPBoxCustom];
    [box setBorderType:CPLineBorder];
    [box setFillColor:[CPColor redColor]];

    [self assertTrue:[[box fillColor] isEqual:[CPColor redColor]] message:@"a custom box keeps its fill"];
}

- (void)testArchivingKeepsTheFillOfACustomBox
{
    [box setBoxType:CPBoxCustom];
    [box setBorderType:CPLineBorder];
    [box setFillColor:[CPColor redColor]];

    [self assertTrue:[[[self archivedBox] fillColor] isEqual:[CPColor redColor]] message:@"a decoded custom box keeps its fill"];
}

- (void)testArchivingKeepsACustomBoxWithoutAFill
{
    [box setBoxType:CPBoxCustom];
    [box setBorderType:CPNoBorder];

    [self assertTrue:[[[self archivedBox] fillColor] isEqual:[CPColor clearColor]] message:@"a decoded custom box without a fill has the clear colour"];
}

- (void)testAPrimaryBoxKeepsTheThemeFill
{
    [self assertTrue:[box fillColor] === [box valueForThemeAttribute:@"background-color"] message:@"a primary box takes the theme's fill"];
}

// MARK: - Style of a custom box

/*
    As in canonical AppKit, a custom box takes its fill colour, border colour, border width and
    corner radius whatever its border type: NSBox makes them valid for NSBoxCustom, with no
    condition on the border. Sets the four values on a custom box with aBorderType and checks
    that the box keeps each, without a warning.
*/
- (void)assertACustomBoxKeepsItsStyleWithBorderType:(CPBorderType)aBorderType named:(CPString)aName
{
    [box setBoxType:CPBoxCustom];
    [box setBorderType:aBorderType];

    [box setFillColor:[CPColor redColor]];
    [box setBorderColor:[CPColor blueColor]];
    [box setBorderWidth:3.0];
    [box setCornerRadius:7.0];

    [self assertTrue:[[box fillColor] isEqual:[CPColor redColor]] message:@"fill colour, " + aName];
    [self assertTrue:[[box borderColor] isEqual:[CPColor blueColor]] message:@"border colour, " + aName];
    [self assert:3.0 equals:[box borderWidth] message:@"border width, " + aName];
    [self assert:7.0 equals:[box cornerRadius] message:@"corner radius, " + aName];
    [self assert:[] equals:warnings message:@"no warning, " + aName];
}

- (void)testACustomBoxWithALineBorderKeepsItsStyle
{
    [self assertACustomBoxKeepsItsStyleWithBorderType:CPLineBorder named:@"line border"];
}

- (void)testACustomBoxWithABezelBorderKeepsItsStyle
{
    [self assertACustomBoxKeepsItsStyleWithBorderType:CPBezelBorder named:@"bezel border"];
}

- (void)testACustomBoxWithAGrooveBorderKeepsItsStyle
{
    [self assertACustomBoxKeepsItsStyleWithBorderType:CPGrooveBorder named:@"groove border"];
}

- (void)testACustomBoxWithNoBorderKeepsItsStyle
{
    [self assertACustomBoxKeepsItsStyleWithBorderType:CPNoBorder named:@"no border"];
}

/*
    A box made in code has the groove border by default, so a custom box made in code takes its
    style without its border type being set. Reading the border type logs nothing, as in
    canonical AppKit, where its deprecation is reported only at compile time.
*/
- (void)testACustomBoxMadeInCodeKeepsItsStyle
{
    var newBox = [[CPBox alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 100.0)];

    [newBox setBoxType:CPBoxCustom];
    [newBox setFillColor:[CPColor redColor]];

    [self assert:CPGrooveBorder equals:[newBox borderType] message:@"the default border type"];
    [self assertTrue:[[newBox fillColor] isEqual:[CPColor redColor]] message:@"fill colour"];
    [self assert:[] equals:warnings message:@"no warning"];
}

/*
    As in canonical AppKit, the values of a custom box belong to the box but are drawn only
    while it is custom: a box turned primary takes the theme's values, and a box turned custom
    again has its own back.
*/
- (void)testAPrimaryBoxIgnoresTheValuesOfACustomBox
{
    var themeFill = [box fillColor],
        themeBorderWidth = [box borderWidth];

    [box setBoxType:CPBoxCustom];
    [box setFillColor:[CPColor redColor]];
    [box setBorderWidth:themeBorderWidth + 4.0];
    [box setBoxType:CPBoxPrimary];

    [self assertTrue:[box fillColor] === themeFill message:@"the theme's fill"];
    [self assert:themeBorderWidth equals:[box borderWidth] message:@"the theme's border width"];
}

- (void)testABoxTurnedCustomAgainHasItsValuesBack
{
    [box setBoxType:CPBoxCustom];
    [box setFillColor:[CPColor redColor]];
    [box setCornerRadius:9.0];
    [box setBoxType:CPBoxPrimary];
    [box setBoxType:CPBoxCustom];

    [self assertTrue:[[box fillColor] isEqual:[CPColor redColor]] message:@"fill colour"];
    [self assert:9.0 equals:[box cornerRadius] message:@"corner radius"];
}

- (void)testArchivingKeepsTheStyleOfACustomBox
{
    [box setBoxType:CPBoxCustom];
    [box setBorderType:CPBezelBorder];
    [box setFillColor:[CPColor redColor]];
    [box setBorderColor:[CPColor blueColor]];
    [box setBorderWidth:3.0];
    [box setCornerRadius:7.0];

    var decodedBox = [self archivedBox];

    [self assertTrue:[[decodedBox fillColor] isEqual:[CPColor redColor]] message:@"fill colour"];
    [self assertTrue:[[decodedBox borderColor] isEqual:[CPColor blueColor]] message:@"border colour"];
    [self assert:3.0 equals:[decodedBox borderWidth] message:@"border width"];
    [self assert:7.0 equals:[decodedBox cornerRadius] message:@"corner radius"];
}

/*
    A custom box from an older cib has its values among its own theme values, where the setters
    used to store them, and keeps them.
*/
- (void)testACustomBoxFromAnOlderCibKeepsItsValues
{
    [box setBoxType:CPBoxCustom];
    [box setValue:[CPColor redColor] forThemeAttribute:@"background-color"];
    [box setValue:5.0 forThemeAttribute:@"border-width"];

    var decodedBox = [self archivedBox];

    [self assertTrue:[[decodedBox fillColor] isEqual:[CPColor redColor]] message:@"fill colour"];
    [self assert:5.0 equals:[decodedBox borderWidth] message:@"border width"];
}

/*
    As in canonical AppKit, a custom box's content view stands inside its border: with no
    content margins, a border 10 points wide moves it 10 points in from each edge.
*/
- (void)testACustomBoxsContentViewStandsInsideItsBorder
{
    [box setTitlePosition:CPNoTitle];
    [box setBoxType:CPBoxCustom];
    [box setContentViewMargins:CGSizeMake(0.0, 0.0)];
    [box setBorderWidth:10.0];

    var boxViewSize = [[contentView superview] frameSize],
        frame = [contentView frame];

    [self assert:10.0 equals:CGRectGetMinX(frame) message:@"left"];
    [self assert:10.0 equals:CGRectGetMinY(frame) message:@"top"];
    [self assert:boxViewSize.width - 20.0 equals:CGRectGetWidth(frame) message:@"width"];
    [self assert:boxViewSize.height - 20.0 equals:CGRectGetHeight(frame) message:@"height"];
}

// MARK: - Drawing of a custom box

/*
    A custom box 200 by 100 points, with no title, a border 10 points wide and a corner
    radius of 9. Its corners are continuous, with a smoothing of 0.6, so a corner's curve
    starts 1.6 times its radius from the corner: the inner corner, of radius 9, starts 14.4
    points from the inner corner, which is 10 points in, so at 24.4. The outer corner's
    radius is worked back so that its curve starts there too: 9 + 10 / 1.6 = 15.25.
*/
- (void)customBoxWithAWideBorder
{
    [box setBoxType:CPBoxCustom];
    [box setTitlePosition:CPNoTitle];
    [box setBorderWidth:10.0];
    [box setCornerRadius:9.0];
}

/* Returns the point each subpath of SVG path data starts at, as "x y" */
- (CPArray)subpathStartsIn:(CPString)aPathData
{
    return aPathData.split("M").filter(function(aPart) { return aPart.length > 0; }).map(function(aPart)
    {
        return aPart.match(/^[-0-9.]+ [-0-9.]+/)[0];
    });
}

- (void)testACustomBoxsCornerCurvesStartAtTheSamePointsInsideAndOut
{
    [self customBoxWithAWideBorder];

    [self assert:15.25 equals:[box _customOuterCornerRadius] message:@"the outer radius"];
    [self assert:[@"24.4 0", @"24.4 10"] equals:[self subpathStartsIn:[box _customBorderPathData]] message:@"the border's outer and inner edges"];
    [self assert:[@"24.4 10"] equals:[self subpathStartsIn:[box _customFillPathData]] message:@"the fill"];
}

- (void)testACustomBoxsCornersAreContinuous
{
    [self customBoxWithAWideBorder];

    var fill = [box _customFillPathData];

    [self assertTrue:fill.indexOf("C") !== -1 message:@"Bezier curves lead into and out of each corner's arc"];
    [self assertTrue:fill.indexOf("A9 9 ") !== -1 message:@"each corner's arc has the box's radius"];
}

- (void)testACustomBoxWithoutABorderDrawsNoBorder
{
    [self customBoxWithAWideBorder];
    [box setBorderWidth:0.0];

    [self assert:@"" equals:[box _customBorderPathData]];
}

/*
    A radius larger than half the shorter side is limited to it, and a corner that would run
    past half the side loses its smoothing, so the corners never cross: with a radius of 80 on
    a box 100 points high, each corner is a circular arc of radius 50, starting 50 points from
    the corner.
*/
- (void)testACustomBoxsRadiusIsLimitedToHalfItsShorterSide
{
    [self customBoxWithAWideBorder];
    [box setBorderWidth:0.0];
    [box setCornerRadius:80.0];

    var fill = [box _customFillPathData];

    [self assert:[@"50 0"] equals:[self subpathStartsIn:fill] message:@"the curve starts halfway along"];
    [self assertTrue:fill.indexOf("A50 50 ") !== -1 message:@"the arc has half the shorter side as its radius"];
}

/*
    A title on the border line starts past the outer corner's curve and the title gap, so it
    does not cut into the corner: with a border 10 points wide and a radius of 8, the outer
    curve ends 1.6 × (8 + 10 / 1.6) = 22.8 points from the corner.
*/
- (void)testATitleOnTheBorderLineStartsPastTheCorner
{
    [box setBoxType:CPBoxCustom];
    [box setBorderWidth:10.0];
    [box setCornerRadius:8.0];
    [box setTitle:@"Title"];
    [box setTitlePosition:CPAtTop];

    [self assertTrue:CGRectGetMinX([box titleRect]) >= 22.8 + 3.0 - 0.001 message:@"the title starts past the corner and its gap"];
}

/*
    On a band thicker than the title, a 40-point border, a title on the line is centred on the
    band, and the break cuts through the band's whole thickness, not only the title's height.
*/
- (void)testATitleOnABandThickerThanItselfIsCentredAndBreaksTheWholeBand
{
    [box setBoxType:CPBoxCustom];
    [box setBorderWidth:40.0];
    [box setCornerRadius:8.0];
    [box setTitle:@"Title"];
    [box setTitlePosition:CPAtTop];

    var titleRect = [box titleRect],
        bandTop = CGRectGetMinY([[contentView superview] frame]),
        gap = [box _customBorderTitleGapRect];

    [self assertTrue:CGRectGetHeight(titleRect) < 40.0 message:@"the title is thinner than the band"];
    [self assertTrue:ABS(CGRectGetMidY(titleRect) - (bandTop + 20.0)) <= 0.5 message:@"the title is centred on the band"];
    [self assertTrue:CGRectGetMinY(gap) <= 0.0 && CGRectGetMaxY(gap) >= 40.0 message:@"the break cuts the whole band"];
}

// MARK: - Title and content

/*
    A custom box with no border and content margins of 5 points, so that the content view
    stands 5 points from the edge of the box view, or from a title inside the box, and the
    title's room shows in the frames alone.
*/
- (CPBox)titledBoxAt:(int)aPosition
{
    [box setBoxType:CPBoxCustom];
    [box setBorderWidth:0.0];
    [box setContentViewMargins:CGSizeMake(5.0, 5.0)];
    [box setTitle:@"Title"];
    [box setTitlePosition:aPosition];

    [self assertTrue:CGRectGetHeight([box titleRect]) > 0.0 message:@"the title has a height"];

    return box;
}

- (CGRect)contentFrameInBox
{
    return [box convertRect:[contentView bounds] fromView:contentView];
}

- (CGRect)boxViewFrame
{
    return [[contentView superview] frame];
}

/*
    Canonical AppKit puts a title above the top, or at the top, over the border, and one below
    the top inside it, above the content view; likewise at the bottom.
*/
- (void)testATitleAboveTheTopStandsOverTheBoxView
{
    [self titledBoxAt:CPAboveTop];

    [self assertTrue:CGRectGetMinY([self boxViewFrame]) >= CGRectGetMaxY([box titleRect]) message:@"the box view starts below the title"];
}

- (void)testATitleBelowTheTopStandsOverTheContentView
{
    [self titledBoxAt:CPBelowTop];

    [self assert:0.0 equals:CGRectGetMinY([self boxViewFrame]) message:@"the box view keeps the whole frame"];
    [self assertTrue:CGRectGetMinY([self contentFrameInBox]) >= CGRectGetMaxY([box titleRect]) message:@"the content view starts below the title"];
}

- (void)testATitleAboveTheBottomStandsUnderTheContentView
{
    [self titledBoxAt:CPAboveBottom];

    [self assert:CGRectGetHeight([box bounds]) equals:CGRectGetMaxY([self boxViewFrame]) message:@"the box view keeps the whole frame"];
    [self assertTrue:CGRectGetMaxY([self contentFrameInBox]) <= CGRectGetMinY([box titleRect]) message:@"the content view ends above the title"];
}

/*
    A title at the top is centred on the top border line, where canonical AppKit's
    NSAtTop puts it, and the content view stands below the title; at the bottom, likewise.
    The border is 2 points wide, so its line runs through the box view's first and last 2
    points; half a point either way is allowed for rounding.
*/
- (void)titledBoxWithABorderAt:(int)aPosition
{
    [box setBoxType:CPBoxCustom];
    [box setBorderWidth:2.0];
    [box setContentViewMargins:CGSizeMake(5.0, 5.0)];
    [box setTitle:@"Title"];
    [box setTitlePosition:aPosition];

    [self assertTrue:CGRectGetHeight([box titleRect]) > 0.0 message:@"the title has a height"];
}

- (void)testATitleAtTheTopIsCentredOnTheBorderLine
{
    [self titledBoxWithABorderAt:CPAtTop];

    var lineMiddle = CGRectGetMinY([self boxViewFrame]) + 1.0;

    [self assertTrue:ABS(CGRectGetMidY([box titleRect]) - lineMiddle) <= 0.5 message:@"the line runs through the title's middle"];
    [self assertTrue:CGRectGetMinY([self contentFrameInBox]) >= CGRectGetMaxY([box titleRect]) message:@"the content view starts below the title"];
}

- (void)testATitleAtTheBottomIsCentredOnTheBorderLine
{
    [self titledBoxWithABorderAt:CPAtBottom];

    var lineMiddle = CGRectGetMaxY([self boxViewFrame]) - 1.0;

    [self assertTrue:ABS(CGRectGetMidY([box titleRect]) - lineMiddle) <= 0.5 message:@"the line runs through the title's middle"];
    [self assertTrue:CGRectGetMaxY([self contentFrameInBox]) <= CGRectGetMinY([box titleRect]) message:@"the content view ends above the title"];
}

- (void)testATitleAtTheTopIsNotPlacedAsAboveTheTop
{
    [self titledBoxWithABorderAt:CPAboveTop];

    var aboveTop = CGRectGetMinY([self boxViewFrame]);

    [box setTitlePosition:CPAtTop];

    [self assertTrue:CGRectGetMinY([self boxViewFrame]) < aboveTop message:@"the border is higher, through the title"];
}

/*
    A separator has no title, as in canonical AppKit, even when it was given one before it
    became a separator.
*/
- (void)testASeparatorShowsNoTitle
{
    [box setTitle:@"Title"];
    [box setTitlePosition:CPAtTop];
    [box setBoxType:CPBoxSeparator];

    [self assertNull:[[box titleView] superview] message:@"the title view is not in the box"];
}

- (void)testATitleBelowTheBottomStandsUnderTheBoxView
{
    [self titledBoxAt:CPBelowBottom];

    [self assertTrue:CGRectGetMaxY([self boxViewFrame]) <= CGRectGetMinY([box titleRect]) message:@"the box view ends above the title"];
}

@end
