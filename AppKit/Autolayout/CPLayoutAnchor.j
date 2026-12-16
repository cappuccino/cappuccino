/*
 * CPLayoutAnchor.j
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
@import <Foundation/CPGeometry.j>
@import <Foundation/CPSet.j>

@import "CPLayoutConstraintEngine.j"

@class CPLayoutConstraint
@class _CPCibCustomView
@class CPView

@global _CPLayoutItemIsDescendantOf
@global CPDOMAvailable
@global AutolayoutColor

@typedef Expression
@typedef Variable
@typedef CPLayoutAnchorType

var CPLayoutAnchorTypeSimple    = 0;
var CPLayoutAnchorTypeAxis      = 2;
var CPLayoutAnchorTypeDimension = 4;
var CPLayoutAnchorTypeComposite = 8;

const CPLayoutAttributeLabels = ["NotAnAttribute", // 0
                               "left",
                               "right",
                               "top",
                               "bottom",
                               "leading",
                               "trailing",
                               "width",
                               "height",
                               "centerX",
                               "centerY",
                               "lastBaseline",
                               "firstBaseline"];

let _CPLayoutAnchorVariablesCache = new Map();
const VALID_ANCHOR_ATTRIBUTES_AS_ENGINE_VARIABLE = new Uint8Array([CPLayoutAttributeLeft, CPLayoutAttributeTop, CPLayoutAttributeWidth, CPLayoutAttributeHeight, CPLayoutAttributeNotAnAttribute]);

@implementation CPLayoutAnchor : CPObject
{
    id        _item                     @accessors(getter=item);
    CPInteger _attribute                @accessors(getter=attribute, setter=_setAttribute:);
    CPString  _name                     @accessors(getter=_name, setter=_setName:);
    CPSet     _referencedLayoutItems;
    CPArray   _constituentAnchors;
    id        _delegate;
}

+ (id)anchorWithItem:(id)anItem attribute:(CPInteger)anAttribute
{
    return [self anchorWithItem:anItem attribute:anAttribute name:nil];
}

+ (id)anchorWithItem:(id)anItem attribute:(CPInteger)anAttribute name:(CPString)aName
{
    return [[self alloc] initWithItem:anItem attribute:anAttribute name:aName];
}
/*
    Creates an anchor with no attribute.
    The name parameter will be used in the solver to create a new variable.
*/
+ (id)anchorNamed:(CPString)aName inItem:(id)anItem
{
    return [[self alloc] initWithItem:anItem attribute:CPLayoutAttributeNotAnAttribute name:aName];
}

+ (void)_deleteCachedVariablesFromEngine:(CPLayoutConstraintEngine)anEngine
{
    let prefix = [anEngine UID] + "_";

    _CPLayoutAnchorVariablesCache.keys().forEach(hash => {
        if (hash.startsWith(prefix)) {
            _CPLayoutAnchorVariablesCache.delete(hash);
        }
    });
}

- (void)_init
{
  _item = nil;
  _attribute = CPLayoutAttributeNotAnAttribute;
  _name = nil;
  _referencedLayoutItems = nil; // Created lazily
  _constituentAnchors = nil; // Created lazily
  _delegate = nil;
}

- (id)init
{
    self = [super init];
    [self _init];

    return self;
}

- (id)initWithItem:(id)anItem attribute:(CPInteger)anAttribute name:(CPString)aName
{
    self = [super init];

    let anchorType = [self _anchorType];

    if ((anchorType === CPLayoutAnchorTypeSimple || anchorType === CPLayoutAnchorTypeAxis) && aName == NULL && anAttribute == CPLayoutAttributeNotAnAttribute) {
        [CPException raise:CPInvalidArgumentException format:"%s: a name or attribute is required", [self className]];
        return nil;
    }

    _item = anItem;
    _attribute = anAttribute;
    _name = aName;
    _referencedLayoutItems = nil;
    _constituentAnchors = nil;
    _delegate = nil;

    return self;
}

- (id)copy
{
    var copy = [[[self class] alloc] initWithItem:[self _referenceItem] attribute:_attribute name:_name];
    if (_delegate)
    {
        [copy setDelegate:_delegate];
    }

    return copy;
}

- (BOOL)isEqual:(id)anObject
{
    return self === anObject;
}

- (void)setDelegate:(id)aDelegate
{
    if (![aDelegate respondsToSelector:@selector(valueOfAnchor:didChangeInEngine:)])
    {
        [CPException raise:CPInvalidArgumentException format:@"Delegate %@ should implement -valueOfAnchor:didChangeInEngine:"];
    }

    _delegate = aDelegate;
}

- (id)delegate
{
    return _delegate || [self _referenceItem];
}

// ‼️ HOT PATH
- (Variable)variableInEngine:(CPLayoutConstraintEngine)anEngine
{
    var attribute = [self attribute];

    if (VALID_ANCHOR_ATTRIBUTES_AS_ENGINE_VARIABLE.indexOf[attribute] == -1)
    {
        [CPException raise:CPInternalInconsistencyException format:"CPLayoutAnchor -attribute should be between left or top or width or height, was " + attribute + " " + CPLayoutAttributeLabels[attribute]];
    }

    if ([self _referenceItem] == NULL)
    {
        [CPException raise:CPInvalidArgumentException format:"%s: item should not be NULL", [self className]];
    }

    // Variable uniqueness is determined by Engine + referenceItem + attribute
    let hash = [anEngine UID] + "_" + [[self _referenceItem] UID] + "_" + [self name];

    var variable = _CPLayoutAnchorVariablesCache.get(hash);

    if (variable === undefined)
    {
        variable = [anEngine variableWithName:[self name] value:[self valueInLayoutSpace] anchor:self];
        _CPLayoutAnchorVariablesCache.set(hash, variable);
        ENGINE_DEBUG(`created variable ${variable.toString()} type:${[self className]}`, 'lightgray');
    }
    else
    {
        ENGINE_DEBUG(`reuse variable ${variable.toString()} type:${[self className]}`, 'gray');
    }

    return variable;
}

