/*
 * CGPath.j
 * AppKit
 *
 * Created by Francisco Tolmasky.
 * Copyright 2008, 280 North, Inc.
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

@import "CGAffineTransform.j"
@import "CGGeometry.j"

@typedef CGPath

kCGPathElementMoveToPoint           = 0;
kCGPathElementAddLineToPoint        = 1;
kCGPathElementAddQuadCurveToPoint   = 2;
kCGPathElementAddCurveToPoint       = 3;
kCGPathElementCloseSubpath          = 4;

kCGPathElementAddArc                = 5;
kCGPathElementAddArcToPoint         = 6;

/*!
    @addtogroup coregraphics
    @{
*/

/*!
    Returns a new CGPath object.
*/
function CGPathCreateMutable()
{
    return { count:0, start:CGPointMake(0, 0), current:CGPointMake(0, 0), elements:[] };
}

/*!
    Returns a copy of the given path object.
*/

function CGPathCreateMutableCopy(aPath)
{
    var path = CGPathCreateMutable();

    CGPathAddPath(path, aPath);

    return path;
}

/*!
    Returns a copy of the given path object.
*/

function CGPathCreateCopy(aPath)
{
    return CGPathCreateMutableCopy(aPath);
}

function CGPathRelease(aPath)
{
}

function CGPathRetain(aPath)
{
    return aPath;
}

function CGPathAddArc(aPath, aTransform, x, y, aRadius, aStartAngle, anEndAngle, isClockwise)
{
    if (aTransform && !CGAffineTransformIsIdentity(aTransform))
    {
        var center = CGPointMake(x, y),
            end = CGPointMake(COS(anEndAngle), SIN(anEndAngle)),
            start = CGPointMake(COS(aStartAngle), SIN(aStartAngle));

        end = CGPointApplyAffineTransform(end, aTransform);
        start = CGPointApplyAffineTransform(start, aTransform);
        center = CGPointApplyAffineTransform(center, aTransform);

        x = center.x;
        y = center.y;

        var oldEndAngle = anEndAngle,
            oldStartAngle = aStartAngle;

        anEndAngle = ATAN2(end.y - aTransform.ty, end.x - aTransform.tx);
        aStartAngle = ATAN2(start.y - aTransform.ty, start.x - aTransform.tx);

        // Angles that equal "modulo" 2 pi return as equal after transforming them,
        // so we have to make sure to make them different again if they were different
        // to start out with.  It's the difference between no circle and a full circle.
        if (anEndAngle === aStartAngle && oldEndAngle !== oldStartAngle)
            if (oldStartAngle > oldEndAngle)
                anEndAngle = anEndAngle - PI2;
            else
                aStartAngle = aStartAngle - PI2;

        aRadius = CGSizeMake(aRadius, 0);
        aRadius = CGSizeApplyAffineTransform(aRadius, aTransform);
        aRadius = SQRT(aRadius.width * aRadius.width + aRadius.height * aRadius.height);
    }

    /*
        From the Cocoa docs:

        If the specified path already contains a subpath, Quartz implicitly adds a line connecting the subpath’s current point to the beginning of the arc. If the path is empty, Quartz creates a new subpath with a starting point set to the starting point of the arc.

        The ending point of the arc becomes the new current point of the path.
    */
    var arcEndX = x + aRadius * COS(anEndAngle),
        arcEndY = y + aRadius * SIN(anEndAngle),
        arcStartX = x + aRadius * COS(aStartAngle),
        arcStartY = y + aRadius * SIN(aStartAngle);

    if (aPath.count)
    {
        if (aPath.current.x !== x || aPath.current.y !== y)
            CGPathAddLineToPoint(aPath, aTransform, arcStartX, arcStartY);
    }
    else
    {
        aPath.start = CGPointMake(arcStartX, arcStartY);
    }

    aPath.current = CGPointMake(arcEndX, arcEndY);
    aPath.elements[aPath.count++] = { type:kCGPathElementAddArc, x:x, y:y, radius:aRadius, startAngle:aStartAngle, endAngle:anEndAngle, isClockwise:isClockwise };
}

