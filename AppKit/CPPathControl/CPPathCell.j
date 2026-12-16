/*
 *  CPPathCell.j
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

@import <Foundation/CPURL.j>

@import "CPActionCell.j"
@import "CPPlatformString.j"
@import "CPPathControl_Constants.j"
@import "CPPathComponentCell.j"
@import "CPMenu.j"
@import "CPMenuItem.j"
@import "CPOpenPanel.j"
@import "CPWorkspace.j"

@class CPAttributedString
@class CPColor
@class CPEvent
@class _CPMenuWindow
@class _CPMenuItemStandardView

/* The title of the pop-up style's item that chooses a new path */
var CPPathCellChooseTitle = @"Choose…";

/* How long a shortened component takes to expand under the pointer, or to shrink again */
var CPPathCellExpansionDuration = @"0.15s";

/*!
    @ingroup appkit
    @class CPPathCell

    The cell of a path control. It keeps a path component cell for each
    component of the path, and draws and tracks them in the standard or the
    pop-up style.
*/
/*
    2026-12-10: The defaults are canonical AppKit's (macOS 27.3, by probe):
    the standard style, no allowed types (all are allowed), no background
    colour (the light blue that Apple's header describes is no longer
    drawn), no placeholder, no components; the action is sent on the
    release, CPCell's default.

    The path, by probe:
    - The object value is the path: a URL, a string, or nil. A URL gives one
      component for each element of its path, titled with the element and
      holding the URL of the path up to it; the last holds the URL itself.
      There is no component for the host of a web URL. A string is split on
      "/", empty elements dropped, and each component holds the URL "///"
      followed by the path up to it, as canonical AppKit makes it. The
      object value stays the string, and -URL makes a URL from it. nil
      clears the path. Any other value raises.
    - For a file URL, canonical AppKit begins with a component for the
      volume, named as the Finder names it, with the system's icons for
      every component. A web application has no file system: Cappuccino
      shows the elements of the path only, without images.
    - Setting the component cells does not change the object value: the
      value stays the path last set.
    - A copy copies the component cells. Coding keeps them, with the style.
*/
@implementation CPPathCell : CPActionCell
{
    CPPathStyle             _pathStyle;
    CPArray                 _allowedTypes;
    id <CPPathCellDelegate> _delegate;
    CPArray                 _pathComponentCells;
    CPPathComponentCell     _clickedPathComponentCell;
    SEL                     _doubleAction;
    CPColor                 _backgroundColor;
    CPString                _placeholderString;
    CPAttributedString      _placeholderAttributedString;

    /* The number of separators last drawn, so that extra ones are hidden */
    int                     _drawnSeparatorCount;

    /* The click count of the press being tracked */
    int                     _trackingClickCount;

    /* The pop-up style's last menu: its component items, each with its
       component cell, and the view it opened in. They are kept until the
       next menu is built, so that an item's action finds its component
       whenever the menu sends it. */
    CPArray                 _popUpMenuComponentItems;
    CPView                  _popUpMenuView;

    /* The component expanded under the pointer, and whether the next
       drawing animates the change of layout */
    CPPathComponentCell     _expandedComponentCell;
    BOOL                    _animatesNextLayout;
}

/*!
    Returns the class of the component cells that the cell makes for a
    path. A subclass returns its own component cell class.
*/
+ (Class)pathComponentCellClass
{
    return [CPPathComponentCell class];
}

/*
    Sets the values that each initializer shares.
*/
- (void)_initCellDefaults
{
    [super _initCellDefaults];

    _pathStyle = CPPathStyleStandard;
    _allowedTypes = nil;
    _delegate = nil;
    _pathComponentCells = [];
    _clickedPathComponentCell = nil;
    _doubleAction = nil;
    _backgroundColor = nil;
    _placeholderString = nil;
    _placeholderAttributedString = nil;
}

/*!
    Initializes a path cell with no path. It is a text cell, with the
    system font.
*/
/*
    2026-12-14: Canonical AppKit's path cell is a text cell: its font is the
    system font (macOS 27.3, by probe), and it draws its placeholder in it.
    CPCell's -init makes a null cell, which has no font, so the placeholder
    was drawn in the browser's default font. The type is set directly:
    -setType: would give the cell CPCell's default title as its value,
    and a path cell's value is its path, empty here.
*/
- (id)init
{
    self = [super init];

    if (self)
        _type = CPTextCellType;

    return self;
}

// MARK: - Style and path

/*!
    Returns how the cell shows its path. The default is
    CPPathStyleStandard.
*/
- (CPPathStyle)pathStyle
{
    return _pathStyle;
}

- (void)setPathStyle:(CPPathStyle)aStyle
{
    _pathStyle = aStyle;
    [self _updateControlView];
}

/*!
    Returns the URL of the path: the object value if it is a URL, a URL
    made from it if it is a string, or nil.
*/
- (CPURL)URL
{
    var value = [self objectValue];

    if (!value)
        return nil;

    if (value.isa && [value isKindOfClass:CPURL])
        return value;

    return [CPURL URLWithString:value];
}

/*!
    Sets the path to the components of aURL, one component cell for each.
*/
- (void)setURL:(CPURL)aURL
{
    [self setObjectValue:aURL];
}

