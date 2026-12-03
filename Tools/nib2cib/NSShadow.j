/*
 * NSShadow.j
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

@import <AppKit/CPShadow.j>

/*
    Keys that ibtool writes for an NSShadow, as found in a compiled xib on 2026-12-03
    (deployment target 10.10): NSShadowHoriz and NSShadowVert, the offset in points;
    NSShadowBlurRadius; NSShadowColor, a colour.
*/
@implementation CPShadow (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    return [self _initWithOffset:CGSizeMake([aCoder decodeFloatForKey:@"NSShadowHoriz"], [aCoder decodeFloatForKey:@"NSShadowVert"])
                      blurRadius:[aCoder decodeFloatForKey:@"NSShadowBlurRadius"]
                           color:[aCoder decodeObjectForKey:@"NSShadowColor"]];
}

@end

@implementation NSShadow : CPShadow
{
}

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPShadow class];
}

@end
