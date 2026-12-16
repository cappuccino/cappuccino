/*
 * _CPImageAndTextView.j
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

@import <Foundation/CPString.j>

@import "CPColor.j"
@import "CPFont.j"
@import "CPImage.j"
@import "CPView.j"
@import "CPControl.j"
@import "CPPlatform.j"
@import "CPCompatibility.j"


var _CPimageAndTextViewFrameSizeChangedFlag         = 1 << 0,
    _CPImageAndTextViewImageChangedFlag             = 1 << 1,
    _CPImageAndTextViewTextChangedFlag              = 1 << 2,
    _CPImageAndTextViewAlignmentChangedFlag         = 1 << 3,
    _CPImageAndTextViewVerticalAlignmentChangedFlag = 1 << 4,
    _CPImageAndTextViewLineBreakModeChangedFlag     = 1 << 5,
    _CPImageAndTextViewTextColorChangedFlag         = 1 << 6,
    _CPImageAndTextViewFontChangedFlag              = 1 << 7,
    _CPImageAndTextViewTextShadowColorChangedFlag   = 1 << 8,
    _CPImageAndTextViewImagePositionChangedFlag     = 1 << 9,
    _CPImageAndTextViewImageScalingChangedFlag      = 1 << 10,
    _CPImageAndTextViewTextUnderlineChangedFlag     = 1 << 11;

/* @ignore */
@implementation _CPImageAndTextView : CPView
{
    CPTextAlignment         _alignment;
    CPVerticalTextAlignment _verticalAlignment;

    CPLineBreakMode         _lineBreakMode;
    CPColor                 _textColor;
    CPString                _textColorCSSString;
    CPFont                  _font;
    BOOL                    _textUnderline;

    CPColor                 _textShadowColor;
    CGSize                  _textShadowOffset;

    CPCellImagePosition     _imagePosition;
    CPImageScaling          _imageScaling;
    float                   _imageOffset;
    float                   _imageVerticalOffset;
    BOOL                    _shouldDimImage;

    CPImage                 _image;
    CPString                _text;

    CGSize                  _textSize;
    BOOL                    _usesSingleLineMode @accessors;

    unsigned                _flags;

    DOMElement              _DOMImageElement;
    DOMElement              _DOMTextElement;
    DOMElement              _DOMTextShadowElement;
}

@global document

- (id)initWithFrame:(CGRect)aFrame control:(CPControl)aControl
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        _textShadowOffset = CGSizeMakeZero();
        [self setVerticalAlignment:CPTopVerticalTextAlignment];
        _imageVerticalOffset = 0.0;

        if (aControl)
        {
            [self setLineBreakMode:[aControl lineBreakMode]];
            [self setTextColor:[aControl textColor]];
            [self setAlignment:[aControl alignment]];
            [self setVerticalAlignment:[aControl verticalAlignment]];
            [self setFont:[aControl font]];
            [self setImagePosition:[aControl imagePosition]];
            [self setImageScaling:[aControl imageScaling]];
            [self setImageOffset:[aControl imageOffset]];
        }
        else
        {
            [self setLineBreakMode:CPLineBreakByClipping];
            //[self setTextColor:[aControl textColor]];
            [self setAlignment:CPCenterTextAlignment];
            [self setFont:[CPFont systemFontOfSize:CPFontCurrentSystemSize]];
            [self setImagePosition:CPNoImage];
            [self setImageScaling:CPImageScaleNone];
        }

        _textSize = nil;
        _usesSingleLineMode = NO;

        [self setHitTests:NO];
    }

    return self;
}

- (id)initWithFrame:(CGRect)aFrame
{
    return [self initWithFrame:aFrame control:nil];
}

