/*
 * _CPWindowView.j
 * AppKit
 *
 * Created by Francisco Tolmasky.
 * Copyright 2008, 280 North, Inc.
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

@import "CPImageView.j"
@import "CPView.j"
@import "CPWindow_Constants.j"

@class CPCursor
@class CPMenu
@class CPPlatformWindow

@global CPApp
@global document

var _CPWindowViewCornerResizeRectWidth = 10,
    _CPWindowViewMinContentHeight = 2,

    _CPWindowViewResizeRegionNone = -1,
    _CPWindowViewResizeRegionTopLeft = 0,
    _CPWindowViewResizeRegionTop = 1,
    _CPWindowViewResizeRegionTopRight = 2,
    _CPWindowViewResizeRegionRight = 3,
    _CPWindowViewResizeRegionBottomRight = 4,
    _CPWindowViewResizeRegionBottom = 5,
    _CPWindowViewResizeRegionBottomLeft = 6,
    _CPWindowViewResizeRegionLeft = 7;

_CPWindowViewResizeSlop = 3;

/*
    Returns the parts of the CSS value aCSSValue that spaces separate. A part with parentheses,
    such as calc(1px + 2px), stays whole, and a slash outside parentheses is a part of its own.
*/
function _CPWindowViewCSSParts(aCSSValue)
{
    var parts = [],
        part = "",
        depth = 0;

    for (var i = 0, count = aCSSValue.length; i < count; i++)
    {
        var character = aCSSValue.charAt(i);

        if (character === "(")
            depth++;
        else if (character === ")")
            depth--;

        if (depth === 0 && (character === "/" || /\s/.test(character)))
        {
            if (part.length)
                parts.push(part);

            if (character === "/")
                parts.push("/");

            part = "";
        }
        else
            part += character;
    }

    if (part.length)
        parts.push(part);

    return parts;
}

/*
    Returns the horizontal and the vertical component of the corner radius aRadius, which has
    one component for a circular corner or two for an elliptical one.
*/
function _CPWindowViewRadiusComponents(aRadius)
{
    var parts = _CPWindowViewCSSParts(aRadius);

    return [parts[0], parts[1] || parts[0]];
}

/*
    Returns the CSS radius for the corner of a view that lies inside a window view corner of
    radius anOuterRadius, aHorizontalInset and aVerticalInset points from it. Each component is
    the outer radius less the inset, never less than zero, so the two curves have one centre.
    An empty anOuterRadius gives an empty string, which removes the radius.
*/
function _CPWindowViewInnerCornerRadius(anOuterRadius, aHorizontalInset, aVerticalInset)
{
    if (!anOuterRadius)
        return "";

    var components = _CPWindowViewRadiusComponents(anOuterRadius);

    return "max(0px, " + components[0] + " - " + aHorizontalInset + "px) max(0px, " + components[1] + " - " + aVerticalInset + "px)";
}

/*
    Returns the CSS radius for a corner of the frame border, which extends aWidth points beyond
    a window view corner of radius anOuterRadius. The radius is the outer radius plus the width,
    so the two curves have one centre.
*/
function _CPWindowViewFrameBorderRadius(anOuterRadius, aWidth)
{
    var components = _CPWindowViewRadiusComponents(anOuterRadius || "0px"),
        horizontal = "calc(" + components[0] + " + " + aWidth + "px)";

    return components[1] === components[0] ? horizontal : horizontal + " calc(" + components[1] + " + " + aWidth + "px)";
}

/*
    Returns the four radii that the parts someParts of one side of a border-radius shorthand
    give, in the order top left, top right, bottom right, bottom left, as CSS expands one to
    four values. Returns nil for any other number of parts.
*/
function _CPWindowViewExpandedCornerParts(someParts)
{
    switch (someParts.length)
    {
        case 1:
            return [someParts[0], someParts[0], someParts[0], someParts[0]];

        case 2:
            return [someParts[0], someParts[1], someParts[0], someParts[1]];

        case 3:
            return [someParts[0], someParts[1], someParts[2], someParts[1]];

        case 4:
            return someParts;

        default:
            return nil;
    }
}

/*
    Returns the corner radii that aValue, a CSS border-radius shorthand, gives, as an object
    with topLeft, topRight, bottomLeft and bottomRight, or nil for a value that is not valid.
    The radii after a slash are the vertical components.
*/
function _CPWindowViewCornerRadiiOfShorthand(aValue)
{
    var parts = _CPWindowViewCSSParts(aValue),
        slash = parts.indexOf("/"),
        horizontal = _CPWindowViewExpandedCornerParts(slash === -1 ? parts : parts.slice(0, slash)),
        vertical = slash === -1 ? horizontal : _CPWindowViewExpandedCornerParts(parts.slice(slash + 1));

    if (!horizontal || !vertical)
        return nil;

    var corners = [];

    for (var i = 0; i < 4; i++)
        corners.push(vertical[i] === horizontal[i] ? horizontal[i] : horizontal[i] + " " + vertical[i]);

    return {
        topLeft: corners[0],
        topRight: corners[1],
        bottomRight: corners[2],
        bottomLeft: corners[3]
    };
}

var _CPWindowViewCornerKeys = {
        topLeft: "border-top-left-radius",
        topRight: "border-top-right-radius",
        bottomLeft: "border-bottom-left-radius",
        bottomRight: "border-bottom-right-radius"
    };

/*
    Returns the corner radii that aColor, a background colour, declares in its CSS dictionary:
    the shorthand border-radius, with each corner's own key over it. Returns nil when aColor
    declares no radius.
*/
function _CPWindowViewCornerRadiiOfBackground(aColor)
{
    var dictionary = [aColor isCSSBased] ? [aColor cssDictionary] : nil;

    if (!dictionary)
        return nil;

    var shorthand = [dictionary objectForKey:@"border-radius"],
        radii = (shorthand !== nil && shorthand !== undefined) ? _CPWindowViewCornerRadiiOfShorthand(_CPCSSValueString(shorthand)) : nil,
        found = !!radii;

    radii = radii || {};

    for (var corner in _CPWindowViewCornerKeys)
    {
        if (!_CPWindowViewCornerKeys.hasOwnProperty(corner))
            continue;

        var value = [dictionary objectForKey:_CPWindowViewCornerKeys[corner]];

        if (value !== nil && value !== undefined)
        {
            radii[corner] = _CPCSSValueString(value);
            found = YES;
        }
    }

    return found ? radii : nil;
}

/*
    Writes four corner radii into the style of aDOMElement. Nil radii remove them.
*/
function _CPWindowViewSetCornerRadii(aDOMElement, someRadii)
{
    var style = aDOMElement.style;

    style.borderTopLeftRadius = someRadii ? someRadii.topLeft : "";
    style.borderTopRightRadius = someRadii ? someRadii.topRight : "";
    style.borderBottomLeftRadius = someRadii ? someRadii.bottomLeft : "";
    style.borderBottomRightRadius = someRadii ? someRadii.bottomRight : "";
}