- (float)valueInEngine:(CPLayoutConstraintEngine)anEngine
{
    let variable = [self variableInEngine:anEngine];

    return [anEngine valueOfVariable:variable];
}

- (CPString)name
{
    if (_name == nil && _attribute !== CPLayoutAttributeNotAnAttribute)
    {
        _name = CPLayoutAttributeLabels[_attribute];
    }

    return _name;
}

- (id)_referenceItem
{
    return [self item];
}

- (CPLayoutAnchorType)_anchorType
{
    return CPLayoutAnchorTypeSimple;
}

// Overridden by subclasses.
- (Expression)expressionInContext:(id)otherAnchor inEngine:(CPLayoutConstraintEngine)anEngine
{
    return [CPLayoutConstraintEngine expressionFromVariable:[self variableInEngine:anEngine]];
}

// Default for CPLayout(X|Y)AxisAnchor and CPLayoutDimension

- (float)valueInLayoutSpace
{
    return 0.0;
}

- (BOOL)isEqual:(id)otherAnchor
{
    if (otherAnchor === self)
    {
        return YES;
    }

    if ([otherAnchor class] !== [self class] || [otherAnchor _referenceItem] !== [self _referenceItem] || [otherAnchor attribute] !== _attribute || [otherAnchor name] !== [self name])
    {
        return NO;
    }

    return YES;
}

- (float)alignmentRectOffset
{
    if (_attribute === CPLayoutAttributeNotAnAttribute)
    {
        return 0.0;
    }

    var item = [self _referenceItem],
        inset = [item _layoutEngineAlignmentRectInsets],
        offset = 0;

    switch (_attribute)
    {
        case CPLayoutAttributeLeading :
        case CPLayoutAttributeLeft     : offset = -inset.left;
        break;
        case CPLayoutAttributeTrailing :
        case CPLayoutAttributeRight    : offset = inset.right;
        break;
        case CPLayoutAttributeTop      : offset = -inset.top;
        break;
        case CPLayoutAttributeBottom   : offset = inset.bottom;
        break;
        case CPLayoutAttributeFirstBaseline : offset = -inset.top - [item _layoutEngineFirstBaselineOffsetFromTop];
        break;
        case CPLayoutAttributeLastBaseline  :
        case CPLayoutAttributeBaseline : offset = inset.bottom + [item _layoutEngineLastBaselineOffsetFromBottom];
        break;
        case CPLayoutAttributeWidth    : offset = inset.left + inset.right;
        break;
        case CPLayoutAttributeHeight   : offset = inset.top + inset.bottom;
        break;
        case CPLayoutAttributeCenterX  : offset = inset.right - inset.left;
        break;
        case CPLayoutAttributeCenterY  : offset = inset.bottom - inset.top;
        break;
    }

    return offset;
}

- (BOOL)_isParentOfAnchor:(CPLayoutAnchor)otherAnchor
{
    if (otherAnchor == nil)
    {
        return NO;
    }

    var item = [self _referenceItem],
        otherItem = [otherAnchor _referenceItem];

    if (otherItem == nil || [otherItem _superitem] == nil || [item _superitem] == [otherItem _superitem])
    {
        return NO;
    }

    return _CPLayoutItemIsDescendantOf(otherItem, item);
}

- (void)_replaceItem:(id)anItem withItem:(id)otherItem
{
    if (anItem === _item)
    {
        _item = otherItem;
    }
}

- (void)_replaceCustomViewsIfNeeded
{
    if ([_item isKindOfClass:[_CPCibCustomView class]])
    {
        _item = [_item replacementView];
    }
}

- (CPString)descriptionEquation
{
    return [CPString stringWithFormat:@"%@.%@", [[self _referenceItem] _autolayoutId], [self name]];
}

- (CPArray)_childAnchors
{
    return @[];
}

- (CPArray)_constituentAnchors
{
    if (_constituentAnchors == nil)
    {
        var result = @[];

        if ([self _anchorType] !== CPLayoutAnchorTypeComposite)
        {
            [result addObject:self];
        }
        else
        {
            [[self _childAnchors] enumerateObjectsUsingBlock:function(anchor, idx, stop)
            {
                [result addObjectsFromArray:[anchor _constituentAnchors]];
            }];
        }

        _constituentAnchors = result;
    }

    return _constituentAnchors;
}

- (CPArray)_referencedLayoutItems
{
    if (_referencedLayoutItems == nil)
    {
        var result = [CPSet set];

        if ([self _anchorType] !== CPLayoutAnchorTypeComposite)
        {
            [result addObject:[self _referenceItem]];
        }
        else
        {
            [[self _childAnchors] enumerateObjectsUsingBlock:function(anchor, idx, stop)
            {
                [result addObjectsFromArray:[anchor _referencedLayoutItems]];
            }];
        }

        _referencedLayoutItems = result;
    }

    return [_referencedLayoutItems allObjects];
}

