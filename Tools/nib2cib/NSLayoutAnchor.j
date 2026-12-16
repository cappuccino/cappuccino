/*
 * NSLayoutAnchor.j
 * nib2cib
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

@import <AppKit/CPLayoutAnchor.j>
@import <AppKit/CPLayoutPoint.j>
@import <AppKit/CPLayoutRect.j>

/*
    Defaults when a key is absent:
    - NSLayoutAnchor: NSLayoutAnchor_type 2 (item and attribute), attribute 0 (NotAnAttribute), no name.
      Types 0 (name, reference item and symbolic attribute) and 1 (independent variable) are decoded as named anchors.
    - _NSCompositeLayoutXAxisAnchor/YAxisAnchor: no dimension, multiplier 1 with a dimension (0 without), constant 0.
    - _NSCompositeLayoutDimension: multiplier 1.
    - _NSArithmeticLayoutDimension: multiplier 1, constant 0.
    The first child anchor (and the second one of _NSCompositeLayoutDimension and _NSDistanceLayoutDimension) is required.
*/

var NS_DecodeRequiredAnchor = function(aCoder, aKey, anAnchor, aDescription)
{
    var anchor = [aCoder decodeObjectForKey:aKey];

    if (anchor == nil)
        [CPException raise:CPInvalidArgumentException format:@"%@ decoded with empty %@", [anAnchor className], aDescription];

    return anchor;
};

@implementation CPLayoutAnchor (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    var item = [aCoder decodeObjectForKey:@"NSLayoutAnchor_referenceView"],
        name = [aCoder decodeObjectForKey:@"NSLayoutAnchor_name"],
        attribute = [aCoder containsValueForKey:@"NSLayoutAnchor_attr"] ? [aCoder decodeIntForKey:@"NSLayoutAnchor_attr"] : CPLayoutAttributeNotAnAttribute;

    return [self initWithItem:item attribute:attribute name:name];
}

@end

@implementation CPCompositeLayoutAxisAnchor (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super NS_initWithCoder:aCoder];

    if (self)
    {
        _axisAnchor = NS_DecodeRequiredAnchor(aCoder, @"NSLayoutAnchor_firstChildAnchor", self, @"base anchor");
        _dimension = [aCoder decodeObjectForKey:@"NSLayoutAnchor_secondChildAnchor"];

        if ([aCoder containsValueForKey:@"NSLayoutAnchor_multiplier"])
            _dimensionMultiplier = [aCoder decodeFloatForKey:@"NSLayoutAnchor_multiplier"];
        else
            _dimensionMultiplier = _dimension ? 1 : 0;

        _constant = [aCoder decodeFloatForKey:@"NSLayoutAnchor_constant"] || 0;

        if (_item == nil)
            _item = [_axisAnchor _referenceItem];
    }

    return self;
}

@end

@implementation CPCompositeLayoutDimension (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super NS_initWithCoder:aCoder];

    if (self)
    {
        _firstLayoutDimension = NS_DecodeRequiredAnchor(aCoder, @"NSLayoutAnchor_firstChildAnchor", self, @"first dimension");
        _secondLayoutDimension = NS_DecodeRequiredAnchor(aCoder, @"NSLayoutAnchor_secondChildAnchor", self, @"second dimension");
        _secondLayoutDimensionMultiplier = [aCoder containsValueForKey:@"NSLayoutAnchor_multiplier"] ? [aCoder decodeFloatForKey:@"NSLayoutAnchor_multiplier"] : 1;

        if (_item == nil)
            _item = [_firstLayoutDimension _referenceItem];
    }

    return self;
}

@end

@implementation CPArithmeticLayoutDimension (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super NS_initWithCoder:aCoder];

    if (self)
    {
        _rootLayoutDimension = NS_DecodeRequiredAnchor(aCoder, @"NSLayoutAnchor_firstChildAnchor", self, @"root dimension");
        _multiplier = [aCoder containsValueForKey:@"NSLayoutAnchor_multiplier"] ? [aCoder decodeFloatForKey:@"NSLayoutAnchor_multiplier"] : 1;
        _constant = [aCoder decodeFloatForKey:@"NSLayoutAnchor_constant"] || 0;

        if (_item == nil)
            _item = [_rootLayoutDimension _referenceItem];
    }

    return self;
}

@end

// The minuend is the max anchor, the subtrahend the min anchor.
@implementation CPDistanceLayoutDimension (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super NS_initWithCoder:aCoder];

    if (self)
    {
        _maxAnchor = NS_DecodeRequiredAnchor(aCoder, @"NSLayoutAnchor_firstChildAnchor", self, @"first anchor (minuend)");
        _minAnchor = NS_DecodeRequiredAnchor(aCoder, @"NSLayoutAnchor_secondChildAnchor", self, @"second anchor (subtrahend)");
        // The item (nearest common ancestor of the anchors) is archived. It is not computed here: the view hierarchy
        // is not complete while decoding, and -_nearestAncestorLayoutItem caches the referenced items.
    }

    return self;
}

@end

@implementation NSLayoutXAxisAnchor : CPLayoutXAxisAnchor

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPLayoutXAxisAnchor class];
}

@end

@implementation NSLayoutYAxisAnchor : CPLayoutYAxisAnchor

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPLayoutYAxisAnchor class];
}

@end

@implementation NSLayoutDimension : CPLayoutDimension

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPLayoutDimension class];
}

@end

@implementation _NSCompositeLayoutXAxisAnchor : CPCompositeLayoutXAxisAnchor

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPCompositeLayoutXAxisAnchor class];
}

@end

@implementation _NSCompositeLayoutYAxisAnchor : CPCompositeLayoutYAxisAnchor

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPCompositeLayoutYAxisAnchor class];
}

@end

@implementation _NSCompositeLayoutDimension : CPCompositeLayoutDimension

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPCompositeLayoutDimension class];
}

@end

@implementation _NSArithmeticLayoutDimension : CPArithmeticLayoutDimension

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPArithmeticLayoutDimension class];
}

@end

@implementation _NSDistanceLayoutDimension : CPDistanceLayoutDimension

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPDistanceLayoutDimension class];
}

@end

@implementation CPLayoutPoint (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    return [self initWithXAxisAnchor:[aCoder decodeObjectForKey:@"NSLayoutXAxisAnchor"]
                         yAxisAnchor:[aCoder decodeObjectForKey:@"NSLayoutYAxisAnchor"]];
}

@end

@implementation NSLayoutPoint : CPLayoutPoint

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPLayoutPoint class];
}

@end

@implementation CPLayoutRect (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    return [self initWithLeadingAnchor:[aCoder decodeObjectForKey:@"NSLayoutLeadingAnchor"]
                             topAnchor:[aCoder decodeObjectForKey:@"NSLayoutTopAnchor"]
                           widthAnchor:[aCoder decodeObjectForKey:@"NSLayoutWidthAnchor"]
                          heightAnchor:[aCoder decodeObjectForKey:@"NSLayoutHeightAnchor"]
                                  name:[aCoder decodeObjectForKey:@"NSLayoutName"]];
}

@end

@implementation NSLayoutRect : CPLayoutRect

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPLayoutRect class];
}

@end
