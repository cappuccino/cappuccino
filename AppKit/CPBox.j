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

var CPBoxSVGNamespace = "http://www.w3.org/2000/svg";

/*
    The smoothing of a custom box's continuous corners, from 0, a circular arc, to 1. 0.6
    matches the corners macOS draws.
*/
var CPBoxCornerSmoothing = 0.6;

/*
    Returns the geometry of a continuous corner of aRadius and aSmoothing within aBudget, the
    most a corner may take along each edge (half the rectangle's shorter side): the radius
    and smoothing after limiting, the distance p from the corner where the curve starts along
    each edge, and the lengths of its parts.

    2026-12-18: A circular arc meets a straight edge with an abrupt change of curvature, which
    the eye reads as the corner starting too suddenly. A continuous corner, as canonical
    AppKit draws with CALayer's continuous corner curve, eases the curvature in: the curve
    starts earlier, (1 + smoothing) times the radius from the corner, with a cubic Bezier
    leading into a shorter circular arc and another leading out of it. The construction is
    the published one for corner smoothing (Figma's), in which the arc spans 90 degrees times
    (1 - smoothing), and a smoothing of 0 gives the plain circular arc.
*/
function _CPBoxContinuousCorner(aRadius, aSmoothing, aBudget)
{
    var radius = MIN(aRadius, aBudget),
        smoothing = aSmoothing;

    /* A corner that would run past the budget loses smoothing first, then radius */
    if ((1.0 + smoothing) * radius > aBudget)
        smoothing = MAX(0.0, MIN(smoothing, aBudget / radius - 1.0));

    var p = MIN((1.0 + smoothing) * radius, aBudget),
        arcMeasure = 90.0 * (1.0 - smoothing),
        arcSectionLength = SIN((arcMeasure / 2.0) * PI / 180.0) * radius * SQRT2,
        angleAlpha = (90.0 - arcMeasure) / 2.0,
        p3ToP4Distance = radius * TAN((angleAlpha / 2.0) * PI / 180.0),
        angleBeta = 45.0 * smoothing,
        c = p3ToP4Distance * COS(angleBeta * PI / 180.0),
        d = c * TAN(angleBeta * PI / 180.0),
        b = (p - arcSectionLength - c - d) / 3.0,
        a = 2.0 * b;

    return { radius:radius, smoothing:smoothing, p:p, a:a, b:b, c:c, d:d, arcSectionLength:arcSectionLength };
}