/*!
    Sets the path from a URL or a string, or clears it for nil.
    @param anObject a CPURL, a CPString or nil
    @throws CPInvalidArgumentException for any other value
*/
- (void)setObjectValue:(id)anObject
{
    var isURL = anObject && anObject.isa && [anObject isKindOfClass:CPURL],
        isString = anObject && anObject.isa && [anObject isKindOfClass:CPString];

    if (anObject && !isURL && !isString)
        [CPException raise:CPInvalidArgumentException reason:anObject + " should be a CPString or CPURL when calling setObjectValue: for CPPathCell"];

    [super setObjectValue:anObject];

    if (isURL)
        [self _setComponentCellsWithTitles:[self _titlesOfURL:anObject] URLs:[self _URLsOfURL:anObject]];
    else if (isString)
    {
        var titles = [self _elementsOfPath:anObject];

        [self _setComponentCellsWithTitles:titles URLs:titles.map(function(aTitle, anIndex)
        {
            return [CPURL URLWithString:@"///" + titles.slice(0, anIndex + 1).join(@"/")];
        })];
    }
    else
        [self setPathComponentCells:[]];
}

/*
    Returns the non-empty elements of a path separated by "/".
*/
- (CPArray)_elementsOfPath:(CPString)aPath
{
    return (aPath || @"").split(@"/").filter(function(anElement)
    {
        return anElement.length > 0;
    });
}

/*
    Returns the titles of the components of aURL: the elements of its path,
    with percent escapes decoded.
*/
- (CPArray)_titlesOfURL:(CPURL)aURL
{
    return [self _elementsOfPath:[aURL path]].map(function(anElement)
    {
        try
        {
            return decodeURIComponent(anElement);
        }
        catch (anError)
        {
            return anElement;
        }
    });
}

/*
    Returns the URLs of the components of aURL: the path up to each
    element, resolved against aURL; the last is aURL itself.
*/
- (CPArray)_URLsOfURL:(CPURL)aURL
{
    var elements = [self _elementsOfPath:[aURL path]],
        count = elements.length;

    return elements.map(function(anElement, anIndex)
    {
        if (anIndex === count - 1)
            return aURL;

        return [[CPURL URLWithString:@"/" + elements.slice(0, anIndex + 1).join(@"/") relativeToURL:aURL] absoluteURL];
    });
}

/*
    Replaces the component cells with new ones, one for each title, each
    holding the URL at the same index.
*/
- (void)_setComponentCellsWithTitles:(CPArray)someTitles URLs:(CPArray)someURLs
{
    var cellClass = [[self class] pathComponentCellClass],
        cells = someTitles.map(function(aTitle, anIndex)
        {
            var cell = [[cellClass alloc] initTextCell:aTitle];

            [cell setURL:someURLs[anIndex]];

            return cell;
        });

    [self setPathComponentCells:cells];
}

/*!
    Returns the file types that may be dropped on the cell while it is
    editable, or nil for every type.
*/
- (CPArray)allowedTypes
{
    return _allowedTypes;
}

- (void)setAllowedTypes:(CPArray)someTypes
{
    _allowedTypes = someTypes ? [someTypes copy] : nil;
}

/*!
    Returns the delegate of the cell.
*/
- (id <CPPathCellDelegate>)delegate
{
    return _delegate;
}

- (void)setDelegate:(id <CPPathCellDelegate>)aDelegate
{
    _delegate = aDelegate;
}

// MARK: - Component cells

/*!
    Returns the component cells, one for each component of the path.
*/
- (CPArray)pathComponentCells
{
    return [_pathComponentCells copy];
}

/*!
    Sets the component cells. The cell keeps a copy of the array and the
    cells themselves, gives them its control view and control size, and
    keeps its object value.
*/
- (void)setPathComponentCells:(CPArray)someCells
{
    var oldCells = _pathComponentCells,
        oldView = [self controlView];

    _pathComponentCells = someCells ? [someCells copy] : [];

    /*
        A cell that leaves the path takes its drawing out of the view with
        it; the view would otherwise keep showing it.
    */
    if (oldView && [oldView respondsToSelector:@selector(_removeCellDrawingElementsForCell:)])
        for (var i = 0, count = oldCells.length; i < count; i++)
            if ([_pathComponentCells indexOfObjectIdenticalTo:oldCells[i]] === CPNotFound)
                [oldView _removeCellDrawingElementsForCell:oldCells[i]];
    _clickedPathComponentCell = nil;

    var controlView = [self controlView],
        controlSize = [self controlSize];

    for (var i = 0, count = _pathComponentCells.length; i < count; i++)
    {
        [_pathComponentCells[i] setControlView:controlView];
        [_pathComponentCells[i] setControlSize:controlSize];
        [_pathComponentCells[i] setEnabled:[self isEnabled]];
    }

    [self _updateControlView];
}

/*!
    Gives the component cells the cell's control view too.
*/
- (void)setControlView:(CPView)aView
{
    [super setControlView:aView];

    for (var i = 0, count = _pathComponentCells.length; i < count; i++)
        [_pathComponentCells[i] setControlView:aView];
}

/*!
    Sets whether the cell is enabled, and gives the state to the component
    cells, which draw their titles in the disabled colour.
*/
- (void)setEnabled:(BOOL)isEnabled
{
    [super setEnabled:isEnabled];

    for (var i = 0, count = _pathComponentCells.length; i < count; i++)
        [_pathComponentCells[i] setEnabled:isEnabled];
}

/*!
    Sets the control size, and gives it to the component cells, as
    canonical AppKit documents.
*/
- (void)setControlSize:(CPControlSize)aSize
{
    [super setControlSize:aSize];

    for (var i = 0, count = _pathComponentCells.length; i < count; i++)
        [_pathComponentCells[i] setControlSize:aSize];
}

// MARK: - Geometry

