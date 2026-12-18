/*
 * CPBox.j
 * AppKit
 *
 * Created by Ross Boucher.
 * Copyright 2009, 280 North, Inc.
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

@import "CPTextField.j"
@import "CPView.j"
@import <Foundation/CPGeometry.j>

// CPBoxType
@typedef CPBoxType
CPBoxPrimary    = 0;
CPBoxSecondary  = 1; // Deprecated
CPBoxSeparator  = 2;
CPBoxOldStyle   = 3; // Deprecated
CPBoxCustom     = 4;

// CPBorderType
@typedef CPBorderType
CPNoBorder      = 0;
CPLineBorder    = 1;
CPBezelBorder   = 2;
CPGrooveBorder  = 3;

// CPTitlePosition
@typedef CPTitlePosition
CPNoTitle     = 0;
CPAboveTop    = 1;
CPAtTop       = 2;
CPBelowTop    = 3;
CPAboveBottom = 4;
CPAtBottom    = 5;
CPBelowBottom = 6;

/*
    The gap between a custom box's title and its border, or between the title and the
    content view.
*/
var CPBoxTitleGap = 3.0;


/*!
    @ingroup appkit
    @class CPBox

    A CPBox is a simple view which can display a border.
*/
@implementation CPBox : CPView
{
    CPBoxType       _boxType;
    CPBorderType    _borderType;    // deprecated
    CPView          _contentView;
    CPView          _boxView;       // needed for CSS theming, will be transparent for non CSS themes
    BOOL            _transparent    @accessors(getter=isTransparent);

    CPString        _title          @accessors(getter=title);
    int             _titlePosition  @accessors(getter=titlePosition);
    CPTextField     _titleView;

    BOOL            _cachedAutoresizesSubviews;

    /*
        The values of a custom box, as canonical AppKit keeps them: properties of the box,
        drawn only while it is custom. Each is nil until set.
    */
    CPColor         _customFillColor;
    CPColor         _customBorderColor;
    CPNumber        _customBorderWidth;
    CPNumber        _customCornerRadius;
}

+ (Class)_binderClassForBinding:(CPString)aBinding
{
    if ([aBinding hasPrefix:CPDisplayPatternTitleBinding])
        return [CPTitleWithPatternBinding class];

    return [super _binderClassForBinding:aBinding];
}

+ (CPString)defaultThemeClass
{
    return @"box";
}

+ (CPDictionary)themeAttributes
{
    return @{
            @"background-color": [CPNull null],
            @"border-color": [CPNull null],
            @"border-width": 1.0,
            @"corner-radius": 3.0,
            @"inner-shadow-offset": CGSizeMakeZero(),
            @"inner-shadow-size": 6.0,
            @"inner-shadow-color": [CPNull null],
            @"content-margin": CGSizeMakeZero(),
            @"title-font": [CPNull null],
            @"title-left-offset": 5.0,
            @"title-top-offset": 0.0,
            @"title-color": [CPNull null],
            @"nib2cib-adjustment-primary-frame": CGRectMake(4, -4, -8, -6),
            @"content-adjustment": CGRectMakeZero(),
            @"min-y-correction-no-title": 0,
            @"min-y-correction-title": 0
        };
}

+ (id)boxEnclosingView:(CPView)aView
{
    var box = [[self alloc] initWithFrame:CGRectMakeZero()],
        enclosingView = [aView superview];

    [box setAutoresizingMask:[aView autoresizingMask]];
    [box setFrameFromContentFrame:[aView frame]];

    [enclosingView replaceSubview:aView with:box];

    [box setContentView:aView];

    return box;
}

