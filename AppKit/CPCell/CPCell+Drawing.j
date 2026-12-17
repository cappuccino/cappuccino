/*
 *  CPCell+Drawing.j
 *  AppKit
 *
 *  Created by David Richardson on 2026-12-08.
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

@import <Foundation/CPNotificationCenter.j>

@import "CPCellCore.j"
@import "CPImage.j"
@import "CPPlatformString.j"

/*
    2026-12-08: Drawing model (decided 2026-12-06 and 2026-12-08). A cell is
    not a view and owns no DOM elements. -drawWithFrame:inView: creates or
    updates elements that belong to the view it is given, one set for each
    cell, and keeps them for the next call, so a drawing updates elements
    and does not rebuild them. A view keeps the elements of a cell until it
    calls -_removeCellDrawingElementsForCell:, which a control does when it
    no longer shows the cell.

    A change to the cell asks the view to lay out again; a control draws its
    cells from -layoutSubviews. Cappuccino controls build their DOM in
    layout, and -drawRect: would add a canvas to the view.

    Without a DOM (the unit tests), the elements are plain objects with the
    same style properties, so that the drawing can be inspected.
*/

/*
    For each view, the drawing elements of each cell: view -> { cell UID ->
    { name -> element } }. A WeakMap does not keep a view alive, and needs
    no instance variable in CPView.
*/
var CPCellDrawingElements = new WeakMap();

function _CPCellCreateElement(aTagName)
{
    var element;

    if (CPDOMAvailable)
        element = document.createElement(aTagName);
    else
        element = { tagName: aTagName.toUpperCase(), style: {}, textContent: "", src: "" };

    /*
        2026-12-08: Each element is placed in the coordinates of the view.
        A border is drawn inside the frame of the cell, so the frame keeps
        its size with or without a border.
    */
    element.style.position = "absolute";
    element.style.boxSizing = "border-box";

    return element;
}

function _CPCellSetElementFrame(anElement, aFrame)
{
    var style = anElement.style;

    style.left = Math.round(CGRectGetMinX(aFrame)) + "px";
    style.top = Math.round(CGRectGetMinY(aFrame)) + "px";
    style.width = Math.max(0.0, Math.round(CGRectGetWidth(aFrame))) + "px";
    style.height = Math.max(0.0, Math.round(CGRectGetHeight(aFrame))) + "px";
    style.display = "";
}

function _CPCellHideElement(anElement)
{
    if (anElement)
        anElement.style.display = "none";
}

var CPCellEllipsis = "…";

/*
    Returns the user-perceived characters of aString, so that truncation
    does not split a character that is made of several code points.
*/
function _CPCellTextUnits(aString)
{
    if (typeof Intl !== "undefined" && Intl.Segmenter)
        return Array.from(new Intl.Segmenter(undefined, { granularity: "grapheme" }).segment(aString), function(aSegment)
        {
            return aSegment.segment;
        });

    return Array.from(aString);
}

/*
    2026-12-08: CSS draws an ellipsis only at the tail of a line
    (text-overflow). AppKit also truncates at the head and in the middle;
    Cappuccino covers the gap: it measures the text with aMeasure and
    replaces the characters that do not fit with an ellipsis. The ellipsis
    goes before the kept tail (head), or between the kept head and tail
    (middle); the head keeps the extra character of an odd count. A binary
    search finds the longest string that fits in aWidth. If not even the
    ellipsis fits, the ellipsis is returned and clips.

    @param aString the text
    @param aWidth the width available
    @param aMode CPLineBreakByTruncatingHead or CPLineBreakByTruncatingMiddle
    @param aMeasure a function that returns the width of a string
*/
function _CPCellTruncatedString(aString, aWidth, aMode, aMeasure)
{
    if (!aString || aMeasure(aString) <= aWidth)
        return aString;

    var units = _CPCellTextUnits(aString),
        count = units.length,
        candidate = function(keptCount)
        {
            if (aMode === CPLineBreakByTruncatingHead)
                return CPCellEllipsis + units.slice(count - keptCount).join("");

            var headCount = Math.ceil(keptCount / 2),
                tailCount = keptCount - headCount;

            return units.slice(0, headCount).join("") + CPCellEllipsis + units.slice(count - tailCount).join("");
        },
        low = 1,
        high = count - 1,
        best = CPCellEllipsis;

    while (low <= high)
    {
        var middle = (low + high) >> 1,
            string = candidate(middle);

        if (aMeasure(string) <= aWidth)
        {
            best = string;
            low = middle + 1;
        }
        else
            high = middle - 1;
    }

    return best;
}