- (void)setAlignment:(CPTextAlignment)anAlignment
{
    if (_alignment === anAlignment)
        return;

    _alignment = anAlignment;

    if (!CPDOMAvailable) return;

    switch (_alignment)
    {
        case CPLeftTextAlignment:
            _DOMElement.style.textAlign = "left";
            break;

        case CPRightTextAlignment:
            _DOMElement.style.textAlign = "right";
            break;

        case CPCenterTextAlignment:
            _DOMElement.style.textAlign = "center";
            break;

        case CPJustifiedTextAlignment:
            _DOMElement.style.textAlign = "justify";
            break;

        case CPNaturalTextAlignment:
            _DOMElement.style.textAlign = "";
            break;
    }
}

- (CPTextAlignment)alignment
{
    return _alignment;
}

- (void)setVerticalAlignment:(CPVerticalTextAlignment)anAlignment
{
    if (_verticalAlignment === anAlignment)
        return;

    _verticalAlignment = anAlignment;
    _flags |= _CPImageAndTextViewVerticalAlignmentChangedFlag;

    [self setNeedsLayout];
}

- (unsigned)verticalAlignment
{
    return _verticalAlignment;
}

- (void)setLineBreakMode:(CPLineBreakMode)aLineBreakMode
{
    if (_lineBreakMode === aLineBreakMode)
        return;

    _lineBreakMode = aLineBreakMode;
    _flags |= _CPImageAndTextViewLineBreakModeChangedFlag;

    [self setNeedsLayout];
}

- (CPLineBreakMode)lineBreakMode
{
    return _lineBreakMode;
}

- (void)setImagePosition:(CPCellImagePosition)anImagePosition
{
    if (_imagePosition == anImagePosition)
        return;

    // If the position was CPNoImage, there is an image now,
    // so mark the flags accordingly so that the image will load.
    if (_imagePosition == CPNoImage)
        _flags |= _CPImageAndTextViewImageChangedFlag;

    _imagePosition = anImagePosition;
    _flags |= _CPImageAndTextViewImagePositionChangedFlag;

    [self setNeedsLayout];
}

- (CPCellImagePosition)imagePosition
{
    return _imagePosition;
}

- (void)setImageScaling:(CPImageScaling)anImageScaling
{
    if (_imageScaling == anImageScaling)
        return;

    _imageScaling = anImageScaling;
    _flags |= _CPImageAndTextViewImageScalingChangedFlag;

    [self setNeedsLayout];
}

- (CPUInteger)imageScaling
{
    return _imageScaling;
}

- (void)setDimsImage:(BOOL)shouldDimImage
{
    shouldDimImage = !!shouldDimImage;

    if (_shouldDimImage !== shouldDimImage)
    {
        _shouldDimImage = shouldDimImage;
        [self setNeedsLayout];
    }
}

/*
    The early return compared only the object. A dynamic colour is the same object in every
    appearance, so a control that set it again after a change of appearance kept the CSS of
    the old one. The CSS string now takes part in the comparison.

    The setter wrote the colour at once, in the current drawing appearance. Called outside
    layout, as from an event handler, it wrote the application's value of a named colour in a
    view of another appearance. The setter now marks the colour for layout, which writes it in
    the view's appearance (see -_layoutTextColor).
*/
- (void)setTextColor:(CPColor)aTextColor
{
    if (_textColor === aTextColor && _textColorCSSString === [aTextColor cssString])
        return;

    _textColor = aTextColor;
    _flags |= _CPImageAndTextViewTextColorChangedFlag;

    [self setNeedsLayout];
}

- (CPColor)textColor
{
    return _textColor;
}

/*
    Writes the text colour when it changed: when it was set, or when it gives another CSS
    string in the current drawing appearance, which layout sets to the view's appearance.
*/
- (void)_layoutTextColor
{
    var cssString = [_textColor cssString];

    if (!(_flags & _CPImageAndTextViewTextColorChangedFlag) && cssString === _textColorCSSString)
        return;

    _textColorCSSString = cssString;

    if (CPDOMAvailable)
        _DOMElement.style.color = cssString;
}