/*
    2026-12-10: Geometry, after canonical AppKit (macOS 27.3, by probe):
    - A component's width holds its image, its title and the space around
      them, and, for every component but the last, the separator after it;
      a component's rectangle includes its separator. The theme of the
      control view gives the measures: "component-inset", "image-size",
      "image-title-spacing", "separator-width" and
      "minimum-component-width".
    - When the components do not fit, they shrink in a fixed order, each
      to the minimum width, which shows the image only: first the middle
      ones from left to right, but not the one before the last; then the
      first; then the one before the last. The last keeps its width. When
      even that is not enough, the last is dropped (its rectangle is
      empty), and the one before it shrinks below the minimum to fill what
      remains.
    - The width of the control does not depend on the control size; the
      height does, and comes from the theme's "min-size".
    - In the pop-up style only the last component is laid out.
*/

/*
    Returns the width that aCell needs in aView: its image, its title, the
    space around them and, unless it is the last component, the separator.

    2026-12-10: The title gets one point more than it measures, as a
    segment's label does: rendered text can need a fraction of a pixel more
    than the measurement, and a title even that much too narrow is
    shortened with an ellipsis that takes whole letters with it.
*/
- (float)_naturalWidthOfComponentCell:(CPPathComponentCell)aCell isLast:(BOOL)isLast inView:(CPView)aView
{
    var inset = [self _themeValueForAttribute:@"component-inset" inView:aView] || CGInsetMakeZero(),
        title = [aCell stringValue],
        titleWidth = title ? Math.ceil(([CPPlatformString sizeOfString:title withFont:[aCell font] forWidth:0] || CGSizeMakeZero()).width) + 1.0 : 0.0,
        width = inset.left + titleWidth + inset.right;

    if ([aCell image])
    {
        var imageSize = [self _themeValueForAttribute:@"image-size" inView:aView] || CGSizeMakeZero();

        width += imageSize.width + (titleWidth > 0.0 ? ([self _themeValueForAttribute:@"image-title-spacing" inView:aView] || 0.0) : 0.0);
    }

    if (!isLast)
        width += [self _themeValueForAttribute:@"separator-width" inView:aView] || 0.0;

    return Math.ceil(width);
}

/*
    Returns the width that the title of an empty control needs in aView,
    measured as a component's title is, with the space around it.
*/
- (float)_naturalWidthOfEmptyTitleInView:(CPView)aView
{
    var inset = [self _themeValueForAttribute:@"component-inset" inView:aView] || CGInsetMakeZero(),
        title = [self _titleString],
        titleWidth = title ? Math.ceil(([CPPlatformString sizeOfString:title withFont:[self font] forWidth:0] || CGSizeMakeZero()).width) + 1.0 : 0.0;

    return Math.ceil(inset.left + titleWidth + inset.right);
}

/*
    Returns the widths of the components in a row anAvailableWidth points
    wide: their natural widths, shrunk in canonical AppKit's order when the
    row is too narrow. A dropped component has a width of 0.
*/
- (CPArray)_componentWidthsForAvailableWidth:(float)anAvailableWidth inView:(CPView)aView
{
    var cells = _pathComponentCells,
        count = cells.length,
        widths = [],
        minimums = [],
        minimumWidth = [self _themeValueForAttribute:@"minimum-component-width" inView:aView] || 0.0,
        total = 0.0;

    for (var i = 0; i < count; i++)
    {
        widths[i] = [self _naturalWidthOfComponentCell:cells[i] isLast:(i === count - 1) inView:aView];
        minimums[i] = cells[i] === _expandedComponentCell ? widths[i] : Math.min(widths[i], minimumWidth);
        total += widths[i];
    }

    var excess = total - anAvailableWidth;

    if (excess <= 0.0 || count === 0)
        return widths;

    var order = [];

    for (var i = 1; i < count - 2; i++)
        order.push(i);

    if (count > 1)
        order.push(0);

    if (count > 2)
        order.push(count - 2);

    for (var i = 0; i < order.length && excess > 0.0; i++)
    {
        var index = order[i],
            reduction = Math.min(excess, widths[index] - minimums[index]);

        widths[index] -= reduction;
        excess -= reduction;
    }

    if (excess <= 0.0)
        return widths;

    /*
        Even at the minimum the row is too wide: the last component goes, and
        the others give up what remains, from the end backwards.
    */
    excess -= widths[count - 1];
    widths[count - 1] = 0.0;

    for (var i = count - 2; i >= 0 && excess > 0.0; i--)
    {
        var reduction = Math.min(excess, widths[i]);

        widths[i] -= reduction;
        excess -= reduction;
    }

    return widths;
}

/*
    Returns the rectangles of the components in aFrame of aView, each with
    its separator; a component that is not shown has an empty rectangle.
*/
- (CPArray)_componentFramesWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var cells = _pathComponentCells,
        count = cells.length,
        frames = [];

    if (_pathStyle === CPPathStylePopUp)
    {
        for (var i = 0; i < count - 1; i++)
            frames.push(CGRectMakeZero());

        if (count)
            frames.push(CGRectMake(CGRectGetMinX(aFrame), CGRectGetMinY(aFrame), [self _naturalWidthOfComponentCell:cells[count - 1] isLast:YES inView:aView], CGRectGetHeight(aFrame)));

        return frames;
    }

    var widths = [self _componentWidthsForAvailableWidth:CGRectGetWidth(aFrame) inView:aView],
        x = CGRectGetMinX(aFrame);

    for (var i = 0; i < count; i++)
    {
        frames.push(widths[i] > 0.0 ? CGRectMake(x, CGRectGetMinY(aFrame), widths[i], CGRectGetHeight(aFrame)) : CGRectMakeZero());
        x += widths[i];
    }

    return frames;
}