/*
    Sets the CSS of anElement for a line break mode. Truncation at the head
    and in the middle is done on the text itself (_CPCellTruncatedString),
    so the CSS clips those modes.

    2026-12-08: With a wrapping mode, truncatesLastVisibleLine ends the last
    line that fits with an ellipsis. CSS does this with line-clamp, which
    needs the number of lines: the height of the text divided by the line
    height of the font. Without a line height (no DOM) the text clips.
*/
function _CPCellApplyLineBreakMode(anElement, aMode, isSingleLine, truncatesLastLine, aLineCount)
{
    var style = anElement.style,
        wraps = !isSingleLine && (aMode === CPLineBreakByWordWrapping || aMode === CPLineBreakByCharWrapping);

    style.overflow = "hidden";
    style.display = "";
    style.webkitBoxOrient = "";
    style.webkitLineClamp = "";

    if (wraps)
    {
        style.whiteSpace = "pre-wrap";
        style.wordBreak = aMode === CPLineBreakByCharWrapping ? "break-all" : "normal";
        style.overflowWrap = "break-word";
        style.textOverflow = "clip";

        if (truncatesLastLine && aLineCount > 0)
        {
            style.display = "-webkit-box";
            style.webkitBoxOrient = "vertical";
            style.webkitLineClamp = String(aLineCount);
            style.textOverflow = "ellipsis";
        }

        return;
    }

    style.whiteSpace = "pre";
    style.wordBreak = "normal";
    style.overflowWrap = "normal";
    style.textOverflow = aMode === CPLineBreakByTruncatingTail ? "ellipsis" : "clip";
}

/*
    2026-12-08: CSS colours. A theme can give a colour as CSS dictionaries
    (colorWithCSSDictionary:), as Aristo3 does for bezels: the main
    dictionary styles the element itself, and the "before" and "after"
    dictionaries style its ::before and ::after pseudo-elements. A view
    applies such a colour to its own element with
    -[CPColor applyCSSColorForView:onDOMElement:styleNode:previousState:],
    which styles the pseudo-elements through one class and one <style>
    node per view. A cell element is not a view, and one view holds the
    elements of several cells, so the cell applies the colour itself:
    - The main dictionary goes on the element. The values that it replaces
      are kept on the element and put back before the next colour applies,
      as the view does, so a property of an earlier colour never stays.
    - The pseudo-elements get a class of the element's own and a <style>
      node in the view. A colour without them removes both. Removing the
      cell's elements removes them too.
    Implication: each element with a pseudo-element colour adds one <style>
    node to its view.
*/
var CPCellPseudoStyleCount = 0;

/*
    Puts back the style values that the last CSS colour replaced.
*/
function _CPCellRestoreCSSColor(anElement)
{
    var previousState = anElement._CPCellCSSPreviousState || [];

    for (var i = previousState.length - 1; i >= 0; i--)
        anElement.style[previousState[i][0]] = previousState[i][1];

    anElement._CPCellCSSPreviousState = [];
}

/*
    Removes the pseudo-element class and <style> node of anElement.
*/
function _CPCellRemovePseudoStyle(anElement)
{
    var styleNode = anElement._CPCellPseudoStyleNode,
        className = anElement._CPCellPseudoClassName;

    if (styleNode && styleNode.parentNode)
        styleNode.parentNode.removeChild(styleNode);

    if (className)
    {
        if (anElement.classList)
            anElement.classList.remove(className);
        else
            anElement.className = "";
    }

    anElement._CPCellPseudoStyleNode = nil;
    anElement._CPCellPseudoClassName = nil;
    anElement._CPCellPseudoStyleText = nil;
}