- (id)initWithFrame:(CGRect)frameRect
{
    self = [super initWithFrame:frameRect];

    if (self)
    {
        _borderType = CPGrooveBorder; // Was CPBezelBorder but Cocoa default is CPGrooveBorder
        _boxType    = CPBoxPrimary;

        _titlePosition = CPNoTitle;
        _titleView = [CPTextField labelWithTitle:@""];
        [_titleView setFont:[self titleFont]];
        [_titleView setTextColor:[self titleColor]];

        _boxView = [[CPView alloc] initWithFrame:[self bounds]];
        [_boxView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

        _contentView = [[CPView alloc] initWithFrame:[self bounds]];
        [_contentView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

        [self setAutoresizesSubviews:YES];
        [self addSubview:_boxView];
        [_boxView setAutoresizesSubviews:YES];
        [_boxView addSubview:_contentView];

        [self sizeToFit];
    }

    return self;
}

// Configuring Boxes

/*!
    Returns the receiver's border rectangle.

    @return the border rectangle of the box
*/
- (CGRect)borderRect
{
    return [self bounds];
}

/*!
    Returns the receiver's border type. Possible values are:

    <pre>
    CPNoBorder
    CPLineBorder
    CPBezelBorder
    CPGrooveBorder
    </pre>

    @return the border type of the box
*/
- (CPBorderType)borderType
{
    CPLog.warn("CPBox borderType is deprecated.");

    return _borderType;
}


/*!
    Sets the receiver's border type. Valid values are:

    <pre>
    CPNoBorder
    CPLineBorder
    CPBezelBorder
    CPGrooveBorder
    </pre>

    @param borderType the border type to use
*/
- (void)setBorderType:(CPBorderType)aBorderType
{
    if (_borderType === aBorderType)
        return;

    _borderType = aBorderType;

    [self refreshDisplay];
}

/*!
    Returns the receiver's box type. Possible values are:

    <pre>
    CPBoxPrimary
    CPBoxSecondary
    CPBoxSeparator
    CPBoxOldStyle
    CPBoxCustom
    </pre>

    (In the current implementation, all values act the same except CPBoxSeparator.)

    @return the box type of the box.
*/
- (CPBoxType)boxType
{
    return _boxType;
}

/*!
    Sets the receiver's box type. Valid values are:

    <pre>
    CPBoxPrimary
    CPBoxSecondary
    CPBoxSeparator
    CPBoxOldStyle
    CPBoxCustom
    </pre>

    (In the current implementation, all values act the same except CPBoxSeparator.)

    @param aBoxType the box type of the box.
*/
- (void)setBoxType:(CPBoxType)aBoxType
{
    if ((aBoxType == CPBoxSecondary) || (aBoxType == CPBoxOldStyle))
        CPLog.warn("CPBox setBoxType: CPBoxSecondary and CPBoxOldStyle are deprecated.");

    if (_boxType === aBoxType)
        return;

    _boxType = aBoxType;

    /*
        2026-12-17: A change of type both lays out and draws the box. Problem: a box turned
        from custom to primary kept the custom box's drawing in its canvas, and one turned
        from primary to custom kept the primary box's background view over its drawing.
        Cause: only the new type's way of showing itself was refreshed, layout for a primary
        box and drawing for a custom one, so the old type's remained.

        The border width can change with the type, the custom box's own or the theme's, so the
        title and the content view are placed again.
    */
    [self _manageTitlePositioning];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)setTransparent:(BOOL)shouldBeTransparent
{
    if (_transparent == shouldBeTransparent)
        return;

    _transparent = shouldBeTransparent;

    [self _manageTitlePositioning];
}

// MARK: -
// MARK: Style properties which override theme values
/*!
    The borderColor, borderWidth, cornerRadius and fillColor properties for the receiver
    are only supported for boxes with boxType === CPBoxCustom, as in canonical AppKit, where
    they are valid only for NSBoxCustom. Boxes with the Primary boxType have fixed values which
    are defined by the system theme. Boxes with boxType === CPBoxSeparator (horizontal and
    vertical lines) have never allowed changing these values; no warnings are generated for
    them.

    Apple supports border types of Groove and Bezel for boxes of type CPBoxCustom,
    CPBoxSecondary and CPBoxOldStyle, but they are deprecated as of macOS 10.15. Cappuccino
    draws a custom box with either of them as it draws one with a line border.
*/
/*
    2026-12-17: A custom box takes these values whatever its border type. Problem: a custom
    box whose border was not a line, such as one made in code, which has the groove border by
    default, ignored its fill colour, border colour, border width and corner radius with a
    warning. Cause: the setters also required a line border, which canonical AppKit does not;
    the box draws these values for every border type.
*/
/*
    2026-12-17: The values of a custom box are properties of the box, given back by the
    getters and drawn only while the box is custom; a box of another type takes its values
    from the theme. Problem: a custom box turned primary drew the custom box's fill. Cause:
    the setters stored the values as overrides of the box's own theme attributes, which the
    drawing of every type reads. A box from an older cib, whose values were stored that way,
    still gives them while it is custom: each getter falls back to the box's own theme value.
*/

// See discussion above.
// MARK: borderColor
- (CPColor)borderColor
{
    if (_boxType === CPBoxCustom && _customBorderColor)
        return _customBorderColor;

    return [self currentValueForThemeAttribute:@"border-color"];
}

- (void)setBorderColor:(CPColor)color
{
    if (_boxType === CPBoxSeparator)
    {
        return;
    }
    
    if (_boxType !== CPBoxCustom)
    {
        CPLog.warn("CPBox setBorderColor: the box must be of type CPBoxCustom in order to use setBorderColor. Property is ignored.");
        return;
    }

    if ([color isEqual:[self borderColor]])
        return;

    _customBorderColor = color;

    [self refreshDisplay];
}

// See discussion above.
// MARK: borderWidth
- (float)borderWidth
{
    if (_boxType === CPBoxCustom && _customBorderWidth != nil)
        return _customBorderWidth;

    return [self valueForThemeAttribute:@"border-width"];
}

- (void)setBorderWidth:(float)width
{
    if (_boxType === CPBoxSeparator)
    {
        return;
    }
    
    if (_boxType !== CPBoxCustom)
    {
        CPLog.warn("CPBox setBorderWidth: the box must be of type CPBoxCustom in order to use setBorderWidth. Property is ignored.");
        return;
    }

    if (width === [self borderWidth])
        return;

    _customBorderWidth = width;

    /*
        The content view, and a title inside the border, stand inside it, so a new width moves
        them. A box being read by nib2cib has no title view yet; it is placed when made.
    */
    if (_titleView)
        [self _manageTitlePositioning];
    else
        [self refreshDisplay];
}

// See discussion above.
// MARK: cornerRadius
- (float)cornerRadius
{
    if (_boxType === CPBoxCustom && _customCornerRadius != nil)
        return _customCornerRadius;

    return [self valueForThemeAttribute:@"corner-radius"];
}

- (void)setCornerRadius:(float)radius
{
    if (_boxType === CPBoxSeparator)
    {
        return;
    }
    
    if (_boxType !== CPBoxCustom)
    {
        CPLog.warn("CPBox setCornerRadius: the box must be of type CPBoxCustom in order to use setCornerRadius. Property is ignored.");
        return;
    }

    if (radius === [self cornerRadius])
        return;

    _customCornerRadius = radius;

    [self refreshDisplay];
}

// See discussion above.
// MARK: fillColor
- (CPColor)fillColor
{
    /*
        A custom box has no fill unless one was set, as in AppKit, where fillColor is clear by
        default for NSBoxCustom. A custom box without a fill took the theme's fill for primary
        boxes. Aristo3 gives that fill as a CSS colour, which the canvas of a custom box cannot
        paint, so the box filled black. 2026-11-25
    */
    if (_boxType === CPBoxCustom)
    {
        if (_customFillColor)
            return _customFillColor;

        if (![self _hasOwnValueForThemeAttribute:@"background-color"])
            return [CPColor clearColor];
    }

    return [self valueForThemeAttribute:@"background-color"];
}

- (void)setFillColor:(CPColor)color
{
    if (_boxType === CPBoxSeparator)
    {
        return;
    }
    
    if (_boxType !== CPBoxCustom)
    {
        CPLog.warn("CPBox setFillColor: the box must be of type CPBoxCustom in order to use setFillColor. Property is ignored.");
        return;
    }

    if ([color isEqual:[self fillColor]])
        return;

    _customFillColor = color;

    [self refreshDisplay];
}

- (CPView)contentView
{
    return _contentView;
}

- (void)setContentView:(CPView)aView
{
    if (aView === _contentView)
        return;

    [aView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

    //  A nil contentView is allowed (tested in Cocoa 2013-02-22).
    if (!aView)
        [_contentView removeFromSuperview];
    else if (_contentView)
        [_boxView replaceSubview:_contentView with:aView];
    else
        [_boxView addSubview:aView];

    _contentView = aView;

    [self sizeToFit];
    [self refreshDisplay];
}

- (CGSize)contentViewMargins
{
    return [self valueForThemeAttribute:@"content-margin"];
}

- (void)setContentViewMargins:(CGSize)size
{
     if (size.width < 0 || size.height < 0)
         [CPException raise:CPGenericException reason:@"Margins must be positive"];

    [self setValue:CGSizeMakeCopy(size) forThemeAttribute:@"content-margin"];
}

- (void)setFrameFromContentFrame:(CGRect)aRect
{
    var offset = [self _titleHeightOffset],
        borderInset = [self _contentBorderInset],
        borderShrink = [self _contentBorderShrink],
        contentMargin = [self valueForThemeAttribute:@"content-margin"],
        contentAdjustment = [self valueForThemeAttribute:@"content-adjustment"],
        minYCorrection = [self valueForThemeAttribute:(_titlePosition === CPNoTitle ? @"min-y-correction-no-title" : @"min-y-correction-title")];

    [self setFrame:CGRectMake(aRect.origin.x - contentAdjustment.origin.x - contentMargin.width  - borderInset,
                              aRect.origin.y - contentAdjustment.origin.y - contentMargin.height - borderInset - minYCorrection,
                              aRect.size.width  + 2 * contentMargin.width  - contentAdjustment.size.width + borderShrink,
                              aRect.size.height + 2 * contentMargin.height - contentAdjustment.size.height + borderShrink)];
}

- (void)setTitle:(CPString)aTitle
{
    if (aTitle == _title)
        return;

    _title = aTitle;

    [self _manageTitlePositioning];
}

- (void)setTitlePosition:(int)aTitlePotisition
{
    if (aTitlePotisition == _titlePosition)
        return;

    _titlePosition = aTitlePotisition;

    [self _manageTitlePositioning];
}

- (CPFont)titleFont
{
    if ([self hasThemeAttribute:@"title-font"])
        return [self valueForThemeAttribute:@"title-font"];
    else
        return [_titleView font];
}

- (void)setTitleFont:(CPFont)aFont
{
    if ([aFont isEqual:[self titleFont]])
        return;

    if ([self hasThemeAttribute:@"title-font"])
        [self setValue:aFont forThemeAttribute:@"title-font"];

    [_titleView setFont:aFont];
}

- (CPColor)titleColor
{
    if ([self hasThemeAttribute:@"title-color"])
        return [self valueForThemeAttribute:@"title-color"];
    else
        return [_titleView textColor];
}

- (void)setTitleColor:(CPColor)aColor
{
    if ([aColor isEqual:[self titleColor]])
        return;

    if ([self hasThemeAttribute:@"title-color"])
        [self setValue:aColor forThemeAttribute:@"title-color"];

    [_titleView setTextColor:aColor];
}

/*!
    Return the text field used to display the receiver's title.

    This is the Cappuccino equivalent to the `titleCell` method.
*/
- (CPTextField)titleView
{
    return _titleView;
}

/*!
    Return the rectangle in which the receiver’s title is drawn.
 */
- (CGRect)titleRect
{
    return [_titleView frame];
}

- (void)_manageTitlePositioning
{
    /*
        2026-12-18: A separator has no title, as in canonical AppKit. Problem: a box turned
        into a separator kept showing its title. Cause: only a separator read from a cib had
        its title position cleared.
    */
    if ((_titlePosition == CPNoTitle) || _transparent || _boxType === CPBoxSeparator)
    {
        [_titleView removeFromSuperview];

        if (_boxType !== CPBoxSeparator)
            [self sizeToFit];

        [self refreshDisplay];
        return;
    }

    [_titleView setStringValue:_title];
    [_titleView sizeToFit];

    var isAtBottom = _titlePosition === CPAboveBottom || _titlePosition === CPAtBottom || _titlePosition === CPBelowBottom;

    [_titleView setFrameOrigin:CGPointMake([self _titleOriginX], [self _titleOriginY])];
    [_titleView setAutoresizingMask:isAtBottom ? CPViewMinYMargin : CPViewNotSizable];

    if (!_transparent)
        [self addSubview:_titleView];

    [self sizeToFit];
    [self refreshDisplay];
}

- (void)sizeToFit
{
    var offset = [self _titleHeightOffset],
        size = [self frameSize];

    [_boxView setFrame:CGRectMake(0, offset[1], size.width, size.height - offset[0])];

    if (!_contentView)
        return;

    var boxSize = [_boxView frameSize],
        contentMargin = [self valueForThemeAttribute:@"content-margin"],
        contentAdjustment = [self valueForThemeAttribute:@"content-adjustment"],
        minYCorrection = [self valueForThemeAttribute:(_titlePosition === CPNoTitle ? @"min-y-correction-no-title" : @"min-y-correction-title")],
        contentTopInset = offset[2],
        contentBottomInset = offset[3],
        borderInset = [self _contentBorderInset],
        borderShrink = [self _contentBorderShrink];

    [_contentView setFrame:CGRectMake(contentAdjustment.origin.x + contentMargin.width  + borderInset,
                                      contentAdjustment.origin.y + contentMargin.height + borderInset + minYCorrection + contentTopInset,
                                      boxSize.width  - 2 * contentMargin.width  + contentAdjustment.size.width - borderShrink,
                                      boxSize.height - 2 * contentMargin.height + contentAdjustment.size.height - contentTopInset - contentBottomInset - borderShrink)];
}

/*
    Returns how far the border moves the content view in from each edge of the box view, and
    how much narrower and shorter it makes it.

    2026-12-17: A custom box's content view stands inside its border, as in canonical AppKit,
    where the content view is inset by the border width and the content view margins. Problem:
    a custom box with a wide border drew the border over its content view. Cause: the border
    width was subtracted from the inset, so a wider border moved the content view out, towards
    the border, not in, away from it. The theme draws the other types of box, and its content
    margins were set with the border width subtracted; for them the inset is unchanged.
*/
- (float)_contentBorderInset
{
    return _boxType === CPBoxCustom ? [self borderWidth] : -[self borderWidth];
}

- (float)_contentBorderShrink
{
    return _boxType === CPBoxCustom ? 2.0 * [self borderWidth] : 0.0;
}

/*
    2026-12-18: Each title position places the title against the border as canonical AppKit's
    NSTitlePosition names it, and takes the room it needs. Above the top, the title stands
    over the border, clear of it; at the top, it is centred on the top border line; below
    the top, it stands inside the border, above the content view. The positions at the
    bottom mirror these. Problem: a custom box drew its title at the top exactly as above the
    top, and at the bottom exactly as below the bottom, and a title above the top, below the
    top, above the bottom or below the bottom overlapped the border or the content view.
    Cause: every position at the top took the same origin, every position at the bottom took
    the same origin, and only the positions at the top and at the bottom took room.

    A box of another type is drawn by the theme, which draws its title above the box at the
    top and below it at the bottom, as modern macOS does for a primary box; those keep the
    theme's title offset. A custom box's border stops short of a title on the border line,
    by clipping the stroke round the title, until borders are drawn in SVG.
*/
- (BOOL)_placesTitleAgainstItsOwnBorder
{
    return _boxType === CPBoxCustom;
}

/*
    Returns how far a title on the border line moves the border: half the title's height,
    less half the border's width, so that the line runs through the title's middle.
*/
- (float)_titleBorderLineOffset
{
    return MAX(ROUND(([_titleView frameSize].height - [self borderWidth]) / 2.0), 0.0);
}

- (float)_titleOriginX
{
    var leftOffset = [self valueForThemeAttribute:@"title-left-offset"];

    return [self _placesTitleAgainstItsOwnBorder] ? [self borderWidth] + leftOffset : leftOffset;
}

- (float)_titleOriginY
{
    var titleHeight = [_titleView frameSize].height,
        boxHeight = [self frameSize].height,
        borderWidth = [self borderWidth];

    if ([self _placesTitleAgainstItsOwnBorder])
    {
        switch (_titlePosition)
        {
            case CPAboveTop:
            case CPAtTop:
                return 0.0;

            case CPBelowTop:
                return borderWidth + CPBoxTitleGap;

            case CPAboveBottom:
                return boxHeight - titleHeight - borderWidth - CPBoxTitleGap;

            default:
                return boxHeight - titleHeight;
        }
    }

    /*
        The theme's title offset places a title above the box; Aristo3's pulls it up, snug
        against the box. It does not apply at the bottom, where it pushed the title out of the
        box's frame and clipped it, nor inside the box, where it put the title against the
        edge: there a title takes the gap, as in a custom box.
    */
    switch (_titlePosition)
    {
        case CPAboveTop:
        case CPAtTop:
            return [self valueForThemeAttribute:@"title-top-offset"];

        case CPBelowTop:
            return borderWidth + CPBoxTitleGap;

        case CPAboveBottom:
            return boxHeight - titleHeight - borderWidth - CPBoxTitleGap;

        default:
            return boxHeight - titleHeight;
    }
}

/*
    Returns the room the title takes: how much shorter the box view is, how far down it
    starts, and how far the content view stands in from the box view's top and bottom.
*/
- (CPArray)_titleHeightOffset
{
    var titleHeight = [_titleView frameSize].height;

    if (_titlePosition === CPNoTitle || _boxType === CPBoxSeparator)
        return [0.0, 0.0, 0.0, 0.0];

    if ([self _placesTitleAgainstItsOwnBorder])
    {
        var outside = titleHeight + CPBoxTitleGap,
            lineOffset = [self _titleBorderLineOffset],
            /* The content view clears a title on the line by the gap, from the border's inner edge */
            pastLine = MAX(titleHeight - lineOffset + CPBoxTitleGap - [self borderWidth], 0.0);

        switch (_titlePosition)
        {
            case CPAboveTop:
                return [outside, outside, 0.0, 0.0];

            case CPAtTop:
                return [lineOffset, lineOffset, pastLine, 0.0];

            case CPBelowTop:
                return [0.0, 0.0, outside, 0.0];

            case CPAboveBottom:
                return [0.0, 0.0, 0.0, outside];

            case CPAtBottom:
                return [lineOffset, 0.0, 0.0, pastLine];

            case CPBelowBottom:
                return [outside, 0.0, 0.0, 0.0];
        }
    }

    var above = titleHeight + [self valueForThemeAttribute:@"title-top-offset"],
        inside = titleHeight + CPBoxTitleGap;

    switch (_titlePosition)
    {
        case CPAboveTop:
        case CPAtTop:
            return [above, above, 0.0, 0.0];

        case CPBelowTop:
            return [0.0, 0.0, inside, 0.0];

        case CPAboveBottom:
            return [0.0, 0.0, 0.0, inside];

        default:
            return [titleHeight, 0.0, 0.0, 0.0];
    }
}

- (void)setValue:(id)aValue forKey:(CPString)aKey
{
    if (aKey === CPDisplayPatternTitleBinding)
        [self setTitle:aValue || @""];
    else
        [super setValue:aValue forKey:aKey];
}

- (void)drawRect:(CGRect)rect
{
    if ([self isCSSBased] && (_boxType !== CPBoxCustom))
        return;

    var bounds = [self bounds];

    if (_boxType === CPBoxSeparator)
    {
        // NSBox does not include a horizontal flag for the separator type. We have to determine
        // the type of separator to draw by the width and height of the frame.
        if (CGRectGetWidth(bounds) === 5.0)
            return [self _drawVerticalSeparatorInRect:bounds];
        else if (CGRectGetHeight(bounds) === 5.0)
            return [self _drawHorizontalSeparatorInRect:bounds];
    }

    if (_transparent)
        return;

    /* The border goes round the box view, which leaves room for a title outside the border */
    var offset = [self _titleHeightOffset];

    bounds.origin.y += offset[1];
    bounds.size.height -= offset[0];

    // Primary or secondary type boxes always draw the same way, unless they are CPNoBorder.
    if ((_boxType === CPBoxPrimary || _boxType === CPBoxSecondary) && _borderType !== CPNoBorder)
    {
        [self _drawPrimaryBorderInRect:bounds];
        return;
    }

    switch (_borderType)
    {
        case CPBezelBorder:
        case CPGrooveBorder:
        case CPLineBorder:
            [self _drawLineBorderInRect:bounds];
            break;

        case CPNoBorder:
            [self _drawNoBorderInRect:bounds];
            break;
    }
}

- (void)_drawHorizontalSeparatorInRect:(CGRect)aRect
{
    var context = [[CPGraphicsContext currentContext] graphicsPort];

    CGContextSetStrokeColor(context, [self borderColor]);
    CGContextSetLineWidth(context, 1.0);

    CGContextMoveToPoint(context, CGRectGetMinX(aRect), CGRectGetMidY(aRect));
    CGContextAddLineToPoint(context, CGRectGetWidth(aRect), CGRectGetMidY(aRect));
    CGContextStrokePath(context);
}

- (void)_drawVerticalSeparatorInRect:(CGRect)aRect
{
    var context = [[CPGraphicsContext currentContext] graphicsPort];

    CGContextSetStrokeColor(context, [self borderColor]);
    CGContextSetLineWidth(context, 1.0);

    CGContextMoveToPoint(context, CGRectGetMidX(aRect), CGRectGetMinY(aRect));
    CGContextAddLineToPoint(context, CGRectGetMidX(aRect), CGRectGetHeight(aRect));
    CGContextStrokePath(context);
}

- (void)_drawLineBorderInRect:(CGRect)aRect
{
    /*
        2026-12-18: The corner radius is the radius of the border's outer edge, as in canonical
        AppKit; the inner edge is concentric with it, its radius the outer less the border
        width, square once the border is as wide as the radius. The border is stroked along its
        middle, half its width in, so the path takes the radius less half the width. Problem:
        the outer corners were rounder than the radius, by half the border width. Cause: the
        path along the middle of the border took the whole radius.
    */
    var context = [[CPGraphicsContext currentContext] graphicsPort],
        borderWidth = [self borderWidth],
        cornerRadius = MAX([self cornerRadius] - borderWidth / 2.0, 0.0);

    aRect = CGRectInset(aRect, borderWidth / 2.0, borderWidth / 2.0);

    CGContextSetFillColor(context, [self fillColor]);
    CGContextSetStrokeColor(context, [self borderColor]);

    CGContextSetLineWidth(context, borderWidth);
    CGContextFillRoundedRectangleInRect(context, aRect, cornerRadius, YES, YES, YES, YES);

    /*
        A title on the border line interrupts the border: the stroke is clipped to the four
        rectangles round the title and its gap, so the line stops short of the title on either
        side. The fill is not clipped.
    */
    var gapRects = [self _titleBorderGapRects];

    if (gapRects)
    {
        CGContextSaveGState(context);
        CGContextClipToRects(context, gapRects, gapRects.length);
    }

    CGContextStrokeRoundedRectangleInRect(context, aRect, cornerRadius, YES, YES, YES, YES);

    if (gapRects)
        CGContextRestoreGState(context);
}

/*
    Returns the four rectangles round a title on the border line, with the title gap either
    side of it, that together cover the box but for the title; nil when the title is not on
    the border line.
*/
- (CPArray)_titleBorderGapRects
{
    if (![self _placesTitleAgainstItsOwnBorder] || (_titlePosition !== CPAtTop && _titlePosition !== CPAtBottom) || ![_titleView superview])
        return nil;

    var bounds = [self bounds],
        width = CGRectGetWidth(bounds),
        height = CGRectGetHeight(bounds),
        gap = CGRectInset([_titleView frame], -CPBoxTitleGap, 0.0),
        minX = MAX(CGRectGetMinX(gap), 0.0),
        maxX = MIN(CGRectGetMaxX(gap), width),
        minY = MAX(CGRectGetMinY(gap), 0.0),
        maxY = MIN(CGRectGetMaxY(gap), height);

    return [
        CGRectMake(0.0, 0.0, minX, height),
        CGRectMake(maxX, 0.0, width - maxX, height),
        CGRectMake(minX, 0.0, maxX - minX, minY),
        CGRectMake(minX, maxY, maxX - minX, height - maxY)
    ];
}

- (void)_drawBezelBorderInRect:(CGRect)aRect
{
    var context = [[CPGraphicsContext currentContext] graphicsPort],
        cornerRadius = [self cornerRadius],
        borderWidth = [self borderWidth],
        shadowOffset = [self valueForThemeAttribute:@"inner-shadow-offset"],
        shadowSize = [self valueForThemeAttribute:@"inner-shadow-size"],
        shadowColor = [self valueForThemeAttribute:@"inner-shadow-color"];

    var baseRect = aRect;
    aRect = CGRectInset(aRect, borderWidth / 2.0, borderWidth / 2.0);

    CGContextSaveGState(context);

    CGContextSetStrokeColor(context, [self borderColor]);
    CGContextSetLineWidth(context, borderWidth);
    CGContextSetFillColor(context, [self fillColor]);
    CGContextFillRoundedRectangleInRect(context, aRect, cornerRadius, YES, YES, YES, YES);
    CGContextStrokeRoundedRectangleInRect(context, aRect, cornerRadius, YES, YES, YES, YES);

    CGContextRestoreGState(context);
}

- (void)_drawPrimaryBorderInRect:(CGRect)aRect
{
    // Draw the "primary" style CPBox.

    var context = [[CPGraphicsContext currentContext] graphicsPort],
        cornerRadius = [self cornerRadius],
        borderWidth = [self borderWidth],
        shadowOffset = [self valueForThemeAttribute:@"inner-shadow-offset"],
        shadowSize = [self valueForThemeAttribute:@"inner-shadow-size"],
        shadowColor = [self valueForThemeAttribute:@"inner-shadow-color"],
        baseRect = aRect;

    aRect = CGRectInset(aRect, borderWidth / 2.0, borderWidth / 2.0);

    CGContextSaveGState(context);

    CGContextSetStrokeColor(context, [self borderColor]);
    CGContextSetLineWidth(context, borderWidth);
    CGContextSetFillColor(context, [self fillColor]);
    CGContextFillRoundedRectangleInRect(context, aRect, cornerRadius, YES, YES, YES, YES);

    CGContextBeginPath(context);
    // Note we can't use the 0.5 inset rectangle when setting up clipping. The clipping has to be
    // on integer coordinates for this to look right in Chrome.
    CGContextAddPath(context, CGPathWithRoundedRectangleInRect(baseRect, cornerRadius, cornerRadius, YES, YES, YES, YES));
    CGContextClip(context);
    CGContextSetShadowWithColor(context, shadowOffset, shadowSize, shadowColor);
    CGContextStrokeRoundedRectangleInRect(context, aRect, cornerRadius, YES, YES, YES, YES);

    CGContextRestoreGState(context);
}

- (void)_drawNoBorderInRect:(CGRect)aRect
{
    var context = [[CPGraphicsContext currentContext] graphicsPort];

    CGContextSetFillColor(context, [self fillColor]);
    CGContextFillRect(context, aRect);
}

@end

// MARK: -

@implementation CPBox (CSSTheming)

- (void)layoutSubviews
{
    if (![self isCSSBased])
        return;

    /* A custom box draws itself; the background of a box view left from another type would cover it */
    if (_boxType === CPBoxCustom)
    {
        [_boxView setBackgroundColor:nil];
        return;
    }

    var bounds = [self bounds];

    if (_boxType === CPBoxSeparator)
    {
        if (bounds.size.width === 5.0)
        {
            // Vertical separator
            [_boxView setFrame:CGRectMake(2,0,1,bounds.size.height)];
        }
        else
        {
            // Horizontal separator
            [_boxView setFrame:CGRectMake(0,2,bounds.size.width,1)];
        }

        [_boxView setBackgroundColor:[self currentValueForThemeAttribute:@"border-color"]];

        return;
    }

    // All types of boxes (beside custom which is not covered here) always draw the same way, unless they are CPNoBorder.
    if ((_borderType !== CPNoBorder) && !_transparent)
    {
        [_boxView setBackgroundColor:[self valueForThemeAttribute:@"background-color"]];
        return;
    }

    // No border or transparent
    [_boxView setBackgroundColor:nil];
}

- (BOOL)isCSSBased
{
    return [[self theme] isCSSBased];
}

- (void)refreshDisplay
{
    if ([self isCSSBased] && (_boxType !== CPBoxCustom))
        [self setNeedsLayout:YES];
    else
        [self setNeedsDisplay:YES];
}

- (void)setAutoresizesSubviews:(BOOL)flag
{
    // CPBox should always resize its subviews, like in Cocoa, whatever is the corresponding flag set.
    // We have to keep the flag value as we could have to return it in -autoresizesSubview method.
    _cachedAutoresizesSubviews = !!flag;
    [super setAutoresizesSubviews:YES];
}

- (BOOL)autoresizesSubview
{
    return _cachedAutoresizesSubviews;
}

@end

// MARK: -

var CPBoxTypeKey          = @"CPBoxTypeKey",
    CPBoxBorderTypeKey    = @"CPBoxBorderTypeKey",
    CPBoxTitleKey         = @"CPBoxTitleKey",
    CPBoxTitlePositionKey = @"CPBoxTitlePositionKey",
    CPBoxTitleViewKey     = @"CPBoxTitleViewKey",
    CPBoxContentViewKey   = @"CPBoxContentViewKey",
    CPBoxBoxViewKey       = @"CPBoxBoxViewKey",
    CPBoxCustomFillColorKey    = @"CPBoxCustomFillColorKey",
    CPBoxCustomBorderColorKey  = @"CPBoxCustomBorderColorKey",
    CPBoxCustomBorderWidthKey  = @"CPBoxCustomBorderWidthKey",
    CPBoxCustomCornerRadiusKey = @"CPBoxCustomCornerRadiusKey";

@implementation CPBox (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _boxType       = [aCoder decodeIntForKey:CPBoxTypeKey];
        _borderType    = [aCoder decodeIntForKey:CPBoxBorderTypeKey];

        _title         = [aCoder decodeObjectForKey:CPBoxTitleKey];
        _titlePosition = [aCoder decodeIntForKey:CPBoxTitlePositionKey];

        /*
            The values of a custom box. A box from an older cib has none of these keys: its
            values are among its own theme values, which the getters fall back to.
        */
        _customFillColor    = [aCoder decodeObjectForKey:CPBoxCustomFillColorKey];
        _customBorderColor  = [aCoder decodeObjectForKey:CPBoxCustomBorderColorKey];
        _customBorderWidth  = [aCoder decodeObjectForKey:CPBoxCustomBorderWidthKey];
        _customCornerRadius = [aCoder decodeObjectForKey:CPBoxCustomCornerRadiusKey];

        // Important : see comment on encodeWithCoder below

        _boxView = [aCoder decodeObjectForKey:CPBoxBoxViewKey];

        if (!_boxView)
        {
            // We're coming from nib2cib.

            _boxView     = [[CPView alloc] initWithFrame:[self bounds]];
            _titleView   = [CPTextField labelWithTitle:_title];
        }
        else
        {
            // We're coming from elsewhere

            _titleView   = [aCoder decodeObjectForKey:CPBoxTitleViewKey];

            // The archiver encodes these views after encodeWithCoder: returns, when they
            // are subviews again. They are added back below.
            _boxView._superview = nil;
            _titleView._superview = nil;
        }

        _contentView = [aCoder decodeObjectForKey:CPBoxContentViewKey];

        // FIXME: super-mega-hyper-trick : _contentView has a superview which is not normal !
        // FIXME: (see encodeWithCoder to understand why this is not possible)
        // FIXME: we fix this by hand. This is horrible so please find a structural solution !

        var contentViewNeedsBoxView = _contentView && [_contentView superview] !== _boxView;

        if (contentViewNeedsBoxView)
            _contentView._superview = nil;

        [_contentView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
        [_boxView     setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
        [_boxView     setAutoresizesSubviews:YES];
        [self         setAutoresizesSubviews:YES];

        if (contentViewNeedsBoxView)
            [_boxView setSubviews:@[_contentView]];

        [self addSubview:_boxView];
        [self addSubview:_titleView];

        if (_boxType === CPBoxSeparator)
            _titlePosition = CPNoTitle;

        [_titleView setFont:[self titleFont]];
        [_titleView setTextColor:[self titleColor]];

        [self _manageTitlePositioning];

        [self refreshDisplay];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    // We have to distinguish between 2 cases :
    // - we come from nib2cib
    // - we come from elsewhere
    //
    // When coming from nib2cib, we have no _boxView, _contentView, _titleView.
    // We fix _contentView to be the first (and only) subview.
    // They will have to be added on decoding.
    //
    // When coming from elsewhere, we remove _boxView (and thus _contentView) and _titleView
    // from the view hierarchy as we'll already encode them via variables.
    // They will be putted back during decoding. This way, we reduce the space and speed needed for coding.

    var subviews = [self subviews];

    if (!_boxView)
    {
        // We're coming from nib2cib.

        _contentView = subviews[0];

        [_contentView removeFromSuperview];
    }
    else
    {
        // We're coming from elsewhere.

        [_boxView   removeFromSuperview];
        [_titleView removeFromSuperview];
    }

    [super encodeWithCoder:aCoder];

    [self setSubviews:subviews];

    [aCoder encodeInt:_boxType forKey:CPBoxTypeKey];
    [aCoder encodeInt:_borderType forKey:CPBoxBorderTypeKey];
    [aCoder encodeObject:_title forKey:CPBoxTitleKey];
    [aCoder encodeInt:_titlePosition forKey:CPBoxTitlePositionKey];
    [aCoder encodeObject:_contentView forKey:CPBoxContentViewKey];
    [aCoder encodeObject:_titleView forKey:CPBoxTitleViewKey];
    [aCoder encodeObject:_boxView forKey:CPBoxBoxViewKey];

    /* The values of a custom box, those that were set */
    if (_customFillColor)
        [aCoder encodeObject:_customFillColor forKey:CPBoxCustomFillColorKey];

    if (_customBorderColor)
        [aCoder encodeObject:_customBorderColor forKey:CPBoxCustomBorderColorKey];

    if (_customBorderWidth != nil)
        [aCoder encodeObject:_customBorderWidth forKey:CPBoxCustomBorderWidthKey];

    if (_customCornerRadius != nil)
        [aCoder encodeObject:_customCornerRadius forKey:CPBoxCustomCornerRadiusKey];
}

@end