@implementation _CPWindowView : CPView
{
    unsigned    _styleMask;

    CPImageView _resizeIndicator;
    CGSize      _resizeIndicatorOffset;

    CPView      _toolbarView;
    CGSize      _toolbarOffset;
    float       _toolbarRevealHeight;

    CGRect      _cachedFrame;
    int         _resizeRegion;
    CGPoint     _mouseDraggedPoint;

    CGRect      _cachedScreenFrame;

    CPView      _sheetShadowView;
    CPView      _cornerClippedView;
    DOMElement  _frameBorderElement;

    BOOL        _isTracking @accessors(getter=_isTracking);
// MARK: -
// MARK: ConstraintBasedLayout
    CGSize      _intrinsicSize @accessors(setter=_setIntrinsicSize:);
}

/*
    2026-11-30: with Aristo3, a window's content view was 2 points wider and 2 points taller
    than the content rect it was made with. Cause: Aristo3 set a frame-outset of 1 on each side
    for the standard window view. No layout code honoured the outset: it only made up for the
    border and divider that _CPStandardWindowView's frame-to-content conversion removed but its
    reverse conversion did not add. Once that reverse conversion added them, the outset counted
    them a second time, and the frame-to-content conversion read no outset at all, because it
    looked the value up for _CPWindowView. The attribute is removed. The frame rect is the
    window as drawn, as in NSWindow, so this class adds nothing to the content rect; the
    border is inset by +frameBorderWidth, which the drawing reads too.
*/
+ (CGRect)contentRectForFrameRect:(CGRect)aFrameRect
{
    return CGRectMakeCopy(aFrameRect);
}

+ (CGRect)frameRectForContentRect:(CGRect)aContentRect
{
    return CGRectMakeCopy(aContentRect);
}

/*
    Returns the width of the frame border that the receiver's class draws: the theme's
    frame-border-width, else the default that the class or a superclass declares. The frame
    rect conversions and the layout inset the content by this width, so the content lies
    inside the border that -_updateFrameBorder draws, whatever width the theme gives.
*/
+ (float)frameBorderWidth
{
    var width = [[CPTheme defaultTheme] valueForAttributeWithName:@"frame-border-width" forClass:[self class]];

    for (var theClass = self; width == nil && theClass && theClass !== [CPObject class]; theClass = [theClass superclass])
        width = [[theClass themeAttributes] objectForKey:@"frame-border-width"];

    return width || 0;
}

+ (CPString)defaultThemeClass
{
    return "window";
}

+ (CPDictionary)themeAttributes
{
    return @{
            @"title-bar-height": 25,
            @"shadow-inset": CGInsetMakeZero(),
            @"shadow-distance": 5,
            @"window-shadow-color": [CPColor clearColor],
            @"size-indicator": CGSizeMakeZero(),
            @"resize-indicator": [CPNull null],
            @"attached-sheet-shadow-color": [CPColor blackColor],
            @"shadow-height": 8,
            @"shadown-horizontal-offset": 0,
            @"close-image-origin": [CPNull null],
            @"close-image-size": [CPNull null],
            @"close-image": [CPNull null],
            @"close-active-image": [CPNull null],
            @"bezel-color": [CPNull null],
            @"title-text-color": [CPColor blackColor],
            @"title-font": [CPFont systemFontOfSize:CPFontCurrentSystemSize],
            @"title-text-shadow-color": [CPNull null],
            @"title-text-shadow-offset": CGSizeMakeZero(),
            @"title-alignment": CPCenterTextAlignment,
            @"title-line-break-mode": CPLineBreakByTruncatingTail,
            @"title-vertical-alignment": CPTopVerticalTextAlignment,
            @"title-margin": 20,
            @"border-top-left-radius": @"0px",
            @"border-top-right-radius": @"0px",
            @"border-bottom-left-radius": @"0px",
            @"border-bottom-right-radius": @"0px",
            @"minimize-image-origin": [CPNull null],
            @"minimize-image-size": [CPNull null],
            @"zoom-image-origin": [CPNull null],
            @"zoom-image-size": [CPNull null],
            @"frame-border-color": [CPNull null],
            @"frame-border-width": 0,
            @"sheet-vertical-offset": -1
        };
}

- (CGRect)contentRectForFrameRect:(CGRect)aFrameRect
{
    var contentRect = [[self class] contentRectForFrameRect:aFrameRect],
        theToolbar = [[self window] toolbar];

    if ([theToolbar isVisible])
    {
        var toolbarHeight = CGRectGetHeight([[theToolbar _toolbarView] frame]);

        contentRect.origin.y += toolbarHeight;
        contentRect.size.height -= toolbarHeight;
    }

    return contentRect;
}

- (CGRect)frameRectForContentRect:(CGRect)aContentRect
{
    var frameRect = [[self class] frameRectForContentRect:aContentRect],
        theToolbar = [[self window] toolbar];

    if ([theToolbar isVisible])
    {
        var toolbarHeight = CGRectGetHeight([[theToolbar _toolbarView] frame]);

        frameRect.origin.y -= toolbarHeight;
        frameRect.size.height += toolbarHeight;
    }

    return frameRect;
}

- (id)initWithFrame:(CGRect)aFrame styleMask:(unsigned)aStyleMask
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        _styleMask = aStyleMask;
        _resizeIndicatorOffset = CGSizeMakeZero();
        _toolbarOffset = CGSizeMakeZero();
        _toolbarRevealHeight = nil;
        _isTracking = NO;
// MARK: -
// MARK: ConstraintBasedLayout
        _intrinsicSize = CGSizeMake(CGRectGetWidth(aFrame), CGRectGetHeight(aFrame));
    }

    return self;
}

- (void)setDocumentEdited:(BOOL)isEdited
{
}

- (void)setTitle:(CPString)aTitle
{
}

- (CPView)hitTest:(CGPoint)locationInWindow
{
    var region = [self resizeRegionForPoint:[_window convertBaseToGlobal:locationInWindow]];

    if (region !== _CPWindowViewResizeRegionNone)
        return self;
    else
        return [super hitTest:locationInWindow];
}

- (BOOL)acceptsFirstMouse:(CPEvent)anEvent
{
    return YES;
}