/*
    Returns the CSS rule for one pseudo-element of aClassName.
*/
function _CPCellPseudoStyleRule(aClassName, aPseudoElement, aDictionary)
{
    var rule = "." + aClassName + "::" + aPseudoElement + " { ";

    [aDictionary enumerateKeysAndObjectsUsingBlock:function(aKey, aValue, stop)
    {
        rule += aKey + ": " + _CPCSSValueString(aValue) + "; ";
    }];

    return rule + "} ";
}

/*
    Applies the CSS-dictionary colour aColor to anElement, which belongs to
    aView.
*/
function _CPCellApplyCSSColor(anElement, aColor, aView)
{
    _CPCellRestoreCSSColor(anElement);

    var previousState = anElement._CPCellCSSPreviousState;

    [[aColor cssDictionary] enumerateKeysAndObjectsUsingBlock:function(aKey, aValue, stop)
    {
        previousState.push([aKey, anElement.style[aKey]]);
        anElement.style[aKey] = _CPCSSValueString(aValue);
    }];

    var beforeDictionary = [aColor cssBeforeDictionary],
        afterDictionary = [aColor cssAfterDictionary];

    if (![beforeDictionary count] && ![afterDictionary count])
    {
        _CPCellRemovePseudoStyle(anElement);
        return;
    }

    var className = anElement._CPCellPseudoClassName || ("CPCellPseudo" + (++CPCellPseudoStyleCount)),
        styleText = "";

    if ([beforeDictionary count])
        styleText += _CPCellPseudoStyleRule(className, "before", beforeDictionary);

    if ([afterDictionary count])
        styleText += _CPCellPseudoStyleRule(className, "after", afterDictionary);

    anElement._CPCellPseudoClassName = className;
    anElement._CPCellPseudoStyleText = styleText;

    if (anElement.classList)
        anElement.classList.add(className);
    else
        anElement.className = className;

    var parentElement = aView._DOMElement;

    if (!CPDOMAvailable || !parentElement)
        return;

    var styleNode = anElement._CPCellPseudoStyleNode;

    if (!styleNode)
    {
        styleNode = document.createElement("style");
        parentElement.insertBefore(styleNode, parentElement.firstChild);
        anElement._CPCellPseudoStyleNode = styleNode;
    }

    styleNode.textContent = styleText;
}

/*
    Applies the plain colour aColor to anElement as its background (a
    bezel) or as a one-point border.
*/
function _CPCellApplyPlainColor(anElement, aColor, asBezel)
{
    _CPCellRestoreCSSColor(anElement);
    _CPCellRemovePseudoStyle(anElement);

    var cssString = [aColor cssString];

    anElement.style.background = asBezel ? cssString : "";
    anElement.style.border = asBezel ? "" : "1px solid " + cssString;
}

/*
    Draws anImage in aFrame of aView, in the element named aName that aView
    keeps for aCell, and hides the element that the other kind of image
    would use.

    2026-12-09: An image is a bitmap or CSS-based (+[CPImage
    imageWithCSSDictionary:size:]), such as the mask icons of Aristo3. A
    bitmap is drawn by an <img> element; a CSS-based image by a <div>
    element that its CSS dictionaries style, as _CPImageAndTextView does.
    The two kinds need different elements, so the CSS-based element has
    the name aName + "-css". A CSS-based image styles the element through
    the same route as a CSS colour (_CPCellApplyCSSColor), because it
    offers the same three dictionaries; its ::before and ::after rules get
    a class of the element's own, so several images in one view do not
    share them.
*/
function _CPCellDrawImage(aView, aCell, aName, anImage, aFrame)
{
    var isCSSBased = [anImage isCSSBased],
        element = [aView _cellDrawingElement:(isCSSBased ? aName + @"-css" : aName) forCell:aCell tagName:(isCSSBased ? @"div" : @"img")];

    _CPCellHideElement([aView _cellDrawingElement:(isCSSBased ? aName : aName + @"-css") forCell:aCell]);

    if (isCSSBased)
        _CPCellRestoreCSSColor(element);

    _CPCellSetElementFrame(element, aFrame);

    if (isCSSBased)
        _CPCellApplyCSSColor(element, anImage, aView);
    else if (element.src !== [anImage filename])
        element.src = [anImage filename];
}