/*
    Marks the text colour, the text shadow and the image as changed, so that the next layout
    resolves them in the new appearance.
*/
- (void)_effectiveAppearanceDidChange
{
    [super _effectiveAppearanceDidChange];

    _flags |= _CPImageAndTextViewTextColorChangedFlag | _CPImageAndTextViewTextShadowColorChangedFlag | _CPImageAndTextViewImageChangedFlag;

    [self setNeedsLayout];
}

- (void)setFont:(CPFont)aFont
{
    if ([_font isEqual:aFont])
        return;

    _font = aFont;
    _flags |= _CPImageAndTextViewFontChangedFlag;
    _textSize = nil;

    [self setNeedsLayout];
}

- (CPFont)font
{
    return _font;
}

- (void)setTextShadowColor:(CPColor)aColor
{
    if (_textShadowColor === aColor)
        return;

    _textShadowColor = aColor;
    _flags |= _CPImageAndTextViewTextShadowColorChangedFlag;

    [self setNeedsLayout];
}

- (CPColor)textShadowColor
{
    return _textShadowColor;
}

- (void)setTextShadowOffset:(CGSize)anOffset
{
    if (CGSizeEqualToSize(_textShadowOffset, anOffset))
        return;

    _textShadowOffset = CGSizeMakeCopy(anOffset);

    [self setNeedsLayout];
}

- (CGSize)textShadowOffset
{
    return _textShadowOffset;
}

- (void)setTextUnderline:(BOOL)aFlag
{
    if (_textUnderline === aFlag)
        return;

    _textUnderline = aFlag;
    _flags |= _CPImageAndTextViewTextUnderlineChangedFlag;

    [self setNeedsLayout];
}

- (BOOL)textUnderline
{
    return _textUnderline;
}

- (CGRect)textFrame
{
    [self layoutIfNeeded];

    var textFrame = CGRectMakeZero();

    if (CPDOMAvailable && _DOMTextElement)
    {
        var textStyle = _DOMTextElement.style;

        textFrame.origin.y = parseInt(textStyle.top.substr(0, textStyle.top.length - 2), 10);
        textFrame.origin.x = parseInt(textStyle.left.substr(0, textStyle.left.length - 2), 10);
        textFrame.size.width = parseInt(textStyle.width.substr(0, textStyle.width.length - 2), 10);
        textFrame.size.height = parseInt(textStyle.height.substr(0, textStyle.height.length - 2), 10);

        textFrame.size.width += _textShadowOffset.width;
        textFrame.size.height += _textShadowOffset.height;
    }

    return textFrame;
}

- (void)setImage:(CPImage)anImage
{
    if (_image == anImage)
        return;

    /*
        The view kept observing a replaced image, so the load of that image laid the view out
        and removed the observation of the new one.
    */
    if (_image)
        [[CPNotificationCenter defaultCenter] removeObserver:self name:CPImageDidLoadNotification object:_image];

    _image = anImage;
    _flags |= _CPImageAndTextViewImageChangedFlag;

    [self _waitForImageIfLoading];
    [self setNeedsLayout];
}

/*
    Observes the image while it is still loading in the current drawing appearance.
*/
- (void)_waitForImageIfLoading
{
    var center = [CPNotificationCenter defaultCenter];

    [center removeObserver:self name:CPImageDidLoadNotification object:_image];

    if (_image && [_image loadStatus] !== CPImageLoadStatusCompleted)
        [center addObserver:self selector:@selector(imageDidLoad:) name:CPImageDidLoadNotification object:_image];
}

- (void)setImageOffset:(float)theImageOffset
{
    if (_imageOffset === theImageOffset)
        return;

    _imageOffset = theImageOffset;
    [self setNeedsLayout];
}

- (float)imageOffset
{
    return _imageOffset;
}