- (id)_nearestAncestorLayoutItem
{
    if ([self _anchorType] !== CPLayoutAnchorTypeComposite)
    {
        return [self _referenceItem];
    }

    var items = [self _referencedLayoutItems],
        result = nil;

    [items enumerateObjectsUsingBlock:function(layoutItem, idx, stop)
    {
        if (result == nil)
        {
            result = layoutItem;
        }
        else
        {
            result = [CPView _findCommonAncestorOfItem:result andItem:layoutItem];
        }
    }];

    return result;
}

// CPLayoutAnchor creation

- (CPCompositeLayoutAxisAnchor)anchorAtMidpointToAnchor:(CPLayoutAnchor)anAnchor
{
    var distance = [self anchorWithOffsetToAnchor:anAnchor];

    return [self anchorByOffsettingWithDimension:distance multiplier:0.5 constant:0];
}

- (CPDistanceLayoutDimension)anchorWithOffsetToAnchor:(CPLayoutAnchor)anAnchor
{
    return [CPDistanceLayoutDimension distanceFromAnchor:self toAnchor:anAnchor];
}

- (CPCompositeLayoutAxisAnchor)anchorByOffsettingWithConstant:(float)aConstant
{
    if (aConstant == 0)
    {
        return [self copy];
    }

    return [self anchorByOffsettingWithDimension:nil multiplier:0 constant:aConstant];
}

// CPLayoutConstraint creation

- (CPLayoutConstraint)constraintLessThanOrEqualToConstant:(double)constant
{
    return [self _constraintwithRelation:CPLayoutRelationLessThanOrEqual constant:constant];
}

- (CPLayoutConstraint)constraintGreaterThanOrEqualToConstant:(double)constant
{
    return [self _constraintwithRelation:CPLayoutRelationGreaterThanOrEqual constant:constant];
}

- (CPLayoutConstraint)constraintEqualToConstant:(double)constant
{
    return [self _constraintwithRelation:CPLayoutRelationEqual constant:constant];
}

- (CPLayoutConstraint)constraintLessThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor
{
    return [self constraintLessThanOrEqualToAnchor:otherAnchor constant:0];
}

- (CPLayoutConstraint)constraintGreaterThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor
{
    return [self constraintGreaterThanOrEqualToAnchor:otherAnchor constant:0];
}

- (CPLayoutConstraint)constraintEqualToAnchor:(CPLayoutAnchor)otherAnchor
{
    return [self constraintEqualToAnchor:otherAnchor constant:0];
}

- (CPLayoutConstraint)constraintLessThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor constant:(double)constant
{
    return [self constraintLessThanOrEqualToAnchor:otherAnchor multiplier:1 constant:constant];
}

- (CPLayoutConstraint)constraintGreaterThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor constant:(double)constant
{
    return [self constraintGreaterThanOrEqualToAnchor:otherAnchor multiplier:1 constant:constant];
}

- (CPLayoutConstraint)constraintEqualToAnchor:(CPLayoutAnchor)otherAnchor constant:(double)constant
{
    return [self constraintEqualToAnchor:otherAnchor multiplier:1 constant:constant];
}

- (CPLayoutConstraint)constraintLessThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor multiplier:(double)multiplier
{
    return [self _constraintwithRelation:CPLayoutRelationLessThanOrEqual toAnchor:otherAnchor multiplier:multiplier constant:0];
}

- (CPLayoutConstraint)constraintGreaterThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor multiplier:(double)multiplier
{
    return [self _constraintwithRelation:CPLayoutRelationGreaterThanOrEqual toAnchor:otherAnchor multiplier:multiplier constant:0];
}

- (CPLayoutConstraint)constraintEqualToAnchor:(CPLayoutAnchor)otherAnchor multiplier:(double)multiplier
{
    return [self _constraintwithRelation:CPLayoutRelationEqual toAnchor:otherAnchor multiplier:multiplier constant:0];
}

- (CPLayoutConstraint)constraintLessThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor multiplier:(double)multiplier constant:(double)constant
{
    return [self _constraintwithRelation:CPLayoutRelationLessThanOrEqual toAnchor:otherAnchor multiplier:multiplier constant:constant];
}

- (CPLayoutConstraint)constraintGreaterThanOrEqualToAnchor:(CPLayoutAnchor)otherAnchor multiplier:(double)multiplier constant:(double)constant
{
    return [self _constraintwithRelation:CPLayoutRelationGreaterThanOrEqual toAnchor:otherAnchor multiplier:multiplier constant:constant];
}

- (CPLayoutConstraint)constraintEqualToAnchor:(CPLayoutAnchor)otherAnchor multiplier:(double)multiplier constant:(double)constant
{
    return [self _constraintwithRelation:CPLayoutRelationEqual toAnchor:otherAnchor multiplier:multiplier constant:constant];
}

- (CPLayoutConstraint)_constraintwithRelation:(CPLayoutRelation)aRelation toAnchor:(CPLayoutAnchor)otherAnchor multiplier:(double)multiplier constant:(double)constant
{
    return [CPLayoutConstraint constraintWithAnchor:self relatedBy:aRelation toAnchor:otherAnchor multiplier:multiplier constant:constant];
}

- (CPLayoutConstraint)_constraintwithRelation:(CPLayoutRelation)aRelation constant:(double)constant
{
    return [CPLayoutConstraint constraintWithAnchor:self relatedBy:aRelation toAnchor:nil multiplier:1 constant:constant];
}

@end

@implementation CPLayoutAxisAnchor : CPLayoutAnchor
{
}

- (CPLayoutAnchorType)_anchorType
{
    return CPLayoutAnchorTypeAxis;
}