function _CPCellCSSTextAlign(anAlignment)
{
    switch (anAlignment)
    {
        case CPLeftTextAlignment:
            return "left";

        case CPRightTextAlignment:
            return "right";

        case CPCenterTextAlignment:
            return "center";

        case CPJustifiedTextAlignment:
            return "justify";

        /*
            2026-12-08: CPNaturalTextAlignment follows the writing
            direction of the text, which is what CSS "start" does.
        */
        default:
            return "start";
    }
}

/*
    Returns the CSS text shadow for aColor moved by anOffset, or none
    without a colour.

    2026-12-17: Cappuccino's themes give a text shadow as a colour and an
    offset, which CPControl declares; the views before cells drew it as a
    sharp copy of the text, moved by the offset. A CSS text shadow without
    blur draws the same copy beneath the text.
*/
function _CPCellCSSTextShadow(aColor, anOffset)
{
    if (!aColor)
        return "";

    var offset = anOffset || CGSizeMakeZero();

    return offset.width + "px " + offset.height + "px 0px " + [aColor cssString];
}

@implementation CPView (CPCellDrawing)

/*
    Returns the element named aName that the view keeps for aCell, or nil.
*/
- (DOMElement)_cellDrawingElement:(CPString)aName forCell:(CPCell)aCell
{
    var elements = CPCellDrawingElements.get(self),
        elementsForCell = elements && elements[[aCell UID]];

    return (elementsForCell && elementsForCell[aName]) || nil;
}

/*
    Returns the elements that the view keeps for aCell, as an object from name to element, or
    nil. A cell that moves its drawing as a whole, such as a path cell that animates a change
    of layout, reaches every element through it.
*/
- (Object)_cellDrawingElementsForCell:(CPCell)aCell
{
    var elements = CPCellDrawingElements.get(self);

    return (elements && elements[[aCell UID]]) || nil;
}

/*
    Returns the element named aName that the view keeps for aCell, and
    creates it if it does not exist. A new element goes in front of the
    view's own drawing and behind its subviews.
*/
- (DOMElement)_cellDrawingElement:(CPString)aName forCell:(CPCell)aCell tagName:(CPString)aTagName
{
    var element = [self _cellDrawingElement:aName forCell:aCell];

    if (element)
        return element;

    var elements = CPCellDrawingElements.get(self);

    if (!elements)
    {
        elements = {};
        CPCellDrawingElements.set(self, elements);
    }

    var uid = [aCell UID],
        elementsForCell = elements[uid] || (elements[uid] = {});

    element = _CPCellCreateElement(aTagName);
    elementsForCell[aName] = element;

    /*
        2026-12-08: A cell draws the view's own content, as -drawRect: does
        in AppKit, and subviews draw over the content of their superview. So
        the element goes before the first subview element.
    */
    var parentElement = self._DOMElement;

    if (CPDOMAvailable && parentElement)
    {
        var subviews = [self subviews],
            before = nil;

        for (var i = 0, count = [subviews count]; i < count && !before; i++)
        {
            var subviewElement = subviews[i]._DOMElement;

            if (subviewElement && subviewElement.parentNode === parentElement)
                before = subviewElement;
        }

        if (before)
            parentElement.insertBefore(element, before);
        else
            parentElement.appendChild(element);
    }

    return element;
}