function CGPathAddArcToPoint(aPath, aTransform, x1, y1, x2, y2, aRadius)
{
    var p1 = CGPointMake(x1, y1),
        p2 = CGPointMake(x2, y2);

    if (aTransform)
    {
        p1 = CGPointApplyAffineTransform(p1, aTransform);
        p2 = CGPointApplyAffineTransform(p2, aTransform);
    }

    /*
        From the Cocoa docs:

        If the current point and the first tangent point of the arc (the starting point) are not equal, Quartz appends a straight line segment from the current point to the first tangent point.

        The ending point of the arc becomes the new current point of the path.

        2026-12-18: The element itself carries that line: the canvas's arcTo draws a line from
        the current point to the first tangent point, and so does CGPathCopySVGPathData. The
        current point becomes the arc's end, the second tangent point. Problem: an arc to a
        point added after a current point drew a sharp corner with no arc. Cause: a line to the
        corner point p1 was added first, so the arc started at the corner, where it has no
        length; and the current point was set to p2, which the arc never reaches.
    */
    var current = aPath.count ? aPath.current : nil,
        end = p1;

    if (!aPath.count)
        aPath.start = p1;

    if (current)
    {
        var ax = current.x - p1.x,
            ay = current.y - p1.y,
            bx = p2.x - p1.x,
            by = p2.y - p1.y,
            aLength = SQRT(ax * ax + ay * ay),
            bLength = SQRT(bx * bx + by * by);

        /* With a corner to round, the arc ends where it meets the line towards p2 */
        if (aRadius > 0.0 && aLength > 0.0 && bLength > 0.0 && (ax * by - ay * bx) !== 0.0)
        {
            var angle = ACOS((ax * bx + ay * by) / (aLength * bLength)),
                distance = aRadius / TAN(angle / 2.0);

            end = CGPointMake(p1.x + bx / bLength * distance, p1.y + by / bLength * distance);
        }
    }

    aPath.current = end;
    aPath.elements[aPath.count++] = { type:kCGPathElementAddArcToPoint, p1x:p1.x, p1y:p1.y, p2x:p2.x, p2y:p2.y, radius:aRadius };
}

function CGPathAddCurveToPoint(aPath, aTransform, cp1x, cp1y, cp2x, cp2y, x, y)
{
    var cp1 = CGPointMake(cp1x, cp1y),
        cp2 = CGPointMake(cp2x, cp2y),
        end = CGPointMake(x, y);

    if (aTransform)
    {
        cp1 = CGPointApplyAffineTransform(cp1, aTransform);
        cp2 = CGPointApplyAffineTransform(cp2, aTransform);
        end = CGPointApplyAffineTransform(end, aTransform);
    }

    aPath.current = end;
    aPath.elements[aPath.count++] = { type:kCGPathElementAddCurveToPoint, cp1x:cp1.x, cp1y:cp1.y, cp2x:cp2.x, cp2y:cp2.y, x:end.x, y:end.y };
}

function CGPathAddLines(aPath, aTransform, points, count)
{
    if (count == null)
        count = points.length;

    if (!aPath || count < 1)
        return;

    CGPathMoveToPoint(aPath, aTransform, points[0].x, points[0].y);

    for (var i = 1; i < count; ++i)
        CGPathAddLineToPoint(aPath, aTransform, points[i].x, points[i].y);
}

function CGPathAddLineToPoint(aPath, aTransform, x, y)
{
    var point = CGPointMake(x, y);

    if (aTransform !== NULL)
        point = CGPointApplyAffineTransform(point, aTransform);

    aPath.elements[aPath.count++] = { type: kCGPathElementAddLineToPoint, x:point.x, y:point.y };
    aPath.current = point;
}

function CGPathAddPath(aPath, aTransform, anotherPath)
{
    for (var i = 0, count = anotherPath.count; i < count; ++i)
    {
        var element = anotherPath.elements[i];

        switch (element.type)
        {
            case kCGPathElementAddLineToPoint:
                CGPathAddLineToPoint(aPath, aTransform, element.x, element.y);
                break;

            case kCGPathElementAddCurveToPoint:
                CGPathAddCurveToPoint(aPath, aTransform,
                                      element.cp1x, element.cp1y,
                                      element.cp2x, element.cp2y,
                                      element.x, element.y);
                break;

            case kCGPathElementAddArc:
                CGPathAddArc(aPath, aTransform, element.x, element.y,
                             element.radius, element.startAngle,
                             element.endAngle, element.isClockwise);
                break;

            case kCGPathElementAddArcToPoint:
                CGPathAddArcToPoint(aPath, aTransform,
                                    element.p1x, element.p1y,
                                    element.p2x, element.p2y,
                                    element.radius);
                break;

            case kCGPathElementAddQuadCurveToPoint:
                CGPathAddQuadCurveToPoint(aPath, aTransform,
                                          element.cpx, element.cpy,
                                          element.x, element.y);
                break;

            case kCGPathElementMoveToPoint:
                CGPathMoveToPoint(aPath, aTransform, element.x, element.y);
                break;

            case kCGPathElementCloseSubpath:
                CGPathCloseSubpath(aPath);
                break;
        }
    }
}