/*
    Adds to aPath a rectangle with continuous corners of aRadius and aSmoothing, traced
    clockwise from the top edge; a plain rectangle when the radius is not positive. Each
    corner is drawn in its own frame, along the edge coming in (u) and towards the edge going
    out (v), so that one construction serves all four. Returns aPath.
*/
function _CPBoxAddRoundedRect(aPath, aRect, aRadius, aSmoothing)
{
    var path = aPath,
        width = CGRectGetWidth(aRect),
        height = CGRectGetHeight(aRect);

    if (width <= 0.0 || height <= 0.0)
        return path;

    if (!(aRadius > 0.0))
    {
        CGPathAddRect(path, nil, aRect);
        return path;
    }

    var minX = CGRectGetMinX(aRect),
        minY = CGRectGetMinY(aRect),
        maxX = CGRectGetMaxX(aRect),
        maxY = CGRectGetMaxY(aRect),
        corner = _CPBoxContinuousCorner(aRadius, aSmoothing || 0.0, MIN(width, height) / 2.0),
        p = corner.p,
        r = corner.radius,
        a = corner.a,
        b = corner.b,
        c = corner.c,
        d = corner.d,
        s = corner.arcSectionLength,
        corners = [
            { x:maxX, y:minY, ux:1.0, uy:0.0, vx:0.0, vy:1.0 },
            { x:maxX, y:maxY, ux:0.0, uy:1.0, vx:-1.0, vy:0.0 },
            { x:minX, y:maxY, ux:-1.0, uy:0.0, vx:0.0, vy:-1.0 },
            { x:minX, y:minY, ux:0.0, uy:-1.0, vx:1.0, vy:0.0 }
        ];

    CGPathMoveToPoint(path, nil, minX + p, minY);

    /*
        Returns the point at x along aCorner's edge coming in and y towards its edge going
        out, measured from where its curve starts, p from the corner.
    */
    var at = function(aCorner, x, y)
    {
        var startX = aCorner.x - aCorner.ux * p,
            startY = aCorner.y - aCorner.uy * p;

        return CGPointMake(startX + aCorner.ux * x + aCorner.vx * y, startY + aCorner.uy * x + aCorner.vy * y);
    };

    for (var i = 0; i < 4; i++)
    {
        var k = corners[i],
            lineEnd = at(k, 0.0, 0.0),
            cp1 = at(k, a, 0.0),
            cp2 = at(k, a + b, 0.0),
            arcStart = at(k, a + b + c, d),
            arcEnd = at(k, a + b + c + s, d + s),
            cp3 = at(k, a + b + c + s + d, d + s + c),
            cp4 = at(k, a + b + c + s + d, d + s + b + c),
            curveEnd = at(k, p, p),
            centre = at(k, p - r, r);

        CGPathAddLineToPoint(path, nil, lineEnd.x, lineEnd.y);
        CGPathAddCurveToPoint(path, nil, cp1.x, cp1.y, cp2.x, cp2.y, arcStart.x, arcStart.y);
        CGPathAddArc(path, nil, centre.x, centre.y, r, ATAN2(arcStart.y - centre.y, arcStart.x - centre.x), ATAN2(arcEnd.y - centre.y, arcEnd.x - centre.x), YES);
        CGPathAddCurveToPoint(path, nil, cp3.x, cp3.y, cp4.x, cp4.y, curveEnd.x, curveEnd.y);
    }

    CGPathCloseSubpath(path);

    return path;
}

/*
    Returns how far from the corner a custom box's corner curve starts along each edge, for
    a corner of aRadius on a rectangle aRect.
*/
function _CPBoxCornerExtent(aRect, aRadius)
{
    if (!(aRadius > 0.0))
        return 0.0;

    return _CPBoxContinuousCorner(aRadius, CPBoxCornerSmoothing, MIN(CGRectGetWidth(aRect), CGRectGetHeight(aRect)) / 2.0).p;
}

/* Returns a colour as an SVG paint: its CSS string, or none */
function _CPBoxSVGColor(aColor)
{
    return (aColor && [aColor cssString]) || "none";
}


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

    /* The inline SVG a custom box draws its fill and border with in a CSS theme; nil until drawn */
    DOMElement      _customBorderSVGElement;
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

        /*
            2026-12-18: A new box has the title "Title" at the top, as in canonical AppKit, so a
            title set in code shows without its position being set. Problem: a box made in code
            showed no title until its position was set, so a title given with setTitle: alone
            never appeared. Cause: the position defaulted to no title. A box read from a cib is
            unaffected: Interface Builder writes the position.
        */
        _title = @"Title";
        _titlePosition = CPAtTop;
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

        /* Places the title and sizes the box view and content view round it */
        [self _manageTitlePositioning];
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

    Deprecated in canonical AppKit since macOS 10.15, where it still works.

    @return the border type of the box