- (void)mouseDown:(CPEvent)anEvent
{
    var theWindow = [self window],
        couldResize = _styleMask & CPResizableWindowMask && ![theWindow isFullPlatformWindow];

    couldResize = couldResize && (
        (CPWindowResizeStyle === CPWindowResizeStyleModern) ||
        ((CPWindowResizeStyle === CPWindowResizeStyleLegacy) && _resizeIndicator));

    if (couldResize)
    {
        var theWindow = [self window],
            windowFrame = [theWindow frame],
            shouldResize = NO;

        if (CPWindowResizeStyle === CPWindowResizeStyleModern)
        {
            var globalPoint = [theWindow convertBaseToGlobal:[anEvent locationInWindow]];

            _resizeRegion = [self resizeRegionForPoint:globalPoint];
            shouldResize = _resizeRegion !== _CPWindowViewResizeRegionNone;
        }
        else
        {
            // Extend the resize frame to the edge of the window frame
            var resizeFrame = [_resizeIndicator frame];
            resizeFrame.size.width = CGRectGetWidth(windowFrame) - CGRectGetMinX(resizeFrame);
            resizeFrame.size.height = CGRectGetHeight(windowFrame) - CGRectGetMinY(resizeFrame);

            var localPoint = [self convertPoint:[anEvent locationInWindow] fromView:nil];
            shouldResize = CGRectContainsPoint(resizeFrame, localPoint);

            // When in legacy mode, the only possible resize region is lower right
            _resizeRegion = shouldResize ? _CPWindowViewResizeRegionBottomRight : _CPWindowViewResizeRegionNone;
        }

        if (shouldResize)
            return [self trackResizeWithEvent:anEvent];
    }

    if ([self couldBeMoveEvent:anEvent])
    {
        /*
            A double-click where a drag moves the window zooms it, as the default macOS
            setting does. The second click began another move, so a double-click did nothing.
        */
        if ([anEvent clickCount] === 2)
            return [theWindow performZoom:self];

        [self trackMoveWithEvent:anEvent];
    }
    else
        [super mouseDown:anEvent];
}

- (BOOL)couldBeMoveEvent:(CPEvent)anEvent
{
    var theWindow = [self window];

    return [theWindow isMovable] && [theWindow isMovableByWindowBackground];
}

/*
    aPoint should be in global coordinates
*/
- (int)resizeRegionForPoint:(CGPoint)aPoint
{
    /*
        If the window is fixed width (minSize.width === maxSize.width), there
        are 2 possible resize rects: top and bottom.

        If the window is fixed height (minSize.height === maxSize.height), there
        are 2 possible resize rects: left and right.

        Otherwise there are 8 possible resize rects, 1 for each side and 1 for each corner.
        The four corner rects are the same size, and the top/bottom and left/right
        rects are the same size. So to save calculations, we can just create
        3 rects and move them around to do hit testing. Start with the corners
        and then do left/right and top/bottom.

        NOTE: If the window is a sheet, the top is never eligible for resizing.
    */
    var wind = [self window],
        frame = [wind frame],
        rect,
        minSize = [wind minSize],
        maxSize = [wind maxSize],
        isFixedWidth = minSize.width === maxSize.width,
        isFixedHeight = minSize.height === maxSize.height,
        isSheet = wind._isSheet;

    if (isFixedWidth)
    {
        rect = CGRectMake(frame.origin.x - _CPWindowViewResizeSlop,
                           frame.origin.y - _CPWindowViewResizeSlop,
                           frame.size.width + (_CPWindowViewResizeSlop * 2),
                           _CPWindowViewResizeSlop * 2);

        if (CGRectContainsPoint(rect, aPoint))
            return isSheet ? _CPWindowViewResizeRegionNone : _CPWindowViewResizeRegionTop;

        rect.origin.y = CGRectGetMaxY(frame) - _CPWindowViewResizeSlop;

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionBottom;
    }
    else if (isFixedHeight)
    {
        rect = CGRectMake(frame.origin.x - _CPWindowViewResizeSlop,
                           frame.origin.y - _CPWindowViewResizeSlop,
                           _CPWindowViewResizeSlop * 2,
                           frame.size.height + (_CPWindowViewResizeSlop * 2));

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionLeft;

        rect.origin.x = CGRectGetMaxX(frame) - _CPWindowViewResizeSlop;

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionRight;
    }
    else
    {
        rect = CGRectMake(frame.origin.x - _CPWindowViewResizeSlop,
                           frame.origin.y - _CPWindowViewResizeSlop,
                           _CPWindowViewCornerResizeRectWidth + _CPWindowViewResizeSlop,
                           _CPWindowViewCornerResizeRectWidth + _CPWindowViewResizeSlop);

        if (CGRectContainsPoint(rect, aPoint))
            return isSheet ? _CPWindowViewResizeRegionNone : _CPWindowViewResizeRegionTopLeft;

        rect.origin.x = CGRectGetMaxX(frame) - _CPWindowViewCornerResizeRectWidth;

        if (CGRectContainsPoint(rect, aPoint))
            return isSheet ? _CPWindowViewResizeRegionNone : _CPWindowViewResizeRegionTopRight;

        rect.origin.y = CGRectGetMaxY(frame) - _CPWindowViewCornerResizeRectWidth;

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionBottomRight;

        rect.origin.x = frame.origin.x - _CPWindowViewResizeSlop;

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionBottomLeft;

        rect = CGRectMake(rect.origin.x,
                           frame.origin.y + _CPWindowViewCornerResizeRectWidth,
                           _CPWindowViewResizeSlop * 2,
                           CGRectGetHeight(frame) - (_CPWindowViewCornerResizeRectWidth * 2));

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionLeft;

        rect.origin.x = CGRectGetMaxX(frame) - _CPWindowViewResizeSlop;

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionRight;

        rect = CGRectMake(frame.origin.x + _CPWindowViewCornerResizeRectWidth,
                           frame.origin.y - _CPWindowViewResizeSlop,
                           CGRectGetWidth(frame) - (_CPWindowViewCornerResizeRectWidth * 2),
                           _CPWindowViewResizeSlop * 2);

        if (CGRectContainsPoint(rect, aPoint))
            return isSheet ? _CPWindowViewResizeRegionNone : _CPWindowViewResizeRegionTop;

        rect.origin.y = CGRectGetMaxY(frame) - _CPWindowViewResizeSlop;

        if (CGRectContainsPoint(rect, aPoint))
            return _CPWindowViewResizeRegionBottom;
    }

    return _CPWindowViewResizeRegionNone;
}

