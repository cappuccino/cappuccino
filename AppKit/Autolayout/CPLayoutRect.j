/*
 * CPLayoutRect.j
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

@import "CPLayoutAnchor.j"
@import "CPView.j"

@class CPLayoutPoint

@implementation CPLayoutRect : CPObject
{
    CPLayoutXAxisAnchor _leadingAnchor @accessors(getter=leadingAnchor);
    CPLayoutYAxisAnchor _topAnchor     @accessors(getter=topAnchor);
    CPLayoutDimension   _widthAnchor   @accessors(getter=widthAnchor);
    CPLayoutDimension   _heightAnchor  @accessors(getter=heightAnchor);
    CPString            _name          @accessors(getter=name);
    id                  _superItem;
}

+ (id)layoutRectWithLeadingAnchor:(CPLayoutAnchor)leadingAnchor topAnchor:(CPLayoutAnchor)topAnchor widthAnchor:(CPLayoutAnchor)widthAnchor heightAnchor:(CPLayoutAnchor)heightAnchor
{
    return [[self alloc] initWithLeadingAnchor:leadingAnchor topAnchor:topAnchor widthAnchor:widthAnchor heightAnchor:heightAnchor];
}

+ (id)layoutRectWithLeadingAnchor:(CPLayoutAnchor)leadingAnchor topAnchor:(CPLayoutAnchor)topAnchor trailingAnchor:(CPLayoutAnchor)trailingAnchor bottomAnchor:(CPLayoutAnchor)bottomAnchor
{
    var widthAnchor = [leadingAnchor anchorWithOffsetToAnchor:trailingAnchor],
        heightAnchor = [topAnchor anchorWithOffsetToAnchor:bottomAnchor];

    return [[self alloc] initWithLeadingAnchor:leadingAnchor topAnchor:topAnchor widthAnchor:widthAnchor heightAnchor:heightAnchor];
}

+ (id)layoutRectWithCenterXAnchor:(CPLayoutAnchor)centerXAnchor centerYAnchor:(CPLayoutAnchor)centerYAnchor widthAnchor:(CPLayoutAnchor)widthAnchor heightAnchor:(CPLayoutAnchor)heightAnchor
{
    var leadingAnchor = [centerXAnchor anchorByOffsettingWithDimension:widthAnchor multiplier:-0.5 constant:0],
        topAnchor = [centerYAnchor anchorByOffsettingWithDimension:heightAnchor multiplier:-0.5 constant:0];

    return [[self alloc] initWithLeadingAnchor:leadingAnchor topAnchor:topAnchor widthAnchor:widthAnchor heightAnchor:heightAnchor];
}

+ (id)layoutRectWithCenterLayoutPoint:(id)layoutPoint widthAnchor:(CPLayoutAnchor)widthAnchor heightAnchor:(CPLayoutAnchor)heightAnchor
{
    return [self layoutRectWithCenterXAnchor:[layoutPoint xAxisAnchor] centerYAnchor:[layoutPoint yAxisAnchor] widthAnchor:widthAnchor heightAnchor:heightAnchor];
}

+ (id)layoutRectWithName:(CPString)aName inItem:(id)superItem
{
    return [[self alloc] initWithName:aName inItem:superItem];
}

- (id)initWithLeadingAnchor:(CPLayoutAnchor)leadingAnchor topAnchor:(CPLayoutAnchor)topAnchor widthAnchor:(CPLayoutAnchor)widthAnchor heightAnchor:(CPLayoutAnchor)heightAnchor
{
    return [self initWithLeadingAnchor:leadingAnchor topAnchor:topAnchor widthAnchor:widthAnchor heightAnchor:heightAnchor name:nil];
}

- (id)initWithLeadingAnchor:(CPLayoutAnchor)leadingAnchor topAnchor:(CPLayoutAnchor)topAnchor widthAnchor:(CPLayoutAnchor)widthAnchor heightAnchor:(CPLayoutAnchor)heightAnchor name:(id)name
{
    self = [super init];

    _leadingAnchor = [leadingAnchor copy];
    _topAnchor = [topAnchor copy];
    _widthAnchor = [widthAnchor copy];
    _heightAnchor = [heightAnchor copy];
    _name = [name copy];
    _superItem = nil;

    return self;
}

- (id)initWithName:(CPString)aName inItem:(id)superItem
{
    if (aName == nil || superItem == nil)
    {
        [CPException raise:CPInvalidArgumentException format:@"CPLayoutRect " + _cmd + " argument name or item cannot be nil."];
    }

    self = [super init];

    _leadingAnchor = [CPLayoutXAxisAnchor anchorNamed:@"_leading" inItem:superItem];
    _topAnchor = [CPLayoutYAxisAnchor anchorNamed:@"_top" inItem:superItem];
    _widthAnchor = [CPLayoutDimension anchorNamed:@"_width" inItem:superItem];
    _heightAnchor = [CPLayoutDimension anchorNamed:@"_height" inItem:superItem];
    _name = [aName copy];
    _superItem = superItem;

    return self;
}

- (void)setDelegate:(id)aDelegate
{
    [_leadingAnchor setDelegate:aDelegate];
    [_topAnchor setDelegate:aDelegate];
    [_widthAnchor setDelegate:aDelegate];
    [_heightAnchor setDelegate:aDelegate];
}

- (BOOL)isEqual:(id)other {

    if (self == other)
    {
        return YES;
    }

    return [other isKindOfClass:[CPLayoutRect class]] && [self isEqualToRectangle:other];
}

- (BOOL)isEqualToRectangle:(CPLayoutRect)other
{
    return ([[self leadingAnchor] isEqual:[other leadingAnchor]] &&
            [[self topAnchor] isEqual:[other topAnchor]] &&
            [[self widthAnchor] isEqual:[other widthAnchor]] &&
            [[self heightAnchor] isEqual:[other heightAnchor]] &&
            [[self name] isEqualToString:[other name]]);
}

- (CPString)description
{
    if (_name !== nil)
    {
        return [CPString stringWithFormat:@"<%@ %@ %@>", [self class], [self UID], _name];
    }

    return [super description];
}

- (CPLayoutAnchor)bottomAnchor
{
    var result = [_topAnchor anchorByOffsettingWithDimension:_heightAnchor multiplier:1 constant:0];

    if (_name)
    {
        [result _setName:@"_bottom"];
    }

    return result;
}

- (CPLayoutAnchor)trailingAnchor
{
    var result = [_leadingAnchor anchorByOffsettingWithDimension:_widthAnchor multiplier:1 constant:0];

    if (_name)
    {
        [result _setName:@"_trailing"];
    }

    return result;
}

- (CPLayoutAnchor)centerXAnchor
{
    var result = [_leadingAnchor anchorByOffsettingWithDimension:_widthAnchor multiplier:0.5 constant:0];

    if (_name)
    {
        [result _setName:@"_centerX"];
    }

    return result;
}

- (CPLayoutAnchor)centerYAnchor
{
    var result = [_topAnchor anchorByOffsettingWithDimension:_heightAnchor multiplier:0.5 constant:0];

    if (_name)
    {
        [result _setName:@"_centerY"];
    }

    return result;
}

- (CPLayoutPoint)centerLayoutPoint
{
    return [CPLayoutPoint layoutPointWithXAxisAnchor:[self centerXAnchor] yAxisAnchor:[self centerYAnchor]];
}

- (CPLayoutRect)layoutRectByInsettingTop:(double)top leading:(double)leading bottom:(double)bottom trailing:(double)trailing
{
    var topAnchor = [self topAnchor];
    if (top != 0.0)
    {
        topAnchor = [topAnchor anchorByOffsettingWithConstant:top];
    }

    var leadingAnchor = [self leadingAnchor];
    if (leading != 0.0)
    {
        leadingAnchor = [leadingAnchor anchorByOffsettingWithConstant:leading];
    }

    var bottomAnchor = [self bottomAnchor];
    if (bottom != 0.0)
    {
        bottomAnchor = [bottomAnchor anchorByOffsettingWithConstant:-bottom];
    }

    var trailingAnchor = [self trailingAnchor];
    if (trailing != 0.0)
    {
        trailingAnchor = [trailingAnchor anchorByOffsettingWithConstant:-trailing];
    }

    return [[self class] layoutRectWithLeadingAnchor:leadingAnchor topAnchor:topAnchor trailingAnchor:trailingAnchor bottomAnchor:bottomAnchor];
}

- (CPLayoutRect)layoutRectByInsettingTopWithDimension:(id)topDim leadingWithDimension:(id)leadDim bottomWithDimension:(id)bottomDim trailingWithDimension:(id)trailDim
{
    var topAnchor = [self topAnchor];
    if (topDim)
    {
        topAnchor = [topAnchor anchorByOffsettingWithDimension:topDim];
    }

    var leadingAnchor = [self leadingAnchor];
    if (leadDim)
    {
        leadingAnchor = [leadingAnchor anchorByOffsettingWithDimension:leadDim];
    }

    var bottomAnchor = [self bottomAnchor];
    if (bottomDim)
    {
        bottomAnchor = [bottomAnchor anchorByOffsettingWithDimension:bottomDim multiplier:-1 constant:0];
    }

    var trailingAnchor = [self trailingAnchor];
    if (trailDim)
    {
        trailingAnchor = [trailingAnchor anchorByOffsettingWithDimension:trailDim multiplier:-1 constant:0];
    }

    return [[self class] layoutRectWithLeadingAnchor:leadingAnchor topAnchor:topAnchor trailingAnchor:trailingAnchor bottomAnchor:bottomAnchor];
}

- (CPLayoutRect)layoutRectByInsettingWithConstant:(double)constant
{
    return [self layoutRectByInsettingTop:constant leading:constant bottom:constant trailing:constant];
}

- (CPLayoutRect)_rectangleBySlicingWithDimension:(CPLayoutDimension)aDimension plusConstant:(float)aConstant fromEdge:(int)anEdge
{
    var leadingAnchor,
        topAnchor,
        widthAnchor,
        heightAnchor;

    switch (anEdge)
    {
        case 0:
            if (aDimension)
            {
                heightAnchor = [aDimension anchorByAddingConstant:aConstant];
            }
            else
            {
                heightAnchor = [[[self heightAnchor] anchorByMultiplyingByConstant:0] anchorByAddingConstant:aConstant];
            }

            leadingAnchor = [self leadingAnchor];
            topAnchor = [self topAnchor];
            widthAnchor = [self widthAnchor];

            break;
        case 1:
            leadingAnchor = [self leadingAnchor];

            if (aDimension)
            {
                widthAnchor = [aDimension anchorByAddingConstant:aConstant];
            }
            else
            {
                widthAnchor = [[[self widthAnchor] anchorByMultiplyingByConstant:0] anchorByAddingConstant:aConstant];
            }

            topAnchor = [self topAnchor];
            heightAnchor = [self heightAnchor];

            break;
        case 2:
            leadingAnchor = [self leadingAnchor];
            var bottomAnchor = [self bottomAnchor];

            if (aDimension)
            {
                topAnchor = [bottomAnchor anchorByOffsettingWithDimension:aDimension multiplier:-0.5 constant:aConstant];
                heightAnchor = [aDimension anchorByAddingConstant:aConstant];
            }
            else
            {
                topAnchor = [bottomAnchor anchorByOffsettingWithConstant:aConstant];
                heightAnchor = [[[self heightAnchor] anchorByMultiplyingByConstant:0] anchorByAddingConstant:aConstant];
            }
            widthAnchor = [self widthAnchor];

            break;
        case 3:
            var trailingAnchor = [self trailingAnchor];
            if (aDimension)
            {
                leadingAnchor = [trailingAnchor anchorByOffsettingWithDimension:aDimension multiplier:-0.5 constant:aConstant];
                widthAnchor = [aDimension anchorByAddingConstant:aConstant];
            }
            else
            {
                leadingAnchor = [trailingAnchor anchorByOffsettingWithConstant:aConstant];
                widthAnchor = [[[self widthAnchor] anchorByMultiplyingByConstant:0] anchorByAddingConstant:aConstant];
            }
            topAnchor = [self topAnchor];
            heightAnchor = [self heightAnchor];

        break;
        default:
        break;
    }

    return [CPLayoutRect layoutRectWithLeadingAnchor:leadingAnchor topAnchor:topAnchor widthAnchor:widthAnchor heightAnchor:heightAnchor];
}

- (CPLayoutRect)layoutRectBySlicingWithDistance:(double)aDistance fromEdge:(CPInteger)anEdge
{
    return [self _rectangleBySlicingWithDimension:nil plusConstant:aDistance fromEdge:anEdge];
}

- (CPLayoutRect)layoutRectBySlicingWithDimension:(id)aDimension fromEdge:(CPInteger)anEdge
{
    return [self _rectangleBySlicingWithDimension:aDimension plusConstant:0 fromEdge:anEdge];
}

- (CPLayoutRect)layoutRectBySlicingWithProportion:(double)aProportion fromEdge:(CPInteger)anEdge
{
      var anchor;

      switch (anEdge)
      {
        case 0:
        case 2:
          anchor = [self heightAnchor];
          break;
        case 1:
        case 3:
          anchor = [self widthAnchor];
          break;
        default:
          return nil;
      }

    var dimension = [anchor anchorByMultiplyingByConstant:aProportion];

    return [[self class] layoutRectBySlicingWithDimension:dimension fromEdge:anEdge];
}

- (CGRect)valueInEngine:(CPLayoutConstraintEngine)anEngine
{
    if (anEngine == nil) anEngine = [self _layoutEngine];

    var x = [_leadingAnchor valueInEngine:anEngine],
        y = [_topAnchor valueInEngine:anEngine],
        w = [_widthAnchor valueInEngine:anEngine],
        h = [_heightAnchor valueInEngine:anEngine];

    return CGRectMake(x, y, w, h);
}

- (CPLayoutRect)layoutRectWithName:(id)name
{
    return [[[self class] alloc] initWithLeadingAnchor:_leadingAnchor topAnchor:_topAnchor widthAnchor:_widthAnchor heightAnchor:_heightAnchor name:name];
}

- (CPArray)constraintsEqualToLayoutRect:(CPLayoutRect)other
{
    var leading = [[self leadingAnchor] constraintEqualToAnchor:[other leadingAnchor]],
        top = [[self topAnchor] constraintEqualToAnchor:[other topAnchor]],
        width = [[self widthAnchor] constraintEqualToAnchor:[other widthAnchor]],
        height = [[self heightAnchor] constraintEqualToAnchor:[other heightAnchor]];

    return @[leading, top, width, height];
}

- (CPArray)constraintsContainingWithinLayoutRect:(id)other
{
    var leading = [[self leadingAnchor] constraintGreaterThanOrEqualToAnchor:[other leadingAnchor]],
        trailing = [[self trailingAnchor] constraintLessThanOrEqualToAnchor:[other trailingAnchor]],
        top = [[self topAnchor] constraintGreaterThanOrEqualToAnchor:[other topAnchor]],
        bottom = [[self bottomAnchor] constraintLessThanOrEqualToAnchor:[other bottomAnchor]];

    return @[leading, trailing, top, bottom];
}

@end

@implementation CPLayoutRect (CPLayoutItemProtocol)

- (CPLayoutConstraintEngine)_layoutEngine
{
    return [[self _superItem] _layoutEngine];
}

- (id)_superitem
{
    if (_superItem !== nil)
    {
        return _superItem;
    }

    var leadingItem = [[self leadingAnchor] _nearestAncestorLayoutItem],
        topItem = [[self topAnchor] _nearestAncestorLayoutItem],
        widthItem = [[self widthAnchor] _nearestAncestorLayoutItem],
        heightItem = [[self heightAnchor] _nearestAncestorLayoutItem];

    var ancestor1 = [leadingItem _ancestorSharedWithItem:topItem],
        ancestor2 = [ancestor1 _ancestorSharedWithItem:widthItem],
        ancestor3 = [ancestor2 _ancestorSharedWithItem:heightItem];

    return [ancestor3 _superitem];
}

- (CPString)_autolayoutId
{
    return _name || [self className];
}

- (id)_ancestorSharedWithItem:(id)anItem
{
    return _CPLayoutItemSharedAncestor(self, anItem);
}

- (CPLayoutAnchor)layoutAnchorForAttribute:(CPLayoutAttribute)anAttribute
{
    if (anAttribute == CPLayoutAttributeLastBaseline || anAttribute == CPLayoutAttributeFirstBaseline)
    {
        anAttribute = CPLayoutAttributeBottom;
    }

    return _CPLayoutItemAnchorForAttribute(self, anAttribute);
}

- (void)engine:(CPLayoutConstraintEngine)anEngine didChangeAnchor:(CPLayoutAnchor)anAnchor
{
    // Layout the reference item OR do nothing but warn if no delegate is set with this method implemented.
}

- (CGInset)alignmentRectInsets
{
    return CGInsetMakeZero();
}

// MARK: ConstraintBasedLayout
// See -[CPView _layoutEngineAlignmentRectInsets].
- (CGInset)_layoutEngineAlignmentRectInsets
{
    return [self alignmentRectInsets];
}

- (float)_layoutEngineFirstBaselineOffsetFromTop
{
    return 0.0;
}

- (float)_layoutEngineLastBaselineOffsetFromBottom
{
    return 0.0;
}

- (CGRect)frame
{
    return CGRectMakeZero();
}

@end

@implementation CPView (CPLayoutRect)

- (CPLayoutRect)layoutRect
{
    return [CPLayoutRect layoutRectWithLeadingAnchor:[self leadingAnchor] topAnchor:[self topAnchor] widthAnchor:[self widthAnchor] heightAnchor:[self heightAnchor]];
}

@end

var CPLayoutRectLeadingAnchorKey = @"CPLayoutLeadingAnchor",
    CPLayoutRectTopAnchorKey     = @"CPLayoutTopAnchor",
    CPLayoutRectWidthAnchorKey   = @"CPLayoutWidthAnchor",
    CPLayoutRectHeightAnchorKey  = @"CPLayoutHeightAnchor",
    CPLayoutRectNameKey          = @"CPLayoutName",
    CPLayoutRectSuperItemKey     = @"CPLayoutRectSuperItem";

@implementation CPLayoutRect (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [self initWithLeadingAnchor:[aCoder decodeObjectForKey:CPLayoutRectLeadingAnchorKey]
                             topAnchor:[aCoder decodeObjectForKey:CPLayoutRectTopAnchorKey]
                           widthAnchor:[aCoder decodeObjectForKey:CPLayoutRectWidthAnchorKey]
                          heightAnchor:[aCoder decodeObjectForKey:CPLayoutRectHeightAnchorKey]
                                  name:[aCoder decodeObjectForKey:CPLayoutRectNameKey]];

    if (self)
        _superItem = [aCoder decodeObjectForKey:CPLayoutRectSuperItemKey];

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [aCoder encodeObject:_leadingAnchor forKey:CPLayoutRectLeadingAnchorKey];
    [aCoder encodeObject:_topAnchor forKey:CPLayoutRectTopAnchorKey];
    [aCoder encodeObject:_widthAnchor forKey:CPLayoutRectWidthAnchorKey];
    [aCoder encodeObject:_heightAnchor forKey:CPLayoutRectHeightAnchorKey];

    if (_name)
        [aCoder encodeObject:_name forKey:CPLayoutRectNameKey];

    if (_superItem)
        [aCoder encodeConditionalObject:_superItem forKey:CPLayoutRectSuperItemKey];
}

@end