/*
    Removes the elements that the view keeps for aCell. A control calls this
    when it no longer shows the cell.
*/
- (void)_removeCellDrawingElementsForCell:(CPCell)aCell
{
    var elements = CPCellDrawingElements.get(self),
        uid = [aCell UID],
        elementsForCell = elements && elements[uid];

    if (!elementsForCell)
        return;

    for (var name in elementsForCell)
    {
        if (!elementsForCell.hasOwnProperty(name))
            continue;

        var element = elementsForCell[name];

        _CPCellRemovePseudoStyle(element);

        if (CPDOMAvailable && element.parentNode)
            element.parentNode.removeChild(element);
    }

    delete elements[uid];
}

/*
    Lays the view out again when an image that a cell draws has loaded.
*/
- (void)_cellImageDidLoad:(CPNotification)aNotification
{
    [[CPNotificationCenter defaultCenter] removeObserver:self name:CPImageDidLoadNotification object:[aNotification object]];
    [self setNeedsLayout];
}

@end

@implementation CPCell (Drawing)

/*!
    Draws the border or bezel of the cell, then its interior, in aView. The
    cell becomes the control view of an action cell.
    @param aFrame the frame of the cell in the coordinates of aView
    @param aView the view in which to draw
*/
- (void)drawWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    if (!aView)
        return;

    [self setControlView:aView];

    /*
        2026-12-08: Named colours, in the theme values and in CSS
        dictionaries, resolve in the current drawing appearance. The cell
        draws in the appearance and theme of the view, as a view does in
        its own layout (_CPViewBeginDrawing), so it matches the view also
        when it is drawn outside the view's layout.
    */
    var cell = self,
        previousDrawingValues = _CPViewBeginDrawing(aView);

    try
    {
        [self _performWithActiveView:aView function:function()
        {
            [cell _drawBorderWithFrame:aFrame inView:aView];
            [cell drawInteriorWithFrame:aFrame inView:aView];
        }];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

/*!
    Draws the interior of the cell in aView: the title of a text cell or
    the image of an image cell. A null cell draws nothing.
    @param aFrame the frame of the cell in the coordinates of aView
    @param aView the view in which to draw
*/
- (void)drawInteriorWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    if (!aView)
        return;

    /*
        2026-12-08: A control can call this method without
        -drawWithFrame:inView: (AppKit's -[NSControl drawCellInside:] does),
        so it also draws in the appearance and theme of the view. The two
        nest safely.
    */
    var cell = self,
        previousDrawingValues = _CPViewBeginDrawing(aView);

    try
    {
        [self _performWithActiveView:aView function:function()
        {
            var type = [cell type];

            /*
                2026-12-08: While a field editor edits the text, the editor
                draws it over the title rectangle. The cell hides its own title
                in that view, where it would show through an editor without a
                background. Other views that draw the cell still show it.

                2026-12-17: A cell can draw its title under the editor when
                the title is not the text being edited (see
                -_drawsTitleWhileEditing), as a text field cell does with
                its placeholder.
            */
            if (type === CPTextCellType && (![cell _isEditingTextInView:aView] || [cell _drawsTitleWhileEditing]))
                [cell _drawTitleWithFrame:[cell titleRectForBounds:aFrame] inView:aView];
            else
                _CPCellHideElement([aView _cellDrawingElement:@"title" forCell:cell]);

            if (type === CPImageCellType)
                [cell _drawImageWithFrame:[cell imageRectForBounds:aFrame] inView:aView];
            else
            {
                _CPCellHideElement([aView _cellDrawingElement:@"image" forCell:cell]);
                _CPCellHideElement([aView _cellDrawingElement:@"image-css" forCell:cell]);
            }
        }];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

/*
    Draws the border or the bezel from the theme of the view.

    2026-12-08: NSCell draws its own border and bezel. In Cappuccino the
    look comes from the theme (decided 2026-12-08): the bezel uses the
    view's "bezel-color" and the border its "border-color", in the theme
    state of the cell. A view without the attribute, or without a value for
    it, gets no border or bezel. Apple documents that a cell has a border or
    a bezel, not both.
*/
- (void)_drawBorderWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var isBezeled = [self isBezeled],
        color = isBezeled ? [self _themeValueForAttribute:@"bezel-color" inView:aView]
                          : ([self isBordered] ? [self _themeValueForAttribute:@"border-color" inView:aView] : nil);

    if (!color)
    {
        _CPCellHideElement([aView _cellDrawingElement:@"border" forCell:self]);
        return;
    }

    var element = [aView _cellDrawingElement:@"border" forCell:self tagName:@"div"];

    /*
        2026-12-08: The values that the last CSS colour replaced go back
        before the frame is set. A dictionary that set a frame property
        would otherwise get the frame of its own drawing back, which is
        stale; this way the current frame always wins.
    */
    _CPCellRestoreCSSColor(element);
    _CPCellSetElementFrame(element, aFrame);

    if ([color isCSSBased])
    {
        /*
            The CSS dictionary gives the whole look, border included, so
            the plain background and border of an earlier colour go first.
        */
        element.style.background = "";
        element.style.border = "";
        _CPCellApplyCSSColor(element, color, aView);
    }
    else
        _CPCellApplyPlainColor(element, color, isBezeled);
}

/*
    Returns YES if the cell draws its title while a field editor edits its
    text in the view. CPCell returns NO: the editor draws the text.
*/
- (BOOL)_drawsTitleWhileEditing
{
    return NO;
}

/*
    Returns the string that a text cell draws and measures as its title.
    CPCell returns its string value.

    2026-12-10: A subclass can show another string in its place, as
    CPTextFieldCell shows its placeholder while the cell is empty; drawing
    and measuring then agree.
*/
- (CPString)_titleString
{
    return [self stringValue];
}

/*
    Returns the height of one line of the title: the line height of the
    font, or 0 where there is no DOM to measure it.
*/
- (float)_titleLineHeight
{
    var font = [self font];

    return (font && [font defaultLineHeightForFont]) || 0.0;
}

/*
    Returns the height of aString wrapped at aWidth in the font of the
    cell, or 0 where there is no DOM to measure it.
*/
- (float)_titleHeightOfString:(CPString)aString forWidth:(float)aWidth
{
    return [CPPlatformString sizeOfString:aString withFont:[self font] forWidth:aWidth].height || 0.0;
}

/*
    Returns the frame of the title's text in aFrame, placed by the view's
    "vertical-alignment" in the theme state of the cell.

    2026-12-17: Canonical AppKit's NSCell draws its text at the top of the
    title rectangle; Cappuccino's themes centre the text of most controls
    with "vertical-alignment", which CPControl declares. At the top, the
    text keeps the whole rectangle, as before. Centred or at the bottom,
    the text gets its own height: one line, or the height of the wrapped
    text, and is placed in the middle or at the bottom of the rectangle.
    Text taller than the rectangle starts at its top and clips at its
    bottom. Where the line height is unknown the text stays at the top.
*/
- (CGRect)_titleTextFrameInRect:(CGRect)aFrame inView:(CPView)aView string:(CPString)aString lineHeight:(float)aLineHeight wraps:(BOOL)shouldWrap
{
    var alignment = [self _themeValueForAttribute:@"vertical-alignment" inView:aView] || CPTopVerticalTextAlignment;

    if (alignment === CPTopVerticalTextAlignment || aLineHeight <= 0.0)
        return CGRectMakeCopy(aFrame);

    var height = CGRectGetHeight(aFrame),
        textHeight = shouldWrap ? ([self _titleHeightOfString:aString forWidth:CGRectGetWidth(aFrame)] || aLineHeight) : aLineHeight;

    textHeight = Math.min(textHeight, height);

    var offset = alignment === CPCenterVerticalTextAlignment ? (height - textHeight) / 2.0 : height - textHeight;

    return CGRectMake(CGRectGetMinX(aFrame), CGRectGetMinY(aFrame) + offset, CGRectGetWidth(aFrame), textHeight);
}

/*
    Draws the title string of a text cell in aFrame.
*/
- (void)_drawTitleWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var element = [aView _cellDrawingElement:@"title" forCell:self tagName:@"div"],
        style = element.style;

    var font = [self font],
        mode = [self lineBreakMode],
        isSingleLine = [self usesSingleLineMode],
        wraps = !isSingleLine && (mode === CPLineBreakByWordWrapping || mode === CPLineBreakByCharWrapping),
        string = [self _titleString],
        lineHeight = [self _titleLineHeight],
        lineCount = lineHeight > 0.0 ? Math.max(1, Math.floor(CGRectGetHeight(aFrame) / lineHeight)) : 0;

    _CPCellSetElementFrame(element, [self _titleTextFrameInRect:aFrame inView:aView string:string lineHeight:lineHeight wraps:wraps]);

    /*
        2026-12-08: The truncated text is kept with its inputs, so that a
        drawing with the same text, width, mode and font measures nothing.
        A highlight lays the view out again; it must stay cheap.
    */
    if (mode === CPLineBreakByTruncatingHead || mode === CPLineBreakByTruncatingMiddle)
    {
        var width = CGRectGetWidth(aFrame),
            key = [string, width, mode, [font cssString]].join("\u0000");

        if (element._CPCellTruncationKey !== key)
        {
            element._CPCellTruncationKey = key;
            element._CPCellTruncatedString = _CPCellTruncatedString(string, width, mode, function(aString)
            {
                return [CPPlatformString sizeOfString:aString withFont:font forWidth:0].width;
            });
        }

        string = element._CPCellTruncatedString;
    }
    else
        element._CPCellTruncationKey = nil;

    element.textContent = string;

    style.font = [font cssString];

    /*
        2026-12-17: The line box is as tall as the measured line height by
        which the text frame was placed. The CSS font shorthand sets the
        line height to "normal", which the browser computes from the font's
        metrics with fractions, while the measured line height is a whole
        number of pixels; without this, the line box and the frame placed
        around it would differ by the fraction. The browser centres the
        glyphs in their line box, so they are centred in the text frame.
    */
    style.lineHeight = lineHeight > 0.0 ? lineHeight + "px" : "";
    style.color = [[self _textColorInView:aView] cssString];
    style.textShadow = _CPCellCSSTextShadow([self _themeValueForAttribute:@"text-shadow-color" inView:aView],
                                            [self _themeValueForAttribute:@"text-shadow-offset" inView:aView]);
    style.textAlign = _CPCellCSSTextAlign([self alignment]);
    style.direction = [self baseWritingDirection] === CPWritingDirectionRightToLeft ? "rtl" : ([self baseWritingDirection] === CPWritingDirectionLeftToRight ? "ltr" : "");

    _CPCellApplyLineBreakMode(element, mode, isSingleLine, [self truncatesLastVisibleLine], lineCount);
}