// ‼️ HOT PATH
- (Expression)expressionInContext:(id)aContainer inEngine:(CPLayoutConstraintEngine)anEngine
{
    let item = [self _referenceItem];

    if (aContainer == nil || _attribute === CPLayoutAttributeNotAnAttribute)
    {
        return [CPLayoutConstraintEngine expressionFromVariable:[self variableInEngine:anEngine]];
    }

    if (item === aContainer)
    {
        return [CPLayoutConstraintEngine expressionFromConstant:0];
    }

    let expression = [CPLayoutConstraintEngine expressionFromVariable:[self variableInEngine:anEngine]],
        ancestor = [item _superitem];

    while (ancestor !== aContainer)
    {
        if (ancestor == nil)
        {
            ENGINE_WARN("The container " + [aContainer _autolayoutId] + " of the constraint is not an ancestor of " + [item _autolayoutId]);
            return [CPLayoutConstraintEngine expressionFromVariable:[self variableInEngine:anEngine]];
        }

        expression = expression.plus([[ancestor layoutAnchorForAttribute:_attribute] variableInEngine:anEngine]);
        ancestor = [ancestor _superitem];
    }

    return expression;
}

- (CPCompositeLayoutXAxisAnchor)_anchorByOffsettingWithDimension:(CPLayoutDimension)aDimension
{
    return [self anchorByOffsettingWithDimension:aDimension multiplier:1 constant:0];
}

@end

@implementation CPLayoutXAxisAnchor : CPLayoutAxisAnchor

- (float)valueInLayoutSpace
{
    return CGRectGetMinX([[self item] frame]);
}

// CPLayoutAnchor creation

- (CPCompositeLayoutXAxisAnchor)anchorByOffsettingWithDimension:(CPLayoutDimension)distance multiplier:(float)multiplier constant:(float)constant
{
    return [[CPCompositeLayoutXAxisAnchor alloc] initWithAnchor:self plusDimension:distance times:multiplier plus:constant name:nil];
}

@end

@implementation CPLayoutYAxisAnchor : CPLayoutAxisAnchor
{
}

- (float)valueInLayoutSpace
{
    return CGRectGetMinY([[self item] frame]);
}

// CPLayoutAnchor creation

- (CPCompositeLayoutYAxisAnchor)anchorByOffsettingWithDimension:(CPLayoutDimension)distance multiplier:(float)multiplier constant:(float)constant
{
    return [[CPCompositeLayoutYAxisAnchor alloc] initWithAnchor:self plusDimension:distance times:multiplier plus:constant name:nil];
}

@end

@implementation CPLayoutDimension : CPLayoutAnchor
{
}

- (CPLayoutAnchorType)_anchorType
{
    return CPLayoutAnchorTypeDimension;
}

- (Expression)expressionInContext:(id)otherAnchor inEngine:(CPLayoutConstraintEngine)anEngine
{
    return [CPLayoutConstraintEngine expressionFromVariable:[self variableInEngine:anEngine]];
}

- (float)valueInLayoutSpace
{
    var frame = [[self item] frame];
    return (_attribute == CPLayoutAttributeWidth) ? CGRectGetWidth(frame) : CGRectGetHeight(frame);
}

- (CPArithmeticLayoutDimension)anchorByMultiplyingByConstant:(float)aMultiplier
{
    return [[CPArithmeticLayoutDimension alloc] initWithMultiplier:aMultiplier dimension:self constant:0];
}

- (CPArithmeticLayoutDimension)anchorByAddingConstant:(float)aConstant
{
    return [[CPArithmeticLayoutDimension alloc] initWithMultiplier:1 dimension:self constant:aConstant];
}

- (CPCompositeLayoutDimension)anchorByAddingDimension:(CPLayoutDimension)aDimension
{
    return [[CPCompositeLayoutDimension alloc] initWithDimension:self plusDimension:aDimension times:1];
}

- (CPCompositeLayoutDimension)anchorBySubtractingDimension:(CPLayoutDimension)aDimension
{
    return [[CPCompositeLayoutDimension alloc] initWithDimension:self plusDimension:aDimension times:-1];
}

- (id)copy
{
    var copy = [[[self class] alloc] initWithItem:[self _referenceItem] attribute:_attribute name:_name];
    if (_delegate)
    {
        [copy setDelegate:_delegate];
    }

    return copy;
}

- (CPString)description
{
    return [CPString stringWithFormat:@"%@.%@", [[self item] _autolayoutId], [self name]];
}

@end

@implementation CPCompositeLayoutAxisAnchor : CPLayoutAnchor
{
    CPLayoutXAxisAnchor  _axisAnchor            @accessors(getter=axisAnchor);
    CPLayoutDimension    _dimension             @accessors(getter=dimension);
    float                _constant              @accessors(getter=constant);
    float                _dimensionMultiplier   @accessors(getter=dimensionMultiplier);
}

- (id)copy
{
    return [[[self class] alloc] initWithAnchor:_axisAnchor plusDimension:_dimension times:_dimensionMultiplier plus:_constant name:_name attribute:_attribute];
}

- (BOOL)isEqual:(CPLayoutAnchor)otherAnchor
{
    if (otherAnchor === self)
    {
        return YES;
    }

    if ([otherAnchor class] !== [self class] || ![[otherAnchor axisAnchor] isEqual:_axisAnchor] || ![[otherAnchor dimension] isEqual:_dimension] || [otherAnchor constant] !== _constant || [otherAnchor dimensionMultiplier] !== _dimensionMultiplier)
    {
        return NO;
    }

    return YES;
}