function CGPathAddQuadCurveToPoint(aPath, aTransform, cpx, cpy, x, y)
{
    var cp = CGPointMake(cpx, cpy),
        end = CGPointMake(x, y);

    if (aTransform)
    {
        cp = CGPointApplyAffineTransform(cp, aTransform);
        end = CGPointApplyAffineTransform(end, aTransform);
    }

    aPath.elements[aPath.count++] = { type:kCGPathElementAddQuadCurveToPoint, cpx:cp.x, cpy:cp.y, x:end.x, y:end.y };
    aPath.current = end;
}

function CGPathAddRect(aPath, aTransform, aRect)
{
    CGPathAddRects(aPath, aTransform, [aRect], 1);
}

function CGPathAddRects(aPath, aTransform, rects, count)
{
    var i = 0;

    if (count == NULL)
        var count = rects.length;

    for (; i < count; ++i)
    {
        var rect = rects[i];

        CGPathMoveToPoint(aPath, aTransform, CGRectGetMinX(rect), CGRectGetMinY(rect));
        CGPathAddLineToPoint(aPath, aTransform, CGRectGetMaxX(rect), CGRectGetMinY(rect));
        CGPathAddLineToPoint(aPath, aTransform, CGRectGetMaxX(rect), CGRectGetMaxY(rect));
        CGPathAddLineToPoint(aPath, aTransform, CGRectGetMinX(rect), CGRectGetMaxY(rect));

        CGPathCloseSubpath(aPath);
    }
}

function CGPathMoveToPoint(aPath, aTransform, x, y)
{
    var point = CGPointMake(x, y);

    if (aTransform !== NULL)
        point = CGPointApplyAffineTransform(point, aTransform);

    aPath.start = aPath.current = point;

    // If the previous op was a move, just update that point
    if (aPath.count)
    {
        var previous = aPath.elements[aPath.count - 1];

        if (previous.type === kCGPathElementMoveToPoint)
        {
            previous.x = point.x;
            previous.y = point.y;
            return;
        }
    }

    aPath.elements[aPath.count++] = { type:kCGPathElementMoveToPoint, x:point.x, y:point.y };
}

var KAPPA = 4.0 * ((SQRT2 - 1.0) / 3.0);

function CGPathWithEllipseInRect(aRect)
{
    var path = CGPathCreateMutable();

    if (CGRectGetWidth(aRect) === CGRectGetHeight(aRect))
        CGPathAddArc(path, nil, CGRectGetMidX(aRect), CGRectGetMidY(aRect), CGRectGetWidth(aRect) / 2.0, 0.0, 2 * PI, YES);
    else
    {
        var axis = CGSizeMake(CGRectGetWidth(aRect) / 2.0, CGRectGetHeight(aRect) / 2.0),
            center = CGPointMake(CGRectGetMinX(aRect) + axis.width, CGRectGetMinY(aRect) + axis.height);

        CGPathMoveToPoint(path, nil, center.x, center.y - axis.height);

        CGPathAddCurveToPoint(path, nil, center.x + (KAPPA * axis.width), center.y - axis.height,  center.x + axis.width, center.y - (KAPPA * axis.height), center.x + axis.width, center.y);
        CGPathAddCurveToPoint(path, nil, center.x + axis.width, center.y + (KAPPA * axis.height), center.x + (KAPPA * axis.width), center.y + axis.height, center.x, center.y + axis.height);
        CGPathAddCurveToPoint(path, nil, center.x - (KAPPA * axis.width), center.y + axis.height, center.x - axis.width, center.y + (KAPPA * axis.height), center.x - axis.width, center.y);
        CGPathAddCurveToPoint(path, nil, center.x - axis.width, center.y - (KAPPA * axis.height), center.x - (KAPPA * axis.width), center.y - axis.height, center.x, center.y - axis.height);
    }

    CGPathCloseSubpath(path);

    return path;
}