/*!
    Returns the rectangle of aCell within aFrame of aView, separator
    included, or a zero rectangle if the cell is not one of the components
    or is not visible.
*/
- (CGRect)rectOfPathComponentCell:(CPPathComponentCell)aCell withFrame:(CGRect)aFrame inView:(CPView)aView
{
    var index = [_pathComponentCells indexOfObjectIdenticalTo:aCell];

    if (index === CPNotFound)
        return CGRectMakeZero();

    return [self _componentFramesWithFrame:aFrame inView:aView][index];
}

/*!
    Returns the component cell at aPoint within aFrame of aView, or nil.
*/
- (CPPathComponentCell)pathComponentCellAtPoint:(CGPoint)aPoint withFrame:(CGRect)aFrame inView:(CPView)aView
{
    var frames = [self _componentFramesWithFrame:aFrame inView:aView];

    for (var i = 0, count = frames.length; i < count; i++)
        if (!CGRectIsEmpty(frames[i]) && CGRectContainsPoint(frames[i], aPoint))
            return _pathComponentCells[i];

    return nil;
}

/*!
    Returns the size that shows every component at its natural width, with
    the height of the theme's "min-size" for the control size. Without
    components it is the size of the placeholder, or a zero size.

    In the pop-up style it is the width of the last component, or of the
    title an empty control shows, and the width of the pop-up indicator
    after it, with the height of the theme's "pop-up-min-size".
*/
- (CGSize)cellSize
{
    var view = [self _themeView],
        isPopUp = _pathStyle === CPPathStylePopUp,
        minSize = (isPopUp && [self _themeValueForAttribute:@"pop-up-min-size" inView:view]) || [self _themeValueForAttribute:@"min-size" inView:view],
        height = minSize ? minSize.height : 0.0,
        cells = _pathComponentCells,
        count = cells.length;

    if (isPopUp)
    {
        var indicatorWidth = [self _themeValueForAttribute:@"pop-up-indicator-width" inView:view] || 0.0,
            contentWidth = count ? [self _naturalWidthOfComponentCell:cells[count - 1] isLast:YES inView:view] : [self _naturalWidthOfEmptyTitleInView:view];

        return CGSizeMake(contentWidth + indicatorWidth, height);
    }

    if (!count)
    {
        var placeholder = [self _placeholderText];

        if (!placeholder)
            return CGSizeMakeZero();

        var inset = [self _themeValueForAttribute:@"component-inset" inView:view] || CGInsetMakeZero(),
            size = [CPPlatformString sizeOfString:placeholder withFont:[self font] forWidth:0] || CGSizeMakeZero();

        return CGSizeMake(Math.ceil(inset.left + size.width + inset.right), Math.ceil(size.height));
    }

    var width = 0.0;

    for (var i = 0; i < count; i++)
        width += [self _naturalWidthOfComponentCell:cells[i] isLast:(i === count - 1) inView:view];

    return CGSizeMake(width, height);
}

- (CGSize)cellSizeForBounds:(CGRect)aRect
{
    return [self cellSize];
}

/*!
    Returns the component cell that was clicked, or nil. It is valid while
    the action or the double action is sent.
*/
- (CPPathComponentCell)clickedPathComponentCell
{
    return _clickedPathComponentCell;
}

// MARK: - Drawing

/*
    Returns the placeholder text, the attributed one's characters first, or
    nil.

    2026-12-10: Canonical AppKit draws the attributed placeholder when it is
    set and the plain one otherwise. The cell draws text as plain text in
    its own font, so it draws the attributed placeholder's characters
    without their attributes.
*/
- (CPString)_placeholderText
{
    if (_placeholderAttributedString)
        return [_placeholderAttributedString string];

    return _placeholderString;
}

/*
    The title that the cell draws itself is shown while the path has no
    components; the components draw their own titles. It is the
    placeholder, or in the pop-up style without one, "Choose…".

    2026-12-14: Canonical AppKit (macOS 27.3, by rendering) shows "Choose…"
    in an empty pop-up style control without a placeholder, whether the
    control is editable or not, and the placeholder when there is one.
*/
- (CPString)_titleString
{
    return [self _placeholderText] || (_pathStyle === CPPathStylePopUp ? CPPathCellChooseTitle : @"");
}

/*
    The placeholder is drawn in the placeholder text colour, any other
    title in the theme's text colour.
*/
- (CPColor)_textColorInView:(CPView)aView
{
    if ([self _placeholderText])
        return [CPColor placeholderTextColor];

    return [super _textColorInView:aView];
}