- (CPLayoutAnchorType)_anchorType
{
    return CPLayoutAnchorTypeComposite;
}

- (void)_replaceItem:(id)anItem withItem:(id)otherItem
{
    [_axisAnchor _replaceItem:anItem withItem:otherItem];
    [_dimension _replaceItem:anItem withItem:otherItem];
}

- (void)_replaceCustomViewsIfNeeded
{
    [_axisAnchor _replaceCustomViewsIfNeeded];
    [_dimension _replaceCustomViewsIfNeeded];
}

- (Expression)expressionInContext:(id)otherAnchor inEngine:(CPLayoutConstraintEngine)anEngine
{
    var exp2;

    if (_dimension !== nil && _dimensionMultiplier !== 0)
    {
        exp2 = [_dimension expressionInContext:otherAnchor inEngine:anEngine];

        if (_dimensionMultiplier !== 1)
        {
            exp2 = exp2.multiply(_dimensionMultiplier);
        }
    }
    else
    {
        exp2 = [CPLayoutConstraintEngine expressionFromConstant:0];
    }

    if (_constant !== 0)
    {
        var constantExp = [CPLayoutConstraintEngine expressionFromConstant:_constant];
        exp2 = exp2.plus(constantExp);
    }


    var exp1 = [_axisAnchor expressionInContext:otherAnchor inEngine:anEngine];

    return exp1.plus(exp2);
}

- (id)_referenceItem
{
    return [_axisAnchor _referenceItem];
}

- (float)valueInLayoutSpace
{
    return [_axisAnchor valueInLayoutSpace] + _dimensionMultiplier * [_dimension valueInLayoutSpace] + _constant;
}

- (float)valueInEngine:(CPLayoutConstraintEngine)anEngine
{
    return [_axisAnchor valueInEngine:anEngine] + _dimensionMultiplier * [_dimension valueInEngine:anEngine] + _constant;
}

- (CPArray)_childAnchors
{
    var result = @[_axisAnchor];

    if (_dimension)
    {
        [result addObject:_dimension];
    }

    return result;
}

- (CPString)descriptionEquation
{
    if ([self name])
    {
        return [super descriptionEquation];
    }

    return [CPString stringWithFormat:@"(%@ + %@x%@ + %@)",[[self axisAnchor] descriptionEquation], [_dimension descriptionEquation], _dimensionMultiplier, _constant];
}

// CPCompositeLayoutAxisAnchor creation

- (CPCompositeLayoutAxisAnchor)anchorByOffsettingWithDimension:(CPLayoutDimension)distance multiplier:(float)multiplier constant:(float)constant
{
    return [[[self class] alloc] initWithAnchor:self plusDimension:distance times:multiplier plus:constant name:nil];
}

@end

@implementation CPCompositeLayoutXAxisAnchor : CPCompositeLayoutAxisAnchor
{
}

- (id)initWithAnchor:(CPLayoutXAxisAnchor)axisAnchor plusDimension:(CPLayoutDimension)dimension times:(float)multiplier plus:(float)constant name:(CPString)aName
{
    return [self initWithAnchor:axisAnchor plusDimension:dimension times:multiplier plus:constant name:aName attribute:CPLayoutAttributeNotAnAttribute];
}

- (id)initWithAnchor:(CPLayoutYAxisAnchor)axisAnchor plusDimension:(CPLayoutDimension)dimension times:(float)multiplier plus:(float)constant name:(CPString)aName attribute:(CPLayoutAttribute)attr
{
    self = [super initWithItem:[axisAnchor _referenceItem] attribute:attr name:aName];

    _axisAnchor = [axisAnchor copy];
    _dimension = [dimension copy];
    _dimensionMultiplier = _dimension ? multiplier : 0.0;
    _constant = constant;

    return self;
}

- (CPString)description
{
    return [CPString stringWithFormat:@"<%@ 0x%d axisAnchor=%@ dimension=%@ multiplier=%@ constant=%@>", [self class], [self UID], _axisAnchor, _dimension, _dimensionMultiplier, _constant];
}

+ (id)anchorWithItem:(id)anItem attribute:(CPInteger)anAttribute name:(CPString)aName
{
    var multiplier,
        name;

    switch (anAttribute)
    {
        case CPLayoutAttributeTrailing:
        case CPLayoutAttributeRight:
             multiplier = 1;
             name = @"right";
            break;
        case CPLayoutAttributeCenterX:
            multiplier = 0.5;
            name = "centerX";
            break;

        default: [CPException raise:CPInvalidArgumentException format:@"%@ Unknown attribute %@", self, anAttribute];
    }

    return [[self alloc] initWithAnchor:[anItem leftAnchor] plusDimension:[anItem widthAnchor] times:multiplier plus:0 name:name attribute:anAttribute];
}

@end

@implementation CPCompositeLayoutYAxisAnchor : CPCompositeLayoutAxisAnchor
{
}

- (id)initWithAnchor:(CPLayoutXAxisAnchor)axisAnchor plusDimension:(CPLayoutDimension)dimension times:(float)multiplier plus:(float)constant name:(CPString)aName
{
    return [self initWithAnchor:axisAnchor plusDimension:dimension times:multiplier plus:constant name:aName attribute:CPLayoutAttributeNotAnAttribute];
}

- (id)initWithAnchor:(CPLayoutYAxisAnchor)axisAnchor plusDimension:(CPLayoutDimension)dimension times:(float)multiplier plus:(float)constant name:(CPString)aName attribute:(CPLayoutAttribute)attr
{
    self = [super initWithItem:[axisAnchor _referenceItem] attribute:attr name:aName];

    _axisAnchor = [axisAnchor copy];
    _dimension = [dimension copy];
    _dimensionMultiplier = _dimension ? multiplier : 0.0;
    _constant = constant;

    return self;
}