/*
    aPoint is in window coordinates
*/
- (void)setCursorForLocation:(CGPoint)aPoint resizing:(BOOL)isResizing
{
    var theWindow = [self window];

    if ([theWindow isFullPlatformWindow] ||
        !(_styleMask & CPResizableWindowMask) ||
        (CPWindowResizeStyle !== CPWindowResizeStyleModern))
    {
        return;
    }

    var globalPoint = [theWindow convertBaseToGlobal:aPoint],
        resizeRegion = isResizing ? _resizeRegion : [self resizeRegionForPoint:globalPoint],
        minSize = nil,
        maxSize = nil,
        frameSize;

    if (resizeRegion !== _CPWindowViewResizeRegionNone)
    {
        minSize = [theWindow minSize];
        maxSize = [theWindow maxSize];
        frameSize = [theWindow frame].size;
    }

    switch (resizeRegion)
    {
        case _CPWindowViewResizeRegionTopLeft:
            if (minSize && CGSizeEqualToSize(frameSize, minSize))
                [[CPCursor resizeNorthwestCursor] set];
            else if (maxSize && CGSizeEqualToSize(frameSize, maxSize))
                [[CPCursor resizeSoutheastCursor] set];
            else
                [[CPCursor resizeNorthwestSoutheastCursor] set];
            break;

        case _CPWindowViewResizeRegionTop:
            if (minSize && (frameSize.height === minSize.height))
                [[CPCursor resizeUpCursor] set];
            else if (maxSize && (frameSize.height === maxSize.height))
                [[CPCursor resizeDownCursor] set];
            else if ([CPMenu menuBarVisible] && (CGRectGetMinY([theWindow frame]) <= [CPMenu menuBarHeight]))
                [[CPCursor resizeDownCursor] set];
            else
                [[CPCursor resizeNorthSouthCursor] set];
            break;

        case _CPWindowViewResizeRegionTopRight:
            if (minSize && CGSizeEqualToSize(frameSize, minSize))
                [[CPCursor resizeNortheastCursor] set];
            else if (maxSize && CGSizeEqualToSize(frameSize, maxSize))
                [[CPCursor resizeSouthwestCursor] set];
            else
                [[CPCursor resizeNortheastSouthwestCursor] set];
            break;

        case _CPWindowViewResizeRegionRight:
            if (minSize && (frameSize.width === minSize.width))
                [[CPCursor resizeRightCursor] set];
            else if (maxSize && (frameSize.width === maxSize.width))
                [[CPCursor resizeLeftCursor] set];
            else
                [[CPCursor resizeEastWestCursor] set];
            break;

        case _CPWindowViewResizeRegionBottomRight:
            if (minSize && CGSizeEqualToSize(frameSize, minSize))
                [[CPCursor resizeSoutheastCursor] set];
            else if (maxSize && CGSizeEqualToSize(frameSize, maxSize))
                [[CPCursor resizeNorthwestCursor] set];
            else
                [[CPCursor resizeNorthwestSoutheastCursor] set];
            break;

        case _CPWindowViewResizeRegionBottom:
            if (minSize && (frameSize.height === minSize.height))
                [[CPCursor resizeDownCursor] set];
            else if (maxSize && (frameSize.height === maxSize.height))
                [[CPCursor resizeUpCursor] set];
            else
                [[CPCursor resizeNorthSouthCursor] set];
            break;

        case _CPWindowViewResizeRegionBottomLeft:
            if (minSize && CGSizeEqualToSize(frameSize, minSize))
                [[CPCursor resizeSouthwestCursor] set];
            else if (maxSize && CGSizeEqualToSize(frameSize, maxSize))
                [[CPCursor resizeNortheastCursor] set];
            else
                [[CPCursor resizeNortheastSouthwestCursor] set];
            break;

        case _CPWindowViewResizeRegionLeft:
            if (minSize && (frameSize.width === minSize.width))
                [[CPCursor resizeLeftCursor] set];
            else if (maxSize && (frameSize.width === maxSize.width))
                [[CPCursor resizeRightCursor] set];
            else
                [[CPCursor resizeEastWestCursor] set];
            break;

        default:
            [[CPCursor arrowCursor] set];
    }
}

