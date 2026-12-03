/*
 * NSTreeController.j
 * nib2cib
 *
 * Created by David Richardson on 2026-12-03.
 * Copyright 2026, David Richardson.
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

@import <AppKit/CPTreeController.j>

@import "NSObjectController.j"

/*
    Keys that ibtool writes for a tree controller, as found in a compiled xib on
    2026-12-03 (deployment target 10.10):

    - NSTreeContentChildrenKey, NSTreeContentCountKey, NSTreeContentLeafKey: the
      Children, Count and Leaf key paths, as strings; absent when empty.
    - NSPreservesSelection, NSAvoidsEmptySelection, NSSelectsInsertedObjects,
      NSAlwaysUsesMultipleValuesMarker: present only when YES, so an absent key is NO.
    - NSEditable, NSAutomaticallyPreparesContent, NSObjectClassName and _NSManagedProxy:
      the object controller's settings, read by CPObjectController (NSCoding).

    The content is not prepared here. CPTreeController prepares it when the cib loads.
*/
@implementation CPTreeController (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super NS_initWithCoder:aCoder];

    if (self)
    {
        [self _init];

        _preservesSelection = [aCoder decodeBoolForKey:@"NSPreservesSelection"];
        _avoidsEmptySelection = [aCoder decodeBoolForKey:@"NSAvoidsEmptySelection"];
        _selectsInsertedObjects = [aCoder decodeBoolForKey:@"NSSelectsInsertedObjects"];
        _alwaysUsesMultipleValuesMarker = [aCoder decodeBoolForKey:@"NSAlwaysUsesMultipleValuesMarker"];

        _childrenKeyPath = [aCoder decodeObjectForKey:@"NSTreeContentChildrenKey"] || @"children";
        _countKeyPath = [aCoder decodeObjectForKey:@"NSTreeContentCountKey"];
        _leafKeyPath = [aCoder decodeObjectForKey:@"NSTreeContentLeafKey"];
    }

    return self;
}

@end

@implementation NSTreeController : CPTreeController
{
}

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPTreeController class];
}

@end