*/
/*
    2026-12-18: The getter returns the border type without a warning. Problem: every read
    logged "CPBox borderType is deprecated.", so code that read it, or a tool that read every
    property, filled the console. Cause: a run-time warning stood for canonical AppKit's
    compile-time deprecation, which logs nothing when the getter runs.
*/
- (CPBorderType)borderType
{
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
        2026-12-17: A change of type lays the box out again, and layout removes what the old
        type showed: a custom box clears the box view's background, any other type removes the
        custom box's SVG. Problem: a box turned from custom to primary kept the custom box's
        drawing, and one turned from primary to custom kept the primary box's background view
        over its drawing.

        The border width can change with the type, the custom box's own or the theme's, so the
        title and the content view are placed again.
    */
    [self _manageTitlePositioning];
    [self setNeedsLayout:YES];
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

    /*
        2026-12-18: A custom box's title starts past its outer corner, so a new radius places
        the title again. Problem: a title placed before the radius changed kept its old start
        and cut into the corner. Cause: only the drawing was refreshed. A box being read by
        nib2cib has no title view yet; it is placed when made.
    */
    if (_titleView)
        [self _manageTitlePositioning];
    else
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
    theme's title offset. A custom box's border stops short of a title on the border line:
    its SVG clips the border round the title and its gap.
*/
- (BOOL)_placesTitleAgainstItsOwnBorder
{
    return _boxType === CPBoxCustom;
}

/*
    Returns how far a title on the border line moves the border in from the box's edge: half
    the title's height less half the border's width, so that the line runs through the title's
    middle; nothing when the border is the thicker.
*/
- (float)_titleBorderLineOffset
{
    return MAX(ROUND(([_titleView frameSize].height - [self borderWidth]) / 2.0), 0.0);
}

/*
    A custom box's title starts the theme's offset in from the border's inner edge, and never
    before the outer corner's curve ends and the title gap after it, so that a title on the
    border line does not cut into the corner.

    What the break round a title looks like beyond that, the title's font and any finish of
    the break, is the developer's, as in canonical AppKit: a custom box hands its look to the
    developer, who has titleFont, the box's own drawing and the view's layer for it.
*/
- (float)_titleOriginX
{
    var leftOffset = [self valueForThemeAttribute:@"title-left-offset"];

    if (![self _placesTitleAgainstItsOwnBorder])
        return leftOffset;

    var cornerEnd = _CPBoxCornerExtent([self _customBorderRect], [self _customOuterCornerRadius]);

    return MAX([self borderWidth] + leftOffset, cornerEnd + CPBoxTitleGap);
}

- (float)_titleOriginY
{
    var titleHeight = [_titleView frameSize].height,
        boxHeight = [self frameSize].height,
        borderWidth = [self borderWidth];

    if ([self _placesTitleAgainstItsOwnBorder])
    {
        /*
            2026-12-18: A title on the line is centred on the band, which starts the line offset
            in. Problem: on a band thicker than the title, the title sat at the band's outer
            edge. Cause: the title's origin assumed the title was the taller.
        */
        var onLine = [self _titleBorderLineOffset] + borderWidth / 2.0 - titleHeight / 2.0;

        switch (_titlePosition)
        {
            case CPAboveTop:
                return 0.0;

            case CPAtTop:
                return ROUND(onLine);

            case CPBelowTop:
                return borderWidth + CPBoxTitleGap;

            case CPAboveBottom:
                return boxHeight - titleHeight - borderWidth - CPBoxTitleGap;

            case CPAtBottom:
                return boxHeight - titleHeight - ROUND(onLine);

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
            /* The content view clears a title on the line by the gap, past the band's inner edge */
            pastLine = MAX(titleHeight / 2.0 - [self borderWidth] / 2.0 + CPBoxTitleGap, 0.0);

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

/*
    2026-12-18: When the box's theme changes, its title takes the new theme's font and colour
    and is sized and placed again, and the box view and content view with it. This runs after
    the subviews have their new theme too, so the title view measures itself under it.
    Problem: after a theme switch, a titled box kept the title's size and the frames of its
    box view and content view from the old theme. Cause: only layout and display were asked
    for, and neither places the title.
*/
- (void)_recomputeThemeWithInheritedTheme:(CPTheme)anInheritedTheme
{
    var previousTheme = _theme;

    [super _recomputeThemeWithInheritedTheme:anInheritedTheme];

    /*
        Only a box that shows a title is placed again. An untitled box's content view keeps
        its frame: a tab view, whose box is a CPBox, sets that frame itself.
    */
    if (_theme === previousTheme || !_titleView || ![_titleView superview])
        return;

    [_titleView setFont:[self titleFont]];
    [_titleView setTextColor:[self titleColor]];
    [self _manageTitlePositioning];
}

- (void)setValue:(id)aValue forKey:(CPString)aKey
{
    if (aKey === CPDisplayPatternTitleBinding)
        [self setTitle:aValue || @""];
    else
        [super setValue:aValue forKey:aKey];
}

/*
    2026-12-18: CPBox draws nothing in -drawRect:. Every supported theme is CSS-based: a
    primary, secondary or old-style box shows the theme's look through its box view, a
    separator through a line-sized box view, and a custom box through an inline SVG (see
    CSSTheming below). The canvas drawing for themes that are not CSS-based is removed with
    the support for such themes.
*/

@end

// MARK: -

@implementation CPBox (CSSTheming)

- (void)layoutSubviews
{
    /*
        A custom box draws its fill and border as inline SVG in the box view. The background
        of a box view left from another type would cover it.
    */
    if (_boxType === CPBoxCustom)
    {
        [_boxView setBackgroundColor:nil];

        if (_transparent)
            [self _removeCustomBorderSVG];
        else
            [self _updateCustomBorderSVG];

        return;
    }

    [self _removeCustomBorderSVG];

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

/*
    2026-12-18: In a CSS theme, a custom box draws its fill and border as an inline SVG in its
    box view, beneath the content view. The border is the band between the outer rounded
    rectangle and the inner one, inset by the border width, filled by the even-odd rule; the
    fill is the inner rectangle. The corners are continuous, as macOS draws them, and their
    curves start at the same points inside and out, with the box's corner radius on the inner
    edge and the outer radius worked back from that, so the inner corner never goes square,
    as it does with a CSS border, which puts the radius on the outer edge. The colours are
    CSS colour strings, so CSS variables and the appearance reach them, which a canvas
    drawing does not. A title on the border line clips the band round the title and its gap.

    This is the first case of drawing a view's decoration as SVG; the drawing is expected to
    move to CALayer's border and radius properties, which CPBox would then use.
*/
- (CGRect)_customBorderRect
{
    var size = [_boxView frameSize];

    return CGRectMake(0.0, 0.0, size.width, size.height);
}

- (CPString)_customBorderPathData
{
    var borderWidth = [self borderWidth];

    if (borderWidth <= 0.0)
        return @"";

    var outer = [self _customBorderRect],
        path = _CPBoxAddRoundedRect(CGPathCreateMutable(), outer, [self _customOuterCornerRadius], CPBoxCornerSmoothing);

    _CPBoxAddRoundedRect(path, CGRectInset(outer, borderWidth, borderWidth), [self cornerRadius], CPBoxCornerSmoothing);

    return CGPathCopySVGPathData(path);
}

- (CPString)_customFillPathData
{
    var borderWidth = MAX([self borderWidth], 0.0);

    return CGPathCopySVGPathData(_CPBoxAddRoundedRect(CGPathCreateMutable(), CGRectInset([self _customBorderRect], borderWidth, borderWidth), [self cornerRadius], CPBoxCornerSmoothing));
}

/*
    Returns the radius of a custom box's outer corners. Each corner's curve starts at the same
    point along the edge inside and out, and the inner edge keeps the box's corner radius, so
    the inner corner never goes square however wide the border. A continuous corner's curve
    starts (1 + smoothing) times its radius from the corner, so the outer radius is worked
    back from that: the radius plus the border width divided by (1 + smoothing). With no
    smoothing it is the radius plus the border width, the concentric circular corner.
*/
- (float)_customOuterCornerRadius
{
    var cornerRadius = [self cornerRadius];

    if (!(cornerRadius > 0.0))
        return 0.0;

    return cornerRadius + MAX([self borderWidth], 0.0) / (1.0 + CPBoxCornerSmoothing);
}

/*
    Returns the rectangle a title on the border line, with its gap either side, takes out of
    the border, in the box view; nil when the title is not on the border line.
*/
- (CGRect)_customBorderTitleGapRect
{
    if (![self _placesTitleAgainstItsOwnBorder] || (_titlePosition !== CPAtTop && _titlePosition !== CPAtBottom) || ![_titleView superview])
        return nil;

    var gap = CGRectInset([_titleView frame], -CPBoxTitleGap, 0.0),
        band = [self _customTitleBandExtent],
        top,
        bottom;

    gap.origin.y -= CGRectGetMinY([_boxView frame]);

    /*
        2026-12-18: The break cuts through the band's whole thickness. Problem: on a band
        thicker than the title, band was left above and below the title. Cause: the break was
        only as tall as the title.
    */
    top = MIN(CGRectGetMinY(gap), band.top);
    bottom = MAX(CGRectGetMaxY(gap), band.bottom);

    return CGRectMake(CGRectGetMinX(gap), top, CGRectGetWidth(gap), bottom - top);
}

/* Returns the top and bottom, in the box view, of the band a title on the line breaks */
- (JSObject)_customTitleBandExtent
{
    var borderWidth = [self borderWidth],
        height = [_boxView frameSize].height;

    if (_titlePosition === CPAtBottom)
        return { top:height - borderWidth, bottom:height };

    return { top:0.0, bottom:borderWidth };
}

- (void)_updateCustomBorderSVG
{
    var parentElement = _boxView && _boxView._DOMElement;

    if (!CPDOMAvailable || !parentElement)
        return;

    var size = [_boxView frameSize],
        svg = _customBorderSVGElement;

    if (!svg)
    {
        svg = document.createElementNS(CPBoxSVGNamespace, "svg");
        svg.style.position = "absolute";
        svg.style.left = "0px";
        svg.style.top = "0px";
        svg.style.overflow = "visible";
        svg.style.pointerEvents = "none";

        var defs = document.createElementNS(CPBoxSVGNamespace, "defs"),
            clip = document.createElementNS(CPBoxSVGNamespace, "clipPath"),
            clipShape = document.createElementNS(CPBoxSVGNamespace, "path");

        clip.setAttribute("id", "CPBoxBorderClip" + [self UID]);
        clip.appendChild(clipShape);
        defs.appendChild(clip);
        svg.appendChild(defs);
        svg.appendChild(document.createElementNS(CPBoxSVGNamespace, "path"));
        svg.appendChild(document.createElementNS(CPBoxSVGNamespace, "path"));

        _customBorderSVGElement = svg;
    }

    /* Beneath the content view and any other subview of the box view */
    if (svg.parentNode !== parentElement || parentElement.firstChild !== svg)
        parentElement.insertBefore(svg, parentElement.firstChild);

    svg.setAttribute("width", String(size.width));
    svg.setAttribute("height", String(size.height));

    var clipShape = svg.firstChild.firstChild.firstChild,
        fillShape = svg.childNodes[1],
        borderShape = svg.childNodes[2],
        gap = [self _customBorderTitleGapRect];

    fillShape.setAttribute("d", [self _customFillPathData]);
    fillShape.setAttribute("fill", _CPBoxSVGColor([self fillColor]));

    borderShape.setAttribute("d", [self _customBorderPathData]);
    borderShape.setAttribute("fill", _CPBoxSVGColor([self borderColor]));
    borderShape.setAttribute("fill-rule", "evenodd");

    if (gap)
    {
        var clipPath = CGPathCreateMutable();

        CGPathAddRect(clipPath, nil, CGRectMake(-size.width, -size.height, 3.0 * size.width, 3.0 * size.height));
        CGPathAddRect(clipPath, nil, gap);

        clipShape.setAttribute("d", CGPathCopySVGPathData(clipPath));
        clipShape.setAttribute("clip-rule", "evenodd");
        borderShape.setAttribute("clip-path", "url(#CPBoxBorderClip" + [self UID] + ")");
    }
    else
        borderShape.removeAttribute("clip-path");
}

- (void)_removeCustomBorderSVG
{
    if (_customBorderSVGElement && _customBorderSVGElement.parentNode)
        _customBorderSVGElement.parentNode.removeChild(_customBorderSVGElement);
}

- (void)refreshDisplay
{
    [self setNeedsLayout:YES];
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