- (void)trackResizeWithEvent:(CPEvent)anEvent
{
    var type = [anEvent type];

    if (type === CPLeftMouseUp)
    {
        _cachedScreenFrame = nil;
        _isTracking = NO;
        [_window _endLiveResize];
        return;
    }

    var location = [anEvent locationInWindow],
        theWindow = [self window],
        globalLocation = [theWindow convertBaseToGlobal:location],
        frame = [theWindow frame];

    if (type === CPLeftMouseDown)
    {
        _mouseDraggedPoint = CGPointMake(globalLocation.x, globalLocation.y);
        _cachedFrame = CGRectMakeCopy(frame);
        _cachedScreenFrame = [[CPPlatformWindow primaryPlatformWindow] visibleFrame];
    }
    else if (type === CPLeftMouseDragged)
    {
        if (!_isTracking)
        {
            _isTracking = YES;
            [_window _startLiveResize];
        }

        var deltaX = globalLocation.x - _mouseDraggedPoint.x,
            deltaY = globalLocation.y - _mouseDraggedPoint.y,
            startX = CGRectGetMinX(_cachedFrame),
            startY = CGRectGetMinY(_cachedFrame),
            startWidth = CGRectGetWidth(_cachedFrame),
            startHeight = CGRectGetHeight(_cachedFrame),
            newX,
            newY,
            newWidth,
            newHeight,
            resizeMinSize = [self _minimumResizeSize],
            minSize = [theWindow minSize],
            maxSize = [theWindow maxSize];

        minSize = CGSizeMake(MAX(minSize.width, resizeMinSize.width), MAX(minSize.height, resizeMinSize.height));

        // If it's a sheet, horizontal resizing is symmetrical, so the movement is effectively doubled
        if (theWindow._isSheet)
            deltaX *= 2;

        // Calculate x and width first
        switch (_resizeRegion)
        {
            case _CPWindowViewResizeRegionTopLeft:
            case _CPWindowViewResizeRegionLeft:
            case _CPWindowViewResizeRegionBottomLeft:
                // If it is shrinking from the left edge, the maximum distance it can move
                // is the distance between the original width and the min width.
                if (deltaX > 0)
                    deltaX = MIN(startWidth - minSize.width, deltaX);

                // If it is growing from the left edge, the maximum distance it can move
                // is the distance between the original width and the max width.
                else if (deltaX < 0)
                    deltaX = -MIN(maxSize.width - startWidth, ABS(deltaX));

                if (theWindow._isSheet)
                    deltaX = FLOOR(deltaX / 2);

                newX = startX + deltaX;

                // Pin the left edge to the usable screen left edge
                var pinnedX = MAX(newX, CGRectGetMinX(_cachedScreenFrame));

                if (pinnedX !== newX)
                {
                    deltaX += pinnedX - newX;
                    newX = pinnedX;
                }

                // When resizing from the left, we change the origin and the width
                if (theWindow._isSheet)
                    deltaX *= 2;

                newWidth = startWidth - deltaX;
                break;

            case _CPWindowViewResizeRegionTopRight:
            case _CPWindowViewResizeRegionRight:
            case _CPWindowViewResizeRegionBottomRight:
                // If it is growing from the right edge, the maximum distance it can move
                // is the distance between the original width and the max width.
                if (deltaX > 0)
                    deltaX = MIN(maxSize.width - startWidth, deltaX);

                // If it is shrinking from the right edge, the maximum distance it can move
                // is the distance between the original width and the min width.
                else if (deltaX < 0)
                    deltaX = -MIN(startWidth - minSize.width, ABS(deltaX));

                if (theWindow._isSheet)
                    deltaX = FLOOR(deltaX / 2);

                // Pin the right edge to the usable screen right edge
                var newMaxX = startX + startWidth + deltaX,
                    pinnedX = MIN(newMaxX, CGRectGetMaxX(_cachedScreenFrame));

                if (pinnedX !== newMaxX)
                    deltaX += pinnedX - newMaxX;

                if (theWindow._isSheet)
                {
                    newWidth = startWidth + (deltaX * 2);
                    newX = startX - FLOOR((newWidth - startWidth) / 2);
                }
                else
                {
                    newWidth = startWidth + deltaX;
                    newX = startX;
                }
                break;

            default:
                newX = startX;
                newWidth = startWidth;
        }

        // Now calculate y and height
        switch (_resizeRegion)
        {
            case _CPWindowViewResizeRegionTopLeft:
            case _CPWindowViewResizeRegionTop:
            case _CPWindowViewResizeRegionTopRight:
                // If it is shrinking from the top edge, the maximum distance it can move
                // is the distance between the original height and the min height.
                if (deltaY > 0)
                    deltaY = MIN(startHeight - minSize.height, deltaY);

                // If it is growing from the top edge, the maximum distance it can move
                // is the distance between the original height and the max height.
                else if (deltaY < 0)
                    deltaY = -MIN(maxSize.height - startHeight, ABS(deltaY));

                newY = startY + deltaY;

                // Pin the top edge to the usable screen top edge
                var pinnedY = MAX(newY, CGRectGetMinY(_cachedScreenFrame));

                if (pinnedY !== newY)
                {
                    deltaY += pinnedY - newY;
                    newY = pinnedY;
                }

                // When resizing from the top, change the origin and the height
                newHeight = startHeight - deltaY;
                break;

            case _CPWindowViewResizeRegionBottomLeft:
            case _CPWindowViewResizeRegionBottom:
            case _CPWindowViewResizeRegionBottomRight:
                // If it is growing from the bottom edge, the maximum distance it can move
                // is the distance between the original height and the max height.
                if (deltaY > 0)
                    deltaY = MIN(maxSize.height - startHeight, deltaY);

                // If it is shrinking from the bottom edge, the maximum distance it can move
                // is the distance between the original height and the min height.
                else if (deltaY < 0)
                    deltaY = -MIN(startHeight - minSize.height, ABS(deltaY));

                newY = startY;

                // Pin the bottom edge to the usable screen bottom edge
                var newMaxY = startY + startHeight + deltaY,
                    pinnedY = MIN(newMaxY, CGRectGetMaxY(_cachedScreenFrame));

                if (pinnedY !== newMaxY)
                    deltaY += pinnedY - newMaxY;

                // When resizing from the bottom, change only the height
                newHeight = startHeight + deltaY;
                break;

            default:
                newY = startY;
                newHeight = startHeight;
        }

        // When resizing, we always constrain to the usable screen.
        frame = CGRectMake(newX, newY, newWidth, newHeight);

        var constrainedFrame = [theWindow _constrainOriginOfFrame:frame],
            dx = constrainedFrame.origin.x - frame.origin.x,
            dy = constrainedFrame.origin.y - frame.origin.y;

        // When resizing from the left or top, we adjust the origin and size.
        switch (_resizeRegion)
        {
            case _CPWindowViewResizeRegionBottomLeft:
            case _CPWindowViewResizeRegionLeft:
            case _CPWindowViewResizeRegionTopLeft:
            case _CPWindowViewResizeRegionTop:
            case _CPWindowViewResizeRegionTopRight:
                frame.origin = constrainedFrame.origin;
                frame.size.width -= dx;
                frame.size.height -= dy;
        }

        // When resizing from the right or bottom, we only adjust the size.
        switch (_resizeRegion)
        {
            case _CPWindowViewResizeRegionTopRight:
            case _CPWindowViewResizeRegionRight:
            case _CPWindowViewResizeRegionBottomRight:
            case _CPWindowViewResizeRegionBottom:
                frame.size.width += dx;
                frame.size.height += dy;
        }

        // Let the delegate adjust the size. When resizing from the left or top, move the origin
        // by the adjustment so that the edge opposite the one being dragged stays in place.
        var delegateSize = [theWindow _sendDelegateWindowWillResizeToSize:CGSizeMakeCopy(frame.size)];

        switch (_resizeRegion)
        {
            case _CPWindowViewResizeRegionTopLeft:
            case _CPWindowViewResizeRegionLeft:
            case _CPWindowViewResizeRegionBottomLeft:
                frame.origin.x -= delegateSize.width - frame.size.width;
        }

        switch (_resizeRegion)
        {
            case _CPWindowViewResizeRegionTopLeft:
            case _CPWindowViewResizeRegionTop:
            case _CPWindowViewResizeRegionTopRight:
                frame.origin.y -= delegateSize.height - frame.size.height;
        }

        frame.size = delegateSize;

        [theWindow _setFrame:frame display:YES animate:NO constrainWidth:NO constrainHeight:NO];
        [self setCursorForLocation:location resizing:YES];
    }

    [CPApp setTarget:self selector:@selector(trackResizeWithEvent:) forNextEventMatchingMask:CPLeftMouseDraggedMask | CPLeftMouseUpMask untilDate:nil inMode:nil dequeue:YES];
}

- (void)trackMoveWithEvent:(CPEvent)anEvent
{
    var theWindow = [self window];

    if (![theWindow isMovable])
        return;

    var type = [anEvent type];

    if (type === CPLeftMouseUp)
    {
        return;
    }
    else if (type === CPLeftMouseDown)
    {
        _mouseDraggedPoint = [theWindow convertBaseToGlobal:[anEvent locationInWindow]];
        _cachedFrame = CGRectMakeCopy([theWindow frame]);
    }
    else if (type === CPLeftMouseDragged)
    {
        var theWindow = [self window],
            location = [theWindow convertBaseToGlobal:[anEvent locationInWindow]],
            deltaX = location.x - _mouseDraggedPoint.x,
            deltaY = location.y - _mouseDraggedPoint.y,
            origin = CGPointMake(_cachedFrame.origin.x + deltaX, _cachedFrame.origin.y + deltaY);

        [theWindow setFrameOrigin:origin];
    }

    [CPApp setTarget:self selector:@selector(trackMoveWithEvent:) forNextEventMatchingMask:CPLeftMouseDraggedMask | CPLeftMouseUpMask untilDate:nil inMode:nil dequeue:YES];
}