/*
    Returns the colour of the text of the cell in aView.

    2026-12-08: NSCell has no text colour property. The colour is the
    view's "text-color" in the theme state of the cell. Without it, Apple
    documents that the text of a disabled cell is grey, and that a text
    cell can draw its text white on an emphasized background.
*/
- (CPColor)_textColorInView:(CPView)aView
{
    var themeColor = [self _themeValueForAttribute:@"text-color" inView:aView];

    if (themeColor)
        return themeColor;

    if (![self isEnabled])
        return [CPColor disabledControlTextColor];

    if ([self interiorBackgroundStyle] === CPBackgroundStyleEmphasized)
        return [CPColor alternateSelectedControlTextColor];

    return [CPColor controlTextColor];
}

/*
    Draws the image of an image cell, centred in aFrame at its own size.

    2026-12-08: Apple documents that an image cell draws its image centred
    in its frame. NSCell has no image scaling; subclasses that scale draw
    the image themselves. An image that has not loaded has no size yet: the
    view lays out again when it loads. A CSS-based image is drawn too (see
    _CPCellDrawImage).
*/
- (void)_drawImageWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var image = [self image];

    if (!image)
    {
        _CPCellHideElement([aView _cellDrawingElement:@"image" forCell:self]);
        _CPCellHideElement([aView _cellDrawingElement:@"image-css" forCell:self]);
        return;
    }

    if ([image loadStatus] !== CPImageLoadStatusCompleted)
        [[CPNotificationCenter defaultCenter] addObserver:aView selector:@selector(_cellImageDidLoad:) name:CPImageDidLoadNotification object:image];

    _CPCellDrawImage(aView, self, @"image", image, [self _imageFrameInRect:aFrame]);
}