/*!
    Draws the path in aFrame of aView: the background, each visible
    component through its component cell, the separators between them, or
    the placeholder when there are no components.
*/
/*
    2026-12-10: The separators are the theme's "separator-image", centred in
    the separator's part of each component's rectangle. A component that is
    not shown hides its drawing. Canonical AppKit draws no background by
    default; a background colour fills the whole frame.
*/
- (void)drawInteriorWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    if (!aView)
        return;

    var cell = self,
        previousDrawingValues = _CPViewBeginDrawing(aView);

    try
    {
        [self _performWithActiveView:aView function:function()
        {
            [cell _drawPathWithFrame:aFrame inView:aView];
        }];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

- (void)_drawPathWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    [self _setLayoutTransitionInView:aView];

    [self _drawBackgroundWithFrame:aFrame inView:aView];
    [self _drawFocusRingWithFrame:aFrame inView:aView];

    var cells = _pathComponentCells,
        count = cells.length,
        frames = [self _componentFramesWithFrame:aFrame inView:aView],
        separatorWidth = [self _themeValueForAttribute:@"separator-width" inView:aView] || 0.0,
        separatorImage = [self _themeValueForAttribute:@"separator-image" inView:aView],
        isStandard = _pathStyle !== CPPathStylePopUp,
        titleOffset = isStandard ? 0.0 : ([self _themeValueForAttribute:@"pop-up-title-offset" inView:aView] || 0.0);

    if (count)
        _CPCellHideElement([aView _cellDrawingElement:@"title" forCell:self]);
    else
        [self _drawEmptyTitleWithFrame:aFrame titleOffset:titleOffset inView:aView];

    for (var i = 0; i < count; i++)
    {
        var componentCell = cells[i],
            frame = frames[i],
            hasSeparator = isStandard && i < count - 1 && !CGRectIsEmpty(frame);

        if (CGRectIsEmpty(frame))
            [componentCell _hideInView:aView];
        else
        {
            var contentFrame = CGRectMakeCopy(frame);

            contentFrame.origin.x += titleOffset;

            if (hasSeparator)
                contentFrame.size.width = Math.max(0.0, CGRectGetWidth(frame) - separatorWidth);

            [componentCell drawWithFrame:contentFrame inView:aView];
        }

        var separatorName = @"separator-" + i;

        if (hasSeparator && separatorImage)
        {
            var imageSize = [separatorImage size] || CGSizeMakeZero(),
                slotLeft = CGRectGetMaxX(frame) - separatorWidth;

            _CPCellDrawImage(aView, self, separatorName, separatorImage, CGRectMake(Math.round(slotLeft + (separatorWidth - imageSize.width) / 2.0), Math.round(CGRectGetMidY(frame) - imageSize.height / 2.0), imageSize.width, imageSize.height));
        }
        else
            [self _hideSeparator:i inView:aView];
    }

    for (var i = Math.max(0, count - 1); i < _drawnSeparatorCount; i++)
        [self _hideSeparator:i inView:aView];

    _drawnSeparatorCount = count;

    [self _drawPopUpIndicatorWithFrame:aFrame inView:aView];
}

- (void)_hideSeparator:(int)anIndex inView:(CPView)aView
{
    _CPCellHideElement([aView _cellDrawingElement:@"separator-" + anIndex forCell:self]);
    _CPCellHideElement([aView _cellDrawingElement:@"separator-" + anIndex + @"-css" forCell:self]);
}

/*
    Fills aFrame with the background colour, if the cell has one.
*/
- (void)_drawBackgroundWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    if (!_backgroundColor)
    {
        _CPCellHideElement([aView _cellDrawingElement:@"background" forCell:self]);
        return;
    }

    var element = [aView _cellDrawingElement:@"background" forCell:self tagName:@"div"];

    _CPCellRestoreCSSColor(element);
    _CPCellSetElementFrame(element, aFrame);

    if ([_backgroundColor isCSSBased])
    {
        element.style.background = "";
        element.style.border = "";
        _CPCellApplyCSSColor(element, _backgroundColor, aView);
    }
    else
        _CPCellApplyPlainColor(element, _backgroundColor, YES); /* fills, as a bezel does */
}

/*
    Draws the focus ring around the whole frame, in the theme's
    "focus-ring-color", which a theme gives for the first responder in the
    key window; hides it otherwise. Canonical AppKit rings the whole
    control, in either style (macOS 27.3, by hand probe).
*/
- (void)_drawFocusRingWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var color = [self _themeValueForAttribute:@"focus-ring-color" inView:aView];

    if (!color)
    {
        _CPCellHideElement([aView _cellDrawingElement:@"focus-ring" forCell:self]);
        return;
    }

    var element = [aView _cellDrawingElement:@"focus-ring" forCell:self tagName:@"div"];

    _CPCellRestoreCSSColor(element);
    _CPCellSetElementFrame(element, aFrame);

    if ([color isCSSBased])
    {
        element.style.background = "";
        element.style.border = "";
        _CPCellApplyCSSColor(element, color, aView);
    }
    else
        _CPCellApplyPlainColor(element, color, NO);
}

/*
    Draws the title of an empty control, centred vertically and inset like a
    component's title, or hides it if there is none. In the pop-up style it
    is drawn titleOffset points further in, and stops short of the pop-up
    indicator.
*/
- (void)_drawEmptyTitleWithFrame:(CGRect)aFrame titleOffset:(float)titleOffset inView:(CPView)aView
{
    if (![self _titleString])
    {
        _CPCellHideElement([aView _cellDrawingElement:@"title" forCell:self]);
        return;
    }

    var inset = [self _themeValueForAttribute:@"component-inset" inView:aView] || CGInsetMakeZero(),
        indicatorWidth = _pathStyle === CPPathStylePopUp ? ([self _themeValueForAttribute:@"pop-up-indicator-width" inView:aView] || 0.0) : 0.0,
        lineHeight = [[self font] defaultLineHeightForFont] || CGRectGetHeight(aFrame),
        left = CGRectGetMinX(aFrame) + inset.left + titleOffset,
        frame = CGRectMake(left, Math.round(CGRectGetMidY(aFrame) - lineHeight / 2.0), Math.max(0.0, CGRectGetMaxX(aFrame) - indicatorWidth - inset.right - left + titleOffset), lineHeight);

    [self _drawTitleWithFrame:frame inView:aView];
}