- (void)setFrameSize:(CGSize)newSize
{
    [super setFrameSize:newSize];

    // reposition sheet if the parent window resizes or moves
    var theWindow = [self window],
        sheet = [theWindow attachedSheet];

    if (sheet)
    {
        [theWindow _setAttachedSheetFrameOrigin];
        [sheet._windowView _adjustShadowViewSize];
    }
    else if (theWindow && theWindow._isSheet)
        [self _adjustShadowViewSize];
}

- (void)setShowsResizeIndicator:(BOOL)shouldShowResizeIndicator
{
    if (shouldShowResizeIndicator && CPWindowResizeStyle === CPWindowResizeStyleLegacy)
    {
        _resizeIndicator = [[CPImageView alloc] initWithFrame:CGRectMakeZero()];
// MARK: -
// MARK: ConstraintBasedLayout
        [_resizeIndicator setIdentifier:@"resizeIndicator"];
        [_resizeIndicator setAutoresizingMask:CPViewMinXMargin | CPViewMinYMargin];

        [self addSubview:_resizeIndicator];
    }
    else
    {
        [_resizeIndicator removeFromSuperview];

        _resizeIndicator = nil;
    }

    [self setNeedsLayout];
}

- (BOOL)showsResizeIndicator
{
    return _resizeIndicator != nil;
}

- (void)setResizeIndicatorOffset:(CGSize)anOffset
{
    if (CGSizeEqualToSize(_resizeIndicatorOffset, anOffset))
        return;

    _resizeIndicatorOffset = anOffset;

    if (!_resizeIndicator)
        return;

    var size = [_resizeIndicator frame].size,
        boundsSize = [self frame].size;

    [_resizeIndicator setFrameOrigin:CGPointMake(boundsSize.width - size.width - anOffset.width, boundsSize.height - size.height - anOffset.height)];
}

- (CGSize)resizeIndicatorOffset
{
    return _resizeIndicatorOffset;
}

- (void)windowDidChangeDocumentEdited
{
}

- (void)windowDidChangeDocumentSaving
{
}

- (BOOL)showsToolbar
{
    var styleMaskWindow = [[self window] styleMask];

    return styleMaskWindow & CPBorderlessWindowMask || styleMaskWindow & CPTitledWindowMask || styleMaskWindow & CPHUDBackgroundWindowMask || styleMaskWindow & CPBorderlessBridgeWindowMask;
}

- (CGSize)toolbarOffset
{
    return _toolbarOffset;
}

- (CPColor)toolbarLabelColor
{
    return [CPColor blackColor];
}

- (float)toolbarMaxY
{
    if (_toolbarRevealHeight != nil)
        return [self toolbarOffset].height + _toolbarRevealHeight;

    if (!_toolbarView || [_toolbarView isHidden])
        return [self toolbarOffset].height;

    return CGRectGetMaxY([_toolbarView frame]);
}

- (_CPToolbarView)toolbarView
{
    return _toolbarView;
}

- (void)tile
{
    var theWindow = [self window],
        bounds = [self bounds],
        width = CGRectGetWidth(bounds);

    if ([[theWindow toolbar] isVisible])
    {
        var toolbarView = [self toolbarView],
            toolbarOffset = [self toolbarOffset];

        [toolbarView setFrame:CGRectMake(toolbarOffset.width, toolbarOffset.height, width, CGRectGetHeight([toolbarView frame]))];
    }

    if ([self showsResizeIndicator])
    {
        var size = [_resizeIndicator frame].size,
            boundsSize = [self bounds].size;

        [_resizeIndicator setFrameOrigin:CGPointMake(boundsSize.width - size.width - _resizeIndicatorOffset.width, boundsSize.height - size.height - _resizeIndicatorOffset.height)];
    }
}

- (void)noteToolbarChanged
{
    var theWindow = [self window];

    [self _attachToolbarView];

    if (theWindow)
    {
        [self setAutoresizesSubviews:NO];
        [theWindow setFrame:[self _frameRectForCurrentContentRect]];
        [self setAutoresizesSubviews:YES];
    }

    [self tile];
}

/*
    Makes the window's toolbar view a subview of the receiver, and shows it when the toolbar is
    visible or while a change of visibility animates.
*/
- (void)_attachToolbarView
{
    var toolbar = [[self window] toolbar],
        toolbarView = [toolbar _toolbarView];

    if (_toolbarView !== toolbarView)
    {
        [_toolbarView removeFromSuperview];

        if (toolbarView)
        {
            [toolbarView removeFromSuperview];
            [self addSubview:toolbarView];
        }

        _toolbarView = toolbarView;
    }

    [toolbarView setHidden:(![self showsToolbar] || ![toolbar isVisible]) && _toolbarRevealHeight == nil];
}

/*
    Returns the window frame that keeps the content view's current rect, for the toolbar's
    current visibility.
*/
- (CGRect)_frameRectForCurrentContentRect
{
    var theWindow = [self window],
        contentRect = [self convertRect:[[theWindow contentView] frame] toView:nil];

    contentRect.origin = [theWindow convertBaseToGlobal:contentRect.origin];

    return [theWindow frameRectForContentRect:contentRect];
}

/*
    Returns YES when the receiver can animate a change of the toolbar's visibility: it lays out
    its head and content from -toolbarMaxY, so a partly revealed toolbar moves the content.
*/
- (BOOL)_animatesToolbarVisibility
{
    return NO;
}

/*
    Returns the height of the toolbar that the receiver shows: the height revealed while a
    change of visibility animates, else the toolbar view's height or 0.
*/
- (float)_visibleToolbarHeight
{
    return [self toolbarMaxY] - [self toolbarOffset].height;
}

/*
    Sets the height of the toolbar that the receiver shows while a change of visibility
    animates. The toolbar collapses toward its top edge: the receiver cuts it off below the
    revealed height, and its items fade in proportion. nil ends the animation, and the
    toolbar's visibility governs the layout again.
*/
- (void)_setToolbarRevealHeight:(float)aHeight
{
    _toolbarRevealHeight = aHeight;

    if (!_toolbarView)
        return;

    var height = CGRectGetHeight([_toolbarView frame]),
        isRevealing = _toolbarRevealHeight != nil && height > 0.0,
        revealHeight = isRevealing ? MIN(height, MAX(0.0, _toolbarRevealHeight)) : height;

    [_toolbarView setAlphaValue:isRevealing ? revealHeight / height : 1.0];

    if (CPDOMAvailable && _toolbarView._DOMElement)
        _toolbarView._DOMElement.style.clipPath = isRevealing ? "inset(0px 0px " + (height - revealHeight) + "px 0px)" : "";
}

