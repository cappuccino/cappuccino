/*
 * CPLayoutConstraint.j
 * nib2cib
 *
 * Created by Romain Brestac.
 * Copyright 2013.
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

@import <AppKit/CPLayoutConstraint.j>


// NSLayoutAttributeLeftMargin (13) ... NSLayoutAttributeCenterYWithinMargins (20).
var _IsMarginAttribute = function(anAttribute)
{
    return anAttribute >= 13 && anAttribute <= 20;
};

@implementation CPLayoutConstraint (NSCoding)

/*
    Defaults when a key is absent: relation CPLayoutRelationEqual, multiplier 1, no second anchor, constant 0,
    no symbolic constant, shouldBeArchived NO, no identifier, priority CPLayoutPriorityRequired.

    Since NSFirstAttributeV2, Apple archives each attribute twice: NSFirstAttributeV2/NSSecondAttributeV2 is the real
    attribute and NSFirstAttribute/NSSecondAttribute its legacy version, where the margin attributes (LeftMargin...
    CenterYWithinMargins) are replaced by the matching edge (Left... CenterY). The constant is NSConstantV2, and
    NSConstant is the legacy constant, which includes the margins of the items.
    Apple decodes NSFirstAttributeV2, NSSecondAttributeV2 and NSConstantV2 when NSFirstAttributeV2 is present.
    Difference: Cappuccino has no layout margins. When one of the V2 attributes is a margin attribute, the legacy
    attributes and constant are used: the constraint is equivalent for the margins at the time of archiving.
*/
- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super init];

    if (self)
    {
        var hasV2Attributes = [aCoder containsValueForKey:@"NSFirstAttributeV2"],
            firstAttributeKey = @"NSFirstAttribute",
            secondAttributeKey = @"NSSecondAttribute",
            constantKey = @"NSConstant";

        if (hasV2Attributes)
        {
            var firstAttribute = [aCoder decodeIntForKey:@"NSFirstAttributeV2"],
                secondAttribute = [aCoder decodeIntForKey:@"NSSecondAttributeV2"];

            if (_IsMarginAttribute(firstAttribute) || _IsMarginAttribute(secondAttribute))
            {
                CPLog.warn("NSLayoutConstraint: layout margins are not supported, the margin attributes are converted to edge attributes with a constant including the margins (" + firstAttribute + ", " + secondAttribute + ").");
            }
            else
            {
                firstAttributeKey = @"NSFirstAttributeV2";
                secondAttributeKey = @"NSSecondAttributeV2";
                constantKey = @"NSConstantV2";
            }
        }

        if ([aCoder containsValueForKey:@"NSFirstAnchor"])
        {
            _firstAnchor = [aCoder decodeObjectForKey:@"NSFirstAnchor"];
        }
        else
        {
            var item1 = [aCoder decodeObjectForKey:@"NSFirstItem"];

            if (item1)
                _firstAnchor = [item1 layoutAnchorForAttribute:[aCoder decodeIntForKey:firstAttributeKey]];
        }

        _relation = [aCoder containsValueForKey:@"NSRelation"] ? [aCoder decodeIntForKey:@"NSRelation"] : CPLayoutRelationEqual;
        _coefficient = [aCoder containsValueForKey:@"NSMultiplier"] ? [aCoder decodeDoubleForKey:@"NSMultiplier"] : 1;

        _secondAnchor = nil;

        if ([aCoder containsValueForKey:@"NSSecondAnchor"])
        {
            _secondAnchor = [aCoder decodeObjectForKey:@"NSSecondAnchor"];
        }
        else
        {
            var item2 = [aCoder decodeObjectForKey:@"NSSecondItem"];

            if (item2)
                _secondAnchor = [item2 layoutAnchorForAttribute:[aCoder decodeIntForKey:secondAttributeKey]];
        }

        _constant = [aCoder decodeDoubleForKey:constantKey] || 0;
        _symbolicConstant = [aCoder decodeObjectForKey:@"NSSymbolicConstant"];
        _symbolicConstantMultiplier = [aCoder containsValueForKey:@"NSSymbolicConstantMultiplier"] ? [aCoder decodeDoubleForKey:@"NSSymbolicConstantMultiplier"] : 1;

        _shouldBeArchived = [aCoder decodeBoolForKey:@"NSShouldBeArchived"];
        _identifier = [aCoder decodeObjectForKey:@"NSLayoutIdentifier"];
        _priority = [aCoder containsValueForKey:@"NSPriority"] ? [aCoder decodeIntForKey:@"NSPriority"] : CPLayoutPriorityRequired;
    }

    return self;
}

@end

@implementation NSLayoutConstraint : CPLayoutConstraint
{
}

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPLayoutConstraint class];
}

@end

@implementation NSIBPrototypingLayoutConstraint : NSLayoutConstraint
@end