function CGPathWithRoundedRectangleInRect(aRect, xRadius, yRadius/*not currently supported*/, ne, se, sw, nw)
{
    var path = CGPathCreateMutable(),
        xMin = CGRectGetMinX(aRect),
        xMax = CGRectGetMaxX(aRect),
        yMin = CGRectGetMinY(aRect),
        yMax = CGRectGetMaxY(aRect);

    CGPathMoveToPoint(path, nil, xMin + xRadius, yMin);

    if (ne)
    {
        CGPathAddLineToPoint(path, nil, xMax - xRadius, yMin);
        CGPathAddCurveToPoint(path, nil, xMax - xRadius, yMin, xMax, yMin, xMax, yMin + xRadius);
    }
    else
        CGPathAddLineToPoint(path, nil, xMax, yMin);

    if (se)
    {
        CGPathAddLineToPoint(path, nil, xMax, yMax - xRadius);
        CGPathAddCurveToPoint(path, nil, xMax, yMax - xRadius, xMax, yMax, xMax - xRadius, yMax);
    }
    else
        CGPathAddLineToPoint(path, nil, xMax, yMax);

    if (sw)
    {
        CGPathAddLineToPoint(path, nil, xMin + xRadius, yMax);
        CGPathAddCurveToPoint(path, nil, xMin + xRadius, yMax, xMin, yMax, xMin, yMax - xRadius);
    }
    else
        CGPathAddLineToPoint(path, nil, xMin, yMax);

    if (nw)
    {
        CGPathAddLineToPoint(path, nil, xMin, yMin + xRadius);
        CGPathAddCurveToPoint(path, nil, xMin, yMin + xRadius, xMin, yMin, xMin + xRadius, yMin);
    }
    else
        CGPathAddLineToPoint(path, nil, xMin, yMin);

    CGPathCloseSubpath(path);

    return path;
}

function CGPathCloseSubpath(aPath)
{
    var count = aPath.count;

    // Don't bother closing this subpath if there aren't any current elements, or the last element already closed the subpath.
    if (count === 0 || aPath.elements[count - 1].type === kCGPathElementCloseSubpath)
        return;

    // After closing, the current point is the previous path's starting point
    aPath.current = CGPointCreateCopy(aPath.start);
    aPath.elements[aPath.count++] = { type:kCGPathElementCloseSubpath, start:aPath.start };
}

function CGPathEqualToPath(aPath, anotherPath)
{
    if (aPath === anotherPath)
        return YES;

    if (aPath.count !== anotherPath.count || !CGPointEqualToPoint(aPath.start, anotherPath.start) || !CGPointEqualToPoint(aPath.current, anotherPath.current))
        return NO;

    var i = 0,
        count = aPath.count;

    for (; i < count; ++i)
    {
        var element = aPath[i],
            anotherElement = anotherPath[i];

        if (element.type !== anotherElement.type)
            return NO;

        switch (element.type)
        {
            case kCGPathElementAddArc:
                if (element.x !== anotherElement.x ||
                    element.y !== anotherElement.y ||
                    element.radius !== anotherElement.radius ||
                    element.startAngle !== anotherElement.startAngle ||
                    element.endAngle !== anotherElement.endAngle ||
                    element.isClockwise !== anotherElement.isClockwise)
                {
                    return NO;
                }
                break;

            case kCGPathElementAddArcToPoint:
                if (element.p1x !== anotherElement.p1x ||
                    element.p1y !== anotherElement.p1y ||
                    element.p2x !== anotherElement.p2x ||
                    element.p2y !== anotherElement.p2y ||
                    element.radius !== anotherElement.radius)
                {
                    return NO;
                }
                break;

            case kCGPathElementAddCurveToPoint:
                if (element.cp1x !== anotherElement.cp1x ||
                    element.cp1y !== anotherElement.cp1y ||
                    element.cp2x !== anotherElement.cp2x ||
                    element.cp2y !== anotherElement.cp2y ||
                    element.x !== anotherElement.x ||
                    element.y !== anotherElement.y)
                {
                    return NO;
                }
                break;

            case kCGPathElementAddLineToPoint:
            case kCGPathElementMoveToPoint:
                if (element.x !== anotherElement.x ||
                    element.y !== anotherElement.y)
                {
                    return NO;
                }
                break;

            case kCGPathElementAddQuadCurveToPoint:
                if (element.cpx !== anotherElement.cpx ||
                    element.cpy !== anotherElement.cpy ||
                    element.x !== anotherElement.x ||
                    element.y !== anotherElement.y)
                {
                    return NO;
                }
                break;

            case kCGPathElementCloseSubpath:
                if (!CGPointEqualToPoint(element.start, anotherElement.start))
                    return NO;
                break;
        }
    }

    return YES;
}