/*
    Draws the pop-up style's indicator, the theme's "pop-up-indicator-image",
    or hides it in the standard style.

    2026-12-14: Canonical AppKit draws the indicator the theme's
    "pop-up-indicator-margin" from the right edge of a control at its
    natural size (macOS 27.3, by rendering). A wider control is not
    measured: the indicator stays at the right edge, as a pop-up button's
    does, which the pop-up style resembles.
*/
- (void)_drawPopUpIndicatorWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var image = _pathStyle === CPPathStylePopUp ? [self _themeValueForAttribute:@"pop-up-indicator-image" inView:aView] : nil;

    if (!image)
    {
        _CPCellHideElement([aView _cellDrawingElement:@"pop-up-indicator" forCell:self]);
        _CPCellHideElement([aView _cellDrawingElement:@"pop-up-indicator-css" forCell:self]);
        return;
    }

    var size = [image size] || CGSizeMakeZero(),
        margin = [self _themeValueForAttribute:@"pop-up-indicator-margin" inView:aView] || 0.0;

    _CPCellDrawImage(aView, self, @"pop-up-indicator", image, CGRectMake(Math.round(CGRectGetMaxX(aFrame) - margin - size.width), Math.round(CGRectGetMidY(aFrame) - size.height / 2.0), size.width, size.height));
}

// MARK: - Tracking

/*
    2026-12-10: Clicks, after canonical AppKit (macOS 27.3, by hand): the
    action is sent on the release, with the component under the release as
    -clickedPathComponentCell, which is nil again after the action. A
    double click sends the action on its first click and the double action
    alone on its second. A release outside every component sends nothing.
    The control's URL does not change: the application decides what a click
    means.
*/

/*!
    Returns YES: the cell tracks until the release, which chooses the
    component under it.
*/
+ (BOOL)prefersTrackingUntilMouseUp
{
    return YES;
}

/*!
    Tracks a press, remembering its click count for the release. In the
    pop-up style the press opens the menu instead, which takes the press
    over, and the method returns YES.
*/
- (BOOL)trackMouse:(CPEvent)anEvent inRect:(CGRect)cellFrame ofView:(CPView)aView untilMouseUp:(BOOL)untilMouseUp
{
    if (_pathStyle === CPPathStylePopUp)
    {
        [self _popUpMenuWithFrame:cellFrame inView:aView];
        return YES;
    }

    _trackingClickCount = [anEvent clickCount];

    return [super trackMouse:anEvent inRect:cellFrame ofView:aView untilMouseUp:untilMouseUp];
}

/*
    Ends the session: over a component, sends the action, or for the
    second click of a double click the double action, with that component
    as the clicked one.
*/
- (void)_stopTrackingAt:(CGPoint)aPoint result:(BOOL)aResult mouseIsUp:(BOOL)mouseIsUp
{
    var session = _trackingSession,
        view = session ? session.view : nil,
        component = (view && mouseIsUp) ? [self pathComponentCellAtPoint:aPoint withFrame:session.frame inView:view] : nil;

    if (!component)
    {
        [super _stopTrackingAt:aPoint result:NO mouseIsUp:mouseIsUp];
        return;
    }

    _clickedPathComponentCell = component;

    if (_trackingClickCount >= 2 && _doubleAction)
    {
        [super _stopTrackingAt:aPoint result:NO mouseIsUp:mouseIsUp];

        if ([view respondsToSelector:@selector(sendAction:to:)])
            [view sendAction:_doubleAction to:[self target]];
    }
    else
        [super _stopTrackingAt:aPoint result:aResult mouseIsUp:mouseIsUp];

    _clickedPathComponentCell = nil;
}

// MARK: - Pop-up menu

/*
    2026-12-14: The pop-up style's menu, after canonical AppKit (macOS 27.3,
    by hand probe):
    - A press anywhere on the control opens it, the indicator included. It
      is built afresh for each press. A menu set with -setMenu: is the
      control's context menu, as for any view, and never replaces it.
    - When the control is editable, it begins with "Choose…" and, if there
      are components, a separator. Then come the components, the last
      first, each with its image; the last is checked when the control is
      editable, and nothing is checked when it is not.
    - The delegates see the menu before it opens, and what they change in it
      is shown.
    - The menu is at least as wide as the control. The item of the last
      component, or "Choose…" for an empty control, lies over the control,
      its title in line with the control's, as a pop-up button's menu does.
    - A component chosen from the menu sends the action, with that
      component as the clicked one. The path does not change.
    - An empty control that is not editable has nothing to offer; canonical
      AppKit was not measured there, and Cappuccino opens no menu.
*/

/*
    Builds the menu, lets the delegates change it, and opens it over the
    control in aView.
*/
- (void)_popUpMenuWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var menu = [self _buildPopUpMenu],
        cells = _pathComponentCells,
        count = cells.length;

    _popUpMenuView = aView;

    if ([_delegate respondsToSelector:@selector(pathCell:willPopUpMenu:)])
        [_delegate pathCell:self willPopUpMenu:menu];

    if ([aView respondsToSelector:@selector(_pathCell:willPopUpMenu:)])
        [aView _pathCell:self willPopUpMenu:menu];

    if (![menu numberOfItems] || ![aView window])
        return;

    var positionedItem = count ? [self _popUpMenuItemForComponentCell:cells[count - 1]] : [menu itemAtIndex:0];

    if (positionedItem && [menu indexOfItem:positionedItem] === CPNotFound)
        positionedItem = nil;

    var inset = [self _themeValueForAttribute:@"component-inset" inView:aView] || CGInsetMakeZero(),
        titleOffset = [self _themeValueForAttribute:@"pop-up-title-offset" inView:aView] || 0.0,
        standardLeftMargin = [_CPMenuWindow _standardLeftMargin] + [_CPMenuItemStandardView _standardLeftMargin],
        location = CGPointMake(CGRectGetMinX(aFrame) + inset.left + titleOffset - standardLeftMargin, CGRectGetMinY(aFrame));

    if ([aView hasThemeState:CPThemeStateHUD])
        [menu setThemeState:CPThemeStateHUD];
    else
        [menu unsetThemeState:CPThemeStateHUD];

    [menu setFont:[self font]];
    [menu setMinimumWidth:CGRectGetWidth(aFrame)];
    [menu _highlightItemAtIndex:CPNotFound];

    [menu _popUpMenuPositioningItem:positionedItem
                         atLocation:location
                               topY:CGRectGetMinY(aFrame)
                            bottomY:CGRectGetMaxY(aFrame)
                             inView:aView
                           callback:nil];
}