- (void)noteKeyWindowStateChanged
{
    if ([[self window] isKeyWindow])
        [self setThemeState:CPThemeStateKeyWindow];
    else
        [self unsetThemeState:CPThemeStateKeyWindow];
}

- (void)noteMainWindowStateChanged
{
    if ([[self window] isMainWindow])
        [self setThemeState:CPThemeStateMainWindow];
    else
        [self unsetThemeState:CPThemeStateMainWindow];
}

- (void)didAddSubview:(CPView)aView
{
    if (aView === [[self window] contentView])
        [self setNeedsLayout];

    if (!_resizeIndicator || aView === _resizeIndicator)
        return;

    [self addSubview:_resizeIndicator];
}

- (void)willRemoveSubview:(CPView)aView
{
    [super willRemoveSubview:aView];

    if (aView === _cornerClippedView)
        [self _setCornerClippedView:nil];
}

- (void)_enableSheet:(BOOL)enable inWindow:(CPWindow)parentWindow
{
    if (enable)
    {
        // Clip the shadow view width to the parent's content view
        var myWidth = [self bounds].size.width,
            shadowWidth = [self _shadowViewWidthForParentWindow:parentWindow],
            shadowHeight = [self currentValueForThemeAttribute:@"shadow-height"];

        _sheetShadowView = [[CPView alloc] initWithFrame:CGRectMake(FLOOR((myWidth - shadowWidth) / 2), 0, shadowWidth, shadowHeight)];
        [_sheetShadowView setIdentifier:@"_sheetShadowView"];
        [_sheetShadowView setAutoresizingMask:CPViewWidthSizable];
        [self addSubview:_sheetShadowView];
    }
    else
    {
        [_sheetShadowView removeFromSuperview];
        _sheetShadowView = nil;
    }

    [self setNeedsLayout];
}

- (int)_sheetVerticalOffset
{
    return [self currentValueForThemeAttribute:@"sheet-vertical-offset"];
}

- (int)_shadowViewWidthForParentWindow:(CPWindow)parentWindow
{
    var myWidth = [self bounds].size.width - [self currentValueForThemeAttribute:@"shadown-horizontal-offset"],
        parentWidth = [[parentWindow contentView] bounds].size.width;

    return MIN(myWidth, parentWidth);
}

/*
    Applies the window's shadow again in the new appearance. Under a CSS theme the shadow is
    written on the receiver's element outside any layout, so nothing else writes it again.
*/
- (void)_effectiveAppearanceDidChange
{
    [super _effectiveAppearanceDidChange];

    [[self window] _updateShadow];
}

- (void)layoutSubviews
{
    [super layoutSubviews];

    [_sheetShadowView setBackgroundColor:[self valueForThemeAttribute:@"attached-sheet-shadow-color"]];

    if (_resizeIndicator)
    {
        var size = [self valueForThemeAttribute:@"size-indicator"],
            boundsSize = [self frame].size;

        [_resizeIndicator setFrame:CGRectMake(boundsSize.width - size.width - _resizeIndicatorOffset.width, boundsSize.height - size.height - _resizeIndicatorOffset.height, size.width, size.height)];
        [_resizeIndicator setImage:[self valueForThemeAttribute:@"resize-indicator"]];
    }

    [self _updateFrameShape];
}

/*
    The window frame had three defects. CPWindow wrote the corner radii only when it made the
    window, so a theme change or a new window view kept the old radii. The window border lay in
    views behind the content view, and the content view, inside the border with square corners,
    covered the border at each rounded corner. When the content corners follow the window
    corners, the border and the content meet on one curve, and the browser smooths each edge
    separately, so the border shows as a beaded line. The window view now writes its radii at
    each layout, gives the content view corners that follow its own, and draws the frame border
    itself, above its subviews.
*/
- (void)_updateFrameShape
{
    var contentView = [[self window] contentView];

    if ([contentView superview] !== self)
        contentView = nil;

    [self _setCornerClippedView:contentView];

    if (!CPDOMAvailable)
        return;

    _CPWindowViewSetCornerRadii(_DOMElement, [self _cornerRadii]);

    if (contentView)
        _CPWindowViewSetCornerRadii(contentView._DOMElement, [self _cornerRadiiForSubviewFrame:[contentView frame]]);

    [self _updateFrameBorder];
}

/*
    Draws the frame border as one ring above the subviews, with the receiver's corner radii.
    The ring extends one border width beyond the bounds and is twice the border width, so the
    receiver's clip cuts off its outer half. The browser then smooths the outer edge once, at
    the clip, and the inner edge once, over the content.
*/
- (void)_updateFrameBorder
{
    var width = [self _frameValueForThemeAttribute:@"frame-border-width"],
        color = [self _frameValueForThemeAttribute:@"frame-border-color"];

    if (!(width > 0) || ![color isKindOfClass:[CPColor class]])
    {
        if (_frameBorderElement)
        {
            _DOMElement.removeChild(_frameBorderElement);
            _frameBorderElement = nil;
        }

        return;
    }

    if (!_frameBorderElement)
    {
        _frameBorderElement = document.createElement("div");
        _frameBorderElement.style.position = "absolute";
        _frameBorderElement.style.boxSizing = "border-box";
        _frameBorderElement.style.borderStyle = "solid";
        _frameBorderElement.style.pointerEvents = "none";

        /*
            Each view element has z-index 0, so the ring lies above all subviews.
        */
        _frameBorderElement.style.zIndex = 1;

        _DOMElement.appendChild(_frameBorderElement);
    }

    var style = _frameBorderElement.style,
        radii = [self _cornerRadii],
        offset = -width + "px";

    style.top = offset;
    style.left = offset;
    style.right = offset;
    style.bottom = offset;
    style.borderWidth = (2 * width) + "px";
    style.borderColor = [color cssString];
    style.borderTopLeftRadius = _CPWindowViewFrameBorderRadius(radii.topLeft, width);
    style.borderTopRightRadius = _CPWindowViewFrameBorderRadius(radii.topRight, width);
    style.borderBottomLeftRadius = _CPWindowViewFrameBorderRadius(radii.bottomLeft, width);
    style.borderBottomRightRadius = _CPWindowViewFrameBorderRadius(radii.bottomRight, width);
}

/*
    Returns the class whose theme entries give the frame shape: the corner radii and the frame
    border.
*/
- (Class)_frameClass
{
    return [self class];
}