- (void)setImageVerticalOffset:(float)theImageVerticalOffset
{
    if (_imageVerticalOffset === theImageVerticalOffset)
        return;

    _imageVerticalOffset = theImageVerticalOffset;
    [self setNeedsLayout];
}

- (float)imageVerticalOffset
{
    return _imageVerticalOffset;
}

- (void)imageDidLoad:(CPNotification)aNotification
{
    [[CPNotificationCenter defaultCenter] removeObserver:self name:CPImageDidLoadNotification object:_image];
    _flags |= _CPImageAndTextViewImageChangedFlag;
    [self setNeedsLayout];
}

- (CPImage)image
{
    return _image;
}

- (void)setText:(CPString)text
{
    if (_text === text)
        return;

    _text = text;
    _flags |= _CPImageAndTextViewTextChangedFlag;

    _textSize = nil;

    [self setNeedsLayout];
}

- (CPString)text
{
    return _text;
}

- (void)layoutSubviews
{
    [self _layoutTextColor];

    if (CPDOMAvailable)
    {
        var needsDOMTextElement = _imagePosition !== CPImageOnly && ([_text length] > 0),
            hasDOMTextElement = !!_DOMTextElement;

        // Create or destroy the DOM Text Element as necessary
        if (needsDOMTextElement !== hasDOMTextElement)
        {
            if (hasDOMTextElement)
            {
                _DOMElement.removeChild(_DOMTextElement);
                _DOMTextElement = nil;
                hasDOMTextElement = NO;
            }
            else
            {
                _DOMTextElement = document.createElement("div");

                var textStyle = _DOMTextElement.style;
                textStyle.position = "absolute";
                textStyle.whiteSpace = "pre";
                textStyle.zIndex = 200;
                textStyle.overflow = "hidden";

                _DOMElement.appendChild(_DOMTextElement);
                hasDOMTextElement = YES;

                // We have to set all these values now.
                _flags |= _CPImageAndTextViewTextChangedFlag | _CPImageAndTextViewFontChangedFlag | _CPImageAndTextViewLineBreakModeChangedFlag | _CPImageAndTextViewTextUnderlineChangedFlag;
            }
        }

        var textStyle = hasDOMTextElement ? _DOMTextElement.style : nil;

        // If theme is CSS based and if shadow color is a CSS dictionary, we don't need a separate DOM element,
        // we simply put shadow styling on the regular text element
        if (hasDOMTextElement && [[self actualTheme] isCSSBased] && [_textShadowColor cssDictionary])
        {
            [[_textShadowColor cssDictionary] enumerateKeysAndObjectsUsingBlock:function(aKey, anObject, stop)
             {
                 _DOMTextElement.style[aKey] = _CPCSSValueString(anObject);
             }];
        }
        else
        {
            // Create or destroy the DOM Text Shadow element as necessary.
            // If _textShadowColor's alphaComponent is 0, don't bother drawing anything (issue #1412).
            // This improves performance as we get rid of an invisible element, and makes IE <9.0 capable
            // of correctly 'rendering' shadows with [CPColor clearColor].
            var needsDOMTextShadowElement = hasDOMTextElement && [_textShadowColor alphaComponent] > 0.0,
                hasDOMTextShadowElement = !!_DOMTextShadowElement;

            if (needsDOMTextShadowElement !== hasDOMTextShadowElement)
            {
                if (hasDOMTextShadowElement)
                {
                    _DOMElement.removeChild(_DOMTextShadowElement);

                    _DOMTextShadowElement = nil;

                    hasDOMTextShadowElement = NO;
                }
                else
                {
                    _DOMTextShadowElement = document.createElement("div");

                    var shadowStyle = _DOMTextShadowElement.style,
                        font = (_font || [CPFont systemFontOfSize:CPFontCurrentSystemSize]);

                    shadowStyle.font = [font cssString];
                    shadowStyle.position = "absolute";
                    shadowStyle.whiteSpace = textStyle.whiteSpace;
                    shadowStyle.wordWrap = textStyle.wordWrap;
                    shadowStyle.color = [_textShadowColor cssString];
                    shadowStyle.lineHeight = [font defaultLineHeightForFont] + "px";

                    shadowStyle.zIndex = 150;
                    shadowStyle.textOverflow = textStyle.textOverflow;

                    if (document.attachEvent)
                    {
                        shadowStyle.overflow = textStyle.overflow;
                    }
                    else
                    {
                        shadowStyle.overflowX = textStyle.overflowX;
                        shadowStyle.overflowY = textStyle.overflowY;
                    }

                    _DOMElement.appendChild(_DOMTextShadowElement);

                    hasDOMTextShadowElement = YES;

                    _flags |= _CPImageAndTextViewTextChangedFlag; //sigh...
                }
            }
        }

        var shadowStyle = hasDOMTextShadowElement ? _DOMTextShadowElement.style : nil;

        if (hasDOMTextElement)
        {
            // Update the text contents if necessary.
            if (_flags & _CPImageAndTextViewTextChangedFlag)
                if (CPFeatureIsCompatible(CPJavaScriptInnerTextFeature))
                {
                    _DOMTextElement.innerText = _text;

                    if (_DOMTextShadowElement)
                        _DOMTextShadowElement.innerText = _text;
                }
                else if (CPFeatureIsCompatible(CPJavaScriptTextContentFeature))
                {
                    _DOMTextElement.textContent = _text;

                    if (_DOMTextShadowElement)
                        _DOMTextShadowElement.textContent = _text;
                }

            if (_flags & _CPImageAndTextViewFontChangedFlag)
            {
                var font = (_font || [CPFont systemFontOfSize:CPFontCurrentSystemSize]),
                    fontStyle = [font cssString];
                textStyle.font = fontStyle;
                textStyle.lineHeight = [font defaultLineHeightForFont] + "px";

                if (shadowStyle)
                {
                    shadowStyle.font = fontStyle;
                    shadowStyle.lineHeight = [font defaultLineHeightForFont] + "px";
                }
            }

            if (_flags & _CPImageAndTextViewTextUnderlineChangedFlag)
            {
                textStyle.textDecoration = _textUnderline ? "underline" : "";
            }

            // Update the line break mode if necessary.
            if (_flags & _CPImageAndTextViewLineBreakModeChangedFlag)
            {
                switch (_lineBreakMode)
                {
                    case CPLineBreakByClipping:
                        textStyle.overflow = "hidden";
                        textStyle.textOverflow = "clip";
                        textStyle.whiteSpace = "pre";
                        textStyle.wordWrap = "normal";
                        break;

                    case CPLineBreakByTruncatingHead:
                    case CPLineBreakByTruncatingMiddle: // Don't have support for these (yet?), so just degrade to truncating tail.
                    case CPLineBreakByTruncatingTail:
                        textStyle.textOverflow = "ellipsis";
                        textStyle.whiteSpace = "pre";
                        textStyle.overflow = "hidden";
                        textStyle.wordWrap = "normal";
                        break;

                    case CPLineBreakByCharWrapping:
                    case CPLineBreakByWordWrapping:
                        textStyle.wordWrap = "break-word";
                        try
                        {
                            textStyle.whiteSpace = "pre";
                            textStyle.whiteSpace = "-o-pre-wrap";
                            textStyle.whiteSpace = "-pre-wrap";
                            textStyle.whiteSpace = "-moz-pre-wrap";
                            textStyle.whiteSpace = "pre-wrap";
                        }
                        catch (e)
                        {
                            //internet explorer doesn't like these properties
                            textStyle.whiteSpace = "pre";
                        }
                        textStyle.overflow = "hidden";
                        textStyle.textOverflow = "clip";
                        break;
                }

                if (shadowStyle)
                {
                    if (document.attachEvent)
                    {
                        shadowStyle.overflow = textStyle.overflow;
                    }
                    else
                    {
                        shadowStyle.overflowX = textStyle.overflowX;
                        shadowStyle.overflowY = textStyle.overflowY;
                    }

                    shadowStyle.wordWrap = textStyle.wordWrap;
                    shadowStyle.whiteSpace = textStyle.whiteSpace;
                    shadowStyle.textOverflow = textStyle.textOverflow;
                }
            }
        }

        var needsDOMImageElement = _image != nil && _imagePosition !== CPNoImage,
            hasDOMImageElement = !!_DOMImageElement,
            // For CSS theming
            isCSSBasedImage = [_image isCSSBased],
            isIMGImageElement = hasDOMImageElement && (_DOMImageElement.nodeName == "IMG");

        // First, check if we need to destroy a current DOM image element. This is the case if :
        // - we have one but don't need it anymore
        // - we have one but not the right one (that is a DIV but needing an IMG, and vice versa)

        if (hasDOMImageElement)
        {
            if (!needsDOMImageElement || (isIMGImageElement && isCSSBasedImage) || (!isIMGImageElement && !isCSSBasedImage))
            {
                // OK, destroy it

                _DOMElement.removeChild(_DOMImageElement);

                _DOMImageElement = nil;

                hasDOMImageElement = NO;

                // CSS styling cleaning
                _cssStylePreviousState = @[];
                _cssStyleNode = nil;
            }
        }

        // Now, if we need a DOM image element and if we don't have one, create a new one

        if (needsDOMImageElement && !hasDOMImageElement)
        {
            _DOMImageElement = document.createElement(isCSSBasedImage ? "div" : "img");

            if ([CPPlatform supportsDragAndDrop])
            {
                _DOMImageElement.setAttribute("draggable", "true");
                _DOMImageElement.style["-khtml-user-drag"] = "element";
            }

            var imageStyle = _DOMImageElement.style;

            imageStyle.top = "0px";
            imageStyle.left = "0px";
            imageStyle.position = "absolute";
            imageStyle.zIndex = 100;

            _DOMElement.appendChild(_DOMImageElement);

            hasDOMImageElement = YES;
        }

        var size = [self bounds].size,
            textRect = CGRectMake(0.0, 0.0, size.width, size.height);

        if (hasDOMImageElement)
        {
            if (!imageStyle)
                var imageStyle = _DOMImageElement.style;

            var centerX = size.width / 2.0,
                centerY = size.height / 2.0,
                imageSize = [_image size],
                imageWidth = imageSize.width,
                imageHeight = imageSize.height;

            if (_imageScaling === CPImageScaleAxesIndependently)
            {
                imageWidth = size.width;
                imageHeight = size.height;
            }
            else if (_imageScaling === CPImageScaleProportionallyDown)
            {
                var scale = MIN(MIN(size.width, imageWidth) / imageWidth, MIN(size.height, imageHeight) / imageHeight);

                imageWidth *= scale;
                imageHeight *= scale;
            }
            else if (_imageScaling === CPImageScaleProportionallyUpOrDown)
            {
                var scale = MIN(size.width / imageWidth, size.height / imageHeight);

                imageWidth *= scale;
                imageHeight *= scale;
            }

            if (CPFeatureIsCompatible(CPOpacityRequiresFilterFeature))
                imageStyle.filter = @"alpha(opacity=" + _shouldDimImage ? 50 : 100 + ")";
            else
                imageStyle.opacity = _shouldDimImage ? 0.5 : 1.0;

            _DOMImageElement.width = imageWidth;
            _DOMImageElement.height = imageHeight;
            imageStyle.width = MAX(imageWidth, 0) + "px";
            imageStyle.height = MAX(imageHeight, 0) + "px";

            if (_imagePosition === CPImageBelow)
            {
                imageStyle.left = FLOOR(centerX - imageWidth / 2.0) + "px";
                imageStyle.top = FLOOR(size.height - imageHeight) + "px";

                textRect.size.height = size.height - imageHeight - _imageOffset;
            }
            else if (_imagePosition === CPImageAbove)
            {
                imageStyle.left = FLOOR(centerX - imageWidth / 2.0) + "px";
                imageStyle.top = 0 + "px";

                textRect.origin.y += imageHeight + _imageOffset;
                textRect.size.height = size.height - imageHeight - _imageOffset;
            }
            else if (_imagePosition === CPImageLeft)
            {
                imageStyle.top = _imageVerticalOffset + FLOOR(centerY - imageHeight / 2.0) + "px";
                imageStyle.left = "0px";

                textRect.origin.x = imageWidth + _imageOffset;
                textRect.size.width -= imageWidth + _imageOffset;
            }
            else if (_imagePosition === CPImageRight)
            {
                imageStyle.top = _imageVerticalOffset + FLOOR(centerY - imageHeight / 2.0) + "px";
                imageStyle.left = FLOOR(size.width - imageWidth) + "px";

                textRect.size.width -= imageWidth + _imageOffset;
            }
            else if (_imagePosition === CPImageOnly || _imagePosition == CPImageOverlaps)
            {
                imageStyle.top = _imageVerticalOffset + FLOOR(centerY - imageHeight / 2.0) + "px";
                imageStyle.left = FLOOR(centerX - imageWidth / 2.0) + "px";
            }

            if (_flags & _CPImageAndTextViewImageChangedFlag)
            {
                if (isCSSBasedImage)
                {
                    // For material icons images & co.
                    if ([_image _shouldBeResized])
                        [_image _setDisplaySize:CGSizeMake(imageWidth, imageHeight)];

                    _cssStyleNode = [_image applyCSSImageForView:self
                                                    onDOMElement:_DOMImageElement
                                                       styleNode:_cssStyleNode
                                                   previousState:@ref(_cssStylePreviousState)];
                }
                else
                    _DOMImageElement.src = [_image filename];
            }

        }

        if (hasDOMTextElement)
        {
            var textRectX = CGRectGetMinX(textRect),
                textRectY = CGRectGetMinY(textRect),
                textRectWidth = CGRectGetWidth(textRect),
                textRectHeight = CGRectGetHeight(textRect);

            if (textRectWidth <= 0 || textRectHeight <= 0)
            {
                // Don't bother trying to position the text in an empty rect.
                textRectWidth = 0;
                textRectHeight = 0;
            }
            else
            {
                if (_verticalAlignment !== CPTopVerticalTextAlignment)
                {
                    if (!_textSize)
                    {
                        if (_lineBreakMode === CPLineBreakByCharWrapping ||
                            _lineBreakMode === CPLineBreakByWordWrapping)
                        {
                            _textSize = [_text sizeWithFont:_font inWidth:textRectWidth];

                            if (_usesSingleLineMode)
                                _textSize.height = [_font defaultLineHeightForFont];
                        }
                        else
                        {
                            _textSize = [_text sizeWithFont:_font];

                            // Account for possible fractional pixels at right edge
                            _textSize.width += 1;
                        }

                        // Account for possible fractional pixels at bottom edge
                        _textSize.height += 1;
                    }

                    if (_verticalAlignment === CPCenterVerticalTextAlignment)
                    {
                        // Since we added +1 px height above to show fractional pixels on the bottom, we have to remove that when calculating vertical centre.
                        textRectY = textRectY + (textRectHeight - _textSize.height + 1.0) / 2.0;
                        textRectHeight = _textSize.height;
                    }

                    else // if (_verticalAlignment === CPBottomVerticalTextAlignment)
                    {
                        textRectY = textRectY + textRectHeight - _textSize.height;
                        textRectHeight = _textSize.height;
                    }
                }
            }

            textStyle.top = ROUND(textRectY) + "px";
            textStyle.left = ROUND(textRectX) + "px";
            textStyle.width = MAX(CEIL(textRectWidth), 0) + "px";
            textStyle.height = MAX(CEIL(textRectHeight), 0) + "px";
            textStyle.verticalAlign = @"top";

            if (shadowStyle)
            {
                if (_flags & _CPImageAndTextViewTextShadowColorChangedFlag)
                    shadowStyle.color = [_textShadowColor cssString];

                shadowStyle.top = ROUND(textRectY + _textShadowOffset.height) + "px";
                shadowStyle.left = ROUND(textRectX + _textShadowOffset.width) + "px";
                shadowStyle.width = MAX(CEIL(textRectWidth), 0) + "px";
                shadowStyle.height = MAX(CEIL(textRectHeight), 0) + "px";
            }
        }
    }

    /*
        The view waited for an image only when it received it, outside layout. A dynamic image
        that resolved to a loading image in this view's appearance, after a change of appearance
        or after a notification for another appearance's image, left the view without the
        picture. Layout resolves the image in this view's appearance, so the view waits here.
    */
    if (_flags & _CPImageAndTextViewImageChangedFlag)
        [self _waitForImageIfLoading];

    _flags = 0;
}

