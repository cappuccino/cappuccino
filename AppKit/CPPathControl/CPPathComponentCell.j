/*
 *  CPPathComponentCell.j
 *  AppKit
 *
 *  Created by David Richardson on 2026-12-10.
 *  Copyright David Richardson 2026.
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

@import "CPTextFieldCell.j"

@class CPImage
@class CPPathControlItem
@class CPURL

/*!
    @ingroup appkit
    @class CPPathComponentCell

    The cell that draws one component of a path cell's path. Its string
    value is the component's title; it adds the component's image and the
    URL of the path up to it.
*/
/*
    2026-12-10: A path control item is a view onto its component cell, as in
    canonical AppKit (macOS 27.3, by probe): the item's title is the cell's
    string value, so a change to either shows in both. The cell keeps a
    reference to its item, so that the control returns the same item for
    the same cell each time.

    The image is the component's own, kept apart from CPCell's image:
    -[CPCell setImage:] makes a cell an image cell, and a component cell
    stays a text cell that shows its image beside its title.
*/
@implementation CPPathComponentCell : CPTextFieldCell
{
    CPImage             _componentImage;
    CPURL               _URL;
    CPPathControlItem   _pathItem;
}

/*!
    Returns the image shown before the title, or nil.
*/
- (CPImage)image
{
    return _componentImage;
}

- (void)setImage:(CPImage)anImage
{
    _componentImage = anImage;
    [self _updateControlView];
}

/*!
    Returns the URL of the path up to this component, or nil.
*/
- (CPURL)URL
{
    return _URL;
}

- (void)setURL:(CPURL)aURL
{
    _URL = aURL;
}

/*
    Sets the values that each initializer shares.

    2026-12-10: A component shows one line that ends in an ellipsis when it
    is shortened.
*/
- (void)_initCellDefaults
{
    [super _initCellDefaults];

    [self setLineBreakMode:CPLineBreakByTruncatingTail];
    [self setUsesSingleLineMode:YES];
}

/*!
    Draws the component's image at the left of aFrame and its title after
    it, both centred vertically, inset by the theme's "component-inset". A
    title with too little room to show a character is hidden, so that a
    shortened component shows its image only.
*/
- (void)drawInteriorWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    if (!aView)
        return;

    var inset = [self _themeValueForAttribute:@"component-inset" inView:aView] || CGInsetMakeZero(),
        left = CGRectGetMinX(aFrame) + inset.left,
        right = CGRectGetMaxX(aFrame) - inset.right,
        imageName = @"component-image";

    if (_componentImage)
    {
        var imageSize = [self _themeValueForAttribute:@"image-size" inView:aView] || [_componentImage size] || CGSizeMakeZero(),
            spacing = [self _themeValueForAttribute:@"image-title-spacing" inView:aView] || 0.0;

        _CPCellDrawImage(aView, self, imageName, _componentImage, CGRectMake(left, Math.round(CGRectGetMidY(aFrame) - imageSize.height / 2.0), imageSize.width, imageSize.height));

        left += imageSize.width + spacing;
    }
    else
    {
        _CPCellHideElement([aView _cellDrawingElement:imageName forCell:self]);
        _CPCellHideElement([aView _cellDrawingElement:imageName + @"-css" forCell:self]);
    }

    var font = [self font],
        titleWidth = right - left,
        minimumTitleWidth = font ? [font size] : 8.0;

    if (titleWidth < minimumTitleWidth)
    {
        _CPCellHideElement([aView _cellDrawingElement:@"title" forCell:self]);
        return;
    }

    [super drawInteriorWithFrame:CGRectMake(left, CGRectGetMinY(aFrame), titleWidth, CGRectGetHeight(aFrame)) inView:aView];

    /*
        2026-12-10: The title's line is as tall as the component, so that the
        browser centres the text in it. A box one line high, centred by
        arithmetic, put the glyphs above the centre, because the browser
        places text at the top of its box with its own line spacing.
    */
    var title = [aView _cellDrawingElement:@"title" forCell:self];

    if (title)
        title.style.lineHeight = CGRectGetHeight(aFrame) + "px";
}

/*
    Hides everything the cell draws in aView, for a component that is not
    shown.
*/
- (void)_hideInView:(CPView)aView
{
    var names = [@"title", @"background", @"border", @"component-image", @"component-image-css"];

    for (var i = 0; i < names.length; i++)
        _CPCellHideElement([aView _cellDrawingElement:names[i] forCell:self]);
}

/*!
    Returns a copy of the cell. The copy has no item of its own yet.
*/
- (id)copy
{
    var copy = [super copy];

    copy._pathItem = nil;

    return copy;
}

@end

var CPPathComponentCellImageKey = @"CPPathComponentCellImageKey",
    CPPathComponentCellURLKey   = @"CPPathComponentCellURLKey";

@implementation CPPathComponentCell (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _componentImage = [aCoder decodeObjectForKey:CPPathComponentCellImageKey];
        _URL = [aCoder decodeObjectForKey:CPPathComponentCellURLKey];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    if (_componentImage)
        [aCoder encodeObject:_componentImage forKey:CPPathComponentCellImageKey];

    if (_URL)
        [aCoder encodeObject:_URL forKey:CPPathComponentCellURLKey];
}

@end
