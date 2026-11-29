/*
 * CPLayoutPoint.j
 * AppKit
 *
 * Created by Romain Brestac on April 26, 2018.
 * Copyright 2026, Romain Brestac. All rights reserved.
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

@import <Foundation/CPObject.j>
@import "CPView.j"

@class CPLayoutXAxisAnchor
@class CPLayoutYAxisAnchor
@class CPLayoutConstraintEngine

@implementation CPLayoutPoint : CPObject
{
    CPLayoutAnchor _xAxisAnchor @accessors(getter=xAxisAnchor);
    CPLayoutAnchor _yAxisAnchor @accessors(getter=yAxisAnchor);
}

+ (CPLayoutPoint)pointWithXAxisAnchor:(CPLayoutXAxisAnchor)xAxisAnchor yAxisAnchor:(CPLayoutYAxisAnchor)yAxisAnchor
{
    return [self layoutPointWithXAxisAnchor:xAxisAnchor yAxisAnchor:yAxisAnchor];
}

- (id)initWithXAxisAnchor:(CPLayoutXAxisAnchor)xAxisAnchor yAxisAnchor:(CPLayoutYAxisAnchor)yAxisAnchor
{
  self = [super init];

  _xAxisAnchor = xAxisAnchor;
  _yAxisAnchor = yAxisAnchor;

  return self;
}

- (BOOL)isEqual:(id)other
{
    if (other === self)
    {
        return YES;
    }

    return [other isKindOfClass:[CPLayoutPoint class]] && [_xAxisAnchor isEqual:[other xAxisAnchor]] && [_yAxisAnchor isEqual:[other yAxisAnchor]];
}

- (CGPoint)valueInEngine:(CPLayoutConstraintEngine)anEngine
{
    return CGPointMake([_xAxisAnchor valueInEngine:anEngine], [_yAxisAnchor valueInEngine:anEngine]);
}

- (void)setDelegate:(id)aDelegate
{
    [_xAxisAnchor setDelegate:aDelegate];
    [_yAxisAnchor setDelegate:aDelegate];
}

+ (CPLayoutPoint)layoutPointWithXAxisAnchor:(CPLayoutXAxisAnchor)xAnchor yAxisAnchor:(CPLayoutYAxisAnchor)yAnchor
{
    return [[CPLayoutPoint alloc] initWithXAxisAnchor:xAnchor yAxisAnchor:yAnchor];
}

- (CPArray)constraintsEqualToLayoutPoint:(CPLayoutPoint)aLayoutPoint
{
  var xConstraint = [_xAxisAnchor constraintEqualToAnchor:[aLayoutPoint xAxisAnchor]];
  var yConstraint = [_yAxisAnchor constraintEqualToAnchor:[aLayoutPoint yAxisAnchor]];

  return @[xConstraint, yConstraint];
}

- (CPLayoutPoint)layoutPointByOffsettingWithXOffset:(double)xOffset yOffset:(double)yOffset
{
    var xAnchor = ( xOffset !== 0.0 ) ? [_xAxisAnchor anchorByOffsettingWithConstant:xOffset] : _xAxisAnchor;
    var yAnchor = ( yOffset !== 0.0 ) ? [_yAxisAnchor anchorByOffsettingWithConstant:yOffset] : _yAxisAnchor;

    return [CPLayoutPoint layoutPointWithXAxisAnchor:xAnchor yAxisAnchor:yAnchor];
}

- (CPLayoutPoint)pointByOffsettingWithXOffsetDimension:(CPLayoutDimension)xOffsetDimension yOffsetDimension:(CPLayoutDimension)yOffsetDimension
{
    return [self layoutPointByOffsettingWithXOffsetDimension:xOffsetDimension yOffsetDimension:yOffsetDimension];
}

- (CPLayoutPoint)layoutPointByOffsettingWithXOffsetDimension:(CPLayoutDimension)xOffsetDimension yOffsetDimension:(CPLayoutDimension)yOffsetDimension
{
    var xanchor = ( xOffsetDimension !== NULL ) ? [_xAxisAnchor _anchorByOffsettingWithDimension:xOffsetDimension] : _xAxisAnchor;
    var yanchor = ( yOffsetDimension !== NULL ) ? [_yAxisAnchor _anchorByOffsettingWithDimension:yOffsetDimension] : _yAxisAnchor;

    return [CPLayoutPoint _layoutPointWithXAxisAnchor:xanchor yAxisAnchor:yanchor];
}

- (CPLayoutPoint)pointByOffsettingWithXOffset:(double)xOffset yOffset:(double)yOffset
{
    return [self layoutPointByOffsettingWithXOffset:xOffset yOffset:yOffset];
}

- (id)_superitem
{
    return [CPView _findCommonAncestorOfItem:[_xAxisAnchor _referenceItem] andItem:[_yAxisAnchor _referenceItem]];
}

@end

@implementation CPView (CPLayoutPoint)

- (CPLayoutPoint)centerLayoutPoint
{
    return [CPLayoutPoint layoutPointWithXAxisAnchor:[self centerXAnchor] yAxisAnchor:[self centerYAnchor]];
}

@end

var CPLayoutPointXAxisAnchorKey = @"CPLayoutXAxisAnchor",
    CPLayoutPointYAxisAnchorKey = @"CPLayoutYAxisAnchor";

@implementation CPLayoutPoint (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self initWithXAxisAnchor:[aCoder decodeObjectForKey:CPLayoutPointXAxisAnchorKey]
                         yAxisAnchor:[aCoder decodeObjectForKey:CPLayoutPointYAxisAnchorKey]];
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [aCoder encodeObject:_xAxisAnchor forKey:CPLayoutPointXAxisAnchorKey];
    [aCoder encodeObject:_yAxisAnchor forKey:CPLayoutPointYAxisAnchorKey];
}

@end