- (void)sizeToFit
{
    if ((_imagePosition !== CPImageOnly) && [_text length] > 0 && !_textSize)
        _textSize = _CPImageAndTextViewTextSize(_text, _font);

    [self setFrameSize:_CPImageAndTextViewContentSize(_image, _imagePosition, _imageOffset, _text, _font, _textSize)];
}

- (void)setFrameSize:(CGSize)aSize
{
    // If we're applying line breaks the height of the text size might change as a result of the bounds changing.
    if ((_lineBreakMode === CPLineBreakByCharWrapping || _lineBreakMode === CPLineBreakByWordWrapping) && aSize.width !== [self frameSize].width)
        _textSize = nil;

    [super setFrameSize:aSize];
}

- (void)setSelectedRange:(CPRange)aRange
{
    if (!CPDOMAvailable) return;

    if (_DOMTextElement)
        [[[self window] platformWindow] setSelectedRange:aRange inElement:_DOMTextElement];
}

@end

/*
    The size of the text drawn by an _CPImageAndTextView, accounting for fractional pixels.
*/
var _CPImageAndTextViewTextSize = function(aText, aFont)
{
    var textSize = [aText sizeWithFont:aFont || [CPFont systemFontOfSize:0]];

    // Account for fractional pixels
    textSize.width += 1;
    textSize.height += 1;

    return textSize;
};