/*
    Returns a new menu of the path, as the pop-up style shows it.
*/
- (CPMenu)_buildPopUpMenu
{
    var menu = [[CPMenu alloc] initWithTitle:@""],
        cells = _pathComponentCells,
        count = cells.length,
        isEditable = [self isEditable];

    _popUpMenuComponentItems = [];

    if (isEditable)
    {
        var chooseItem = [[CPMenuItem alloc] initWithTitle:CPPathCellChooseTitle action:@selector(_chooseItemClicked:) keyEquivalent:@""];

        [chooseItem setTarget:self];
        [menu addItem:chooseItem];

        if (count)
            [menu addItem:[CPMenuItem separatorItem]];
    }

    for (var i = count - 1; i >= 0; i--)
    {
        var componentCell = cells[i],
            item = [[CPMenuItem alloc] initWithTitle:[componentCell stringValue] || @"" action:@selector(_componentItemClicked:) keyEquivalent:@""];

        [item setTarget:self];
        [item setImage:[componentCell image]];

        if (isEditable && i === count - 1)
            [item setState:CPOnState];

        [menu addItem:item];
        _popUpMenuComponentItems.push({ item: item, cell: componentCell });
    }

    return menu;
}

- (CPMenuItem)_popUpMenuItemForComponentCell:(CPPathComponentCell)aCell
{
    for (var i = 0, count = (_popUpMenuComponentItems || []).length; i < count; i++)
        if (_popUpMenuComponentItems[i].cell === aCell)
            return _popUpMenuComponentItems[i].item;

    return nil;
}

- (CPPathComponentCell)_componentCellForPopUpMenuItem:(CPMenuItem)anItem
{
    for (var i = 0, count = (_popUpMenuComponentItems || []).length; i < count; i++)
        if (_popUpMenuComponentItems[i].item === anItem)
            return _popUpMenuComponentItems[i].cell;

    return nil;
}

/*
    A component was chosen from the menu: sends the action with it as the
    clicked component.
*/
- (@action)_componentItemClicked:(CPMenuItem)anItem
{
    var componentCell = [self _componentCellForPopUpMenuItem:anItem],
        view = _popUpMenuView;

    if (!componentCell || ![view respondsToSelector:@selector(sendAction:to:)])
        return;

    _clickedPathComponentCell = componentCell;
    [view sendAction:[self action] to:[self target]];
    _clickedPathComponentCell = nil;
}

/*
    "Choose…" was chosen from the menu: opens an open panel, and a choice
    in it becomes the path and sends the action, with no clicked component.

    2026-12-14: The panel is set up as canonical AppKit sets it up (macOS
    27.3, by hand probe): files can be chosen, folders too when there are no
    allowed types, one at a time, of the allowed types, starting at the
    path. The delegates see the panel before it opens. That a choice sets
    the path and sends the action with no clicked component is from Apple's
    header; the probe could not complete the panel.

    In a browser, the panel's URL is the chosen file's name, or its path
    inside a chosen folder, not a location: the browser gives no path to a
    file. The control then shows that name or path. A browser does not let
    the user choose files and folders in one dialog, so with no allowed
    types the panel offers files. The starting folder has no effect.

    The panel runs from the menu item's action, during the user's action,
    which the browser requires for its file dialog.
*/
- (@action)_chooseItemClicked:(CPMenuItem)anItem
{
    var view = _popUpMenuView,
        panel = [CPOpenPanel openPanel],
        cell = self;

    [panel setCanChooseFiles:YES];
    [panel setCanChooseDirectories:!_allowedTypes];
    [panel setAllowsMultipleSelection:NO];
    [panel setAllowedFileTypes:_allowedTypes];
    [panel setDirectoryURL:[self URL]];

    if ([_delegate respondsToSelector:@selector(pathCell:willDisplayOpenPanel:)])
        [_delegate pathCell:self willDisplayOpenPanel:panel];

    if ([view respondsToSelector:@selector(_pathCell:willDisplayOpenPanel:)])
        [view _pathCell:self willDisplayOpenPanel:panel];

    [panel beginWithCompletionHandler:function(aResponse)
    {
        var URL = aResponse === CPOKButton ? [panel URL] : nil;

        if (!URL)
            return;

        [cell setURL:URL];

        if ([view respondsToSelector:@selector(sendAction:to:)])
            [view sendAction:[cell action] to:[cell target]];
    }];
}

// MARK: - Pointer

/*
    2026-12-16: The expansion, after Apple's header: a component that the
    path's width has shortened takes its full width while the pointer rests
    on it, and the other components shrink, in the usual order, to make
    room; the change of layout is animated. Only the standard style shows
    more than one component, so only it expands. The duration is assumed,
    and no animation runs while the system asks for reduced motion.
*/

/*!
    Expands the shortened component under the pointer. The control calls
    this when the pointer enters it or moves within it.
*/
- (void)mouseEntered:(CPEvent)anEvent withFrame:(CGRect)aFrame inView:(CPView)aView
{
    var point = [aView convertPoint:[anEvent locationInWindow] fromView:nil],
        component = _pathStyle === CPPathStylePopUp ? nil : [self pathComponentCellAtPoint:point withFrame:aFrame inView:aView];

    [self _setExpandedComponentCell:component inView:aView];
}