/*
    Returns the frame of the image of the cell, centred in aRect at the
    image's own size.
*/
- (CGRect)_imageFrameInRect:(CGRect)aRect
{
    var size = [[self image] size] || CGSizeMakeZero();

    return CGRectMake(CGRectGetMidX(aRect) - size.width / 2.0,
                      CGRectGetMidY(aRect) - size.height / 2.0,
                      size.width,
                      size.height);
}

/*!
    Draws the cell in an expansion frame. CPCell calls
    -drawWithFrame:inView:.
    @param aFrame the frame in which to draw
    @param aView the view in which to draw; it can differ from the view in
    which the cell usually appears
*/
- (void)drawWithExpansionFrame:(CGRect)aFrame inView:(CPView)aView
{
    [self drawWithFrame:aFrame inView:aView];
}

/*!
    Sets whether the cell is highlighted and asks the view to draw the cell
    again. A disabled cell cannot be highlighted.
    @param shouldHighlight YES to highlight the cell, NO to remove the
    highlight
*/
- (void)highlight:(BOOL)shouldHighlight withFrame:(CGRect)aFrame inView:(CPView)aView
{
    shouldHighlight = !!shouldHighlight;

    if (shouldHighlight && ![self isEnabled])
        return;

    if (shouldHighlight === [self isHighlighted])
        return;

    /*
        2026-12-08: Apple documents that this method redraws the cell. A
        control draws its cells in layout (see the drawing model above), so
        the cell asks the view to lay out again. A nil view does nothing.
    */
    [self setHighlighted:shouldHighlight];
    [aView setNeedsLayout];
}