+ (id)anchorWithItem:(id)anItem attribute:(CPInteger)anAttribute name:(CPString)aName
{
    var multiplier,
        name;

    switch (anAttribute)
    {
        case CPLayoutAttributeFirstBaseline:
            multiplier = 0;
            name = "firstBaseline";
            break;
        case CPLayoutAttributeLastBaseline:
        case CPLayoutAttributeBaseline:
            multiplier = 1;
            name = "baseline";
            break;
        case CPLayoutAttributeBottom:
            multiplier = 1;
            name = "bottom";
            break;
        case CPLayoutAttributeCenterY:
            multiplier = 0.5;
            name = "centerY";
            break;

        default: [CPException raise:CPInvalidArgumentException format:@"%@ Unknown attribute %@", [self class], anAttribute];
    }

    return [[self alloc] initWithAnchor:[anItem topAnchor] plusDimension:[anItem heightAnchor] times:multiplier plus:0 name:name attribute:anAttribute];
}

@end

@implementation CPCompositeLayoutDimension : CPLayoutDimension
{
    CPLayoutDimension _firstLayoutDimension            @accessors(getter=firstLayoutDimension);
    float             _secondLayoutDimensionMultiplier @accessors(getter=secondLayoutDimensionMultiplier);
    CPLayoutDimension _secondLayoutDimension           @accessors(getter=secondLayoutDimension);
}

- (id)initWithDimension:(CPLayoutDimension)firstDimension plusDimension:(CPLayoutDimension)secondDimension times:(float)multiplier
{
    self = [super initWithItem:[firstDimension _referenceItem] attribute:CPLayoutAttributeNotAnAttribute name:nil];

    _firstLayoutDimension = [firstDimension copy];
    _secondLayoutDimension = [secondDimension copy];
    _secondLayoutDimensionMultiplier = multiplier;

    return self;
}

- (id)copy
{
    return [[CPCompositeLayoutDimension alloc] initWithDimension:_firstLayoutDimension plusDimension:_secondLayoutDimension times:_secondLayoutDimensionMultiplier];
}

- (BOOL)isEqual:(CPLayoutAnchor)otherAnchor
{
    if (otherAnchor === self)
    {
        return YES;
    }

    if ([otherAnchor class] !== [self class] || ![[otherAnchor firstLayoutDimension] isEqual:_firstLayoutDimension] || ![[otherAnchor secondLayoutDimension] isEqual:_secondLayoutDimension] || [otherAnchor secondLayoutDimensionMultiplier] !== _secondLayoutDimensionMultiplier)
    {
        return NO;
    }

    return YES;
}

- (CPLayoutAnchorType)_anchorType
{
    return CPLayoutAnchorTypeDimension;
}

- (void)_replaceItem:(id)anItem withItem:(id)otherItem
{
    [_firstLayoutDimension _replaceItem:anItem withItem:otherItem];
    [_secondLayoutDimension _replaceItem:anItem withItem:otherItem];
}

- (void)_replaceCustomViewsIfNeeded
{
    [_firstLayoutDimension _replaceCustomViewsIfNeeded];
    [_secondLayoutDimension _replaceCustomViewsIfNeeded];
}

- (Expression)expressionInContext:(id)aContext inEngine:(CPLayoutConstraintEngine)anEngine
{
    var exp1 = [_firstLayoutDimension expressionInContext:aContext inEngine:anEngine];

    if (_secondLayoutDimensionMultiplier == 0)
    {
        return exp1;
    }

    var exp2 = [_secondLayoutDimension expressionInContext:aContext inEngine:anEngine];

    return exp1.plus(exp2.multiply(_secondLayoutDimensionMultiplier));
}

- (id)_referenceItem
{
    return [_firstLayoutDimension _referenceItem];
}

- (float)valueInLayoutSpace
{
    return [_firstLayoutDimension valueInLayoutSpace] + _secondLayoutDimensionMultiplier * [_secondLayoutDimension valueInLayoutSpace];
}

- (float)valueInEngine:(CPLayoutConstraintEngine)anEngine
{
    return [_firstLayoutDimension valueInEngine:anEngine] + _secondLayoutDimensionMultiplier * [_secondLayoutDimension valueInEngine:anEngine];
}

- (CPArray)_childAnchors
{
    return @[_firstLayoutDimension, _secondLayoutDimension];
}

- (CPString)descriptionEquation
{
    if ([self name])
    {
        return [super descriptionEquation];
    }

    var add_sign = (_secondLayoutDimensionMultiplier >= 0) ? "+" : "-";

    return [CPString stringWithFormat:@"%@ %@ %d x (%@)", [_firstLayoutDimension descriptionEquation], add_sign, ABS(_secondLayoutDimensionMultiplier), [_secondLayoutDimension descriptionEquation]];
}

@end

@implementation CPArithmeticLayoutDimension : CPLayoutDimension
{
    CPLayoutDimension _rootLayoutDimension;
    float             _multiplier;
    float             _constant;
}