/*
    Returns the value of a frame attribute for the receiver's theme state, from the theme entry
    of the frame class or of its nearest superclass that has one.
*/
- (id)_frameValueForThemeAttribute:(CPString)aName
{
    var theme = [self actualTheme],
        state = [self themeState];

    for (var aClass = [self _frameClass]; aClass && aClass !== CPResponder; aClass = [aClass superclass])
    {
        var attribute = [theme attributeWithName:aName forClass:aClass];

        if (attribute)
            return [attribute valueForState:state];
    }

    return nil;
}

/*
    Returns the CSS radii of the receiver's corners: the theme's radii for its kind of window,
    else the radii that its background declares.

    A window that sets its shape in code gives it in its background, as a menu window does for
    each background style (-[_CPMenuWindow setBackgroundStyle:]). The receiver writes its radii
    on the same element at each layout, and without radii from the theme it wrote empty ones
    and removed the background's corners. The background is now the second source, so the
    receiver also rounds its content view to those corners.
*/
- (JSObject)_cornerRadii
{
    var radii = {
            topLeft: [self _frameValueForThemeAttribute:@"border-top-left-radius"],
            topRight: [self _frameValueForThemeAttribute:@"border-top-right-radius"],
            bottomLeft: [self _frameValueForThemeAttribute:@"border-bottom-left-radius"],
            bottomRight: [self _frameValueForThemeAttribute:@"border-bottom-right-radius"]
        };

    if (radii.topLeft == nil && radii.topRight == nil && radii.bottomLeft == nil && radii.bottomRight == nil)
        radii = _CPWindowViewCornerRadiiOfBackground(_backgroundColorResolved) || radii;

    return {
        topLeft: radii.topLeft || "",
        topRight: radii.topRight || "",
        bottomLeft: radii.bottomLeft || "",
        bottomRight: radii.bottomRight || ""
    };
}

/*
    The corners can come from the background (see -_cornerRadii), so a new background lays out
    the frame again. Only a change asks for layout: the layout of some window views sets their
    background each time.
*/
- (void)setBackgroundColor:(CPColor)aColor
{
    var previousColor = _backgroundColor;

    [super setBackgroundColor:aColor];

    if (_backgroundColor !== previousColor)
        [self setNeedsLayout];
}

/*
    Returns the CSS radii that make the corners of a subview with frame aFrame follow the
    receiver's corners.
*/
- (JSObject)_cornerRadiiForSubviewFrame:(CGRect)aFrame
{
    var radii = [self _cornerRadii],
        bounds = [self bounds],
        left = CGRectGetMinX(aFrame) - CGRectGetMinX(bounds),
        top = CGRectGetMinY(aFrame) - CGRectGetMinY(bounds),
        right = CGRectGetMaxX(bounds) - CGRectGetMaxX(aFrame),
        bottom = CGRectGetMaxY(bounds) - CGRectGetMaxY(aFrame);

    return {
        topLeft: _CPWindowViewInnerCornerRadius(radii.topLeft, left, top),
        topRight: _CPWindowViewInnerCornerRadius(radii.topRight, right, top),
        bottomLeft: _CPWindowViewInnerCornerRadius(radii.bottomLeft, left, bottom),
        bottomRight: _CPWindowViewInnerCornerRadius(radii.bottomRight, right, bottom)
    };
}

/*
    Makes aView the view whose corners follow the receiver's corners, and removes the radii
    from the view that held them before.
*/
- (void)_setCornerClippedView:(CPView)aView
{
    if (_cornerClippedView === aView)
        return;

    if (_cornerClippedView && CPDOMAvailable)
        _CPWindowViewSetCornerRadii(_cornerClippedView._DOMElement, nil);

    _cornerClippedView = aView;
}

- (void)_adjustShadowViewSize
{
    if (!_sheetShadowView)
        return;

    var myWidth = [self frame].size.width,
        shadowFrame = [_sheetShadowView frame],
        shadowWidth = [self _shadowViewWidthForParentWindow:_window._parentView];

    shadowFrame.origin.x = FLOOR((myWidth - shadowWidth) / 2);
    shadowFrame.size.width = shadowWidth;
    [_sheetShadowView setFrame:shadowFrame];
}

- (CGSize)_minimumResizeSize
{
    // Leave at least 4px so there is something visible.
    return CGSizeMake(4, _CPWindowViewMinContentHeight);
}

- (int)bodyOffset
{
    return [self frame].origin.y;
}

@end

@implementation _CPWindowView (TrackingAreaAdditions)
{
    CPTrackingArea  _windowViewTrackingArea;
}

- (void)updateTrackingAreas
{
    if (_windowViewTrackingArea)
        [self removeTrackingArea:_windowViewTrackingArea];

    _windowViewTrackingArea = [[CPTrackingArea alloc] initWithRect:[self contentRectForFrameRect:[self frame]]
                                                           options:CPTrackingCursorUpdate | CPTrackingActiveInActiveApp
                                                             owner:self
                                                          userInfo:nil];

    [self addTrackingArea:_windowViewTrackingArea];
    [super updateTrackingAreas];
}

@end

// MARK: -
// MARK: ConstraintBasedLayout
@implementation _CPWindowView (ConstraintBasedLayout)

+ (CGSize)_defaultHuggingPriorities
{
    return CGSizeMake(CPLayoutPriorityWindowSizeStayPut, CPLayoutPriorityWindowSizeStayPut);
}

+ (CGSize)_defaultCompressionPriorities
{
    return CGSizeMake(CPLayoutPriorityWindowSizeStayPut, CPLayoutPriorityWindowSizeStayPut);
}

- (CGSize)intrinsicContentSize
{
    return _intrinsicSize;
}

- (Function)layoutAnchorDelegateBlock
{
#if DEBUG
    let layoutEngine = [self _layoutEngine];
#endif
    if (_layoutAnchorDelegateBlock == NULL)
    {
        _layoutAnchorDelegateBlock = function(anchor) {
            ENGINE_DEBUG([self _autolayoutId] + ' updated kiwi variable ' + [anchor name] + ' to ' + [anchor valueInEngine:layoutEngine], 'red');
            ENGINE_DEBUG('_subtreeClassFlags= ' + _CPViewFlagsToString((_viewClassFlags >> 3) & 0x0F), 'blue');
            _geometryDirtyMask |= [anchor _anchorType];
            [self _updateGeometryIfNeeded];
            [[self window] _updateFrameFromCurrentWindowViewFrame];
            [self setNeedsLayout];
        };
    }

    return _layoutAnchorDelegateBlock;
}

- (void)_needsUpdateConstraintsInSubtreeDidChangeFrom:(BOOL)wasNeeded
{
    [super _needsUpdateConstraintsInSubtreeDidChangeFrom:wasNeeded];

    if (!wasNeeded && [self _needsUpdateConstraintsInSubtree])
        [[self window] setNeedsLayout];
}

@end