/*
    The size of the content (image and text) of an _CPImageAndTextView configured with the given values,
    i.e. the size set by -sizeToFit. aTextSize is optional: it is computed from aText and aFont when missing.
*/
_CPImageAndTextViewContentSize = function(anImage, anImagePosition, anImageOffset, aText, aFont, aTextSize)
{
    var size = CGSizeMakeZero();

    if ((anImagePosition !== CPNoImage) && anImage)
    {
        var imageSize = [anImage size];

        size.width += imageSize.width;
        size.height += imageSize.height;
    }

    if ((anImagePosition !== CPImageOnly) && [aText length] > 0)
    {
        var textSize = aTextSize || _CPImageAndTextViewTextSize(aText, aFont);

        if (!anImage || anImagePosition === CPImageOverlaps)
        {
            size.width = MAX(size.width, textSize.width);
            size.height = MAX(size.height, textSize.height);
        }
        else if (anImagePosition === CPImageLeft || anImagePosition === CPImageRight)
        {
            size.width += textSize.width + anImageOffset;
            size.height = MAX(size.height, textSize.height);
        }
        else if (anImagePosition === CPImageAbove || anImagePosition === CPImageBelow)
        {
            size.width = MAX(size.width, textSize.width);
            size.height += textSize.height + anImageOffset;
        }
    }

    return size;
};