/*
- (id)initWithAnchor:(CPLayoutAnchor)anAnchor
{
  self = [super initWithAnchor:anAnchor];

  if ( self )
  {
    _rootLayoutDimension = [[anAnchor rootLayoutDimension] copy];
    _multiplier = [anAnchor multiplier];
    _constant = [anAnchor constant];
  }

  return self;
}
*/
- (id)initWithMultiplier:(float)aMultiplier dimension:(CPLayoutDimension)aDimension constant:(float)aConstant
{
    self = [super initWithItem:[aDimension _referenceItem] attribute:CPLayoutAttributeNotAnAttribute name:nil];

    if ( self )
    {
        _rootLayoutDimension = [aDimension copy];
        _multiplier = aMultiplier;
        _constant = aConstant;
    }

    return self;
}

- (id)copy
{
    return [[[self class] alloc] initWithMultiplier:_multiplier dimension:_rootLayoutDimension constant:_constant];
}

- (float)valueInEngine:(CPLayoutConstraintEngine)anEngine
{
    return [_rootLayoutDimension valueInEngine:anEngine] * _multiplier + _constant;
}

- (float)valueInLayoutSpace
{
    return [_rootLayoutDimension valueInLayoutSpace] * _multiplier + _constant;
}

- (CPArray)_childAnchors
{
    return @[_rootLayoutDimension];
}

- (id)_nearestAncestorLayoutItem
{
    return [_rootLayoutDimension _nearestAncestorLayoutItem];
}

- (Expression)expressionInContext:(id)aContext inEngine:(CPLayoutConstraintEngine)anEngine
{
    var constantExp = [CPLayoutConstraintEngine expressionFromConstant:_constant];

    if (_multiplier == 0)
    {
        return constantExp;
    }

    var rootExp = [_rootLayoutDimension expressionInContext:aContext inEngine:anEngine];

    return rootExp.multiply(_multiplier).plus(constantExp);
}

- (CPString)descriptionEquation
{
    if ([self name])
    {
        return [super descriptionEquation];
    }

    var add_sign = (_constant >= 0) ? "+" : "-";

    return [CPString stringWithFormat:@"%d x (%@) %@ %d", _multiplier, _rootLayoutDimension, add_sign, ABS(_constant)];
}

@end

@implementation CPDistanceLayoutDimension : CPLayoutDimension
{
    CPLayoutAnchor _minAnchor @accessors(getter=minAnchor);
    CPLayoutAnchor _maxAnchor @accessors(getter=maxAnchor);
}

+ (id)distanceFromAnchor:(CPLayoutAnchor)fromAnchor toAnchor:(CPLayoutAnchor)toAnchor
{
    return [[[self class] alloc] initWithMinAnchor:fromAnchor maxAnchor:toAnchor name:nil];
}

- (id)initWithMinAnchor:(CPLayoutAnchor)minAnchor maxAnchor:(CPLayoutAnchor)maxAnchor name:(CPString)aName
{
    self = [super initWithItem:nil attribute:CPLayoutAttributeNotAnAttribute name:aName];

    _minAnchor = [minAnchor copy];
    _maxAnchor = [maxAnchor copy];
    _name = [aName copy];
    _item = [self _nearestAncestorLayoutItem];

    return self;
}

- (BOOL)isEqual:(id)otherAnchor
{
    if (otherAnchor === self)
    {
        return YES;
    }

    if ([otherAnchor class] !== [self class] || ![[otherAnchor minAnchor] isEqual:_minAnchor] || ![[otherAnchor maxAnchor] isEqual:_maxAnchor] || [otherAnchor _name] !== _name)
    {
        return NO;
    }

    return YES;
}

- (id)copy
{
    return [[[self class] alloc] initWithMinAnchor:_minAnchor maxAnchor:_maxAnchor name:_name];
}

- (CPLayoutAnchorType)_anchorType
{
    return CPLayoutAnchorTypeComposite;
}

- (CPArray)_childAnchors
{
    return @[_minAnchor, _maxAnchor];
}

- (CPString)descriptionEquation
{
    if ([self name])
    {
        return [super descriptionEquation];
    }

    return [CPString stringWithFormat:@"(%@ -> %@)", [_minAnchor descriptionEquation], [_maxAnchor descriptionEquation]];
}

- (float)valueInEngine:(CPLayoutConstraintEngine)anEngine
{
    return [_maxAnchor valueInEngine:anEngine] - [_minAnchor valueInEngine:anEngine];
}

- (float)valueInLayoutSpace
{
    return [_maxAnchor valueInLayoutSpace] - [_minAnchor valueInLayoutSpace];
}

- (Expression)expressionInContext:(id)aContainer inEngine:(CPLayoutConstraintEngine)anEngine
{
    var container = aContainer || [CPView _findCommonAncestorOfItem:[_maxAnchor _nearestAncestorLayoutItem] andItem:[_minAnchor _nearestAncestorLayoutItem]],
        expMax = [_maxAnchor expressionInContext:container inEngine:anEngine],
        expMin = [_minAnchor expressionInContext:container inEngine:anEngine];

    return expMax.plus(expMin.multiply(-1));
}

@end

var CPLayoutAnchorItemKey              = @"CPLayoutAnchorItemKey",
    CPLayoutAnchorAttributeKey         = @"CPLayoutAnchorAttributeKey",
    CPLayoutAnchorNameKey              = @"CPLayoutAnchorNameKey",
    CPLayoutAnchorFirstChildAnchorKey  = @"CPLayoutAnchorFirstChildAnchorKey",
    CPLayoutAnchorSecondChildAnchorKey = @"CPLayoutAnchorSecondChildAnchorKey",
    CPLayoutAnchorMultiplierKey        = @"CPLayoutAnchorMultiplierKey",
    CPLayoutAnchorConstantKey          = @"CPLayoutAnchorConstantKey";