/*!
    Returns the colour of the selection highlight of the cell. CPCell
    returns +[CPColor selectedControlColor].
*/
- (CPColor)highlightColorWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    return [CPColor selectedControlColor];
}

/*!
    Recalculates the geometry of the cell. CPCell does nothing.
*/
- (void)calcDrawInfo:(CGRect)aRect
{
}

/*!
    Returns the components of the image of the cell when it is dragged
    (CPDraggingImageComponent). CPCell returns an empty array; a subclass
    can return its own components.
    @param aFrame the frame of the cell in the coordinates of aView
    @param aView the view that shows the cell
*/
- (CPArray)draggingImageComponentsWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    /*
        2026-12-09: The components are deferred until Cappuccino has a
        cell-based drag source, such as a table, outline or matrix that
        draws cells and drags them through a drag session. No Cappuccino
        class calls this method yet: each drag source builds a view and
        drags it (-[CPView dragView:at:offset:event:pasteboard:source:slideBack:]).

        Canonical AppKit's NSCell returns one component with the icon key,
        at aFrame, whose contents are an image of the whole cell. Subclasses
        such as NSButtonCell return an icon and a label component at the
        frames of the image and the text. Apple's header documents "up to
        two" components, so an empty array meets the declared contract. It
        differs from what NSCell returns.

        A browser cannot make an image of CSS-drawn elements, such as a
        bezel. The likely form, which a real caller must confirm, is one
        icon component at aFrame whose contents are a new view in which a
        copy of the cell draws. The view must be of the class of aView and
        take its effective theme and appearance, because the bezel and text
        colours come from the view's theme. A copy keeps the cell's control
        view unchanged.
    */
    return [];
}

@end
