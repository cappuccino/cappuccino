/*
 * NSBox.j
 * nib2cib
 *
 * Created by Aparajita Fishman.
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

@import <AppKit/CPBox.j>

@class Nib2Cib

@implementation CPBox (NSCoding)

- (id)NS_initWithCoder:(CPCoder)aCoder
{
    self = [super NS_initWithCoder:aCoder];

    if (self)
    {
        _boxType        = [aCoder decodeIntForKey:@"NSBoxType"];
        _borderType     = [aCoder decodeIntForKey:@"NSBorderType"];
        _transparent    = [aCoder decodeBoolForKey:@"NSTransparent"];

        var borderColor = [aCoder decodeObjectForKey:@"NSBorderColor2"],
            fillColor = [aCoder decodeObjectForKey:@"NSFillColor2"],
            cornerRadius = [aCoder decodeFloatForKey:@"NSCornerRadius2"],
            borderWidth = [aCoder decodeFloatForKey:@"NSBorderWidth2"],
            contentMargin = [aCoder decodeSizeForKey:@"NSOffsets"];

        [self _adjustNib2CibSize];

        /*
            2026-12-18: The fill colour, border colour, corner radius and border width go to a
            custom box only: canonical AppKit makes them valid for NSBoxCustom alone, and CPBox
            refuses them, with a warning, for any other type. Problem: converting an old-style
            box logged four warnings. Cause: the values went to every box that was not primary
            or secondary. The content margins go, as before, to every box but a primary or
            secondary one, whose margins the theme gives.
        */
        if (_boxType === CPBoxCustom)
        {
            if (borderColor)
                [self setBorderColor:borderColor];

            if (fillColor)
                [self setFillColor:fillColor];

            [self setCornerRadius:cornerRadius];
            [self setBorderWidth:borderWidth];
        }

        if (_boxType !== CPBoxPrimary && _boxType !== CPBoxSecondary)
            [self setContentViewMargins:contentMargin];

        _title         = [[aCoder decodeObjectForKey:@"NSTitleCell"] objectValue] || @"";
        _titlePosition = [aCoder decodeObjectForKey:@"NSTitlePosition"];

        if (_titlePosition === undefined)
            _titlePosition = CPAtTop;
    }

    return self;
}

// Override

- (CGRect)_nib2CibAdjustment
{
    if ((_boxType !== CPBoxSeparator) && ((_boxType === CPBoxPrimary) || (_boxType === CPBoxSecondary)))
    {
        // We use a special nib2cib-adjustment-frame for primary/secondary boxes
        var theme = [Nib2Cib defaultTheme],
            frameAdjustment = [theme valueForAttributeWithName:@"nib2cib-adjustment-primary-frame" inState:[self themeState] forClass:[self class]];

        if (frameAdjustment)
            return frameAdjustment;

        if ([self hasThemeAttribute:@"nib2cib-adjustment-primary-frame"])
        {
            frameAdjustment = [self currentValueForThemeAttribute:@"nib2cib-adjustment-primary-frame"];

            if (frameAdjustment)
                return frameAdjustment;
        }

        return CGRectMakeZero();
    }
    else
        return [super _nib2CibAdjustment];
}

@end

@implementation NSBox : CPBox
{
}

- (id)initWithCoder:(CPCoder)aCoder
{
    return [self NS_initWithCoder:aCoder];
}

- (Class)classForKeyedArchiver
{
    return [CPBox class];
}

@end