var _CPLayoutAnchorDecodeRequiredAnchor = function(aCoder, aKey, anAnchor, aDescription)
{
    var anchor = [aCoder decodeObjectForKey:aKey];

    if (anchor == nil)
        [CPException raise:CPInvalidArgumentException format:@"%@ decoded with empty %@", [anAnchor className], aDescription];

    return anchor;
};

@implementation CPLayoutAnchor (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    var item = [aCoder decodeObjectForKey:CPLayoutAnchorItemKey],
        attribute = [aCoder containsValueForKey:CPLayoutAnchorAttributeKey] ? [aCoder decodeIntForKey:CPLayoutAnchorAttributeKey] : CPLayoutAttributeNotAnAttribute,
        name = [aCoder decodeObjectForKey:CPLayoutAnchorNameKey];

    return [self initWithItem:item attribute:attribute name:name];
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [aCoder encodeConditionalObject:_item forKey:CPLayoutAnchorItemKey];

    if (_name)
        [aCoder encodeObject:_name forKey:CPLayoutAnchorNameKey];

    if (_attribute !== CPLayoutAttributeNotAnAttribute)
        [aCoder encodeInt:_attribute forKey:CPLayoutAnchorAttributeKey];
}

@end

@implementation CPCompositeLayoutAxisAnchor (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _axisAnchor = _CPLayoutAnchorDecodeRequiredAnchor(aCoder, CPLayoutAnchorFirstChildAnchorKey, self, @"base anchor");
        _dimension = [aCoder decodeObjectForKey:CPLayoutAnchorSecondChildAnchorKey];

        if ([aCoder containsValueForKey:CPLayoutAnchorMultiplierKey])
            _dimensionMultiplier = [aCoder decodeDoubleForKey:CPLayoutAnchorMultiplierKey];
        else
            _dimensionMultiplier = _dimension ? 1 : 0;

        _constant = [aCoder decodeDoubleForKey:CPLayoutAnchorConstantKey] || 0;

        if (_item == nil)
            _item = [_axisAnchor _referenceItem];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_axisAnchor forKey:CPLayoutAnchorFirstChildAnchorKey];

    if (_dimension)
    {
        [aCoder encodeObject:_dimension forKey:CPLayoutAnchorSecondChildAnchorKey];

        if (_dimensionMultiplier !== 1)
            [aCoder encodeDouble:_dimensionMultiplier forKey:CPLayoutAnchorMultiplierKey];
    }

    if (_constant !== 0)
        [aCoder encodeDouble:_constant forKey:CPLayoutAnchorConstantKey];
}

@end

@implementation CPCompositeLayoutDimension (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _firstLayoutDimension = _CPLayoutAnchorDecodeRequiredAnchor(aCoder, CPLayoutAnchorFirstChildAnchorKey, self, @"first dimension");
        _secondLayoutDimension = _CPLayoutAnchorDecodeRequiredAnchor(aCoder, CPLayoutAnchorSecondChildAnchorKey, self, @"second dimension");
        _secondLayoutDimensionMultiplier = [aCoder containsValueForKey:CPLayoutAnchorMultiplierKey] ? [aCoder decodeDoubleForKey:CPLayoutAnchorMultiplierKey] : 1;

        if (_item == nil)
            _item = [_firstLayoutDimension _referenceItem];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_firstLayoutDimension forKey:CPLayoutAnchorFirstChildAnchorKey];
    [aCoder encodeObject:_secondLayoutDimension forKey:CPLayoutAnchorSecondChildAnchorKey];

    if (_secondLayoutDimensionMultiplier !== 1)
        [aCoder encodeDouble:_secondLayoutDimensionMultiplier forKey:CPLayoutAnchorMultiplierKey];
}

@end

@implementation CPArithmeticLayoutDimension (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _rootLayoutDimension = _CPLayoutAnchorDecodeRequiredAnchor(aCoder, CPLayoutAnchorFirstChildAnchorKey, self, @"root dimension");
        _multiplier = [aCoder containsValueForKey:CPLayoutAnchorMultiplierKey] ? [aCoder decodeDoubleForKey:CPLayoutAnchorMultiplierKey] : 1;
        _constant = [aCoder decodeDoubleForKey:CPLayoutAnchorConstantKey] || 0;

        if (_item == nil)
            _item = [_rootLayoutDimension _referenceItem];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_rootLayoutDimension forKey:CPLayoutAnchorFirstChildAnchorKey];

    if (_multiplier !== 1)
        [aCoder encodeDouble:_multiplier forKey:CPLayoutAnchorMultiplierKey];

    if (_constant !== 0)
        [aCoder encodeDouble:_constant forKey:CPLayoutAnchorConstantKey];
}

@end

/*
    Apple archives the minuend (max anchor) as the first child anchor and the subtrahend (min anchor) as the second one.
*/
@implementation CPDistanceLayoutDimension (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _maxAnchor = _CPLayoutAnchorDecodeRequiredAnchor(aCoder, CPLayoutAnchorFirstChildAnchorKey, self, @"first anchor (minuend)");
        _minAnchor = _CPLayoutAnchorDecodeRequiredAnchor(aCoder, CPLayoutAnchorSecondChildAnchorKey, self, @"second anchor (subtrahend)");
        // The item (nearest common ancestor of the anchors) is archived. It is not computed here: the view hierarchy
        // is not complete while decoding, and -_nearestAncestorLayoutItem caches the referenced items.
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_maxAnchor forKey:CPLayoutAnchorFirstChildAnchorKey];
    [aCoder encodeObject:_minAnchor forKey:CPLayoutAnchorSecondChildAnchorKey];
}

@end
