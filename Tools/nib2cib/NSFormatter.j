/*
 * NSFont.j
 * nib2cib
 *
 * Created by Klaas Pieter Annema.
 * Copyright 2010 Cappuccino Foundation.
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

@import <Foundation/CPFormatter.j>

@implementation CPFormatter (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    return [self init];
}

@end

@implementation NSFormatter : CPFormatter

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPFormatter class];
}

@end

/*
    Xcode uses a proxy class called IBCustomFormatter when a "Custom Formatter"
    is placed in a xib. During nib2cib, an IBCustomFormatter instance is created
    and stringForObjectValue is eventually called, which means we have to define
    it here at least so that the conversion will work.

    At runtime, the actual formatter class is used, not IBCustomFormatter.
*/
@implementation IBCustomFormatter : NSFormatter

- (CPString)stringForObjectValue:(id)anObject
{
    return nil;
}

/*
    2026-12-17: The stand-in reads a string as itself. Problem: converting a
    text field with a custom formatter failed. Cause: a text field gives its
    formatter to its cell, and the cell reads its current text with the new
    formatter, which raised in CPFormatter's abstract method. The formatter
    that the application uses at run time is unaffected.
*/
- (BOOL)getObjectValue:(idRef)anObject forString:(CPString)aString errorDescription:(CPStringRef)anError
{
    @deref(anObject) = aString;

    return YES;
}

@end