function CGPathGetCurrentPoint(aPath)
{
    return CGPointCreateCopy(aPath.current);
}

function CGPathIsEmpty(aPath)
{
    return !aPath || aPath.count === 0;
}

/*!
    Calculate the smallest rectangle to contain both the path of the receiver and all control points.
*/
function CGPathGetBoundingBox(aPath)
{
    if (!aPath || !aPath.count)
        return CGRectMakeZero();

    var ox = 0,
        oy = 0,
        rx = 0,
        ry = 0,
        movePoint = nil;

    function addPoint(x, y)
    {
        ox = MIN(ox, x);
        oy = MIN(oy, y);
        rx = MAX(rx, x);
        ry = MAX(ry, y);
    }

    for (var i = 0, count = aPath.count; i < count; ++i)
    {
        var element = aPath.elements[i];

        // Just enclose all the control points. The curves must be inside of the control points.
        // This won't work for CGPathGetBoundingBox.
        switch (element.type)
        {
            case kCGPathElementAddLineToPoint:
                if (movePoint)
                {
                    addPoint(movePoint.x, movePoint.y);
                    movePoint = nil;
                }

                addPoint(element.x, element.y);
                break;

            case kCGPathElementAddCurveToPoint:
                if (movePoint)
                {
                    addPoint(movePoint.x, movePoint.y);
                    movePoint = nil;
                }

                addPoint(element.cp1x, element.cp1y);
                addPoint(element.cp2x, element.cp2y);
                addPoint(element.x, element.y);
                break;

            case kCGPathElementAddArc:
                if (movePoint)
                {
                    addPoint(movePoint.x, movePoint.y);
                    movePoint = nil;
                }

                addPoint(element.x, element.y);
                break;

            case kCGPathElementAddArcToPoint:
                if (movePoint)
                {
                    addPoint(movePoint.x, movePoint.y);
                    movePoint = nil;
                }

                addPoint(element.p1x, element.p1y);
                addPoint(element.p2x, element.p2y);
                break;

            case kCGPathElementAddQuadCurveToPoint:
                if (movePoint)
                {
                    addPoint(movePoint.x, movePoint.y);
                    movePoint = nil;
                }

                addPoint(element.cpx, element.cpy);
                addPoint(element.x, element.y);
                break;

            case kCGPathElementMoveToPoint:
                movePoint = CGPointMake(element.x, element.y);
                break;

            case kCGPathElementCloseSubpath:
                if (movePoint)
                {
                    addPoint(movePoint.x, movePoint.y);
                    movePoint = nil;
                }

                break;
        }
    }

    return CGRectMake(ox, oy, rx - ox, ry - oy);
}

function CGPathContainsPoint(aPath, aTransform, point, eoFill)
{
    if (!aPath.count)
        return NO;

    if (aTransform)
        point = CGPointApplyAffineTransform(point, aTransform);

    var context = CGBitmapGraphicsContextCreate();

    CGContextBeginPath(context);
    CGContextAddPath(context, aPath);
    CGContextClosePath(context);

    return context.isPointInPath(point.x, point.y);
}