/*!
    Ends the expansion when the pointer leaves the control.
*/
- (void)mouseExited:(CPEvent)anEvent withFrame:(CGRect)aFrame inView:(CPView)aView
{
    [self _setExpandedComponentCell:nil inView:aView];
}

- (void)_setExpandedComponentCell:(CPPathComponentCell)aCell inView:(CPView)aView
{
    if (aCell === _expandedComponentCell)
        return;

    _expandedComponentCell = aCell;
    _animatesNextLayout = ![[CPWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion];

    if (aView)
        [aView setNeedsLayout:YES];
}

/*
    Sets the transition of every element of the path in aView: a move and a
    change of width, animated for the drawing after an expansion changes,
    and immediate otherwise, so that a resize or a new path does not drift.
*/
- (void)_setLayoutTransitionInView:(CPView)aView
{
    var transition = _animatesNextLayout ? "left " + CPPathCellExpansionDuration + " ease-out, width " + CPPathCellExpansionDuration + " ease-out" : "",
        cells = [self].concat(_pathComponentCells);

    _animatesNextLayout = NO;

    for (var i = 0, count = cells.length; i < count; i++)
    {
        var elements = [aView _cellDrawingElementsForCell:cells[i]];

        if (!elements)
            continue;

        for (var name in elements)
            if (elements.hasOwnProperty(name))
                elements[name].style.transition = transition;
    }
}

// MARK: - Actions and appearance

/*!
    Returns the action sent when a component is double-clicked.
*/
- (SEL)doubleAction
{
    return _doubleAction;
}

- (void)setDoubleAction:(SEL)anAction
{
    _doubleAction = anAction;
}

/*!
    Returns the colour drawn behind the path, or nil for none.
*/
- (CPColor)backgroundColor
{
    return _backgroundColor;
}

- (void)setBackgroundColor:(CPColor)aColor
{
    _backgroundColor = aColor;
    [self _updateControlView];
}

/*!
    Returns the text shown while the path has no components.
*/
- (CPString)placeholderString
{
    return _placeholderString;
}

- (void)setPlaceholderString:(CPString)aString
{
    _placeholderString = aString;
    [self _updateControlView];
}

/*!
    Returns the attributed text shown while the path has no components. It
    is drawn in place of the plain placeholder when both are set.
*/
- (CPAttributedString)placeholderAttributedString
{
    return _placeholderAttributedString;
}

- (void)setPlaceholderAttributedString:(CPAttributedString)anAttributedString
{
    _placeholderAttributedString = anAttributedString;
    [self _updateControlView];
}

// MARK: - Copying

/*!
    Returns a copy of the cell, with copies of its component cells.
*/
- (id)copy
{
    var copy = [super copy];

    copy._pathComponentCells = _pathComponentCells.map(function(aCell)
    {
        return [aCell copy];
    });
    copy._clickedPathComponentCell = nil;

    return copy;
}

@end

var CPPathCellPathStyleKey                  = @"CPPathCellPathStyleKey",
    CPPathCellComponentCellsKey             = @"CPPathCellComponentCellsKey",
    CPPathCellAllowedTypesKey               = @"CPPathCellAllowedTypesKey",
    CPPathCellDelegateKey                   = @"CPPathCellDelegateKey",
    CPPathCellDoubleActionKey               = @"CPPathCellDoubleActionKey",
    CPPathCellBackgroundColorKey            = @"CPPathCellBackgroundColorKey",
    CPPathCellPlaceholderStringKey          = @"CPPathCellPlaceholderStringKey",
    CPPathCellPlaceholderAttributedKey      = @"CPPathCellPlaceholderAttributedStringKey";

@implementation CPPathCell (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _pathStyle = [aCoder decodeIntForKey:CPPathCellPathStyleKey];
        _pathComponentCells = [aCoder decodeObjectForKey:CPPathCellComponentCellsKey] || [];
        _allowedTypes = [aCoder decodeObjectForKey:CPPathCellAllowedTypesKey];
        _delegate = [aCoder decodeObjectForKey:CPPathCellDelegateKey];
        _backgroundColor = [aCoder decodeObjectForKey:CPPathCellBackgroundColorKey];
        _placeholderString = [aCoder decodeObjectForKey:CPPathCellPlaceholderStringKey];
        _placeholderAttributedString = [aCoder decodeObjectForKey:CPPathCellPlaceholderAttributedKey];

        var doubleAction = [aCoder decodeObjectForKey:CPPathCellDoubleActionKey];

        _doubleAction = doubleAction ? CPSelectorFromString(doubleAction) : nil;
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeInt:_pathStyle forKey:CPPathCellPathStyleKey];
    [aCoder encodeObject:_pathComponentCells forKey:CPPathCellComponentCellsKey];

    if (_allowedTypes)
        [aCoder encodeObject:_allowedTypes forKey:CPPathCellAllowedTypesKey];

    if (_delegate)
        [aCoder encodeConditionalObject:_delegate forKey:CPPathCellDelegateKey];

    if (_doubleAction)
        [aCoder encodeObject:CPStringFromSelector(_doubleAction) forKey:CPPathCellDoubleActionKey];

    if (_backgroundColor)
        [aCoder encodeObject:_backgroundColor forKey:CPPathCellBackgroundColorKey];

    if (_placeholderString)
        [aCoder encodeObject:_placeholderString forKey:CPPathCellPlaceholderStringKey];

    if (_placeholderAttributedString)
        [aCoder encodeObject:_placeholderAttributedString forKey:CPPathCellPlaceholderAttributedKey];
}

@end
