/*
 *  CGPathTest.j
 *  AppKit
 *
 *  Created by David Richardson on 18/12/2026.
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
    A path turned into SVG path data must draw what the canvas draws for the same path: the
    same points, the same curves, and arcs in the same direction, with y growing downwards.
*/
@implementation CGPathTest : OJTestCase
{
}

- (void)testAnEmptyPathHasNoData
{
    [self assert:@"" equals:CGPathCopySVGPathData(CGPathCreateMutable())];
}

- (void)testARectangleIsFourCornersAndAClose
{
    var path = CGPathCreateMutable();

    CGPathAddRect(path, nil, CGRectMake(0.0, 0.0, 10.0, 20.0));

    [self assert:@"M0 0L10 0L10 20L0 20Z" equals:CGPathCopySVGPathData(path)];
}

- (void)testCurvesKeepTheirControlPoints
{
    var path = CGPathCreateMutable();

    CGPathMoveToPoint(path, nil, 0.0, 0.0);
    CGPathAddQuadCurveToPoint(path, nil, 5.0, 0.0, 10.0, 5.0);
    CGPathAddCurveToPoint(path, nil, 1.5, 2.0, 3.0, 4.0, 5.0, 6.0);

    [self assert:@"M0 0Q5 0 10 5C1.5 2 3 4 5 6" equals:CGPathCopySVGPathData(path)];
}

- (void)testNumbersAreRoundedToThousandths
{
    var path = CGPathCreateMutable();

    CGPathMoveToPoint(path, nil, 1.0 / 3.0, 2.0 / 3.0);

    [self assert:@"M0.333 0.667" equals:CGPathCopySVGPathData(path)];
}

/*
    A quarter circle round (10, 10) with a radius of 10, from the right-hand point to the
    bottom one: clockwise on the screen it is the short way, the positive sweep; the other
    way round it is the long way, the negative sweep.
*/
- (void)testAClockwiseArcSweepsPositively
{
    var path = CGPathCreateMutable();

    CGPathAddArc(path, nil, 10.0, 10.0, 10.0, 0.0, PI_2, YES);

    [self assert:@"M20 10A10 10 0 0 1 10 20" equals:CGPathCopySVGPathData(path)];
}

- (void)testAnAnticlockwiseArcSweepsNegatively
{
    var path = CGPathCreateMutable();

    CGPathAddArc(path, nil, 10.0, 10.0, 10.0, 0.0, PI_2, NO);

    [self assert:@"M20 10A10 10 0 1 0 10 20" equals:CGPathCopySVGPathData(path)];
}

- (void)testAWholeCircleIsTwoHalfArcs
{
    var path = CGPathCreateMutable();

    CGPathAddArc(path, nil, 10.0, 10.0, 10.0, 0.0, PI2, YES);

    [self assert:@"M20 10A10 10 0 1 1 0 10A10 10 0 1 1 20 10" equals:CGPathCopySVGPathData(path)];
}

- (void)testAnArcAfterAPointStartsWithALine
{
    var path = CGPathCreateMutable();

    CGPathMoveToPoint(path, nil, 0.0, 0.0);
    CGPathAddArc(path, nil, 10.0, 10.0, 10.0, 0.0, PI_2, YES);

    [self assert:@"M0 0L20 10A10 10 0 0 1 10 20" equals:CGPathCopySVGPathData(path)];
}

/*
    Along the top edge to (10, 0), then down: a corner of radius 5 starts 5 points short of
    the corner and ends 5 points down, turning clockwise on the screen, and the path goes on
    from the arc's end.
*/
- (void)testAnArcToAPointRoundsTheCorner
{
    var path = CGPathCreateMutable();

    CGPathMoveToPoint(path, nil, 0.0, 0.0);
    CGPathAddArcToPoint(path, nil, 10.0, 0.0, 10.0, 10.0, 5.0);

    [self assert:@"M0 0L5 0A5 5 0 0 1 10 5" equals:CGPathCopySVGPathData(path)];
    /* The tangent point is computed through trigonometry, so it is compared within a millionth of a point */
    var current = CGPathGetCurrentPoint(path);

    [self assertTrue:ABS(current.x - 10.0) < 0.000001 && ABS(current.y - 5.0) < 0.000001 message:@"the current point is the arc's end, (10, 5), not " + CGStringFromPoint(current)];
}

- (void)testTwoSubpathsKeepTheirOwnStarts
{
    var path = CGPathCreateMutable();

    CGPathAddRect(path, nil, CGRectMake(0.0, 0.0, 10.0, 10.0));
    CGPathAddRect(path, nil, CGRectMake(2.0, 2.0, 6.0, 6.0));

    [self assert:@"M0 0L10 0L10 10L0 10ZM2 2L8 2L8 8L2 8Z" equals:CGPathCopySVGPathData(path)];
}

@end