/*!
    Returns the path as SVG path data, the string an SVG path element takes as its d
    attribute.

    2026-12-18: An extension with no counterpart in canonical CoreGraphics. Cappuccino draws
    a path as inline SVG where CSS cannot draw a shape, such as a border whose inner and outer
    edges share a corner radius, so that the shape is a vector that CSS colours, variables
    and the appearance reach, which a canvas does not. The data is built from the path's
    elements alone and needs no DOM, so it can be tested as a string.

    The coordinates are those of the path, in a flipped view's space: y grows downwards, as
    in SVG. An arc's direction follows CGContextAddArc on the canvas: clockwise means
    clockwise on the screen, which is SVG's positive sweep. A whole circle is drawn as two
    half arcs, because a single SVG arc whose ends meet draws nothing. An arc to a point
    becomes a line to its first tangent point and an arc to its second, as the canvas draws
    it. Numbers are rounded to thousandths of a point, which no screen shows.
*/
function CGPathCopySVGPathData(aPath)
{
    var data = [],
        current = nil,
        subpathStart = nil;

    function number(aValue)
    {
        return String(ROUND(aValue * 1000.0) / 1000.0);
    }

    function point(x, y)
    {
        return number(x) + " " + number(y);
    }

    function moveOrLineTo(x, y)
    {
        if (current)
        {
            if (number(current.x) !== number(x) || number(current.y) !== number(y))
                data.push("L" + point(x, y));
        }
        else
        {
            data.push("M" + point(x, y));
            subpathStart = CGPointMake(x, y);
        }

        current = CGPointMake(x, y);
    }

    function arcTo(radius, isLarge, isClockwise, x, y)
    {
        data.push("A" + number(radius) + " " + number(radius) + " 0 " + (isLarge ? 1 : 0) + " " + (isClockwise ? 1 : 0) + " " + point(x, y));
        current = CGPointMake(x, y);
    }

    for (var i = 0, count = aPath.count; i < count; ++i)
    {
        var element = aPath.elements[i];

        switch (element.type)
        {
            case kCGPathElementMoveToPoint:
                data.push("M" + point(element.x, element.y));
                current = subpathStart = CGPointMake(element.x, element.y);
                break;

            case kCGPathElementAddLineToPoint:
                if (!current)
                    moveOrLineTo(element.x, element.y);
                else
                {
                    data.push("L" + point(element.x, element.y));
                    current = CGPointMake(element.x, element.y);
                }
                break;

            case kCGPathElementAddQuadCurveToPoint:
                data.push("Q" + point(element.cpx, element.cpy) + " " + point(element.x, element.y));
                current = CGPointMake(element.x, element.y);
                break;

            case kCGPathElementAddCurveToPoint:
                data.push("C" + point(element.cp1x, element.cp1y) + " " + point(element.cp2x, element.cp2y) + " " + point(element.x, element.y));
                current = CGPointMake(element.x, element.y);
                break;

            case kCGPathElementCloseSubpath:
                data.push("Z");
                current = subpathStart ? CGPointCreateCopy(subpathStart) : nil;
                break;

            case kCGPathElementAddArc:
                var cx = element.x,
                    cy = element.y,
                    r = element.radius,
                    start = element.startAngle,
                    end = element.endAngle,
                    isClockwise = !!element.isClockwise,
                    span = isClockwise ? end - start : start - end,
                    sweep = ((span % PI2) + PI2) % PI2;

                moveOrLineTo(cx + r * COS(start), cy + r * SIN(start));

                if (span >= PI2)
                {
                    /* A whole circle: two half arcs, through the opposite point */
                    arcTo(r, YES, isClockwise, cx - r * COS(start), cy - r * SIN(start));
                    arcTo(r, YES, isClockwise, cx + r * COS(start), cy + r * SIN(start));
                }
                else if (sweep > 0.0)
                    arcTo(r, sweep > PI, isClockwise, cx + r * COS(end), cy + r * SIN(end));
                break;

            case kCGPathElementAddArcToPoint:
                var x0 = current ? current.x : element.p1x,
                    y0 = current ? current.y : element.p1y,
                    x1 = element.p1x,
                    y1 = element.p1y,
                    x2 = element.p2x,
                    y2 = element.p2y,
                    radius = element.radius,
                    ax = x0 - x1,
                    ay = y0 - y1,
                    bx = x2 - x1,
                    by = y2 - y1,
                    aLength = SQRT(ax * ax + ay * ay),
                    bLength = SQRT(bx * bx + by * by),
                    cross = ax * by - ay * bx;

                /* Without a corner to round, the arc is a line to the first point */
                if (radius <= 0.0 || aLength === 0.0 || bLength === 0.0 || cross === 0.0)
                {
                    moveOrLineTo(x1, y1);
                    break;
                }

                var angle = ACOS((ax * bx + ay * by) / (aLength * bLength)),
                    distance = radius / TAN(angle / 2.0),
                    t1x = x1 + ax / aLength * distance,
                    t1y = y1 + ay / aLength * distance,
                    t2x = x1 + bx / bLength * distance,
                    t2y = y1 + by / bLength * distance;

                moveOrLineTo(t1x, t1y);

                /* The corner turns clockwise on the screen when the cross product is negative */
                arcTo(radius, NO, cross < 0.0, t2x, t2y);
                break;
        }
    }

    return data.join("");
}

/*!
    @}
*/
