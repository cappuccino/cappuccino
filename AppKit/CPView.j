/*
 * CPView.j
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

@import <Foundation/CPArray.j>
@import <Foundation/CPObjJRuntime.j>
@import <Foundation/CPSet.j>
@import <Foundation/CPIndexSet.j>

@import "_CPObject+Theme.j"
@import "CGAffineTransform.j"
@import "CPDOMDisplayServer.j"
@import "CGGeometry.j"
@import "CPAppearance.j"
@import "CPColor.j"
@import "CPCompatibility.j"
@import "CPGraphicsContext.j"
@import "CPResponder.j"
@import "CPShadow.j"
@import "CPTheme.j"
@import "CPTrackingArea.j"
@import "CPWindow_Constants.j"
@import "_CPDisplayServer.j"

@import "CPLayoutConstraint.j"
@import "CPContentSizeLayoutConstraint.j"
@import "CPAutoresizingMaskLayoutConstraint.j"
@import "CPLayoutAnchor.j"

@class _CPToolTip
@class _CPCursorRectsOwner
@class CPCursor
@class CPWindow
@class _CPMenuItemView
@class CPPlatformWindow
@class CPMenu
@class CPClipView
@class CPScrollView
@class CALayer
@class CPLayoutConstraintEngine
@class _CPCibCustomView
@class CPBinder

@global appkit_tag_dom_elements

@typedef _CPViewFullScreenModeState

if (typeof(appkit_tag_dom_elements) !== "undefined" && appkit_tag_dom_elements)
{
    AppKitTagDOMElement = function(owner, element)
    {
        element.setAttribute("data-cappuccino-view", [owner className]);
        element.setAttribute("data-cappuccino-uid", [owner UID]);
    }
}
else
{
    AppKitTagDOMElement = function(owner, element)
    {
       // By default, do nothing.
    }
}

/*
    @global
    @group CPViewAutoresizingMasks
    The default resizingMask, the view will not resize or reposition itself.
*/
CPViewNotSizable    = 0;
/*
    @global
    @group CPViewAutoresizingMasks
    Allow for flexible space on the left hand side of the view.
*/
CPViewMinXMargin    = 1;
/*
    @global
    @group CPViewAutoresizingMasks
    The view should grow and shrink horizontally with its parent view.
*/
CPViewWidthSizable  = 2;
/*
    @global
    @group CPViewAutoresizingMasks
    Allow for flexible space to the right hand side of the view.
*/
CPViewMaxXMargin    = 4;
/*
    @global
    @group CPViewAutoresizingMasks
    Allow for flexible space above the view.
*/
CPViewMinYMargin    = 8;
/*
    @global
    @group CPViewAutoresizingMasks
    The view should grow and shrink vertically with its parent view.
*/
CPViewHeightSizable = 16;
/*
    @global
    @group CPViewAutoresizingMasks
    Allow for flexible space below the view.
*/
CPViewMaxYMargin    = 32;

_CPViewWillAppearNotification        = @"CPViewWillAppearNotification";
_CPViewDidAppearNotification         = @"CPViewDidAppearNotification";
_CPViewWillDisappearNotification     = @"CPViewWillDisappearNotification";
_CPViewDidDisappearNotification      = @"CPViewDidDisappearNotification";

CPViewBoundsDidChangeNotification   = @"CPViewBoundsDidChangeNotification";
CPViewFrameDidChangeNotification    = @"CPViewFrameDidChangeNotification";

CPViewNoIntrinsicMetric = -1;

var CachedNotificationCenter    = nil;

var DOMElementPrototype         = nil,

    BackgroundTrivialColor              = 0,
    BackgroundVerticalThreePartImage    = 1,
    BackgroundHorizontalThreePartImage  = 2,
    BackgroundNinePartImage             = 3,
    BackgroundTransparentColor          = 4,
    BackgroundCSSStyling                = 5;

var CPViewFlags                                 = { },
    CPViewHasCustomDrawRect                     = 1 << 0,
    CPViewHasCustomLayoutSubviews               = 1 << 1,
    CPViewHasCustomViewWillLayout               = 1 << 2,
    CPViewRefusesConstraintBasedLayout          = 1 << 3,
    // At least one view in the subtree has a custom drawing.
    CPViewSubtreeHasCustomDrawRect              = 1 << 4,
    // At least one view in the subtree has a custom -layoutSubviews.
    CPViewSubtreeHasCustomLayoutSubviews        = 1 << 5,
    // At least one view in the subtree has a custom -viewWillLayout.
    CPViewSubtreeHasCustomViewWillLayout        = 1 << 6,
    // At least one view in the subtree refuses autolayout.
    CPViewSubtreeRefusesConstraintBasedLayout   = 1 << 7,
    CPViewHasDeclaredConstraints                = 1 << 8,
    // The class overrides -valueOfAnchor:didChangeInEngine:, the delegate method of the layout engine.
    CPViewHasEngineDelegate                     = 1 << 9,
    // The flags of the class that have a subtree counterpart, and the shift from a flag to its counterpart.
    CPViewSubtreePropagatedFlags                = 0x0F,
    CPViewSubtreeFlagsShift                     = 4,
    CPViewSubtreeFlags                          = CPViewSubtreePropagatedFlags << CPViewSubtreeFlagsShift;

var CPViewHighDPIDrawingEnabled = YES;

/*
    Makes aView's effective appearance the current drawing appearance and its theme the
    current drawing theme while it lays out, draws or resolves a colour, and returns the
    previous values for _CPViewEndDrawing(). Colours and images resolve under both: the
    appearance selects the variant, the theme gives the values (see _CPThemeCurrentDrawing()).
*/
function _CPViewBeginDrawing(aView)
{
    return [_CPAppearanceBeginDrawing([aView effectiveAppearance]), _CPThemeBeginDrawing([aView theme])];
}

/*
    Restores the values that _CPViewBeginDrawing() returned.
*/
function _CPViewEndDrawing(aPreviousValues)
{
    _CPThemeEndDrawing(aPreviousValues[1]);
    _CPAppearanceEndDrawing(aPreviousValues[0]);
}

/*
    Returns YES when the resolved colours aColor and anotherColor give the same output, so that
    a setter can skip its DOM write. -[CPColor isEqual:] compares components and pattern images
    but not CSS dictionaries, so a CSS-based colour or a pattern colour counts as unchanged
    only when it is the same object.
*/
function _CPViewResolvedColorsAreSame(aColor, anotherColor)
{
    if (aColor === anotherColor)
        return YES;

    if (!aColor || !anotherColor)
        return NO;

    if ([aColor isCSSBased] || [anotherColor isCSSBased] || [aColor patternImage] || [anotherColor patternImage])
        return NO;

    return [aColor isEqual:anotherColor];
}
// Maximum number of update constraints passes in one -layoutSubtreeIfNeeded.
var CPViewMaxUpdateConstraintsPasses = 8;

/*!
    @ingroup appkit
    @class CPView

    <p>CPView is a class which provides facilities for drawing
    in a window and receiving events. It is the superclass of many of the visual
    elements of the GUI.</p>

    <p>In order to display itself, a view must be placed in a window (represented by an
    CPWindow object). Within the window is a hierarchy of CPViews,
    headed by the window's content view. Every other view in a window is a descendant
    of this view.</p>

    <p>Subclasses can override \c -drawRect: in order to implement their
    appearance. Other methods of CPView and CPResponder can
    also be overridden to handle user generated events.
*/
/*
    CPView also implements CPAppearanceCustomization. It declares only CPTheme because the
    Objective-J parser rejects a list of protocols: it expects a comma token type that does
    not exist.
*/
@implementation CPView : CPResponder <CPTheme>
{
    CPWindow            _window;

    CPView              _superview;
    CPArray             _subviews;

    CPGraphicsContext   _graphicsContext;

    int                 _tag;
    CPString            _identifier @accessors(property=identifier);

    CGRect              _frame;
    CGRect              _bounds;
    CGAffineTransform   _boundsTransform;
    CGAffineTransform   _inverseBoundsTransform;

    CPSet               _registeredDraggedTypes;
    CPArray             _registeredDraggedTypesArray;

    BOOL                _isHidden;
    BOOL                _isHiddenOrHasHiddenAncestor;
    BOOL                _hitTests;
    BOOL                _clipsToBounds;

    BOOL                _postsFrameChangedNotifications;
    BOOL                _postsBoundsChangedNotifications;
    BOOL                _inhibitFrameAndBoundsChangedNotifications;
    BOOL                _inLiveResize;
    BOOL                _isSuperviewAClipView;

    DOMElement          _DOMElement;
    DOMElement          _DOMContentsElement;

    CPArray             _DOMImageParts;
    CPArray             _DOMImageSizes;

    unsigned            _backgroundType;

    // CSS styling
    CPArray             _cssStylePreviousState;
    DOMElement          _cssStyleNode;

    CGRect              _dirtyRect;

    float               _opacity;
    CPColor             _backgroundColor;
    CPColor             _backgroundColorResolved;
    CPString            _backgroundColorCSSText;

    CPShadow            _shadow;
    CPString            _shadowFilterCSSText;

    BOOL                _autoresizesSubviews;
    unsigned            _autoresizingMask;

    CALayer             _layer;
    BOOL                _wantsLayer;

    // Full Screen State
    BOOL                _isInFullScreenMode;

    _CPViewFullScreenModeState  _fullScreenModeState;

    // Zoom Support
    BOOL                _isScaled;
    CGSize              _hierarchyScaleSize;
    CGSize              _scaleSize;

    // Drawing high DPI
    BOOL                _needToSetTransformMatrix;
    float               _highDPIRatio;

    // Layout Support
    BOOL                _needsLayout @accessors(getter=needsLayout);
    BOOL                _subtreeNeedsLayout;

    JSObject            _ephemeralSubviewsForNames;
    CPSet               _ephemeralSubviews;

    // Key View Support
    CPView              _nextKeyView;
    CPView              _previousKeyView;

    unsigned            _viewClassFlags @accessors(getter=_viewClassFlags);

    // ToolTips
    CPString            _toolTip    @accessors(getter=toolTip);
    Function            _toolTipFunctionIn;
    Function            _toolTipFunctionOut;
    BOOL                _toolTipInstalled;

    BOOL                _isObserving;

    BOOL                _allowsVibrancy         @accessors(property=allowsVibrancy);
    CPAppearance        _appearance             @accessors(getter=appearance);
    CPAppearance        _appliedAppearance;
    CPTheme             _explicitTheme;

    CPMutableArray      _trackingAreas          @accessors(getter=trackingAreas, copy);
    _CPCursorRectsOwner _cursorRectsOwner;
    CPInteger           _subtreeHasTrackingAreasCount;

    id                  _animator;
    CPDictionary        _animationsDictionary;
    BOOL                _inhibitDOMUpdates      @accessors(setter=_setInhibitDOMUpdates);
    BOOL                _forceUpdates           @accessors(setter=_setForceUpdates);
// MARK: -
// MARK: ConstraintBasedLayout
    CPArray       _constraintsArray             @accessors(property=_constraintsArray);
    CPArray       _declaredConstraints          @accessors(getter=_declaredConstraints);
    CPArray       _autoresizingConstraints      @accessors;
    CPArray       _internalConstraints          @accessors(property=_internalConstraints);
    CPArray       _contentSizeConstraints       @accessors(getter=_contentSizeConstraints);

    CGSize   _huggingPriorities                 @accessors(property=_huggingPriorities);
    CGSize   _compressionPriorities             @accessors(property=_compressionPriorities);
    BOOL     _translatesAutoresizingMaskIntoConstraints @accessors(property=translatesAutoresizingMaskIntoConstraints);

    CGSize   _storedIntrinsicContentSize                @accessors(property=storedIntrinsicContentSize);
    // The alignment metrics used by the constants of the constraints in the engine (see -_layoutEngineAlignmentRectInsets).
    CGInset  _layoutEngineAlignmentRectInsets;
    float    _layoutEngineFirstBaselineOffsetFromTop;
    float    _layoutEngineLastBaselineOffsetFromBottom;
    // The intrinsic content size computed by -invalidateIntrinsicContentSize while it updates the alignment metrics.
    CGSize   _alignmentMetricsIntrinsicContentSize;

    BOOL     _needsUpdateConstraints                    @accessors(property=needsUpdateConstraints);
    BOOL     _needsUpdateDeclaredConstraints            @accessors(getter=needsUpdateDeclaredConstraints);
    CPInteger _subtreeNeedsUpdateConstraint; // number of direct subviews whose subtree (themselves included) needs to update constraints
    BOOL     _requestedExtraUpdateConstraints;
    unsigned int _geometryDirtyMask;

    BOOL     _engineIsUpdatingGeometry;
    BOOL     _needsConstraintBasedLayout;
    BOOL     _layoutLock;

    JSObject       _minXVariable;
    JSObject       _minYVariable;
    JSObject       _widthVariable;
    JSObject       _heightVariable;

    CPLayoutAnchor _leftAnchor;
    CPLayoutAnchor _rightAnchor;
    CPLayoutAnchor _widthAnchor;
    CPLayoutAnchor _heightAnchor;
    CPLayoutAnchor _topAnchor;
    CPLayoutAnchor _bottomAnchor;
    CPLayoutAnchor _centerXAnchor;
    CPLayoutAnchor _centerYAnchor;
    CPLayoutAnchor _lastBaselineAnchor;
    CPLayoutAnchor _firstBaselineAnchor;
}

/*
    Private method for Objective-J.
    @ignore
*/
+ (void)initialize
{
    if (self !== [CPView class])
        return;

    if (CPDOMAvailable)
    {
        DOMElementPrototype =  document.createElement("div");

        var style = DOMElementPrototype.style;

        style.overflow = "hidden";
        style.position = "absolute";
        style.visibility = "visible";
        style.zIndex = 0;
    }

    CachedNotificationCenter = [CPNotificationCenter defaultCenter];
}

+ (Class)_binderClassForBinding:(CPString)aBinding
{
    if ([aBinding hasPrefix:CPHiddenBinding])
        return [CPMultipleValueOrBinding class];

    return [super _binderClassForBinding:aBinding];
}

/*!
    Controls whether high DPI drawing is activated or not. Defaults to YES.
    @param isEnabled YES to enable high DPI drawing
*/
+ (void)setHighDPIDrawingEnabled:(BOOL)isEnabled
{
    CPViewHighDPIDrawingEnabled = isEnabled;
}

/*!
    Returns whether high DPI drawing is enabled.
    @return BOOL - YES if high DPI drawing is activated, otherwise NO.
*/
+ (BOOL)isHighDPIDrawingEnabled
{
    return CPViewHighDPIDrawingEnabled;
}

+ (CPSet)keyPathsForValuesAffectingFrame
{
    return [CPSet setWithObjects:@"frameOrigin", @"frameSize"];
}

+ (CPSet)keyPathsForValuesAffectingBounds
{
    return [CPSet setWithObjects:@"boundsOrigin", @"boundsSize"];
}

+ (CPMenu)defaultMenu
{
    return nil;
}

+ (CPString)defaultThemeClass
{
    return @"view";
}

/*
    2026-11-27: a view whose theme gave no nib2cib-adjustment-frame read nil instead of a zero
    rect. Cause: the class default was changed to null when Aristo3 was added. A zero rect leaves
    the frame unchanged, and a caller that offsets the adjustment, such as nib2cib's NSButton,
    can rely on a rect.
*/
+ (CPDictionary)themeAttributes
{
    return @{
             @"css-based": NO,
             @"nib2cib-adjustment-frame": CGRectMakeZero(),
             @"direct-nib2cib-adjustment": NO,
             @"dynamic-set": [CPNull null]
             };
}

/*
    Returns YES when the instances of the receiver draw in drawRect:, so that they take display
    marks. By default a class draws when it or a superclass below CPView implements drawRect:
    or viewWillDraw. A class whose drawRect: draws only for some of its subclasses overrides
    this method.
*/
+ (BOOL)_hasCustomDrawRect
{
    return [self instanceMethodForSelector:@selector(drawRect:)] !== [CPView instanceMethodForSelector:@selector(drawRect:)]
        || [self instanceMethodForSelector:@selector(viewWillDraw)] !== [CPView instanceMethodForSelector:@selector(viewWillDraw)];
}

- (void)_setupViewFlags
{
    var theClass = [self class],
        classUID = [theClass UID];

    if (CPViewFlags[classUID] === undefined)
    {
        var flags = 0;

        if ([theClass _hasCustomDrawRect])
            flags |= CPViewHasCustomDrawRect;

        if ([theClass instanceMethodForSelector:@selector(viewWillLayout)] !== [CPView instanceMethodForSelector:@selector(viewWillLayout)])
            flags |= CPViewHasCustomViewWillLayout;

        if ([theClass instanceMethodForSelector:@selector(layoutSubviews)] !== [CPView instanceMethodForSelector:@selector(layoutSubviews)])
            flags |= CPViewHasCustomLayoutSubviews;

        if ([theClass refusesConstraintBasedLayout])
            flags |= CPViewRefusesConstraintBasedLayout;

        if ([theClass instanceMethodForSelector:@selector(declaredLayoutConstraints)] !== [CPView instanceMethodForSelector:@selector(declaredLayoutConstraints)])
            flags |= CPViewHasDeclaredConstraints;

        if ([theClass instanceMethodForSelector:@selector(valueOfAnchor:didChangeInEngine:)] !== [CPView instanceMethodForSelector:@selector(valueOfAnchor:didChangeInEngine:)])
            flags |= CPViewHasEngineDelegate;

        CPViewFlags[classUID] = flags;
    }

    _viewClassFlags = CPViewFlags[classUID];
}

- (id)init
{
    return [self initWithFrame:CGRectMakeZero()];
}

/*!
    Initializes the receiver for usage with the specified bounding rectangle
    @return the initialized view
*/
- (id)initWithFrame:(CGRect)aFrame
{
    self = [super init];

    if (self)
    {
        var width = CGRectGetWidth(aFrame),
            height = CGRectGetHeight(aFrame);

        _subviews = [];
        _registeredDraggedTypes = [CPSet set];
        _registeredDraggedTypesArray = [];

        _trackingAreas = [];
        _subtreeHasTrackingAreasCount = 0;

        _tag = -1;

        _frame = CGRectMakeCopy(aFrame);
        _bounds = CGRectMake(0.0, 0.0, width, height);

        _autoresizingMask = CPViewNotSizable;
        _autoresizesSubviews = YES;
        _clipsToBounds = YES;

        _opacity = 1.0;
        _isHidden = NO;
        _isHiddenOrHasHiddenAncestor = NO;
        _hitTests = YES;

        _hierarchyScaleSize = CGSizeMake(1.0 , 1.0);
        _scaleSize = CGSizeMake(1.0, 1.0);
        _isScaled = NO;

        _theme = [CPTheme defaultTheme];
        _themeState = CPThemeStateNormal;

        if (CPDOMAvailable)
        {
            _DOMElement = DOMElementPrototype.cloneNode(false);
            AppKitTagDOMElement(self, _DOMElement);

            CPDOMDisplayServerSetStyleLeftTop(_DOMElement, NULL, CGRectGetMinX(aFrame), CGRectGetMinY(aFrame));
            CPDOMDisplayServerSetStyleSize(_DOMElement, width, height);

            _DOMImageParts = [];
            _DOMImageSizes = [];

            _cssStylePreviousState = @[];
        }

        _animator = nil;
        _animationsDictionary = @{};

        [self _setupViewFlags];
        [self _loadThemeAttributes];

        _inhibitDOMUpdates = NO;
        _forceUpdates = NO;
// MARK: -
// MARK: ConstraintBasedLayout
        [self _initAutolayoutIvars];

        _translatesAutoresizingMaskIntoConstraints = YES;
        _huggingPriorities = nil;
        _compressionPriorities = nil;

        // We force here an updateTrackingAreas in order to let the view install its own tracking areas
        // in the case where an externally owned tracking area is installed on this view before putting
        // it in the view hierarchy.
        [self updateTrackingAreas];
}

    return self;
}

/*!
    Sets the tooltip for the receiver.

    @param aToolTip the tooltip
*/
- (void)setToolTip:(CPString)aToolTip
{
    if (_toolTip === aToolTip)
        return;

    if (aToolTip && ![aToolTip isKindOfClass:CPString])
        aToolTip = [aToolTip description];

    _toolTip = aToolTip;

    [self _manageToolTipInstallation];
}

- (void)_manageToolTipInstallation
{
    if ([self window] && _toolTip)
        [self _installToolTipEventHandlers];
    else
        [self _uninstallToolTipEventHandlers];
}
/*! @ignore

    Install the handlers for the tooltip
*/
- (void)_installToolTipEventHandlers
{
    if (_toolTipInstalled)
        return;

    if (!_toolTipFunctionIn)
        _toolTipFunctionIn = function(e) { [_CPToolTip scheduleToolTipForView:self]; };

    if (!_toolTipFunctionOut)
        _toolTipFunctionOut = function(e) { [_CPToolTip invalidateCurrentToolTipIfNeeded]; };

    if (CPDOMAvailable)
    {
        if (_DOMElement.addEventListener)
        {
            _DOMElement.addEventListener("mouseover", _toolTipFunctionIn, YES);
            _DOMElement.addEventListener("keypress", _toolTipFunctionOut, YES);
            _DOMElement.addEventListener("mouseout", _toolTipFunctionOut, YES);
        }
        else if (_DOMElement.attachEvent)
        {
            _DOMElement.attachEvent("onmouseover", _toolTipFunctionIn);
            _DOMElement.attachEvent("onkeypress", _toolTipFunctionOut);
            _DOMElement.attachEvent("onmouseout", _toolTipFunctionOut);
        }
    }

    _toolTipInstalled = YES;
}

/*! @ignore

    Uninstall the handlers for the tooltip
*/
- (void)_uninstallToolTipEventHandlers
{
    if (!_toolTipInstalled)
        return;

    if (CPDOMAvailable)
    {
        if (_DOMElement.removeEventListener)
        {
            _DOMElement.removeEventListener("mouseover", _toolTipFunctionIn, YES);
            _DOMElement.removeEventListener("keypress", _toolTipFunctionOut, YES);
            _DOMElement.removeEventListener("mouseout", _toolTipFunctionOut, YES);
        }
        else if (_DOMElement.detachEvent)
        {
            _DOMElement.detachEvent("onmouseover", _toolTipFunctionIn);
            _DOMElement.detachEvent("onkeypress", _toolTipFunctionOut);
            _DOMElement.detachEvent("onmouseout", _toolTipFunctionOut);
        }
    }

    _toolTipFunctionIn = nil;
    _toolTipFunctionOut = nil;

    _toolTipInstalled = NO;
}

/*!
    Returns the container view of the receiver
    @return the receiver's containing view
*/
- (CPView)superview
{
    return _superview;
}

/*!
    Returns an array of all the views contained as direct children of the receiver
    @return an array of CPViews
*/
- (CPArray)subviews
{
    return [_subviews copy];
}

/*!
    Returns the window containing this receiver
*/
- (CPWindow)window
{
    return _window;
}

/*!
    Makes the argument a subview of the receiver.
    @param aSubview the CPView to make a subview
*/
- (void)addSubview:(CPView)aSubview
{
    [self _insertSubview:aSubview atIndex:CPNotFound];
}

/*!
    Makes \c aSubview a subview of the receiver. It is positioned relative to \c anotherView
    @param aSubview the view to add as a subview
    @param anOrderingMode specifies \c aSubview's ordering relative to \c anotherView
    @param anotherView \c aSubview will be positioned relative to this argument
*/
- (void)addSubview:(CPView)aSubview positioned:(CPWindowOrderingMode)anOrderingMode relativeTo:(CPView)anotherView
{
    var index = anotherView ? [_subviews indexOfObjectIdenticalTo:anotherView] : CPNotFound;

    // In other words, if no view, then either all the way at the bottom or all the way at the top.
    if (index === CPNotFound)
        index = (anOrderingMode === CPWindowAbove) ? [_subviews count] : 0;

    // else, if we have a view, above if above.
    else if (anOrderingMode === CPWindowAbove)
        ++index;

    [self _insertSubview:aSubview atIndex:index];
}

/* @ignore */
- (void)_insertSubview:(CPView)aSubview atIndex:(int)anIndex
{
    if (aSubview === self)
        [CPException raise:CPInvalidArgumentException reason:"can't add a view as a subview of itself"];
    if (!aSubview._superview && _subviews.indexOf(aSubview) !== CPNotFound)
        [CPException raise:CPInvalidArgumentException reason:"can't insert a subview in duplicate (probably partially decoded)"];

    // Notify the subview that it will be moving.
    [aSubview viewWillMoveToSuperview:self];

    // We will have to adjust the z-index of all views starting at this index.
    var count = _subviews.length,
        lastWindow,
        isNewAddOrMove = aSubview._superview !== self;

    // Dirty the key view loop, in case the window wants to auto recalculate it
    [[self window] _dirtyKeyViewLoop];

    // If this is already one of our subviews, remove it.
    if (aSubview._superview === self)
    {
        var index = [_subviews indexOfObjectIdenticalTo:aSubview];

        // FIXME: should this be anIndex >= count? (last one)
        if (index === anIndex || index === count - 1 && anIndex === count)
            return;

        [_subviews removeObjectAtIndex:index];

        if (CPDOMAvailable)
        {
            CPDOMDisplayServerRemoveChild(_DOMElement, aSubview._DOMElement);
        }

        if (anIndex > index)
            --anIndex;

        //We've effectively made the subviews array shorter, so represent that.
        --count;
    }
    else
    {
        var superview = aSubview._superview;

        lastWindow = [superview window];

        // Remove the view from its previous superview.
        [aSubview _removeFromSuperview];

        [aSubview _postViewWillAppearNotification];
        // Set ourselves as the superview.
        [aSubview _setSuperview:self];

        // lights up the path to the tracking areas of the subtree of aSubview
        if ([aSubview _hasTrackingAreasInSubtree])
            [self _subviewHasTrackingAreasInSubtreeDidChange:YES];

        if ([aSubview _needsUpdateConstraintsInSubtree])
            [self _subviewNeedsUpdateConstraintsInSubtreeDidChange:YES];

        if (aSubview._needsLayout || aSubview._subtreeNeedsLayout)
            _CPViewMarkSubtreeNeedsLayout(self);
    }

    if (anIndex === CPNotFound || anIndex >= count)
    {
        _subviews.push(aSubview);

        if (CPDOMAvailable)
        {
            // Attach the actual node.
            CPDOMDisplayServerAppendChild(_DOMElement, aSubview._DOMElement);
        }
    }
    else
    {
        _subviews.splice(anIndex, 0, aSubview);

        if (CPDOMAvailable)
        {
            // Attach the actual node.
            CPDOMDisplayServerInsertBefore(_DOMElement, aSubview._DOMElement, _subviews[anIndex + 1]._DOMElement);
        }
    }

    if (CPDOMAvailable)
    {
        var origin = aSubview._frame.origin;
        CPDOMDisplayServerSetStyleLeftTop(aSubview._DOMElement, _boundsTransform, origin.x, origin.y);
    }

    /*
        A view controller whose view this is sits between the view and its superview in the
        responder chain: the controller's -nextResponder is the superview. Setting the next
        responder here unconditionally dropped the controller from the chain as soon as its view
        gained a superview, so actions and events never reached the controller.
    */
    var nextResponder = [aSubview nextResponder];

    if (!(nextResponder && [nextResponder respondsToSelector:@selector(isViewLoaded)] && [nextResponder isViewLoaded] && [nextResponder view] === aSubview))
        [aSubview setNextResponder:self];

    [aSubview _scaleSizeUnitSquareToSize:[self _hierarchyScaleSize]];

    [aSubview viewDidMoveToSuperview];

    // Set the subview's window to our own.
    if (_window)
        [aSubview _setWindow:_window];

    if (!_window && lastWindow)
        [aSubview _setWindow:nil];

    [aSubview _recomputeAppearanceWithSuperviewEffectiveAppearance:[self effectiveAppearance]];
    [aSubview _recomputeThemeWithInheritedTheme:[self theme]];

    if (isNewAddOrMove)
        [aSubview _postViewDidAppearNotification];

    // This method might be called before we are fully unarchived, in which case the theme state isn't set up yet
    // and none of the below matters anyhow.
    if (_themeState)
    {
        if ([self hasThemeState:CPThemeStateFirstResponder])
            [aSubview _notifyViewDidBecomeFirstResponder];
        else
            [aSubview _notifyViewDidResignFirstResponder];

        if ([self hasThemeState:CPThemeStateKeyWindow])
            [aSubview _notifyWindowDidBecomeKey];
        else
            [aSubview _notifyWindowDidResignKey];
    }
// MARK: -
// MARK: ConstraintBasedLayout

    if ([_window isAutolayoutEnabled])
    {
        [aSubview _constraintBasedLayoutSubtreeInit];
        // the flags of aSubview (and of its subtree) are added to the subtree flags of the ancestors.
        [self _addSubtreeClassFlagsOfSubview:aSubview];
    }

    [self didAddSubview:aSubview];
}

/*!
    Called when the receiver has added \c aSubview to it's child views.
    @param aSubview the view that was added
*/
- (void)didAddSubview:(CPView)aSubview
{
}

/*!
    Removes the receiver from it's container view and window.
    Does nothing if there's no container view.
*/
- (void)removeFromSuperview
{
    var superview = _superview;

    [self viewWillMoveToSuperview:nil];
    [self _removeFromSuperview];
    [self viewDidMoveToSuperview];

    if (superview)
    {
        [self _setWindow:nil];
        [self _recomputeAppearanceWithSuperviewEffectiveAppearance:[self _inheritedEffectiveAppearance]];
        [self _recomputeThemeWithInheritedTheme:[self _inheritedTheme]];
    }
}

- (void)_removeFromSuperview
{
    if (!_superview)
        return;

    // Dirty the key view loop, in case the window wants to auto recalculate it
    [[self window] _dirtyKeyViewLoop];

    [_superview willRemoveSubview:self];
    [self _postViewWillDisappearNotification];
// MARK: -
// MARK: ConstraintBasedLayout
    // Removes the constraints referring to the subtree from the ancestors, and the constraints of the subtree
    // from the engine. Done before leaving the superview: the ancestors and the engine are still reachable.
    [self _constraintBasedLayoutWillRemoveFromSuperview];

    [_superview._subviews removeObjectIdenticalTo:self];

    // turns off the path to the tracking areas of the subtree in the former ancestors
    if ([self _hasTrackingAreasInSubtree])
        [_superview _subviewHasTrackingAreasInSubtreeDidChange:NO];

    if ([self _needsUpdateConstraintsInSubtree])
        [_superview _subviewNeedsUpdateConstraintsInSubtreeDidChange:NO];

    if (CPDOMAvailable)
    {
        CPDOMDisplayServerRemoveChild(_superview._DOMElement, _DOMElement);
    }

    // If the view is not hidden and one of its ancestors is hidden,
    // notify the view that it is now unhidden.
    [self _setSuperview:nil];
    [self _postViewDidDisappearNotification];

    [self _notifyWindowDidResignKey];
    [self _notifyViewDidResignFirstResponder];
}

/*!
    Replaces the specified child view with another view
    @param aSubview the view to replace
    @param aView the replacement view
*/
- (void)replaceSubview:(CPView)aSubview with:(CPView)aView
{
    if (aSubview._superview !== self || aSubview === aView)
        return;

    var index = [_subviews indexOfObjectIdenticalTo:aSubview];

    [self _insertSubview:aView atIndex:index];

    [aSubview removeFromSuperview];
}

- (void)setSubviews:(CPArray)newSubviews
{
    if (!newSubviews)
        [CPException raise:CPInvalidArgumentException reason:"newSubviews cannot be nil in -[CPView setSubviews:]"];

    // Trivial Case 0: Same array somehow
    if ([_subviews isEqual:newSubviews])
        return;

    // Trivial Case 1: No current subviews, simply add all new subviews.
    if ([_subviews count] === 0)
    {
        var index = 0,
            count = [newSubviews count];

        for (; index < count; ++index)
            [self addSubview:newSubviews[index]];

        return;
    }

    // Trivial Case 2: No new subviews, simply remove all current subviews.
    if ([newSubviews count] === 0)
    {
        var count = [_subviews count];

        while (count--)
            [_subviews[count] removeFromSuperview];

        return;
    }

    // Find out the views that were removed.
    var removedSubviews = [CPMutableSet setWithArray:_subviews];

    [removedSubviews removeObjectsInArray:newSubviews];
    [removedSubviews makeObjectsPerformSelector:@selector(removeFromSuperview)];

    // Find out which views need to be added.
    var addedSubviews = [CPMutableSet setWithArray:newSubviews];

    [addedSubviews removeObjectsInArray:_subviews];

    var addedSubview = nil,
        addedSubviewEnumerator = [addedSubviews objectEnumerator];

    while ((addedSubview = [addedSubviewEnumerator nextObject]) != nil)
        [self addSubview:addedSubview];

    // If the order is fine, no need to reorder.
    if ([_subviews isEqual:newSubviews])
        return;

    _subviews = [newSubviews copy];

    if (!CPDOMAvailable)
        return;

    var index = 0,
        count = [_subviews count];

    for (; index < count; ++index)
    {
        var subview = _subviews[index];

        CPDOMDisplayServerRemoveChild(_DOMElement, subview._DOMElement);
        CPDOMDisplayServerAppendChild(_DOMElement, subview._DOMElement);
    }
}

/* @ignore */
- (void)_setWindow:(CPWindow)aWindow
{
    [[self window] _dirtyKeyViewLoop];

    // Clear out first responder if we're the first responder and leaving.
    if ([_window firstResponder] === self && _window != aWindow)
        [_window makeFirstResponder:nil];

    // Notify the view and its subviews
    [self viewWillMoveToWindow:aWindow];

    // Unregister the drag events from the current window and register
    // them in the new window.
    if (_registeredDraggedTypes)
    {
        [_window _noteUnregisteredDraggedTypes:_registeredDraggedTypes];
        [aWindow _noteRegisteredDraggedTypes:_registeredDraggedTypes];
    }

    // View must be removed from the current window viewsWithTrackingAreas
    if (_window && (_trackingAreas.length > 0))
        [_window _removeTrackingAreaView:self];

    _window = aWindow;

    if (_window)
    {
        var owners;

        if (_trackingAreas.length > 0)
        {
            // View must be added to the new window viewsWithTrackingAreas
            [_window _addTrackingAreaView:self];
            owners = [self _calcTrackingAreaOwners];
        }
        else
            owners = [self];

        // Notify that view tracking areas should be updated
        // Cocoa doesn't notify on leaving a window
        [self _updateTrackingAreasForOwners:owners];

        /*
            2026-12-08: AppKit resets the cursor rectangles of a view that moves to a window, so
            that -resetCursorRects can add them for the first time.
        */
        [_window invalidateCursorRectsForView:self];
    }

// MARK: -
// MARK: ConstraintBasedLayout
    if (_window && ![_window isAutolayoutEnabled] && ([self _needsLayoutEngine] || [self _holdsLayoutConstraints]))
        [self _engageAutolayout];

    var count = [_subviews count];

    while (count--)
        [_subviews[count] _setWindow:aWindow];

    if ([_window isKeyWindow])
        [self setThemeState:CPThemeStateKeyWindow];
    else
        [self unsetThemeState:CPThemeStateKeyWindow];

    [self viewDidMoveToWindow];

    [self _manageToolTipInstallation];

    [[self window] _dirtyKeyViewLoop];
}

/*!
    Returns \c YES if the receiver is, or is a descendant of, \c aView.
    @param aView the view to test for ancestry
*/
- (BOOL)isDescendantOf:(CPView)aView
{
    var view = self;

    do
    {
        if (view === aView)
            return YES;
    } while(view = [view superview])

    return NO;
}

/*!
    Called when the receiver's superview has changed.
*/
- (void)viewDidMoveToSuperview
{
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

/*!
    Called when the receiver has been moved to a new CPWindow.
*/
- (void)viewDidMoveToWindow
{
    var window = [self window];

    // If the view is inside a window with the HUD style mask, turn on the HUD state
    if (window && ([window styleMask] & CPHUDBackgroundWindowMask))
        [self setThemeState:CPThemeStateHUD];
    else
        [self unsetThemeState:CPThemeStateHUD];
}

/*!
    Called when the receiver is about to be moved to a new view.
    @param aView the view to which the receiver will be moved
*/
- (void)viewWillMoveToSuperview:(CPView)aView
{
    _isSuperviewAClipView = [aView isKindOfClass:[CPClipView class]];

    [self _removeObservers];

    if (aView)
        [self _addObservers];
}

/*!
    Called when the receiver is about to be moved to a new window.
    @param aWindow the window to which the receiver will be moved.
*/
- (void)viewWillMoveToWindow:(CPWindow)aWindow
{
}

/*!
    Called when the receiver is about to remove one of its subviews.
    @param aView the view that will be removed
*/
- (void)willRemoveSubview:(CPView)aView
{
}

- (void)_removeObservers
{
    if (!_isObserving)
        return;

    var count = [_subviews count];

    while (count--)
        [_subviews[count] _removeObservers];

    _isObserving = NO;
}

- (void)_addObservers
{
    if (_isObserving)
        return;

    var count = [_subviews count];

    while (count--)
        [_subviews[count] _addObservers];

    _isObserving = YES;
}

/*!
    Returns the menu item containing the receiver or one of its ancestor views.
    @return a menu item, or \c nil if the view or one of its ancestors wasn't found
*/
- (CPMenuItem)enclosingMenuItem
{
    var view = self;

    while (view && ![view isKindOfClass:[_CPMenuItemView class]])
        view = [view superview];

    if (view)
        return view._menuItem;

    return nil;
/*    var view = self,
        enclosingMenuItem = _enclosingMenuItem;

    while (!enclosingMenuItem && (view = view._enclosingMenuItem))
        view = [view superview];

    return enclosingMenuItem;*/
}

- (void)setTag:(CPInteger)aTag
{
    _tag = aTag;
}

- (CPInteger)tag
{
    return _tag;
}

- (CPView)viewWithTag:(CPInteger)aTag
{
    if ([self tag] === aTag)
        return self;

    var index = 0,
        count = _subviews.length;

    for (; index < count; ++index)
    {
        var view = [_subviews[index] viewWithTag:aTag];

        if (view)
            return view;
    }

    return nil;
}

/*!
    Returns whether the view is flipped.
    @return \c YES if the view is flipped. \c NO, otherwise.
*/
- (BOOL)isFlipped
{
    return YES;
}

/*!
    Sets the frame size of the receiver to the dimensions and origin of the provided rectangle in the coordinate system
    of the superview. The method also posts a CPViewFrameDidChangeNotification to the notification
    center if the receiver is configured to do so. If the frame is the same as the current frame, the method simply
    returns (and no notification is posted).
    @param aFrame the rectangle specifying the new origin and size  of the receiver
*/
- (void)setFrame:(CGRect)aFrame
{
    if (CGRectEqualToRect(_frame, aFrame) && !_forceUpdates)
        return;

    // Save the previous value as we can be traveling down the view hierarchy.
    // If view is not connected with a window don't update tracking areas.
    var saveInhibitUpdateTrackingAreas = _window ? _window._inhibitUpdateTrackingAreas : YES;

    // We only want to update tracking areas once so turn it off for all views.
    if (_window)
        _window._inhibitUpdateTrackingAreas = YES;

    // Turn off change notifications for only this view
    _inhibitFrameAndBoundsChangedNotifications = YES;

    [self setFrameOrigin:aFrame.origin];
    [self setFrameSize:aFrame.size];

    if (_window)
        _window._inhibitUpdateTrackingAreas = saveInhibitUpdateTrackingAreas;

    _inhibitFrameAndBoundsChangedNotifications = NO;

    if (_postsFrameChangedNotifications)
        [CachedNotificationCenter postNotificationName:CPViewFrameDidChangeNotification object:self];

    if (_isSuperviewAClipView)
        [[self superview] viewFrameChanged:[[CPNotification alloc] initWithName:CPViewFrameDidChangeNotification object:self userInfo:nil]];

    if (!saveInhibitUpdateTrackingAreas)
        [self _updateTrackingAreasWithRecursion:YES];
}

/*!
    Returns the receiver's frame.
    @return a copy of the receiver's frame
*/
- (CGRect)frame
{
    return CGRectMakeCopy(_frame);
}

- (CGPoint)frameOrigin
{
    return CGPointMakeCopy(_frame.origin);
}

- (CGSize)frameSize
{
    return CGSizeMakeCopy(_frame.size);
}

/*!
    Moves the center of the receiver's frame to the provided point. The point is defined in the superview's coordinate system.
    The method posts a CPViewFrameDidChangeNotification to the default notification center if the receiver
    is configured to do so. If the specified origin is the same as the frame's current origin, the method will
    simply return (and no notification will be posted).
    @param aPoint the new origin point
*/
- (void)setCenter:(CGPoint)aPoint
{
    [self setFrameOrigin:CGPointMake(aPoint.x - _frame.size.width / 2.0, aPoint.y - _frame.size.height / 2.0)];
}

/*!
    Returns the center of the receiver's frame in the superview's coordinate system.
    @return CGPoint the center point of the receiver's frame
*/
- (CGPoint)center
{
    return CGPointMake(_frame.size.width / 2.0 + _frame.origin.x, _frame.size.height / 2.0 + _frame.origin.y);
}

/*!
    Sets the receiver's frame origin to the provided point. The point is defined in the superview's coordinate system.
    The method posts a CPViewFrameDidChangeNotification to the default notification center if the receiver
    is configured to do so. If the specified origin is the same as the frame's current origin, the method will
    simply return (and no notification will be posted).
    @param aPoint the new origin point
*/
- (void)setFrameOrigin:(CGPoint)aPoint
{
    var origin = _frame.origin;

    if (!aPoint || (CGPointEqualToPoint(origin, aPoint) && !_forceUpdates))
        return;

    origin.x = aPoint.x;
    origin.y = aPoint.y;

    if (_postsFrameChangedNotifications && !_inhibitFrameAndBoundsChangedNotifications)
        [CachedNotificationCenter postNotificationName:CPViewFrameDidChangeNotification object:self];

    if (_isSuperviewAClipView && !_inhibitFrameAndBoundsChangedNotifications)
        [[self superview] viewFrameChanged:[[CPNotification alloc] initWithName:CPViewFrameDidChangeNotification object:self userInfo:nil]];

    if (CPDOMAvailable && !_inhibitDOMUpdates)
    {
        var transform = _superview ? _superview._boundsTransform : NULL;
        CPDOMDisplayServerSetStyleLeftTop(_DOMElement, transform, origin.x, origin.y);
    }

    if (_window && !_window._inhibitUpdateTrackingAreas && !_inhibitFrameAndBoundsChangedNotifications)
    {
        [self _updateTrackingAreasWithRecursion:YES];
    }
// MARK: -
// MARK: ConstraintBasedLayout
    if (!_engineIsUpdatingGeometry && _needsConstraintBasedLayout)
    {
        _FrameDidExplicitChangeInConstraintBasedLayout(self, _autoresizingConstraints, YES, NO);
    }
}

/*!
    Sets the receiver's frame size. If \c aSize is the same as the frame's current dimensions, this
    method simply returns. The method posts a CPViewFrameDidChangeNotification to the
    default notification center if the receiver is configured to do so.
    @param aSize the new size for the frame
*/
- (void)setFrameSize:(CGSize)aSize
{
    var size = _frame.size;

    if (!aSize || (CGSizeEqualToSize(size, aSize) && !_forceUpdates))
        return;

    var oldSize = CGSizeMakeCopy(size);

    size.width = aSize.width;
    size.height = aSize.height;

    if (YES)
    {
        _bounds.size.width = aSize.width * 1 / _scaleSize.width;
        _bounds.size.height = aSize.height * 1 / _scaleSize.height;
    }

    if (_layer)
    {
        [_layer _owningViewBoundsChanged];
    }

    if (_autoresizesSubviews)
    {
        [self resizeSubviewsWithOldSize:oldSize];
    }

    if (CPDOMAvailable)
    {
    [self _setDisplayServerSetStyleSize:size];

    if (_backgroundType !== BackgroundTrivialColor)
    {
        if (_backgroundType === BackgroundTransparentColor)
        {
            CPDOMDisplayServerSetStyleSize(_DOMImageParts[0], size.width, size.height);
        }
        else
        {
            var images = [[_backgroundColorResolved patternImage] imageSlices],
                partIndex = 0,
                frameSize = aSize;

            if (_backgroundType === BackgroundVerticalThreePartImage)
            {
                var top = _DOMImageSizes[0] ? _DOMImageSizes[0].height : 0,
                    bottom = _DOMImageSizes[2] ? _DOMImageSizes[2].height : 0;

                // Make sure to repeat the top and bottom pieces horizontally if they're not the exact width needed.
                if (top)
                {
                    CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], frameSize.width + "px", top + "px");
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], size.width, top);
                    partIndex++;
                }
                if (_DOMImageSizes[1])
                {
                    var height = frameSize.height - top - bottom;

                    CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], frameSize.width + "px", height + "px");
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], size.width, size.height - top - bottom);
                    partIndex++;
                }
                if (bottom)
                {
                    CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], frameSize.width + "px", bottom + "px");
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], size.width, bottom);
                }
            }
            else if (_backgroundType === BackgroundHorizontalThreePartImage)
            {
                var left = _DOMImageSizes[0] ? _DOMImageSizes[0].width : 0,
                    right = _DOMImageSizes[2] ? _DOMImageSizes[2].width : 0;

                // Make sure to repeat the left and right pieces vertically if they're not the exact height needed.
                if (left)
                {
                    CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], left + "px", frameSize.height + "px");
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], left, size.height);
                    partIndex++;
                }
                if (_DOMImageSizes[1])
                {
                    var width = (frameSize.width - left - right);

                    CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], width + "px", frameSize.height + "px");
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], size.width - left - right, size.height);
                    partIndex++;
                }
                if (right)
                {
                    CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], right + "px", frameSize.height + "px");
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], right, size.height);
                }
            }
            else if (_backgroundType === BackgroundNinePartImage)
            {
                var left = _DOMImageSizes[0] ? _DOMImageSizes[0].width : 0,
                    right = _DOMImageSizes[2] ? _DOMImageSizes[2].width : 0,
                    top = _DOMImageSizes[0] ? _DOMImageSizes[0].height : 0,
                    bottom = _DOMImageSizes[6] ? _DOMImageSizes[6].height : 0,
                    width = size.width - left - right,
                    height = size.height - top - bottom;

                if (_DOMImageSizes[0])
                    partIndex++;
                if (_DOMImageSizes[1])
                {
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], width, top);
                    partIndex++;
                }
                if (_DOMImageSizes[2])
                    partIndex++;
                if (_DOMImageSizes[3])
                {
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], _DOMImageSizes[3].width, height);
                    partIndex++;
                }
                if (_DOMImageSizes[4])
                {
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], width, height);
                    partIndex++;
                }
                if (_DOMImageSizes[5])
                {
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], _DOMImageSizes[5].width, height);
                    partIndex++;
                }
                if (_DOMImageSizes[6])
                    partIndex++;
                if (_DOMImageSizes[7])
                {
                    CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], width, _DOMImageSizes[7].height);
                }
            }
        }
    }
    }

    // MARK: -
    // MARK: ConstraintBasedLayout
    if (!_engineIsUpdatingGeometry || (_viewClassFlags & CPViewHasCustomLayoutSubviews) !== 0)
    {
        [self setNeedsLayout];
    }

    [self setNeedsDisplay:YES];

    if (_postsFrameChangedNotifications && !_inhibitFrameAndBoundsChangedNotifications)
        [CachedNotificationCenter postNotificationName:CPViewFrameDidChangeNotification object:self];

    if (_isSuperviewAClipView && !_inhibitFrameAndBoundsChangedNotifications)
        [[self superview] viewFrameChanged:[[CPNotification alloc] initWithName:CPViewFrameDidChangeNotification object:self userInfo:nil]];

    if (_window && !_window._inhibitUpdateTrackingAreas && !_inhibitFrameAndBoundsChangedNotifications)
        [self _updateTrackingAreasWithRecursion:!_autoresizesSubviews];

// MARK: -
// MARK: ConstraintBasedLayout
    if (!_engineIsUpdatingGeometry && _needsConstraintBasedLayout)
        _FrameDidExplicitChangeInConstraintBasedLayout(self, _autoresizingConstraints, NO, YES);
}

/*!
    This method is used to set the width and height of the _DOMElement. It cares about the scale of the view.
    When scaling, for instance with a size (0.5, 0.5), the bounds of the view will be multiply by 2. It's why we multiply by the inverse of the scaling.
    The view will finally keep the same proportion for the user on the screen.
*/
- (void)_setDisplayServerSetStyleSize:(CGSize)aSize
{
    if (!CPDOMAvailable)
        return;

    var scale = [self scaleSize];

    if (!_inhibitDOMUpdates)
        CPDOMDisplayServerSetStyleSize(_DOMElement, aSize.width * 1 / scale.width, aSize.height * 1 / scale.height);

    if (_DOMContentsElement)
    {
        CPDOMDisplayServerSetSize(_DOMContentsElement, aSize.width * _highDPIRatio * 1 / scale.width, aSize.height * _highDPIRatio * 1 / scale.height);
        CPDOMDisplayServerSetStyleSize(_DOMContentsElement, aSize.width * 1 / scale.width, aSize.height * 1 / scale.height);

        _needToSetTransformMatrix = YES;
    }
}

/*!
    Sets the receiver's bounds. The bounds define the size and location of the receiver inside it's frame. Posts a
    CPViewBoundsDidChangeNotification to the default notification center if the receiver is configured to do so.
    @param bounds the new bounds
*/
- (void)setBounds:(CGRect)bounds
{
    if (CGRectEqualToRect(_bounds, bounds))
        return;

    _inhibitFrameAndBoundsChangedNotifications = YES;

    [self setBoundsOrigin:bounds.origin];
    [self setBoundsSize:bounds.size];

    _inhibitFrameAndBoundsChangedNotifications = NO;

    if (_postsBoundsChangedNotifications)
        [CachedNotificationCenter postNotificationName:CPViewBoundsDidChangeNotification object:self];

    if (_isSuperviewAClipView)
        [[self superview] viewBoundsChanged:[[CPNotification alloc] initWithName:CPViewBoundsDidChangeNotification object:self userInfo:nil]];

    if (_window && !_window._inhibitUpdateTrackingAreas)
        [self _updateTrackingAreasWithRecursion:YES];
}

/*!
    Returns the receiver's bounds. The bounds define the size
    and location of the receiver inside its frame.
*/
- (CGRect)bounds
{
    return CGRectMakeCopy(_bounds);
}

- (CGPoint)boundsOrigin
{
    return CGPointMakeCopy(_bounds.origin);
}

- (CGSize)boundsSize
{
    return CGSizeMakeCopy(_bounds.size);
}

/*!
    Sets the location of the receiver inside its frame. The method
    posts a CPViewBoundsDidChangeNotification to the
    default notification center if the receiver is configured to do so.
    @param aPoint the new location for the receiver
*/
- (void)setBoundsOrigin:(CGPoint)aPoint
{
    var origin = _bounds.origin;

    if (CGPointEqualToPoint(origin, aPoint))
        return;

    origin.x = aPoint.x;
    origin.y = aPoint.y;

    if (origin.x != 0 || origin.y != 0)
    {
        _boundsTransform = CGAffineTransformMakeTranslation(-origin.x, -origin.y);
        _inverseBoundsTransform = CGAffineTransformInvert(_boundsTransform);
    }
    else
    {
        _boundsTransform = nil;
        _inverseBoundsTransform = nil;
    }

    if (_layer)
        [_layer _owningViewBoundsChanged];

    if (CPDOMAvailable)
    {
    var index = _subviews.length;

    while (index--)
    {
        var view = _subviews[index],
            origin = view._frame.origin;

        CPDOMDisplayServerSetStyleLeftTop(view._DOMElement, _boundsTransform, origin.x, origin.y);
    }
    }

    if (_postsBoundsChangedNotifications && !_inhibitFrameAndBoundsChangedNotifications)
        [CachedNotificationCenter postNotificationName:CPViewBoundsDidChangeNotification object:self];

    if (_isSuperviewAClipView && !_inhibitFrameAndBoundsChangedNotifications)
        [[self superview] viewBoundsChanged:[[CPNotification alloc] initWithName:CPViewBoundsDidChangeNotification object:self userInfo:nil]];

    if (_window && !_window._inhibitUpdateTrackingAreas && !_inhibitFrameAndBoundsChangedNotifications)
        [self _updateTrackingAreasWithRecursion:YES];
}

/*!
    Sets the receiver's size inside its frame. The method posts a
    CPViewBoundsDidChangeNotification to the default
    notification center if the receiver is configured to do so.
    @param aSize the new size for the receiver
*/
- (void)setBoundsSize:(CGSize)aSize
{
    var size = _bounds.size;

    if (CGSizeEqualToSize(size, aSize))
        return;

    var frameSize = _frame.size;

    if (!CGSizeEqualToSize(size, frameSize))
    {
        var origin = _bounds.origin;

        origin.x /= size.width / frameSize.width;
        origin.y /= size.height / frameSize.height;
    }

    size.width = aSize.width;
    size.height = aSize.height;

    if (!CGSizeEqualToSize(size, frameSize))
    {
        var origin = _bounds.origin;

        origin.x *= size.width / frameSize.width;
        origin.y *= size.height / frameSize.height;
    }

    var newScaleSize;

    if (size && size.width !== 0 && size.height !== 0 && frameSize)
        newScaleSize = CGSizeMake(frameSize.width / size.width, frameSize.height / size.height);
    else
        newScaleSize = CGSizeMake(1.0, 1.0);

    // Only update and propagate if the scale factor has actually changed
    if (!CGSizeEqualToSize(_scaleSize, newScaleSize))
    {
        [self willChangeValueForKey:@"scaleSize"];
        _scaleSize = newScaleSize;
        _isScaled = (_scaleSize.width !== 1.0 || _scaleSize.height !== 1.0);
        [self didChangeValueForKey:@"scaleSize"];

        [self _scaleSizeUnitSquareToSize:CGSizeMake(1.0, 1.0)];
    }

    if (_layer)
        [_layer _owningViewBoundsChanged];

    if (_postsBoundsChangedNotifications && !_inhibitFrameAndBoundsChangedNotifications)
        [CachedNotificationCenter postNotificationName:CPViewBoundsDidChangeNotification object:self];

    if (_isSuperviewAClipView && !_inhibitFrameAndBoundsChangedNotifications)
        [[self superview] viewBoundsChanged:[[CPNotification alloc] initWithName:CPViewBoundsDidChangeNotification object:self userInfo:nil]];

    if (_window && !_window._inhibitUpdateTrackingAreas && !_inhibitFrameAndBoundsChangedNotifications)
        [self _updateTrackingAreasWithRecursion:YES];
}

/*!
    Notifies subviews that the superview changed size.
    @param aSize the size of the old superview
*/
- (void)resizeWithOldSuperviewSize:(CGSize)aSize
{
    var mask = [self autoresizingMask];

    if ((mask === CPViewNotSizable) || !_superview)
        return;

    var frame = _superview._frame,
        newFrame = CGRectMakeCopy(_frame),
        dX = frame.size.width - aSize.width,
        dY = frame.size.height - aSize.height,
        evenFractionX = 1.0 / ((mask & CPViewMinXMargin ? 1 : 0) + (mask & CPViewWidthSizable ? 1 : 0) + (mask & CPViewMaxXMargin ? 1 : 0)),
        evenFractionY = 1.0 / ((mask & CPViewMinYMargin ? 1 : 0) + (mask & CPViewHeightSizable ? 1 : 0) + (mask & CPViewMaxYMargin ? 1 : 0)),
        baseX = (mask & CPViewMinXMargin    ? _frame.origin.x : 0) +
                (mask & CPViewWidthSizable  ? _frame.size.width : 0) +
                (mask & CPViewMaxXMargin    ? aSize.width - _frame.size.width - _frame.origin.x : 0),
        baseY = (mask & CPViewMinYMargin    ? _frame.origin.y : 0) +
                (mask & CPViewHeightSizable ? _frame.size.height : 0) +
                (mask & CPViewMaxYMargin    ? aSize.height - _frame.size.height - _frame.origin.y : 0);

    if (mask & CPViewMinXMargin)
        newFrame.origin.x += dX * (baseX > 0 ? _frame.origin.x / baseX : evenFractionX);

    if (mask & CPViewWidthSizable)
        newFrame.size.width += dX * (baseX > 0 ? _frame.size.width / baseX : evenFractionX);

    if (mask & CPViewMinYMargin)
        newFrame.origin.y += dY * (baseY > 0 ? _frame.origin.y / baseY : evenFractionY);

    if (mask & CPViewHeightSizable)
        newFrame.size.height += dY * (baseY > 0 ? _frame.size.height / baseY : evenFractionY);

    [self setFrame:newFrame];
}

/*!
    Initiates \c -superviewSizeChanged: messages to subviews.
    @param aSize the size for the subviews
*/
- (void)resizeSubviewsWithOldSize:(CGSize)aSize
{
    if (_needsConstraintBasedLayout && (_viewClassFlags & (CPViewSubtreeFlags | CPViewRefusesConstraintBasedLayout)) === 0)
    {
        // None of the views in the subtree needs a custom layout or custom drawing or forced autosize.
        return;
    }

    var count = _subviews.length;

    while (count--)
    {
        var subview = _subviews[count];
        // MARK: -
        // MARK: ConstraintBasedLayout
        if (![subview _needsConstraintBasedLayout])
        {
            // This is where autosize happens
            [subview resizeWithOldSuperviewSize:aSize];
        }
    }
}

/*!
    Specifies whether the receiver view should automatically resize its
    subviews when its \c -setFrameSize: method receives a change.
    @param aFlag If \c YES, then subviews will automatically be resized
    when this view is resized. \c NO means the views will not
    be resized automatically.
*/
- (void)setAutoresizesSubviews:(BOOL)aFlag
{
    _autoresizesSubviews = !!aFlag;
}

/*!
    Reports whether the receiver automatically resizes its subviews when its frame size changes.
    @return \c YES means it resizes its subviews on a frame size change.
*/
- (BOOL)autoresizesSubviews
{
    return _autoresizesSubviews;
}

/*!
    Determines automatic resizing behavior.
    @param aMask a bit mask with options
*/
- (void)setAutoresizingMask:(unsigned)aMask
{
    _autoresizingMask = aMask;
}

/*!
    Returns the bit mask options for resizing behavior
*/
- (unsigned)autoresizingMask
{
    return _autoresizingMask;
}

// Fullscreen Mode

/*!
    Puts the receiver into full screen mode.
*/
- (BOOL)enterFullScreenMode
{
    return [self enterFullScreenMode:nil withOptions:nil];
}

/*!
    Puts the receiver into full screen mode.
    @param aScreen the that should be used
    @param options configuration options
*/
- (BOOL)enterFullScreenMode:(CPScreen)aScreen withOptions:(CPDictionary)options
{
    _fullScreenModeState = _CPViewFullScreenModeStateMake(self);

    var fullScreenWindow = [[CPWindow alloc] initWithContentRect:[[CPPlatformWindow primaryPlatformWindow] contentBounds] styleMask:CPBorderlessWindowMask];

    [fullScreenWindow setLevel:CPScreenSaverWindowLevel];
    [fullScreenWindow setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

    var contentView = [fullScreenWindow contentView];

    [contentView setBackgroundColor:[CPColor blackColor]];
    [contentView addSubview:self];

    [self setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
    [self setFrame:CGRectMakeCopy([contentView bounds])];

    [fullScreenWindow makeKeyAndOrderFront:self];

    [fullScreenWindow makeFirstResponder:self];

    _isInFullScreenMode = YES;

    return YES;
}

/*!
    The receiver should exit full screen mode.
*/
- (void)exitFullScreenMode
{
    [self exitFullScreenModeWithOptions:nil];
}

/*!
    The receiver should exit full screen mode.
    @param options configurations options
*/
- (void)exitFullScreenModeWithOptions:(CPDictionary)options
{
    if (!_isInFullScreenMode)
        return;

    _isInFullScreenMode = NO;

    [self setFrame:_fullScreenModeState.frame];
    [self setAutoresizingMask:_fullScreenModeState.autoresizingMask];
    [_fullScreenModeState.superview _insertSubview:self atIndex:_fullScreenModeState.index];

    [[self window] orderOut:self];
}

/*!
    Returns \c YES if the receiver is currently in full screen mode.
*/
- (BOOL)isInFullScreenMode
{
    return _isInFullScreenMode;
}

/*!
    Sets whether the receiver should be hidden.
    @param aFlag \c YES makes the receiver hidden.
*/
- (void)setHidden:(BOOL)aFlag
{
    aFlag = !!aFlag;

    if (_isHidden === aFlag)
        return;

    // FIXME: Should we return to visibility?  This breaks in FireFox, Opera, and IE.
    // _DOMElement.style.visibility = (_isHidden = aFlag) ? "hidden" : "visible";
    if (CPDOMAvailable)
    {
        _DOMElement.style.display = aFlag ? "none" : "block";
    }

    if (aFlag)
    {
        var view = [_window firstResponder];

        if ([view isKindOfClass:[CPView class]])
        {
            do
            {
               if (self === view)
               {
                  [_window makeFirstResponder:[self nextValidKeyView]];
                  break;
               }
            }
            while (view = [view superview]);
        }

        [self _postViewWillDisappearNotification];
        [self _recursiveGainedHiddenAncestor];
    }
    else
    {
        [self setNeedsDisplay:YES];

        [self _postViewWillAppearNotification];
        [self _recursiveLostHiddenAncestor];
    }

    _isHidden = aFlag;
}

- (void)_postViewWillAppearNotification
{
    [[CPNotificationCenter defaultCenter] postNotificationName:_CPViewWillAppearNotification object:self userInfo:nil];
}

- (void)_postViewDidAppearNotification
{
    [[CPNotificationCenter defaultCenter] postNotificationName:_CPViewDidAppearNotification object:self userInfo:nil];
}

- (void)_postViewWillDisappearNotification
{
    [[CPNotificationCenter defaultCenter] postNotificationName:_CPViewWillDisappearNotification object:self userInfo:nil];
}

- (void)_postViewDidDisappearNotification
{
    [[CPNotificationCenter defaultCenter] postNotificationName:_CPViewDidDisappearNotification object:self userInfo:nil];
}

- (void)_setSuperview:(CPView)aSuperview
{
    var hasOldSuperview = (_superview != nil),
        hasNewSuperview = (aSuperview != nil),
        oldSuperviewIsHidden = hasOldSuperview && [_superview isHiddenOrHasHiddenAncestor],
        newSuperviewIsHidden = hasNewSuperview && [aSuperview isHiddenOrHasHiddenAncestor];

    if (!newSuperviewIsHidden && oldSuperviewIsHidden)
        [self _recursiveLostHiddenAncestor];

    if (newSuperviewIsHidden && !oldSuperviewIsHidden)
        [self _recursiveGainedHiddenAncestor];

    _superview = aSuperview;

    // Notifications are now posted manually from _insertSubview and _removeFromSuperview
}

- (void)_recursiveLostHiddenAncestor
{
    if (_isHiddenOrHasHiddenAncestor)
    {
        _isHiddenOrHasHiddenAncestor = NO;
        [self viewDidUnhide];
    }

    [_subviews enumerateObjectsUsingBlock:function(view, idx, stop)
    {
        [view _recursiveLostHiddenAncestor];
    }];
}

- (void)_recursiveGainedHiddenAncestor
{
    if (!_isHidden)
    {
        [self viewDidHide];
    }

    _isHiddenOrHasHiddenAncestor = YES;

    [_subviews enumerateObjectsUsingBlock:function(view, idx, stop)
        {
            [view _recursiveGainedHiddenAncestor];
        }
    ];
}

/*!
    Returns \c YES if the receiver is hidden.
*/
- (BOOL)isHidden
{
    return _isHidden;
}

- (void)setClipsToBounds:(BOOL)shouldClip
{
    if (_clipsToBounds === shouldClip)
        return;

    _clipsToBounds = shouldClip;

    if (!CPDOMAvailable)
        return;

    _DOMElement.style.overflow = _clipsToBounds ? "hidden" :  "visible";
}

- (BOOL)clipsToBounds
{
    return _clipsToBounds;
}

/*!
    Sets the opacity of the receiver. The value must be in the range of 0.0 to 1.0, where 0.0 is
    completely transparent and 1.0 is completely opaque.
    @param anAlphaValue an alpha value ranging from 0.0 to 1.0.
*/
- (void)setAlphaValue:(float)anAlphaValue
{
    if (_opacity === anAlphaValue)
        return;

    _opacity = anAlphaValue;

    if (!CPDOMAvailable)
        return;

    if (CPFeatureIsCompatible(CPOpacityRequiresFilterFeature))
    {
        if (anAlphaValue === 1.0)
            try { _DOMElement.style.removeAttribute("filter") } catch (anException) { }
        else
            _DOMElement.style.filter = "alpha(opacity=" + anAlphaValue * 100 + ")";
    }
    else
        _DOMElement.style.opacity = anAlphaValue;
}

/*!
    Returns the alpha value of the receiver. Ranges from 0.0 to
    1.0, where 0.0 is completely transparent and 1.0 is completely opaque.
*/
- (float)alphaValue
{
    return _opacity;
}

/*!
    Returns \c YES if the receiver is hidden, or one
    of it's ancestor views is hidden. \c NO, otherwise.
*/
- (BOOL)isHiddenOrHasHiddenAncestor
{
    return _isHiddenOrHasHiddenAncestor;
}

/*!
    Returns the closest ancestor shared by the receiver and a given view.
    @param aView The view to test (along with the receiver) for closest shared ancestor.
    @returns The closest ancestor or nil if there’s no such object. Returns self if aView is identical to the receiver.
*/
- (CPView)ancestorSharedWithView:(CPView)aView
{
    if (self == aView)                  // Are they the same view?
      return self;

    if ([self isDescendantOf:aView])    // Is self a descendant of view?
      return aView;

    if ([aView isDescendantOf:self])    // Is view a descendant of self?
      return self;

    // If neither are descendants of each other and either does not have a
    // superview then they cannot have a common ancestor

    if (![self superview] || ![aView superview])
      return nil;

    // Find the common ancestor of superviews
    return [[self superview] ancestorSharedWithView:[aView superview]];
}

/*!
    Returns YES if the view is not hidden, has no hidden ancestor and doesn't belong to a hidden window.
*/
- (BOOL)_isVisible
{
    return ![self isHiddenOrHasHiddenAncestor] && [[self window] isVisible];
}

/*!
    Called when the return value of isHiddenOrHasHiddenAncestor becomes YES,
    e.g. when this view becomes hidden due to a setHidden:YES message to
    itself or to one of its superviews.

    Note: in the current implementation, viewDidHide may be called multiple
    times if additional superviews are hidden, even if
    isHiddenOrHasHiddenAncestor was already YES.
*/
- (void)viewDidHide
{

}

/*!
    Called when the return value of isHiddenOrHasHiddenAncestor becomes NO,
    e.g. when this view stops being hidden due to a setHidden:NO message to
    itself or to one of its superviews.

    Note: in the current implementation, viewDidUnhide may be called multiple
    times if additional superviews are unhidden, even if
    isHiddenOrHasHiddenAncestor was already NO.
*/
- (void)viewDidUnhide
{

}

/*!
    Returns whether the receiver should be sent a \c -mouseDown: message for \c anEvent.<br/>
    Returns \c NO by default.
    @return \c YES, if the view object accepts first mouse-down event. \c NO, otherwise.
*/
- (BOOL)acceptsFirstMouse:(CPEvent)anEvent
{
    return NO;
}

/*!
    Returns whether or not the view responds to hit tests.
    @return \c YES if this view listens to \c -hitTest messages, \c NO otherwise.
*/
- (BOOL)hitTests
{
    return _hitTests;
}

/*!
    Set whether or not the view should respond to hit tests.
    @param shouldHitTest should be \c YES if this view should respond to hit tests, \c NO otherwise.
*/
- (void)setHitTests:(BOOL)shouldHitTest
{
    _hitTests = !!shouldHitTest;
}

/*!
    Tests whether a point is contained within this view, or one of its subviews.
    @param aPoint the point to test
    @return returns the containing view, or nil if the point is not contained
*/
- (CPView)hitTest:(CGPoint)aPoint
{
    if (_isHidden || !_hitTests)
        return nil;

    var frame = _frame,
        sizeScale = [self _hierarchyScaleSize];

    if (_isScaled)
        frame = CGRectApplyAffineTransform(_frame, CGAffineTransformMakeScale([_superview _hierarchyScaleSize].width, [_superview _hierarchyScaleSize].height));
    else
        frame = CGRectApplyAffineTransform(_frame, CGAffineTransformMakeScale(sizeScale.width, sizeScale.height));

    if (!CGRectContainsPoint(frame, aPoint))
        return nil;

    var view = nil,
        i = _subviews.length,
        adjustedPoint = CGPointMake(aPoint.x - CGRectGetMinX(frame), aPoint.y - CGRectGetMinY(frame));

    if (_inverseBoundsTransform)
    {
        var affineTransform = CGAffineTransformMakeCopy(_inverseBoundsTransform);

        if (_isScaled)
        {
            affineTransform.tx *= [_superview _hierarchyScaleSize].width;
            affineTransform.ty *= [_superview _hierarchyScaleSize].height;
        }
        else
        {
            affineTransform.tx *= sizeScale.width;
            affineTransform.ty *= sizeScale.height;
        }

        adjustedPoint = CGPointApplyAffineTransform(adjustedPoint, affineTransform);
    }


    while (i--)
        if (view = [_subviews[i] hitTest:adjustedPoint])
            return view;

    return self;
}

/*!
    Returns \c YES if this view requires a panel to become key. Normally only text fields, so this returns \c NO.
*/
- (BOOL)needsPanelToBecomeKey
{
    return NO;
}

/*!
    Returns \c YES if mouse events aren't needed by the receiver and can be sent to the superview. The
    default implementation returns \c NO if the view is opaque.
*/
- (BOOL)mouseDownCanMoveWindow
{
    return ![self isOpaque];
}

- (void)mouseDown:(CPEvent)anEvent
{
    if ([self mouseDownCanMoveWindow])
        [super mouseDown:anEvent];
}

- (void)rightMouseDown:(CPEvent)anEvent
{
    var menu = [self menuForEvent:anEvent];

    if (menu)
        [CPMenu popUpContextMenu:menu withEvent:anEvent forView:self];
    /*
        A view with a superview passes the event up the responder chain. The test was on the
        class of the next responder, which is a view controller when the view belongs to one.
    */
    else if ([self superview])
        [super rightMouseDown:anEvent];
    else
        [[[anEvent window] platformWindow] _propagateContextMenuDOMEvent:NO];
}

- (CPMenu)menuForEvent:(CPEvent)anEvent
{
    return [self menu] || [[self class] defaultMenu];
}

/*!
    Returns the shadow drawn under the receiver's content, or nil.
*/
- (CPShadow)shadow
{
    return _shadow;
}

/*!
    Sets the shadow drawn under the receiver's content, as NSView's shadow property does.
    The receiver keeps a copy, so a later change to aShadow does not change it. nil removes
    the shadow.

    The shadow follows the receiver's drawn content, not its frame: it is the CSS drop-shadow
    filter of the receiver's element. As in AppKit, the offset is in the base coordinate
    system, so a positive height moves the shadow up. A shadow colour that depends on the
    appearance is drawn again when the receiver's effective appearance changes.

    @param aShadow the shadow, or nil
*/
- (void)setShadow:(CPShadow)aShadow
{
    if (aShadow === [CPNull null])
        aShadow = nil;

    _shadow = aShadow ? [CPShadow shadowWithOffset:CGSizeMakeCopy([aShadow shadowOffset]) blurRadius:[aShadow shadowBlurRadius] color:[aShadow shadowColor]] : nil;

    [self _writeShadowIfNeeded];
}

/*
    Returns the CSS filter that draws the receiver's shadow in its effective appearance, or
    "" without a shadow. CSS draws a drop shadow with a Gaussian of the given standard
    deviation, and defines a blur radius as twice the standard deviation (CSS Backgrounds,
    box-shadow), so the AppKit blur radius is halved. The vertical offset changes sign,
    because AppKit's points up and CSS's points down.
*/
- (CPString)_shadowFilterText
{
    if (!_shadow)
        return "";

    var color = [self _resolvedBackgroundColor:[_shadow shadowColor] || [CPColor colorWithWhite:0.0 alpha:1.0 / 3.0]],
        offset = [_shadow shadowOffset];

    return "drop-shadow(" + offset.width + "px " + (-offset.height) + "px " + ([_shadow shadowBlurRadius] / 2.0) + "px " + [color cssString] + ")";
}

/*
    Writes the receiver's shadow filter when its text changed.
*/
- (void)_writeShadowIfNeeded
{
    // A view that never had a shadow writes nothing.
    if (!_shadow && !_shadowFilterCSSText)
        return;

    var filterText = [self _shadowFilterText];

    if (filterText === _shadowFilterCSSText)
        return;

    _shadowFilterCSSText = filterText;

    if (CPDOMAvailable)
        _DOMElement.style.filter = filterText;
}

/*!
    Sets the background color of the receiver.
    @param aColor the new color for the receiver's background
*/
- (void)setBackgroundColor:(CPColor)aColor
{
    if (aColor === [CPNull null])
        aColor = nil;

    /*
        The setter returned early whenever it received the same object. A dynamic colour is
        one shared object whose value depends on the appearance, so a layout that set it again
        after an appearance change left the old value in the DOM. The setter now skips only
        when the object and its resolved value are both unchanged.
    */
    var resolvedColor = [self _resolvedBackgroundColor:aColor],
        cssText = [self _backgroundCSSTextForResolvedColor:resolvedColor];

    if (_backgroundColor === aColor && _CPViewResolvedColorsAreSame(resolvedColor, _backgroundColorResolved) && cssText === _backgroundColorCSSText)
        return;

    _backgroundColor = aColor;
    _backgroundColorResolved = resolvedColor;
    _backgroundColorCSSText = cssText;

    if (!CPDOMAvailable)
        return;

    [self _writeBackgroundColor];
}

/*
    A CSS colour whose dictionaries hold a colour writes other CSS in another appearance,
    although it is the same object. The setter and the reapplication skipped the write for the
    same object, so the old appearance's CSS stayed in the DOM. They now also compare the CSS
    that such a colour writes in the receiver's effective appearance. Returns that text, or
    nil for every other colour.
*/
- (CPString)_backgroundCSSTextForResolvedColor:(CPColor)aResolvedColor
{
    if (![aResolvedColor isCSSBased] || !_CPCSSObjectIsAppearanceDependent(aResolvedColor))
        return nil;

    var previousDrawingValues = _CPViewBeginDrawing(self);

    try
    {
        return _CPCSSObjectText(aResolvedColor);
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

/*
    Returns aColor resolved for the receiver: a dynamic colour resolves under the receiver's
    effective appearance, whatever the current drawing appearance is.
*/
- (CPColor)_resolvedBackgroundColor:(CPColor)aColor
{
    if (!aColor)
        return nil;

    if (![aColor isKindOfClass:_CPDynamicColor])
        return aColor;

    var previousDrawingValues = _CPViewBeginDrawing(self);

    try
    {
        return [aColor _resolvedColor];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

/*
    Applies the background colour again when the receiver's appearance gives it another
    resolved value.
*/
- (void)_reapplyBackgroundColorIfNeeded
{
    var resolvedColor = [self _resolvedBackgroundColor:_backgroundColor],
        cssText = [self _backgroundCSSTextForResolvedColor:resolvedColor];

    if (_CPViewResolvedColorsAreSame(resolvedColor, _backgroundColorResolved) && cssText === _backgroundColorCSSText)
        return;

    _backgroundColorResolved = resolvedColor;
    _backgroundColorCSSText = cssText;

    if (CPDOMAvailable)
        [self _writeBackgroundColor];
}

/*
    Writes the resolved background colour into the DOM.

    The method was named -_applyBackgroundColor, which is the name of an older private method
    of CPWebView that styles the web view's iframe. The web view's method replaced this one,
    so a web view's own element got no background. The method now has a name of its own.
*/
- (void)_writeBackgroundColor
{
    var color = _backgroundColorResolved;

    if (_backgroundType === BackgroundCSSStyling)
        [CPColor restorePreviousCSSState:@ref(_cssStylePreviousState) forDOMElement:_DOMElement];

    var patternImage = [color patternImage],
        colorExists = color && ([color patternImage] || [color alphaComponent] > 0.0),
        colorHasAlpha = colorExists && [color alphaComponent] < 1.0,
        supportsRGBA = CPFeatureIsCompatible(CPCSSRGBAFeature),
        colorNeedsDOMElement = colorHasAlpha && !supportsRGBA,
        amount = 0,
        slices,
        // For CSS theming
        isCSSBasedColor = [color isCSSBased];

    if (isCSSBasedColor)
    {
        _backgroundType = BackgroundCSSStyling;
        amount = -_DOMImageParts.length;
    }
    else if ([patternImage isThreePartImage])
    {
        _backgroundType = [patternImage isVertical] ? BackgroundVerticalThreePartImage : BackgroundHorizontalThreePartImage;
        amount = 3;
    }
    else if ([patternImage isNinePartImage])
    {
        _backgroundType = BackgroundNinePartImage;
        amount = 9;
    }
    else
    {
        _backgroundType = colorNeedsDOMElement ? BackgroundTransparentColor : BackgroundTrivialColor;
        amount = (colorNeedsDOMElement ? 1 : 0) - _DOMImageParts.length;
    }

    // Prepare multipart image data and reduce number of required DOM parts by number of empty slices in the multipart image to save needless DOM elements.
    if (_backgroundType === BackgroundVerticalThreePartImage || _backgroundType === BackgroundHorizontalThreePartImage || _backgroundType === BackgroundNinePartImage)
    {
        slices = [patternImage imageSlices];

        // We won't need more divs than there are slices.
        amount = MIN(amount, slices.length);

        for (var i = 0, count = slices.length; i < count; i++)
        {
            var image = slices[i],
                size = [image size];

            if (!size || (size.width === 0 && size.height === 0))
                size = nil;

            _DOMImageSizes[i] = size;

            // If there's a nil slice or a slice with no size, it won't need a div.
            if (!size)
                amount--;
        }

        // Now that we know how many divs we really need, compare that to number we actually have.
        amount -= _DOMImageParts.length;
    }

    // Make sure the number of divs we have match our needs.
    if (amount > 0)
    {
        while (amount--)
        {
            var DOMElement = DOMElementPrototype.cloneNode(false);

            DOMElement.style.zIndex = -1000;

            _DOMImageParts.push(DOMElement);
            _DOMElement.appendChild(DOMElement);
        }
    }
    else
    {
        amount = -amount;
        while (amount--)
            _DOMElement.removeChild(_DOMImageParts.pop());
    }

    if (_backgroundType === BackgroundCSSStyling)
    {
        /*
            The setter resolved the colour in the receiver's appearance, but wrote its CSS in
            the current drawing appearance, which outside layout is the application's. A
            named colour inside the CSS dictionaries then took the application's value. The
            write now runs in the receiver's effective appearance.
        */
        var previousDrawingValues = _CPViewBeginDrawing(self);

        try
        {
            _cssStyleNode = [color applyCSSColorForView:self
                                           onDOMElement:_DOMElement
                                              styleNode:_cssStyleNode
                                          previousState:@ref(_cssStylePreviousState)];
        }
        finally
        {
            _CPViewEndDrawing(previousDrawingValues);
        }
    }
    else if (_backgroundType === BackgroundTrivialColor || _backgroundType === BackgroundTransparentColor)
    {
        var colorCSS = colorExists ? [color cssString] : "";

        if (colorNeedsDOMElement)
        {
            _DOMElement.style.background = "";
            _DOMImageParts[0].style.background = [color cssString];

            if (patternImage)
                CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[0], [patternImage size].width + "px", [patternImage size].height + "px");

            if (CPFeatureIsCompatible(CPOpacityRequiresFilterFeature))
                _DOMImageParts[0].style.filter = "alpha(opacity=" + [color alphaComponent] * 100 + ")";
            else
                _DOMImageParts[0].style.opacity = [color alphaComponent];

            var size = [self bounds].size;
            CPDOMDisplayServerSetStyleSize(_DOMImageParts[0], size.width, size.height);
        }
        else
        {
            _DOMElement.style.background = colorCSS;

            if (patternImage)
                CPDOMDisplayServerSetStyleBackgroundSize(_DOMElement, [patternImage size].width + "px", [patternImage size].height + "px");
        }
    }
    else
    {
        var frameSize = _frame.size,
            partIndex = 0;

        for (var i = 0; i < slices.length; i++)
        {
            var size = _DOMImageSizes[i];

            if (!size)
                continue;

            var image = slices[i];

            // // If image was nil, size should have been nil too.
            // assert(image != nil);

            CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], size.width, size.height);

            _DOMImageParts[partIndex].style.background = "url(\"" + [image filename] + "\")";

            if (!supportsRGBA)
            {
                if (CPFeatureIsCompatible(CPOpacityRequiresFilterFeature))
                    try { _DOMImageParts[partIndex].style.removeAttribute("filter") } catch (anException) { }
                else
                    _DOMImageParts[partIndex].style.opacity = 1.0;
            }

            partIndex++;
        }

        if (_backgroundType === BackgroundNinePartImage)
        {
            var left = _DOMImageSizes[0] ? _DOMImageSizes[0].width : 0,
                right = _DOMImageSizes[2] ? _DOMImageSizes[2].width : 0,
                top = _DOMImageSizes[0] ? _DOMImageSizes[0].height : 0,
                bottom = _DOMImageSizes[6] ? _DOMImageSizes[6].height : 0,
                width = frameSize.width - left - right,
                height = frameSize.height - top - bottom;

            partIndex = 0;

            if (_DOMImageSizes[0])
            {
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
                partIndex++;
            }
            if (_DOMImageSizes[1])
            {
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, left, 0.0);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], width, _DOMImageSizes[1].height);
                _DOMImageParts[partIndex].style.backgroundRepeat = "repeat-x";
                partIndex++;
            }
            if (_DOMImageSizes[2])
            {
                CPDOMDisplayServerSetStyleRightTop(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
                partIndex++;
            }
            if (_DOMImageSizes[3])
            {
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, 0.0, top);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], _DOMImageSizes[3].width, height);
                _DOMImageParts[partIndex].style.backgroundRepeat = "repeat-y";
                partIndex++;
            }
            if (_DOMImageSizes[4])
            {
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, left, top);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], width, height);
                partIndex++;
            }
            if (_DOMImageSizes[5])
            {
                CPDOMDisplayServerSetStyleRightTop(_DOMImageParts[partIndex], NULL, 0.0, top);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], _DOMImageSizes[5].width, height);
                _DOMImageParts[partIndex].style.backgroundRepeat = "repeat-y";
                partIndex++;
            }
            if (_DOMImageSizes[6])
            {
                CPDOMDisplayServerSetStyleLeftBottom(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
                partIndex++;
            }
            if (_DOMImageSizes[7])
            {
                CPDOMDisplayServerSetStyleLeftBottom(_DOMImageParts[partIndex], NULL, left, 0.0);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], width, _DOMImageSizes[7].height);
                _DOMImageParts[partIndex].style.backgroundRepeat = "repeat-x";
                partIndex++;
            }
            if (_DOMImageSizes[8])
            {
                CPDOMDisplayServerSetStyleRightBottom(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
            }
        }
        else if (_backgroundType === BackgroundVerticalThreePartImage)
        {
            var top = _DOMImageSizes[0] ? _DOMImageSizes[0].height : 0,
                bottom = _DOMImageSizes[2] ? _DOMImageSizes[2].height : 0;

            partIndex = 0;

            // Make sure to repeat the top and bottom pieces horizontally if they're not the exact width needed.
            if (top)
            {
                CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], frameSize.width + "px", top + "px");
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], frameSize.width, top);
                partIndex++;
            }
            if (_DOMImageSizes[1])
            {
                var height = frameSize.height - top - bottom;

                //_DOMImageParts[partIndex].style.backgroundSize =  frameSize.width + "px " + height + "px";
                CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], frameSize.width + "px", height + "px");
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, 0.0, top);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], frameSize.width, height);
                partIndex++;
            }
            if (bottom)
            {
                CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], frameSize.width + "px", bottom + "px");
                CPDOMDisplayServerSetStyleLeftBottom(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], frameSize.width, bottom);
            }
        }
        else if (_backgroundType === BackgroundHorizontalThreePartImage)
        {
            var left = _DOMImageSizes[0] ? _DOMImageSizes[0].width : 0,
                right = _DOMImageSizes[2] ? _DOMImageSizes[2].width : 0;

            partIndex = 0;

            // Make sure to repeat the left and right pieces vertically if they're not the exact height needed.
            if (left)
            {
                CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], left + "px", frameSize.height + "px");
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], left, frameSize.height);
                partIndex++;
            }
            if (_DOMImageSizes[1])
            {
                var width = (frameSize.width - left - right);

                CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], width + "px", frameSize.height + "px");
                CPDOMDisplayServerSetStyleLeftTop(_DOMImageParts[partIndex], NULL, left, 0.0);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], width, frameSize.height);
                partIndex++;
            }
            if (right)
            {
                CPDOMDisplayServerSetStyleBackgroundSize(_DOMImageParts[partIndex], right + "px", frameSize.height + "px");
                CPDOMDisplayServerSetStyleRightTop(_DOMImageParts[partIndex], NULL, 0.0, 0.0);
                CPDOMDisplayServerSetStyleSize(_DOMImageParts[partIndex], right, frameSize.height);
            }
        }
    }
}

/*!
    Returns the background color of the receiver
*/
- (CPColor)backgroundColor
{
    return _backgroundColor;
}

// Converting Coordinates
/*!
    Converts \c aPoint from the coordinate space of \c aView to the coordinate space of the receiver.
    @param aPoint the point to convert
    @param aView the view space to convert from
    @return the converted point
*/
- (CGPoint)convertPoint:(CGPoint)aPoint fromView:(CPView)aView
{
    if (aView === self)
        return aPoint;

    return CGPointApplyAffineTransform(aPoint, _CPViewGetTransform(aView, self));
}

/*!
    Converts the point from the base coordinate system to the receiver’s coordinate system.
    @param aPoint A point specifying a location in the base coordinate system
    @return The point converted to the receiver’s base coordinate system
*/
- (CGPoint)convertPointFromBase:(CGPoint)aPoint
{
    return [self convertPoint:aPoint fromView:nil];
}

/*!
    Converts \c aPoint from the receiver's coordinate space to the coordinate space of \c aView.
    @param aPoint the point to convert
    @param aView the coordinate space to which the point will be converted
    @return the converted point
*/
- (CGPoint)convertPoint:(CGPoint)aPoint toView:(CPView)aView
{
    if (aView === self)
        return aPoint;

    return CGPointApplyAffineTransform(aPoint, _CPViewGetTransform(self, aView));
}


/*!
    Converts the point from the receiver’s coordinate system to the base coordinate system.
    @param aPoint A point specifying a location in the coordinate system of the receiver
    @return The point converted to the base coordinate system
*/
- (CGPoint)convertPointToBase:(CGPoint)aPoint
{
    return [self convertPoint:aPoint toView:nil];
}

/*!
    Convert's \c aSize from \c aView's coordinate space to the receiver's coordinate space.
    @param aSize the size to convert
    @param aView the coordinate space to convert from
    @return the converted size
*/
- (CGSize)convertSize:(CGSize)aSize fromView:(CPView)aView
{
    if (aView === self)
        return aSize;

    return CGSizeApplyAffineTransform(aSize, _CPViewGetTransform(aView, self));
}

/*!
    Convert's \c aSize from the receiver's coordinate space to \c aView's coordinate space.
    @param aSize the size to convert
    @param the coordinate space to which the size will be converted
    @return the converted size
*/
- (CGSize)convertSize:(CGSize)aSize toView:(CPView)aView
{
    if (aView === self)
        return aSize;

    return CGSizeApplyAffineTransform(aSize, _CPViewGetTransform(self, aView));
}

/*!
    Converts \c aRect from \c aView's coordinate space to the receiver's space.
    @param aRect the rectangle to convert
    @param aView the coordinate space from which to convert
    @return the converted rectangle
*/
- (CGRect)convertRect:(CGRect)aRect fromView:(CPView)aView
{
    if (self === aView)
        return aRect;

    return CGRectApplyAffineTransform(aRect, _CPViewGetTransform(aView, self));
}

/*!
    Converts the rectangle from the base coordinate system to the receiver’s coordinate system.
    @param aRect A rectangle specifying a location in the base coordinate system
    @return The rectangle converted to the receiver’s base coordinate system
*/
- (CGRect)convertRectFromBase:(CGRect)aRect
{
    return [self convertRect:aRect fromView:nil];
}

/*!
    Converts \c aRect from the receiver's coordinate space to \c aView's coordinate space.
    @param aRect the rectangle to convert
    @param aView the coordinate space to which the rectangle will be converted
    @return the converted rectangle
*/
- (CGRect)convertRect:(CGRect)aRect toView:(CPView)aView
{
    if (self === aView)
        return aRect;

    return CGRectApplyAffineTransform(aRect, _CPViewGetTransform(self, aView));
}

/*!
    Converts the rectangle from the receiver’s coordinate system to the base coordinate system.
    @param aRect  A rectangle specifying a location in the coordinate system of the receiver
    @return The rectangle converted to the base coordinate system
*/
- (CGRect)convertRectToBase:(CGRect)aRect
{
    return [self convertRect:aRect toView:nil];
}

/*!
    Sets whether the receiver posts a CPViewFrameDidChangeNotification notification
    to the default notification center when its frame is changed. The default is \c NO.
    Methods that could cause a frame change notification are:
<pre>
setFrame:
setFrameSize:
setFrameOrigin:
</pre>
    @param shouldPostFrameChangedNotifications \c YES makes the receiver post
    notifications on frame changes (size or origin)
*/
- (void)setPostsFrameChangedNotifications:(BOOL)shouldPostFrameChangedNotifications
{
    shouldPostFrameChangedNotifications = !!shouldPostFrameChangedNotifications;

    if (_postsFrameChangedNotifications === shouldPostFrameChangedNotifications)
        return;

    _postsFrameChangedNotifications = shouldPostFrameChangedNotifications;
}

/*!
    Returns \c YES if the receiver posts a CPViewFrameDidChangeNotification if its frame is changed.
*/
- (BOOL)postsFrameChangedNotifications
{
    return _postsFrameChangedNotifications;
}

/*!
    Sets whether the receiver posts a CPViewBoundsDidChangeNotification notification
    to the default notification center when its bounds is changed. The default is \c NO.
    Methods that could cause a bounds change notification are:
<pre>
setBounds:
setBoundsSize:
setBoundsOrigin:
</pre>
    @param shouldPostBoundsChangedNotifications \c YES makes the receiver post
    notifications on bounds changes
*/
- (void)setPostsBoundsChangedNotifications:(BOOL)shouldPostBoundsChangedNotifications
{
    shouldPostBoundsChangedNotifications = !!shouldPostBoundsChangedNotifications;

    if (_postsBoundsChangedNotifications === shouldPostBoundsChangedNotifications)
        return;

    _postsBoundsChangedNotifications = shouldPostBoundsChangedNotifications;
}

/*!
    Returns \c YES if the receiver posts a
    CPViewBoundsDidChangeNotification when its
    bounds is changed.
*/
- (BOOL)postsBoundsChangedNotifications
{
    return _postsBoundsChangedNotifications;
}

/*!
    Initiates a drag operation from the receiver to another view that accepts dragged data.
    @param anImage the image to be dragged
    @param aLocation the lower-left corner coordinate of \c anImage
    @param mouseOffset the distance from the \c -mouseDown: location and the current location
    @param anEvent the \c -mouseDown: that triggered the drag
    @param aPasteboard the pasteboard that holds the drag data
    @param aSourceObject the drag operation controller
    @param slideBack Whether the image should 'slide back' if the drag is rejected
*/
- (void)dragImage:(CPImage)anImage at:(CGPoint)aLocation offset:(CGSize)mouseOffset event:(CPEvent)anEvent pasteboard:(CPPasteboard)aPasteboard source:(id)aSourceObject slideBack:(BOOL)slideBack
{
    [_window dragImage:anImage at:[self convertPoint:aLocation toView:nil] offset:mouseOffset event:anEvent pasteboard:aPasteboard source:aSourceObject slideBack:slideBack];
}

/*!
    Initiates a drag operation from the receiver to another view that accepts dragged data.
    @param aView the view to be dragged
    @param aLocation the top-left corner coordinate of \c aView
    @param mouseOffset the distance from the \c -mouseDown: location and the current location
    @param anEvent the \c -mouseDown: that triggered the drag
    @param aPasteboard the pasteboard that holds the drag data
    @param aSourceObject the drag operation controller
    @param slideBack Whether the view should 'slide back' if the drag is rejected
*/
- (void)dragView:(CPView)aView at:(CGPoint)aLocation offset:(CGSize)mouseOffset event:(CPEvent)anEvent pasteboard:(CPPasteboard)aPasteboard source:(id)aSourceObject slideBack:(BOOL)slideBack
{
    [_window dragView:aView at:[self convertPoint:aLocation toView:nil] offset:mouseOffset event:anEvent pasteboard:aPasteboard source:aSourceObject slideBack:slideBack];
}

/*!
    Sets the receiver's list of acceptable data types for a dragging operation.
    @param pasteboardTypes an array of CPPasteboards
*/
- (void)registerForDraggedTypes:(CPArray)pasteboardTypes
{
    if (!pasteboardTypes || ![pasteboardTypes count])
        return;

    var theWindow = [self window];

    [theWindow _noteUnregisteredDraggedTypes:_registeredDraggedTypes];
    [_registeredDraggedTypes addObjectsFromArray:pasteboardTypes];
    [theWindow _noteRegisteredDraggedTypes:_registeredDraggedTypes];

    _registeredDraggedTypesArray = nil;
}

/*!
    Returns an array of all types the receiver accepts for dragging operations.
    @return an array of CPPasteBoards
*/
- (CPArray)registeredDraggedTypes
{
    if (!_registeredDraggedTypesArray)
        _registeredDraggedTypesArray = [_registeredDraggedTypes allObjects];

    return _registeredDraggedTypesArray;
}

/*!
    Resets the array of acceptable data types for a dragging operation.
*/
- (void)unregisterDraggedTypes
{
    [[self window] _noteUnregisteredDraggedTypes:_registeredDraggedTypes];

    _registeredDraggedTypes = [CPSet set];
    _registeredDraggedTypesArray = [];
}

/*!
    Draws the receiver into \c aRect. This method should be overridden by subclasses.
    @param aRect the area that should be drawn into
*/
- (void)drawRect:(CGRect)aRect
{

}

// Scaling

/*!
    Scales the receiver’s coordinate system so that the unit square scales to the specified dimensions.
    The bounds of the receiver will change, for instance if the given size is (0.5, 0.5) the width and height of the bounds will be multiply by 2.
    You must call setNeedsDisplay: to redraw the view.
    @param aSize, the size corresponding the new unit scales
*/
- (void)scaleUnitSquareToSize:(CGSize)aSize
{
    if (!aSize)
        return;

    // Reset the bounds
    var bounds = CGRectMakeCopy([self bounds]);
    bounds.size.width *= _scaleSize.width;
    bounds.size.height *= _scaleSize.height;

    [self willChangeValueForKey:@"scaleSize"];
    _scaleSize = CGSizeMakeCopy([self scaleSize]);
    _scaleSize.height *= aSize.height;
    _scaleSize.width *= aSize.width;
    [self didChangeValueForKey:@"scaleSize"];
    _isScaled = YES;

    _hierarchyScaleSize = CGSizeMakeCopy([self _hierarchyScaleSize]);
    _hierarchyScaleSize.height *= aSize.height;
    _hierarchyScaleSize.width *= aSize.width;

    var scaleAffine = CGAffineTransformMakeScale(1.0 / _scaleSize.width, 1.0 / _scaleSize.height),
        newBounds = CGRectApplyAffineTransform(CGRectMakeCopy(bounds), scaleAffine);

    [self setBounds:newBounds];

    [_subviews makeObjectsPerformSelector:@selector(_scaleSizeUnitSquareToSize:) withObject:aSize];
}

/*!
    @ignore
    Set the _hierarchyScaleSize and call all of the subviews to set their _hierarchyScaleSize
*/
- (void)_scaleSizeUnitSquareToSize:(CGSize)aSize
{
    _hierarchyScaleSize = _superview ? CGSizeMakeCopy([_superview _hierarchyScaleSize]) : CGSizeMake(1.0, 1.0);

    if (_isScaled)
    {
         _hierarchyScaleSize.width *= _scaleSize.width;
         _hierarchyScaleSize.height *= _scaleSize.height;
    }

    [_subviews makeObjectsPerformSelector:@selector(_scaleSizeUnitSquareToSize:) withObject:aSize];
}

/*!
    Return the _hierarchyScaleSize, this is a CGSize with the real zoom of the view (depending with his parents)
*/
- (CGSize)_hierarchyScaleSize
{
    return _hierarchyScaleSize || CGSizeMake(1.0, 1.0);
}

/*!
    Make a zoom in css
*/
- (void)_applyCSSScalingTranformations
{
    if (!CPDOMAvailable)
        return;

    var browserPropertyTransform = CPBrowserStyleProperty(@"transform");

    if (_isScaled)
    {
        var scale = [self scaleSize],
            browserPropertyTransformOrigin = CPBrowserStyleProperty(@"transformOrigin");

        self._DOMElement.style[browserPropertyTransform] = 'scale(' + scale.width + ', ' + scale.height + ')';
        self._DOMElement.style[browserPropertyTransformOrigin] = '0 0';

        [self _setDisplayServerSetStyleSize:[self frameSize]];
    }
    else if (self._DOMElement.style[browserPropertyTransform])
    {
        // A view whose scale has returned to 1.0 drops the scale it was drawn with.
        self._DOMElement.style[browserPropertyTransform] = '';

        [self _setDisplayServerSetStyleSize:[self frameSize]];
    }
}

// Displaying

/*!
    Marks the entire view as dirty, and needing a redraw.
*/
- (void)setNeedsDisplay:(BOOL)aFlag
{
    if (aFlag)
    {
        [self _applyCSSScalingTranformations];
        [self setNeedsDisplayInRect:[self bounds]];
    }
}

/*!
    Marks the area denoted by \c aRect as dirty, and initiates a redraw on it.
    @param aRect the area that needs to be redrawn
*/
- (void)setNeedsDisplayInRect:(CGRect)aRect
{
    if (!(_viewClassFlags & CPViewHasCustomDrawRect))
        return;

    if (CGRectIsEmpty(aRect))
        return;

    if (_dirtyRect && !CGRectIsEmpty(_dirtyRect))
        _dirtyRect = CGRectUnion(aRect, _dirtyRect);
    else
        _dirtyRect = CGRectMakeCopy(aRect);

    _CPDisplayServerAddDisplayObject(self);
}

- (BOOL)needsDisplay
{
    return _dirtyRect && !CGRectIsEmpty(_dirtyRect);
}

/*!
    Displays the receiver and any of its subviews that need to be displayed.
*/
- (void)displayIfNeeded
{
    if ([self needsDisplay])
        [self displayRect:_dirtyRect];
}

/*!
    Draws the entire area of the receiver as defined by its \c -bounds.
*/
- (void)display
{
    [self displayRect:[self visibleRect]];
}

- (void)displayIfNeededInRect:(CGRect)aRect
{
    if ([self needsDisplay])
        [self displayRect:aRect];
}

/*!
    Draws the receiver into the area defined by \c aRect.
    @param aRect the area to be drawn
*/
- (void)displayRect:(CGRect)aRect
{
    /*
        A view draws with its effective appearance as the current drawing appearance, so that
        dynamic colours and images resolve for this view.
    */
    var previousDrawingValues = _CPViewBeginDrawing(self);

    try
    {
        [self viewWillDraw];

        [self displayRectIgnoringOpacity:aRect inContext:nil];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }

    _dirtyRect = NULL;
}

- (void)displayRectIgnoringOpacity:(CGRect)aRect inContext:(CPGraphicsContext)aGraphicsContext
{
    if ([self isHidden])
        return;

    if (!CPDOMAvailable)
        return;

    [self lockFocus];

    CGContextClearRect([[CPGraphicsContext currentContext] graphicsPort], aRect);

    [self drawRect:aRect];
    [self unlockFocus];
}

- (void)viewWillDraw
{
}

/*!
    Locks focus on the receiver, so drawing commands apply to it.
*/
- (void)lockFocus
{
    if (!_graphicsContext)
    {
        var graphicsPort = CGBitmapGraphicsContextCreate();

        if (CPDOMAvailable)
        {
            var width = CGRectGetWidth(_frame),
                height = CGRectGetHeight(_frame),
                devicePixelRatio = window.devicePixelRatio || 1,
                backingStoreRatio = CPBrowserBackingStorePixelRatio(graphicsPort);

            _highDPIRatio = CPViewHighDPIDrawingEnabled ? (devicePixelRatio / backingStoreRatio) : 1;

            _DOMContentsElement = graphicsPort.DOMElement;

            _DOMContentsElement.style.zIndex = -100;

            _DOMContentsElement.style.overflow = "hidden";
            _DOMContentsElement.style.position = "absolute";
            _DOMContentsElement.style.visibility = "visible";

            CPDOMDisplayServerSetSize(_DOMContentsElement, width * _highDPIRatio, height * _highDPIRatio);

            CPDOMDisplayServerSetStyleLeftTop(_DOMContentsElement, NULL, 0.0, 0.0);
            CPDOMDisplayServerSetStyleSize(_DOMContentsElement, width, height);

            // The performance implications of this aren't clear, but without this subviews might not be redrawn when this
            // view moves.
            if (CPPlatformHasBug(CPCanvasParentDrawErrorsOnMovementBug))
                _DOMElement.style.webkitTransform = 'translateX(0)';

            CPDOMDisplayServerAppendChild(_DOMElement, _DOMContentsElement);
        }
        _graphicsContext = [CPGraphicsContext graphicsContextWithGraphicsPort:graphicsPort flipped:YES];
        _needToSetTransformMatrix = YES;
    }

    if (CPDOMAvailable && _needToSetTransformMatrix && _highDPIRatio !== 1)
        [_graphicsContext graphicsPort].setTransform(_highDPIRatio, 0, 0 , _highDPIRatio, 0, 0);

    _needToSetTransformMatrix = NO;
    [CPGraphicsContext setCurrentContext:_graphicsContext];

    CGContextSaveGState([_graphicsContext graphicsPort]);
}

/*!
    Takes focus away from the receiver, and restores it to the previous view.
*/
- (void)unlockFocus
{
    CGContextRestoreGState([_graphicsContext graphicsPort]);

    [CPGraphicsContext setCurrentContext:nil];
}

- (void)setNeedsLayout
{
    [self setNeedsLayout:YES];
}

- (void)setNeedsLayout:(BOOL)needLayout
{
    if (!needLayout)
    {
        _needsLayout = NO;
        return;
    }

    _needsLayout = YES;

    _CPViewMarkSubtreeNeedsLayout(_superview);

    _CPDisplayServerAddLayoutObject(self);
}

- (BOOL)needsLayout
{
    return _needsLayout;
}

/*!
Perform layout in concert with the constraint-based layout system.

- (void)layout

@discussion Override this method if your custom view needs to perform custom layout not expressible using the constraint-based layout system. In this case you are responsible for calling setNeedsLayout: when something that impacts your custom layout changes.

@note You may not invalidate any constraints as part of your layout phase, nor invalidate the layout of your superview or views outside of your view hierarchy. You also may not invoke a drawing pass as part of layout.

@note You must call [super layout] as part of your implementation.
*/
- (void)layout
{
    _needsLayout = NO;

    [self _updateGeometryOfSubviewsIfNeeded];

    /*
        A view lays out with its effective appearance as the current drawing appearance, so
        that dynamic colours and images resolve for this view.
    */
    var previousDrawingValues = _CPViewBeginDrawing(self);

    try
    {
        if (_viewClassFlags & CPViewHasCustomViewWillLayout)
            [self viewWillLayout];

        if (_viewClassFlags & CPViewHasCustomLayoutSubviews)
            [self layoutSubviews];

        [self viewDidLayout];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

/*
    Calls -layoutSubviews with the receiver's effective appearance as the current drawing
    appearance. Code that lays out subviews outside -layout calls this in place of
    -layoutSubviews: a direct call skipped the appearance of -layout, so a view with an
    appearance of its own laid out with the application's.
*/
- (void)_layoutSubviewsInEffectiveAppearance
{
    var previousDrawingValues = _CPViewBeginDrawing(self);

    try
    {
        [self layoutSubviews];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

- (void)layoutIfNeeded
{
    if (_needsLayout)
        [self layout];
}

/*!
    @ignore
*/
- (void)viewWillLayout
{

}

/*!
    @ignore
*/
- (void)viewDidLayout
{
}

- (void)layoutSubviews
{

}

/*!
    Returns whether the receiver is completely opaque. By default, returns \c NO.
*/
- (BOOL)isOpaque
{
    return NO;
}

/*!
    Returns the rectangle of the receiver not clipped by its superview.
*/
- (CGRect)visibleRect
{
    return [self _visibleRectWithSuperviewVisibleRect:nil];
}

- (CGRect)_visibleRectWithSuperviewVisibleRect:(CGRect)superviewVisibleRect
{
    if (!_superview)
        return _bounds;

    return CGRectIntersection([self convertRect:superviewVisibleRect || [_superview _visibleRectWithSuperviewVisibleRect:nil] fromView:_superview], _bounds);
}

// Scrolling
/* @ignore */
- (CPScrollView)_enclosingClipView
{
    var superview = _superview,
        clipViewClass = [CPClipView class];

    while (superview && ![superview isKindOfClass:clipViewClass])
        superview = superview._superview;

    return superview;
}

/*!
    Changes the receiver's frame origin to a 'constrained' \c aPoint.
    @param aPoint the proposed frame origin
*/
- (void)scrollPoint:(CGPoint)aPoint
{
    var clipView = [self _enclosingClipView];

    if (!clipView)
        return;

    [clipView scrollToPoint:[self convertPoint:aPoint toView:clipView]];
}

/*!
    Scrolls the nearest ancestor CPClipView a minimum amount so \c aRect can become visible.
    @param aRect the area to become visible
    @return \c YES if any scrolling occurred, \c NO otherwise.
*/
- (BOOL)scrollRectToVisible:(CGRect)aRect
{
    // Make sure we have a rect that exists.
    aRect = CGRectIntersection(aRect, _bounds);

    // If aRect is empty no scrolling required.
    if (CGRectIsEmpty(aRect))
        return NO;

    var enclosingClipView = [self _enclosingClipView];

    // If we're not in a clip view, then there isn't much we can do.
    if (!enclosingClipView)
        return NO;

    var documentView = [enclosingClipView documentView];

    // If the clip view doesn't have a document view, then there isn't much we can do.
    if (!documentView)
        return NO;

    // Get the document view visible rect and convert aRect to the document view's coordinate system
    var documentViewVisibleRect = [documentView visibleRect],
        rectInDocumentView = [self convertRect:aRect toView:documentView];

    // If already visible then no scrolling required.
    if (CGRectContainsRect(documentViewVisibleRect, rectInDocumentView))
        return NO;

    var currentScrollPoint = documentViewVisibleRect.origin,
        scrollPoint = CGPointMakeCopy(currentScrollPoint),
        rectInDocumentViewMinX = CGRectGetMinX(rectInDocumentView),
        documentViewVisibleRectMinX = CGRectGetMinX(documentViewVisibleRect),
        doesItFitForWidth = documentViewVisibleRect.size.width >= rectInDocumentView.size.width;

    // One of the following has to be true since our current visible rect didn't contain aRect.
    if (rectInDocumentViewMinX < documentViewVisibleRectMinX && doesItFitForWidth)
        // Scroll to left edge of aRect as it is to the left of the visible rect and it fit inside
        scrollPoint.x = rectInDocumentViewMinX;
    else if (CGRectGetMaxX(rectInDocumentView) > CGRectGetMaxX(documentViewVisibleRect) && doesItFitForWidth)
        // Scroll to right edge of aRect as it is to the right of the visible rect and it fit inside
        scrollPoint.x = CGRectGetMaxX(rectInDocumentView) - documentViewVisibleRect.size.width;
    else if (rectInDocumentViewMinX > documentViewVisibleRectMinX)
        // Scroll to left edge of aRect as it is to the right of the visible rect and it doesn't fit inside
        scrollPoint.x = rectInDocumentViewMinX;
    else if (CGRectGetMaxX(rectInDocumentView) < CGRectGetMaxX(documentViewVisibleRect))
        // Scroll to right edge of aRect as it is to the left of the visible rect and it doesn't fit inside
        scrollPoint.x = CGRectGetMaxX(rectInDocumentView) - documentViewVisibleRect.size.width;

    var rectInDocumentViewMinY = CGRectGetMinY(rectInDocumentView),
        documentViewVisibleRectMinY = CGRectGetMinY(documentViewVisibleRect),
        doesItFitForHeight = documentViewVisibleRect.size.height >= rectInDocumentView.size.height;

    if (rectInDocumentViewMinY < documentViewVisibleRectMinY && doesItFitForHeight)
        // Scroll to top edge of aRect as it is above the visible rect and it fit inside
        scrollPoint.y = rectInDocumentViewMinY;
    else if (CGRectGetMaxY(rectInDocumentView) > CGRectGetMaxY(documentViewVisibleRect) && doesItFitForHeight)
        // Scroll to bottom edge of aRect as it is below the visible rect and it fit inside
        scrollPoint.y = CGRectGetMaxY(rectInDocumentView) - documentViewVisibleRect.size.height;
    else if (rectInDocumentViewMinY > documentViewVisibleRectMinY)
        // Scroll to top edge of aRect as it is below the visible rect and it doesn't fit inside
        scrollPoint.y = rectInDocumentViewMinY;
    else if (CGRectGetMaxY(rectInDocumentView) < CGRectGetMaxY(documentViewVisibleRect))
        // Scroll to bottom edge of aRect as it is above the visible rect and it doesn't fit inside
        scrollPoint.y = CGRectGetMaxY(rectInDocumentView) - documentViewVisibleRect.size.height;

    // Don't scroll if aRect contains the whole visible rect as it is already as visible as possible.
    // We check this by comparing to new scrollPoint to the current.
    if (CGPointEqualToPoint(scrollPoint, currentScrollPoint))
        return NO;

    [enclosingClipView scrollToPoint:scrollPoint];

    return YES;
}

/*!
    Scrolls the view’s CPClipView in the direction of a mouse event that occurs outside of it.
*/
- (BOOL)autoscroll:(CPEvent)anEvent
{
    return [[self superview] autoscroll:anEvent];
}

/*!
    Subclasses can override this to modify the visible rectangle after a
    scrolling operation. The default implementation simply returns the provided rectangle.
    @param proposedVisibleRect the rectangle to alter
    @return the same adjusted rectangle
*/
- (CGRect)adjustScroll:(CGRect)proposedVisibleRect
{
    return proposedVisibleRect;
}

/*!
    Should be overridden by subclasses.
*/
- (void)scrollRect:(CGRect)aRect by:(float)anAmount
{

}

/*!
    Returns the CPScrollView containing the receiver.
    @return the CPScrollView containing the receiver.
*/
- (CPScrollView)enclosingScrollView
{
    var superview = _superview,
        scrollViewClass = [CPScrollView class];

    while (superview && ![superview isKindOfClass:scrollViewClass])
        superview = superview._superview;

    return superview;
}

/*!
    Scrolls the clip view to a specified point
    @param the clip view to scroll
    @param the point to scroll to
*/
- (void)scrollClipView:(CPClipView)aClipView toPoint:(CGPoint)aPoint
{
    [aClipView scrollToPoint:aPoint];
}

/*!
    Notifies the receiver (superview of a CPClipView)
    that the clip view bounds or the document view bounds have changed.
    @param aClipView the clip view of the superview being notified
*/
- (void)reflectScrolledClipView:(CPClipView)aClipView
{
}

/*!
    Return yes if the receiver is in a live-resize operation.
*/
- (BOOL)inLiveResize
{
    return [self window] && [[self window] _inLiveResize];
}

/*!
    Not implemented.

    A view will be sent this message before a window begins a resize operation. The
    receiver might choose to simplify its drawing operations during a live resize
    for speed.

    Subclasses should call super.
*/
- (void)viewWillStartLiveResize
{
    _inLiveResize = YES;
}

/*!
    Not implemented.

    A view will be sent this message after a window finishes a resize operation. The
    receiver which simplified its drawing operations in viewWillStartLiveResize might
    stop doing so now. Note the view might no longer be in a window, so use
    [self setNeedsDisplay:YES] if a final non-simplified redraw is required.

    Subclasses should call super.
*/
- (void)viewDidEndLiveResize
{
    _inLiveResize = NO;
}

@end

@implementation CPView (KeyView)

/*!
    Overridden by subclasses to handle a key equivalent.

    If the receiver’s key equivalent is the same as the characters of the key-down event theEvent,
    as returned by \ref CPEvent::charactersIgnoringModifiers "[anEvent charactersIgnoringModifiers]",
    the receiver should take the appropriate action and return \c YES. Otherwise, it should return
    the result of invoking super’s implementation. The default implementation of this method simply
    passes the message down the view hierarchy (from superviews to subviews)
    and returns \c NO if none of the receiver’s subviews responds \c YES.

    @param anEvent An event object that represents the key equivalent pressed
    @return \c YES if theEvent is a key equivalent that the receiver handled,
            \c NO if it is not a key equivalent that it should handle.
*/
- (BOOL)performKeyEquivalent:(CPEvent)anEvent
{
    var count = [_subviews count];

    // Is reverse iteration correct here? It matches the other (correct) code like hit testing.
    while (count--)
        if ([_subviews[count] performKeyEquivalent:anEvent])
            return YES;

    return NO;
}

- (BOOL)canBecomeKeyView
{
    return [self acceptsFirstResponder] && ![self isHiddenOrHasHiddenAncestor];
}

- (CPView)nextKeyView
{
    return _nextKeyView;
}

- (CPView)nextValidKeyView
{
    var result = [self nextKeyView],
        resultUID = [result UID],
        unsuitableResults = {};

    while (result && ![result canBecomeKeyView])
    {
        unsuitableResults[resultUID] = 1;
        result = [result nextKeyView];

        resultUID = [result UID];

        // Did we get back to a key view we already ruled out due to ![result canBecomeKeyView]?
        if (unsuitableResults[resultUID])
            return nil;
    }

    return result;
}

- (CPView)previousKeyView
{
    return _previousKeyView;
}

- (CPView)previousValidKeyView
{
    var result = [self previousKeyView],
        firstResult = result;

    while (result && ![result canBecomeKeyView])
    {
        result = [result previousKeyView];

        // Cycled.
        if (result === firstResult)
            return nil;
    }

    return result;
}

- (void)_setPreviousKeyView:(CPView)previous
{
    if (![previous isEqual:self])
    {
        var previousWindow = [previous window];

        if (!previousWindow || previousWindow === _window)
        {
            _previousKeyView = previous;
            return;
        }
    }

    _previousKeyView = nil;
}

- (void)setNextKeyView:(CPView)next
{
    if (![next isEqual:self])
    {
        var nextWindow = [next window];

        if (!nextWindow || nextWindow === _window)
        {
            _nextKeyView = next;
            [_nextKeyView _setPreviousKeyView:self];
            return;
        }
    }

    _nextKeyView = nil;
}

@end

@implementation CPView (CoreAnimationAdditions)

/*!
    Sets the core animation layer to be used by this receiver.
*/
- (void)setLayer:(CALayer)aLayer
{
    if (_layer === aLayer)
        return;

    if (_layer)
    {
        _layer._owningView = nil;
        if (CPDOMAvailable && _layer._DOMElement && _layer._DOMElement.parentNode === _DOMElement)
            _DOMElement.removeChild(_layer._DOMElement);
    }

    _layer = aLayer;

    if (_layer)
    {
        [_layer _setOwningView:self];
        [_layer setFrame:[self bounds]]; // Sync layer frame with view bounds

        if (CPDOMAvailable)
        {
            _layer._DOMElement.style.zIndex = 100;
            _DOMElement.appendChild(_layer._DOMElement);
        }
    }
}

/*!
    Returns the core animation layer used by the receiver and creates one if necessary.
*/
- (CALayer)layer
{
    if (_wantsLayer && !_layer)
    {
        var layer = [[CALayer alloc] init];
        [self setLayer:layer];
        [self setNeedsLayout:YES];
        [self setNeedsDisplay:YES];
    }

    return _layer;
}

/*!
    Sets whether the receiver wants a core animation layer.
    @param aFlag \c YES means the receiver wants a layer.
*/
- (void)setWantsLayer:(BOOL)aFlag
{
    aFlag = !!aFlag;

    if (_wantsLayer === aFlag)
        return;

    _wantsLayer = aFlag;

    if (_wantsLayer)
    {
        // Accessing the layer will create it if it doesn't exist.
        [self layer];
    }
    else
    {
        // Remove the layer if we no longer want it.
        if (_layer)
            [self setLayer:nil];
    }
}

/*!
    Returns \c YES if the receiver uses a CALayer
    @returns \c YES if the receiver uses a CALayer
*/
- (BOOL)wantsLayer
{
    return _wantsLayer;
}

/*!
    Rotates the view's visual representation by a given angle (in degrees) around its center point.

    This method achieves the rotation by applying a transform directly to the view's backing CALayer.
    Because this is a direct layer manipulation, the view's own `frame` property is not updated to
    reflect the new visual bounding box. Consequently, a `CPViewBoundsDidChangeNotification` is
    **not** posted by this method. Note that this is a deviation from Cocoa's behavior.

    This method requires the view to be layer-backed. If the view is not
    already layer-backed, this method will automatically set wantsLayer to YES.
    @param angle The angle in degrees to rotate the view.
*/
- (void)rotateByAngle:(CGFloat)angle
{
    // Ensure the view is layer-backed
    [self setWantsLayer:YES];

    var layer = [self layer];

    if (!layer)
        return;

    // Convert degrees to radians for the transform
    var radians = angle * Math.PI / 180.0;

    var rotationTransform = CGAffineTransformMakeRotation(radians);
    var currentTransform = [layer affineTransform];
    var newTransform = CGAffineTransformConcat(currentTransform, rotationTransform);

    [layer setAffineTransform:newTransform];
}

@end


@implementation CPView (Scaling)

/*!
    Set the zoom of the view. This will call scaleUnitSquareToSize: and setNeedsDisplay:
    This method doesn't care about the last zoom you set in the view
    @param aSize, the size corresponding the new unit scales
*/
- (void)setScaleSize:(CGSize)aSize
{
    if (CGSizeEqualToSize(_scaleSize, aSize))
        return;

    var size = CGSizeMakeZero(),
        scale = CGSizeMakeCopy([self scaleSize]);

    size.height = aSize.height / scale.height;
    size.width = aSize.width / scale.width;

    [self scaleUnitSquareToSize:size];
    [self setNeedsDisplay:YES];
}

/*!
    Return the scaleSize of the view, this scaleSize is used to scale in css
*/
- (CGSize)scaleSize
{
    return _scaleSize || CGSizeMake(1.0, 1.0);
}

@end


@implementation CPView (Theming)

// MARK: Override

- (BOOL)setThemeState:(ThemeState)aState
{
    var shouldLayout = [super setThemeState:aState];

    if (!shouldLayout)
        return NO;

    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];

    return YES;
}

- (BOOL)unsetThemeState:(ThemeState)aState
{
    var shouldLayout = [super unsetThemeState:aState];

    if (!shouldLayout)
        return NO;

    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];

    return YES;
}

- (void)setThemeClass:(CPString)theClass
{
    [super setThemeClass:theClass];

    [self setNeedsLayout];
    [self setNeedsDisplay:YES];
}


// MARK: First responder

- (BOOL)becomeFirstResponder
{
    var r = [super becomeFirstResponder];

    if (r)
        [self _notifyViewDidBecomeFirstResponder];

    return r;
}

- (void)_notifyViewDidBecomeFirstResponder
{
    [self setThemeState:CPThemeStateFirstResponder];

    var count = [_subviews count];

    while (count--)
        [_subviews[count] _notifyViewDidBecomeFirstResponder];
}

- (BOOL)resignFirstResponder
{
    var r = [super resignFirstResponder];

    if (r)
        [self _notifyViewDidResignFirstResponder];

    return r;
}

- (void)_notifyViewDidResignFirstResponder
{
    [self unsetThemeState:CPThemeStateFirstResponder];

    var count = [_subviews count];

    while (count--)
        [_subviews[count] _notifyViewDidResignFirstResponder];
}

- (void)_notifyWindowDidBecomeKey
{
    [self setThemeState:CPThemeStateKeyWindow];

    var count = [_subviews count];

    while (count--)
        [_subviews[count] _notifyWindowDidBecomeKey];
}

- (void)_notifyWindowDidResignKey
{
    [self unsetThemeState:CPThemeStateKeyWindow];

    var count = [_subviews count];

    while (count--)
        [_subviews[count] _notifyWindowDidResignKey];
}

// MARK: Theme Attributes

/*
    Sets the receiver's theme. nil makes the receiver inherit its theme: a view's theme is the
    theme set on it, else its superview's theme, else the application's active theme. The
    receiver and every subview that inherits from it apply the new theme at once.

    2026-12-01: a view took a copy of the active theme when it was made or decoded and kept
    it, so its theme depended on when it was created, not on where it sits. A theme set on a
    view did not reach its subviews, and colours that a view passes to its subviews, such as a
    split view's divider colour, resolved against the subviews' copies. The theme is now
    inherited down the hierarchy, as the effective appearance is.
*/
- (void)setTheme:(CPTheme)aTheme
{
    if (_explicitTheme === aTheme)
        return;

    _explicitTheme = aTheme;

    [self _recomputeThemeWithInheritedTheme:[self _inheritedTheme]];
}

/*
    Returns the theme the receiver inherits: its superview's theme, else the application's
    active theme.
*/
- (CPTheme)_inheritedTheme
{
    return _superview ? [_superview theme] : [CPTheme defaultTheme];
}

/*
    Applies the theme set on the receiver, else anInheritedTheme, and then visits every
    subview. A view whose theme changes re-reads its theme attributes and is marked for
    layout and display (see -objectDidChangeTheme).
*/
- (void)_recomputeThemeWithInheritedTheme:(CPTheme)anInheritedTheme
{
    var theme = _explicitTheme || anInheritedTheme;

    if (_theme !== theme)
    {
        _theme = theme;

        [self objectDidChangeTheme];
    }

    var subviews = [_subviews copy];

    for (var i = 0, count = subviews.length; i < count; i++)
        [subviews[i] _recomputeThemeWithInheritedTheme:theme];
}

/*
    Applies aTheme as the theme the receiver inherits, and visits every subview. A theme
    switch calls this on each window's views with the new active theme. A view whose theme was
    set explicitly keeps it.

    2026-12-01: this method set aTheme on every view as if it had been set explicitly, so a
    theme set on a view or a subtree was lost at the next switch.
*/
- (void)_setThemeIncludingDescendants:(CPTheme)aTheme
{
    [self _recomputeThemeWithInheritedTheme:aTheme];
}

- (void)objectDidChangeTheme
{
    if (!_themeAttributes)
        return;

    [super objectDidChangeTheme];

    [self setNeedsLayout];
    [self setNeedsDisplay:YES];
}

- (void)setValue:(id)aValue forThemeAttribute:(CPString)aName inState:(ThemeState)aState
{
    var currentValue = [self currentValueForThemeAttribute:aName];

    [super setValue:aValue forThemeAttribute:aName inState:aState];

    if ([self currentValueForThemeAttribute:aName] === currentValue)
        return;

    [self setNeedsDisplay:YES];
    [self setNeedsLayout];
}

- (void)setValue:(id)aValue forThemeAttribute:(CPString)aName
{
    var currentValue = [self currentValueForThemeAttribute:aName];

    [super setValue:aValue forThemeAttribute:aName ];

    if ([self currentValueForThemeAttribute:aName] === currentValue)
        return;

    [self setNeedsDisplay:YES];
    [self setNeedsLayout];
}

- (CPView)createEphemeralSubviewNamed:(CPString)aViewName
{
    return nil;
}

- (CGRect)rectForEphemeralSubviewNamed:(CPString)aViewName
{
    return CGRectMakeZero();
}

- (CPView)layoutEphemeralSubviewNamed:(CPString)aViewName
                           positioned:(CPWindowOrderingMode)anOrderingMode
      relativeToEphemeralSubviewNamed:(CPString)relativeToViewName
{
    if (!_ephemeralSubviewsForNames)
    {
        _ephemeralSubviewsForNames = {};
        _ephemeralSubviews = [CPSet set];
    }

    var frame = [self rectForEphemeralSubviewNamed:aViewName];

    if (frame)
    {
        if (!_ephemeralSubviewsForNames[aViewName])
        {
            _ephemeralSubviewsForNames[aViewName] = [self createEphemeralSubviewNamed:aViewName];

            [_ephemeralSubviews addObject:_ephemeralSubviewsForNames[aViewName]];

            if (_ephemeralSubviewsForNames[aViewName])
                [self addSubview:_ephemeralSubviewsForNames[aViewName] positioned:anOrderingMode relativeTo:_ephemeralSubviewsForNames[relativeToViewName]];
        }

        if (_ephemeralSubviewsForNames[aViewName])
            [_ephemeralSubviewsForNames[aViewName] setFrame:frame];
    }
    else if (_ephemeralSubviewsForNames[aViewName])
    {
        [_ephemeralSubviewsForNames[aViewName] removeFromSuperview];

        [_ephemeralSubviews removeObject:_ephemeralSubviewsForNames[aViewName]];
        delete _ephemeralSubviewsForNames[aViewName];
    }

    return _ephemeralSubviewsForNames[aViewName];
}

- (CPView)ephemeralSubviewNamed:(CPString)aViewName
{
    if (!_ephemeralSubviewsForNames)
        return nil;

    return (_ephemeralSubviewsForNames[aViewName] || nil);
}

- (CPView)removeEphemeralSubviewNamed:(CPString)aViewName
{
    if (_ephemeralSubviewsForNames === nil)
    {
        return;
    }

    let view = _ephemeralSubviewsForNames[aViewName];

    if (view !== nil)
    {
        [view removeFromSuperview];

        [_ephemeralSubviews removeObject:view];
        delete _ephemeralSubviewsForNames[aViewName];
    }
}

@end

@implementation CPView (CSSTheming)

- (void)setDOMClassName:(CPString)aClassName
{
    if (!CPDOMAvailable)
        return;

    _DOMElement.className = aClassName;
}

/*
    2026-11-30: this method read the default theme, so a view whose theme was set explicitly
    answered for the default theme. It now asks the receiver's theme.
*/
- (BOOL)isCSSBased
{
    return [[self actualTheme] isCSSBased];
}

@end


@implementation CPView (Appearance)

/*!
    Returns the appearance that the receiver uses: its own appearance, else the effective
    appearance of its superview, else of its window, else of the application. It is never
    \c nil.
*/
- (CPAppearance)effectiveAppearance
{
    return _appearance || [self _inheritedEffectiveAppearance];
}

/*
    Returns the effective appearance that the receiver inherits: its superview's, else its
    window's, else the application's.
*/
- (CPAppearance)_inheritedEffectiveAppearance
{
    if (_superview)
        return [_superview effectiveAppearance];

    if (_window)
        return [_window effectiveAppearance];

    return _CPAppearanceForApplication();
}

/*!
    Sets the receiver's appearance. \c nil makes the receiver inherit its appearance. The
    receiver and every subview whose effective appearance changes apply the new one at once.
    @param anAppearance the appearance, or \c nil
*/
- (void)setAppearance:(CPAppearance)anAppearance
{
    if (_appearance === anAppearance || [_appearance isEqual:anAppearance])
        return;

    [self willChangeValueForKey:@"appearance"];
    _appearance = anAppearance;
    [self didChangeValueForKey:@"appearance"];

    [self _recomputeAppearanceWithSuperviewEffectiveAppearance:[self _inheritedEffectiveAppearance]];
}

/*!
    Called when the receiver's effective appearance changes, after the receiver applied the
    new one: \c -effectiveAppearance returns it, and it is the current drawing appearance.
    The receiver is already marked for layout and display. Override this to update values that
    the receiver keeps outside layout and drawing; the default does nothing.

    The method can run while a cib loads, before \c -awakeFromNib, when outlets may not yet be
    connected: a window whose appearance in the cib differs from the application's applies it
    to its views then.
*/
- (void)viewDidChangeEffectiveAppearance
{
}

/*
    Called before -viewDidChangeEffectiveAppearance, for AppKit's own work, so that an
    override of the public method without a call to super cannot disable it. CPView applies
    its background colour again.
*/
- (void)_effectiveAppearanceDidChange
{
    [self _reapplyBackgroundColorIfNeeded];
    [self _writeShadowIfNeeded];
}

/*
    Applies the receiver's effective appearance and then visits every subview.
    The walk does not stop at an unchanged view: a view outside a window can hold
    an old record, and a view below it a new one.

    The appearance was applied from -viewDidLayout, a public hook that a subclass could
    override without a call to super. It compared appearances by identity, so a decoded
    appearance never matched, and it knew only four of the nine appearances. Every layout
    walked the whole subtree, and every change cost a second layout pass. The walk now runs
    once, at the change.
*/
- (void)_recomputeAppearanceWithSuperviewEffectiveAppearance:(CPAppearance)anInheritedAppearance
{
    var appearance = _appearance || anInheritedAppearance;

    [self _applyEffectiveAppearance:appearance];

    var subviews = [_subviews copy];

    for (var i = 0, count = subviews.length; i < count; i++)
        [subviews[i] _recomputeAppearanceWithSuperviewEffectiveAppearance:appearance];
}

/*
    Records anAppearance as the receiver's applied appearance and holds its theme state. When
    the name differs from the one applied before, the receiver posts KVO for
    effectiveAppearance, marks itself for layout and display, and calls the two hooks with
    anAppearance as the current drawing appearance. A view that has applied none counts as
    having the application's appearance.
*/
- (void)_applyEffectiveAppearance:(CPAppearance)anAppearance
{
    // A view that is not yet fully decoded has no theme state, and its decoding applies none.
    if (!_themeState)
        return;

    var name = [anAppearance name],
        previousName = [(_appliedAppearance || _CPAppearanceForApplication()) name],
        changes = name !== previousName,
        state = _CPThemeStateForAppearanceName(name);

    if (changes)
        [self willChangeValueForKey:@"effectiveAppearance"];

    _appliedAppearance = anAppearance;

    /*
        Unset the other appearance states, never the new one: both calls then do nothing when
        the state is already right, so a walk over an unchanged view schedules no layout and no
        display. A view decoded from an older archive can hold a state without a record, so
        this does not rely on the record.
    */
    [self unsetThemeState:_CPThemeStateAppearanceAll.without(state)];

    if (state)
        [self setThemeState:state];

    if (!changes)
        return;

    [self didChangeValueForKey:@"effectiveAppearance"];

    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];

    var previousDrawingValues = [_CPAppearanceBeginDrawing(anAppearance), _CPThemeBeginDrawing([self theme])];

    try
    {
        [self _effectiveAppearanceDidChange];
        [self viewDidChangeEffectiveAppearance];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

@end

@implementation CPView (TrackingAreaAdditions)

- (void)addTrackingArea:(CPTrackingArea)trackingArea
{
    // Consistency check
    if (!trackingArea || [_trackingAreas containsObjectIdenticalTo:trackingArea])
        return;

    if ([trackingArea view])
        [CPException raise:CPInternalInconsistencyException reason:"Tracking area has already been added to another view."];

    var hadTrackingAreas = [self _hasTrackingAreasInSubtree];

    [_trackingAreas addObject:trackingArea];
    [trackingArea setView:self];

    [self _hasTrackingAreasInSubtreeDidChangeFrom:hadTrackingAreas];

    if (_window)
        [_window _addTrackingArea:trackingArea];

    [trackingArea _updateWindowRect];
}

- (void)removeTrackingArea:(CPTrackingArea)trackingArea
{
    // Consistency check
    if (!trackingArea)
        return;

    if (![_trackingAreas containsObjectIdenticalTo:trackingArea])
        [CPException raise:CPInternalInconsistencyException reason:"Trying to remove unreferenced trackingArea"];

    [self _removeTrackingArea:trackingArea];
}

/*!
 Invoked automatically when the view’s geometry changes such that its tracking areas need to be recalculated.

 You should override this method to remove out of date tracking areas, add recomputed tracking areas and then call super;

 Cocoa calls this on every view, whereas they have tracking area(s) or not.
 Cappuccino behaves differently :
 - updateTrackingAreas is called during initWithFrame
 - updateTrackingAreas is also called when placing a view in the view hierarchy (that is in a window)
 - if you have only CPTrackingInVisibleRect tracking areas attached to a view, it will not be called again (until you move the view in the hierarchy)
 - if you have at least one non-CPTrackingInVisibleRect tracking area attached, it will be called every time the view geometry could be modified
   You don't have to touch to CPTrackingInVisibleRect tracking areas, they will be automatically updated

 Please note that it is the owner of a tracking area who is called for updateTrackingAreas.
 But, if a view without any tracking area is inserted in the view hierarchy (that is, in a window), the view is called for updateTrackingAreas.
 This enables you to use updateTrackingArea to initially attach your tracking areas to the view.
*/
- (void)updateTrackingAreas
{

}

// Internal methods

- (void)_removeTrackingArea:(CPTrackingArea)trackingArea
{
    if (_window)
        [_window _removeTrackingArea:trackingArea];

    var hadTrackingAreas = [self _hasTrackingAreasInSubtree];

    [trackingArea setView:nil];
    [_trackingAreas removeObjectIdenticalTo:trackingArea];

    [self _hasTrackingAreasInSubtreeDidChangeFrom:hadTrackingAreas];
}

- (BOOL)_hasTrackingAreasInSubtree
{
    return _trackingAreas.length > 0 || _subtreeHasTrackingAreasCount > 0;
}

- (void)_hasTrackingAreasInSubtreeDidChangeFrom:(BOOL)hadTrackingAreas
{
    var hasTrackingAreas = [self _hasTrackingAreasInSubtree];

    if (hasTrackingAreas !== hadTrackingAreas && _superview)
        [_superview _subviewHasTrackingAreasInSubtreeDidChange:hasTrackingAreas];
}

- (void)_subviewHasTrackingAreasInSubtreeDidChange:(BOOL)hasTrackingAreas
{
    if (_subtreeHasTrackingAreasCount == null)
        return;

    var hadTrackingAreas = [self _hasTrackingAreasInSubtree];
    _subtreeHasTrackingAreasCount += hasTrackingAreas ? 1 : -1;
    [self _hasTrackingAreasInSubtreeDidChangeFrom:hadTrackingAreas];
}

- (void)_updateTrackingAreasWithRecursion:(BOOL)shouldCallRecursively
{
    if (shouldCallRecursively ? ![self _hasTrackingAreasInSubtree] : _trackingAreas.length === 0)
        return;

    [self _updateTrackingAreasWithRecursion:shouldCallRecursively withReferencingSuperViewVisibleRect:[_superview visibleRect]];
}

/*!
 The referencingSuperViewVisibleRect is used to speed up the execution of this as the visibleRect method is a heavy operation.
 It has to go up the view hierarchy and get every superviews visibleRect to transform and intersect them together.
 Here we keep the superviews visible rect when we are going down the view hierarchy to make the operation much faster.
*/
- (void)_updateTrackingAreasWithRecursion:(BOOL)shouldCallRecursively withReferencingSuperViewVisibleRect:(CGRect)referencingSuperViewVisibleRect
{
    if (_trackingAreas.length > 0)
        [self _updateTrackingAreasForOwners:[self _calcTrackingAreaOwnersWithReferencingSuperViewVisibleRect:referencingSuperViewVisibleRect]];

    if (!shouldCallRecursively || _subtreeHasTrackingAreasCount === 0)
        return;

    var visibleRect = [self _visibleRectWithSuperviewVisibleRect:referencingSuperViewVisibleRect],
        remaining = _subtreeHasTrackingAreasCount;

    // The owners may change the hierarchy in -updateTrackingAreas: the length is read at each iteration.
    for (var i = 0; i < _subviews.length && remaining > 0; i++)
    {
        var subview = _subviews[i];

        if ([subview _hasTrackingAreasInSubtree])
        {
            remaining--;
            [subview _updateTrackingAreasWithRecursion:YES withReferencingSuperViewVisibleRect:visibleRect];
        }
    }
}

- (CPArray)_calcTrackingAreaOwners
{
    return [self _calcTrackingAreaOwnersWithReferencingSuperViewVisibleRect:nil];
}

- (CPArray)_calcTrackingAreaOwnersWithReferencingSuperViewVisibleRect:(CGRect)referencingSuperViewVisibleRect
{
    var owners = [];

    for (var i = 0; i < _trackingAreas.length; i++)
    {
        var trackingArea = _trackingAreas[i];

        [trackingArea _updateWindowRectWithReferencingSuperViewVisibleRect:referencingSuperViewVisibleRect];

        if (!([trackingArea options] & CPTrackingInVisibleRect))
        {
            var owner = [trackingArea owner];

            if (![owners containsObjectIdenticalTo:owner])
                [owners addObject:owner];
        }
    }

    return owners;
}

- (void)_updateTrackingAreasForOwners:(CPArray)owners
{
    for (var i = 0; i < owners.length; i++)
        [owners[i] updateTrackingAreas];
}

// needed by CPWindow's releasedWhenClosed property
- (void)_releaseRecursively
{
    [_subviews makeObjectsPerformSelector:@selector(_releaseRecursively)];

    [self _removeObservers];
    [CPBinder unbindAllForObject:self];
    [self removeFromSuperview];
}

@end

/*
    2026-12-08: Cursor rectangles. AppKit's NSView keeps cursor rectangles: areas of the view
    in which the window shows a given cursor. Cappuccino had none. They are built on tracking
    areas, which already give cursor updates (CPTrackingCursorUpdate):
    - Each cursor rectangle is a tracking area of the view, active in the key window only, as
      in AppKit. One private owner per view (_CPCursorRectsOwner) sets the cursor of the area
      that the pointer enters, and sets the arrow when the pointer leaves it, as AppKit does.
      The window sends exits before cursor updates, so an area that the pointer enters in the
      same move still sets its own cursor. The arrow matters in a window that cannot be
      resized: there the window view sets no cursor outside the tracking areas.
    - When the geometry of the view changes, the window asks the owner to update its tracking
      areas; the owner then has the window reset the view's cursor rectangles, so that
      -resetCursorRects computes them again for the new geometry, as AppKit does.
    - AppKit marks cursor rectangles invalid and resets them before the next event. Here the
      window resets them at once. -resetCursorRects discards the old rectangles first, so a
      reset is safe to repeat; the only difference is that a view can be asked more than once
      in one event.
    Implications: a cursor rectangle counts among the view's -trackingAreas, and it is not
    archived.
*/
@implementation _CPCursorRectsOwner : CPObject
{
    CPView  _view;
}

- (id)initWithView:(CPView)aView
{
    self = [super init];

    if (self)
        _view = aView;

    return self;
}

/*
    Sets the cursor of the cursor rectangle that the pointer entered, unless the window has
    disabled its cursor rectangles.
*/
- (void)cursorUpdate:(CPEvent)anEvent
{
    var window = [_view window];

    if (window && ![window areCursorRectsEnabled])
        return;

    [[[[anEvent trackingArea] userInfo] objectForKey:@"cursor"] set];
}

/*
    Sets the arrow when the pointer leaves a cursor rectangle, unless the window has disabled
    its cursor rectangles.
*/
- (void)mouseExited:(CPEvent)anEvent
{
    var window = [_view window];

    if (window && ![window areCursorRectsEnabled])
        return;

    [[CPCursor arrowCursor] set];
}

/*
    The geometry of the view changed: its cursor rectangles are computed again.
*/
- (void)updateTrackingAreas
{
    [[_view window] invalidateCursorRectsForView:_view];
}

@end

@implementation CPView (CursorRects)

/*!
    Adds a cursor rectangle: the window shows aCursor while the pointer is in aRect. Call this
    from -resetCursorRects, so that the rectangle is computed again when the view changes.
    @param aRect the rectangle, in the coordinates of the receiver
    @param aCursor the cursor
*/
- (void)addCursorRect:(CGRect)aRect cursor:(CPCursor)aCursor
{
    if (!aCursor)
        return;

    if (!_cursorRectsOwner)
        _cursorRectsOwner = [[_CPCursorRectsOwner alloc] initWithView:self];

    var trackingArea = [[CPTrackingArea alloc] initWithRect:aRect
                                                    options:CPTrackingCursorUpdate | CPTrackingMouseEnteredAndExited | CPTrackingActiveInKeyWindow
                                                      owner:_cursorRectsOwner
                                                   userInfo:@{ @"cursor": aCursor }];

    [self addTrackingArea:trackingArea];
}

/*!
    Removes the cursor rectangle with the given rectangle and cursor.
    @param aRect the rectangle, in the coordinates of the receiver
    @param aCursor the cursor
*/
- (void)removeCursorRect:(CGRect)aRect cursor:(CPCursor)aCursor
{
    var cursorRects = [self _cursorRectTrackingAreas];

    for (var i = 0, count = cursorRects.length; i < count; i++)
    {
        var trackingArea = cursorRects[i];

        if (CGRectEqualToRect([trackingArea rect], aRect) && [[trackingArea userInfo] objectForKey:@"cursor"] === aCursor)
        {
            [self removeTrackingArea:trackingArea];
            return;
        }
    }
}

/*!
    Removes all the cursor rectangles of the receiver.
*/
- (void)discardCursorRects
{
    var cursorRects = [self _cursorRectTrackingAreas];

    for (var i = 0, count = cursorRects.length; i < count; i++)
        [self removeTrackingArea:cursorRects[i]];
}

/*!
    Adds the cursor rectangles of the receiver. CPView does nothing. A view with cursor
    rectangles overrides this method and calls -addCursorRect:cursor:. The window calls it when
    the view moves to a window, when the view's geometry changes, when the window becomes key
    and from -invalidateCursorRectsForView:, after it has discarded the old rectangles.
*/
- (void)resetCursorRects
{
}

/*
    Returns the tracking areas of the receiver that are cursor rectangles.
*/
- (CPArray)_cursorRectTrackingAreas
{
    var cursorRects = [];

    if (!_cursorRectsOwner)
        return cursorRects;

    for (var i = 0, count = _trackingAreas.length; i < count; i++)
        if ([_trackingAreas[i] owner] === _cursorRectsOwner)
            cursorRects.push(_trackingAreas[i]);

    return cursorRects;
}

/*
    Returns the tracking areas of the receiver that are not cursor rectangles.
*/
- (CPArray)_trackingAreasWithoutCursorRects
{
    var trackingAreas = [];

    for (var i = 0, count = _trackingAreas.length; i < count; i++)
        if (!_cursorRectsOwner || [_trackingAreas[i] owner] !== _cursorRectsOwner)
            trackingAreas.push(_trackingAreas[i]);

    return trackingAreas;
}

@end

var CPViewAutoresizingMaskKey       = @"CPViewAutoresizingMask",
    CPViewAutoresizesSubviewsKey    = @"CPViewAutoresizesSubviews",
    CPViewBackgroundColorKey        = @"CPViewBackgroundColor",
    CPViewBoundsKey                 = @"CPViewBoundsKey",
    CPViewFrameKey                  = @"CPViewFrameKey",
    CPViewHitTestsKey               = @"CPViewHitTestsKey",
    CPViewToolTipKey                = @"CPViewToolTipKey",
    CPViewIsHiddenKey               = @"CPViewIsHiddenKey",
    CPViewOpacityKey                = @"CPViewOpacityKey",
    CPViewSubviewsKey               = @"CPViewSubviewsKey",
    CPViewSuperviewKey              = @"CPViewSuperviewKey",
    CPViewTagKey                    = @"CPViewTagKey",
    CPViewWindowKey                 = @"CPViewWindowKey",
    CPViewNextKeyViewKey            = @"CPViewNextKeyViewKey",
    CPViewPreviousKeyViewKey        = @"CPViewPreviousKeyViewKey",
    CPReuseIdentifierKey            = @"CPReuseIdentifierKey",
    CPViewScaleKey                  = @"CPViewScaleKey",
    CPViewSizeScaleKey              = @"CPViewSizeScaleKey",
    CPViewIsScaledKey               = @"CPViewIsScaledKey",
    CPViewAppearanceKey             = @"CPViewAppearanceKey",
    CPViewTrackingAreasKey          = @"CPViewTrackingAreasKey",
    CPViewConstraints               = @"CPViewConstraints",
    CPHuggingPriority               = @"CPHuggingPriority",
    CPAntiCompressionPriority       = @"CPAntiCompressionPriority",
    CPDoNotTranslateAutoresizingMask = @"CPDoNotTranslateAutoresizingMask",
    CPViewWantsLayerKey             = @"CPViewWantsLayerKey",
    CPViewShadowKey                 = @"CPViewShadowKey";

@implementation CPView (CPCoding)

/*!
    Initializes the view from an archive.
    @param aCoder the coder from which to initialize
    @return the initialized view
*/
- (id)initWithCoder:(CPCoder)aCoder
{
    // We create the DOMElement "early" because there is a chance that we
    // will decode our superview before we are done decoding, at which point
    // we have to have an element to place in the tree.  Perhaps there is
    // a more "elegant" way to do this...?
    if (CPDOMAvailable)
    {
        _DOMElement = DOMElementPrototype.cloneNode(false);
        AppKitTagDOMElement(self, _DOMElement);
    }

    // Also decode these "early".
    _frame = [aCoder decodeRectForKey:CPViewFrameKey];
    _bounds = [aCoder decodeRectForKey:CPViewBoundsKey];
    _scaleSize = [aCoder containsValueForKey:CPViewScaleKey] ? [aCoder decodeSizeForKey:CPViewScaleKey] : CGSizeMake(1.0, 1.0);
    _hierarchyScaleSize = [aCoder containsValueForKey:CPViewSizeScaleKey] ? [aCoder decodeSizeForKey:CPViewSizeScaleKey] : CGSizeMake(1.0, 1.0);
    _isScaled = [aCoder containsValueForKey:CPViewIsScaledKey] ? [aCoder decodeBoolForKey:CPViewIsScaledKey] : NO;
    _subviews = @[];

    // Trying to fix "not ready" views
    _trackingAreas = [aCoder decodeObjectForKey:CPViewTrackingAreasKey] || @[];

    [self _decodeThemeObjectsWithCoder:aCoder];

    /*
        Assign the appearance directly. A setter call here walked a view that was not fully
        decoded and ran its hooks before its subviews existed. The walk at insertion into a
        window applies the appearance.
    */
    _appearance = [aCoder decodeObjectForKey:CPViewAppearanceKey];

    self = [super initWithCoder:aCoder];

    if (self)
    {
        // We have to manually check because it may be 0, so we can't use ||
        _tag = [aCoder containsValueForKey:CPViewTagKey] ? [aCoder decodeIntForKey:CPViewTagKey] : -1;
        _identifier = [aCoder decodeObjectForKey:CPReuseIdentifierKey];

        _window = [aCoder decodeObjectForKey:CPViewWindowKey];
        _superview = [aCoder decodeObjectForKey:CPViewSuperviewKey];
        // We have to manually add the subviews so that they will receive
        // viewWillMoveToSuperview: and viewDidMoveToSuperview:

        var subviews = [aCoder decodeObjectForKey:CPViewSubviewsKey] || [];

        for (var i = 0, count = [subviews count]; i < count; ++i)
        {
            // addSubview won't do anything if the superview is already self, so clear it
            subviews[i]._superview = nil;
            [self addSubview:subviews[i]];
        }

        _subtreeHasTrackingAreasCount = 0;

        for (var i = 0, count = _subviews.length; i < count; ++i)
        {
            if ([_subviews[i] _hasTrackingAreasInSubtree])
                _subtreeHasTrackingAreasCount++;
        }

        // FIXME: Should we encode/decode this?
        _registeredDraggedTypes = [CPSet set];
        _registeredDraggedTypesArray = [];

        // Other views (CPBox) might set an autoresizes mask on their subviews before it is actually decoded.
        // We make sure we don't override the value by checking if it was already set.
        if (_autoresizingMask == nil)
            _autoresizingMask = [aCoder decodeIntForKey:CPViewAutoresizingMaskKey] || CPViewNotSizable;

        _autoresizesSubviews = ![aCoder containsValueForKey:CPViewAutoresizesSubviewsKey] || [aCoder decodeBoolForKey:CPViewAutoresizesSubviewsKey];

        _hitTests = ![aCoder containsValueForKey:CPViewHitTestsKey] || [aCoder decodeBoolForKey:CPViewHitTestsKey];

        _toolTip = [aCoder decodeObjectForKey:CPViewToolTipKey];

        if (_toolTip)
            [self _installToolTipEventHandlers];

        // DOM SETUP
        if (CPDOMAvailable)
        {
            _cssStylePreviousState = @[];

            _DOMImageParts = [];
            _DOMImageSizes = [];

            CPDOMDisplayServerSetStyleLeftTop(_DOMElement, NULL, CGRectGetMinX(_frame), CGRectGetMinY(_frame));
            [self _setDisplayServerSetStyleSize:_frame.size];

            var index = 0,
                count = _subviews.length;

            for (; index < count; ++index)
            {
                CPDOMDisplayServerAppendChild(_DOMElement, _subviews[index]._DOMElement);
                //_subviews[index]._superview = self;
            }
        }

        [self setHidden:[aCoder decodeBoolForKey:CPViewIsHiddenKey]];
        _isHiddenOrHasHiddenAncestor = NO;

        if ([aCoder containsValueForKey:CPViewOpacityKey])
            [self setAlphaValue:[aCoder decodeIntForKey:CPViewOpacityKey]];
        else
            _opacity = 1.0;

        [self setBackgroundColor:[aCoder decodeObjectForKey:CPViewBackgroundColorKey]];

        if ([aCoder containsValueForKey:CPViewShadowKey])
            [self setShadow:[aCoder decodeObjectForKey:CPViewShadowKey]];

        if ([aCoder containsValueForKey:CPViewWantsLayerKey])
            [self setWantsLayer:[aCoder decodeBoolForKey:CPViewWantsLayerKey]];

        [self _setupViewFlags];

// MARK: -
// MARK: ConstraintBasedLayout
        [self _initAutolayoutIvars];
        // The subviews are already there when decoding.
        [_subviews enumerateObjectsUsingBlock:function(subview, idx, stop)
        {
            if ([subview _needsUpdateConstraintsInSubtree])
                _subtreeNeedsUpdateConstraint++;
        }];

        if ([aCoder containsValueForKey:CPViewConstraints])
        {
            _internalConstraints = [aCoder decodeObjectForKey:CPViewConstraints];
        }

        _translatesAutoresizingMaskIntoConstraints = ![aCoder decodeBoolForKey:CPDoNotTranslateAutoresizingMask];

        if ([aCoder containsValueForKey:CPHuggingPriority])
        {
            _huggingPriorities = [aCoder decodeSizeForKey:CPHuggingPriority];
        }

        if ([aCoder containsValueForKey:CPAntiCompressionPriority])
        {
            _compressionPriorities = [aCoder decodeSizeForKey:CPAntiCompressionPriority];
        }

        [self updateTrackingAreas];
        [self setNeedsDisplay:YES];
        [self setNeedsLayout];
    }

    return self;
}

/*!
    Archives the view to a coder.
    @param aCoder the object into which the view's data will be archived.
*/
- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    if (_tag !== -1)
        [aCoder encodeInt:_tag forKey:CPViewTagKey];

    [aCoder encodeRect:_frame forKey:CPViewFrameKey];
    [aCoder encodeRect:_bounds forKey:CPViewBoundsKey];

    // This will come out nil on the other side with decodeObjectForKey:
    if (_window != nil)
        [aCoder encodeConditionalObject:_window forKey:CPViewWindowKey];

    var count = [_subviews count],
        encodedSubviews = _subviews;

    if (count > 0 && [_ephemeralSubviews count] > 0)
    {
        encodedSubviews = [encodedSubviews copy];

        while (count--)
            if ([_ephemeralSubviews containsObject:encodedSubviews[count]])
                encodedSubviews.splice(count, 1);
    }

    if (encodedSubviews.length > 0)
        [aCoder encodeObject:encodedSubviews forKey:CPViewSubviewsKey];

    // This will come out nil on the other side with decodeObjectForKey:
    if (_superview != nil)
        [aCoder encodeConditionalObject:_superview forKey:CPViewSuperviewKey];

    if (_autoresizingMask !== CPViewNotSizable)
        [aCoder encodeInt:_autoresizingMask forKey:CPViewAutoresizingMaskKey];

    if (!_autoresizesSubviews)
        [aCoder encodeBool:_autoresizesSubviews forKey:CPViewAutoresizesSubviewsKey];

    var archivedBackgroundColor = [self _archivedBackgroundColor];

    if (archivedBackgroundColor != nil)
        [aCoder encodeObject:archivedBackgroundColor forKey:CPViewBackgroundColorKey];

    if (_shadow)
        [aCoder encodeObject:_shadow forKey:CPViewShadowKey];

    if (_hitTests !== YES)
        [aCoder encodeBool:_hitTests forKey:CPViewHitTestsKey];

    if (_opacity !== 1.0)
        [aCoder encodeFloat:_opacity forKey:CPViewOpacityKey];

    if (_isHidden)
        [aCoder encodeBool:_isHidden forKey:CPViewIsHiddenKey];

    if (_toolTip)
        [aCoder encodeObject:_toolTip forKey:CPViewToolTipKey];

    var nextKeyView = [self nextKeyView];

    if (nextKeyView != nil && ![nextKeyView isEqual:self])
        [aCoder encodeConditionalObject:nextKeyView forKey:CPViewNextKeyViewKey];

    var previousKeyView = [self previousKeyView];

    if (previousKeyView != nil && ![previousKeyView isEqual:self])
        [aCoder encodeConditionalObject:previousKeyView forKey:CPViewPreviousKeyViewKey];

    [self _encodeThemeObjectsWithCoder:aCoder];

    if (_identifier)
        [aCoder encodeObject:_identifier forKey:CPReuseIdentifierKey];

    if (_wantsLayer)
        [aCoder encodeBool:_wantsLayer forKey:CPViewWantsLayerKey];

    [aCoder encodeSize:[self scaleSize] forKey:CPViewScaleKey];
    [aCoder encodeSize:[self _hierarchyScaleSize] forKey:CPViewSizeScaleKey];
    [aCoder encodeBool:_isScaled forKey:CPViewIsScaledKey];
    [aCoder encodeObject:_appearance forKey:CPViewAppearanceKey];
    /*
        2026-12-08: Cursor rectangles are not archived. They are tracking areas with a private
        owner that cannot be archived, and AppKit rebuilds them with -resetCursorRects when the
        view is back in a window.
    */
    [aCoder encodeObject:[self _trackingAreasWithoutCursorRects] forKey:CPViewTrackingAreasKey];
// MARK: -
// MARK: ConstraintBasedLayout
    var heldConstraints = _internalConstraints ? [_internalConstraints copy] : @[];

    [_constraintsArray enumerateObjectsUsingBlock:function(aConstraint)
    {
        if (([aConstraint constraintFlags] & CPLayoutConstraintPendingRemove) === 0 && ![heldConstraints containsObjectIdenticalTo:aConstraint])
            [heldConstraints addObject:aConstraint];
    }];

    var constraints = [heldConstraints filteredArrayUsingBlock:_CPLayoutConstraintNeedArchivingBlock];

    if ([constraints count])
        [aCoder encodeObject:constraints forKey:CPViewConstraints];

    if (_huggingPriorities)
        [aCoder encodeSize:_huggingPriorities forKey:CPHuggingPriority];

    if (_compressionPriorities)
        [aCoder encodeSize:_compressionPriorities forKey:CPAntiCompressionPriority];

    [aCoder encodeBool:!_translatesAutoresizingMaskIntoConstraints forKey:CPDoNotTranslateAutoresizingMask];
}

/*
    Returns the background colour that the receiver archives: its background colour. A
    subclass that gives a default background when it has no colour of its own returns nil
    for the default, so that a decoded copy takes the default again.
*/
- (CPColor)_archivedBackgroundColor
{
    return _backgroundColor;
}

@end

@implementation CPView (ConstraintBasedLayout)

+ (id)_findCommonAncestorOfItem:(id)anItem andItem:(id)otherItem
{
    var parent1,
        parent2,
        result;

    parent1 = anItem;

    if (anItem)
    {
        if (otherItem)
        {
            if ([anItem respondsToSelector:@selector(_ancestorSharedWithItem:)])
                return [anItem _ancestorSharedWithItem:otherItem];

            parent2 = otherItem;

            while (parent1 !== parent2)
            {
                parent2 = [parent2 _superitem];

                if (!parent2)
                {
                    parent1 = [parent1 _superitem];

                    if (parent1)
                        parent2 = otherItem;
                }
            }
        }

        result = parent1;
    }
    else
    {
        result = otherItem;
    }

    return result;
}

/*!
Returns whether the receiver depends on the constraint-based layout system.
+ (BOOL)requiresConstraintBasedLayout
@returns YES if the view must be in a window using constraint-based layout to function properly, NO otherwise.

@discussion Custom views should override this to return YES if they can not layout correctly using autoresizing.
*/
+ (BOOL)requiresConstraintBasedLayout
{
//    return [self instancesImplementSelector:@selector(updateConstraints)];
    return NO;
}

/*
    Like -[NSView _engageAutolayout]: the window of the view uses constraint based layout from now on.
    Without window, autolayout is engaged when the view is added to a window (see -_setWindow:).
*/
- (void)_engageAutolayout
{
    [_window _autolayoutEngagedSomewhereInWindow];
}

- (BOOL)_needsLayoutEngine
{
    return [[self class] requiresConstraintBasedLayout] || (_viewClassFlags & CPViewHasDeclaredConstraints) !== 0;
}

- (BOOL)_holdsLayoutConstraints
{
    return _constraintsArray != nil && [_constraintsArray indexOfObjectPassingTest:function(aConstraint)
    {
        return ![aConstraint isKindOfClass:[CPContentSizeLayoutConstraint class]];
    }] !== CPNotFound;
}

/*!
    Tells the Autolayout system to stop constraint updating in the subtree.

    @discussion Subclasses should return YES when subviews honor the autoresizingMask and need to be managed by the Autosize layout system.
    Defaults to NO.
*/
+ (BOOL)refusesConstraintBasedLayout
{
    return NO;
}

+ (BOOL)automaticallyNotifiesObserversForKey:(CPString)theKey
{
    if ([theKey isEqualToString:@"constraints"])
    return NO;

    return [super automaticallyNotifiesObserversForKey:theKey];
}

// Common ivars for CPView -initWithFrame and -initWithCoder
- (void)_initAutolayoutIvars
{
    _needsConstraintBasedLayout = NO;
    _engineIsUpdatingGeometry = NO;
    _needsUpdateConstraints = YES;
    _needsUpdateDeclaredConstraints = (_viewClassFlags & CPViewHasDeclaredConstraints) !== 0;
    _subtreeNeedsUpdateConstraint = 0;
    _layoutLock = NO;
    _geometryDirtyMask = 0;
    _autoresizingConstraints = NULL;
    _contentSizeConstraints = [NULL, NULL];
    _internalConstraints = NULL;
    _constraintsArray = @[];
    _declaredConstraints = NULL;
    _storedIntrinsicContentSize = CGSizeMake(CPViewNoIntrinsicMetric, CPViewNoIntrinsicMetric);
    _layoutEngineAlignmentRectInsets = nil;
    _layoutEngineFirstBaselineOffsetFromTop = nil;
    _layoutEngineLastBaselineOffsetFromBottom = nil;
    _alignmentMetricsIntrinsicContentSize = nil;

    _minXVariable = NULL;
    _minYVariable = NULL;
    _widthVariable = NULL;
    _heightVariable = NULL;

    _leftAnchor = NULL;
    _rightAnchor = NULL;
    _widthAnchor = NULL;
    _heightAnchor = NULL;
    _bottomAnchor = NULL;
    _topAnchor = NULL;
    _centerXAnchor = NULL;
    _centerYAnchor = NULL;
    _lastBaselineAnchor = NULL;
    _firstBaselineAnchor = NULL;
}

- (void)_cibDidFinishLoadingWithOwner:(id)anOwner
{
    if (_internalConstraints)
    {
        [_internalConstraints enumerateObjectsUsingBlock:function(aConstraint, idx, stop)
        {
            [aConstraint _replaceCustomViewsIfNeeded];
        }];

        [self addConstraints:_internalConstraints];
        _internalConstraints = nil;
    }
}

- (CPLayoutConstraintEngine)_layoutEngine
{
    return [_window _layoutEngine];
}

- (CPLayoutConstraintEngine)_layoutEngineIfExists
{
    return [_window _layoutEngineIfExists];
}

- (CPView)topLevelView
{
    var result = self,
        superview;

    while ((superview = [result superview]) !== nil)
    {
        result = superview;
    }

    return result;
}

- (CPString)_autolayoutId
{
    if ([self className] == "_CPCibCustomView")
        return ("(CPCibCustomView)" + ([self identifier] || ""));

    return ([self identifier] || [self className]);
}

// Content Size Constraints
+ (CGSize)_defaultHuggingPriorities
{
    return CGSizeMake(CPLayoutPriorityDefaultLow, CPLayoutPriorityDefaultLow);
}

+ (CGSize)_defaultCompressionPriorities
{
    return CGSizeMake(CPLayoutPriorityDefaultHigh, CPLayoutPriorityDefaultHigh);
}

/*
- (CGSize)_contentHuggingPriorities
{
    if (_huggingPriorities == nil)
        _huggingPriorities = [[self class] _defaultHuggingPriorities];

    return _huggingPriorities;
}

- (CGSize)_contentCompressionResistancePriorities
{
    if (_compressionPriorities == nil)
        _compressionPriorities = [[self class] _defaultCompressionPriorities];

    return _compressionPriorities;
}
*/

/*
    Like Apple (-[NSView _contentHuggingPriorities]): the priorities set with -setContentHuggingPriority:forOrientation:
    (or decoded) are stored in _huggingPriorities; otherwise the default priorities of the instance are returned.
    The defaults are not cached anymore: they may depend on the state of the view (an editable text field, the bezel
    style of a button, the type of a box, ...). Subclasses override -_defaultContentHuggingPriorities, not this method,
    so that the priorities set by the user always win. When the defaults change, call -_defaultContentPrioritiesDidChange.
*/
- (CGSize)_contentHuggingPriorities
{
    return _huggingPriorities || [self _defaultContentHuggingPriorities];
}

- (CGSize)_contentCompressionResistancePriorities
{
    return _compressionPriorities || [self _defaultContentCompressionResistancePriorities];
}

/*
    The default priorities of the instance. The default implementations return the default priorities of the class.
*/
- (CGSize)_defaultContentHuggingPriorities
{
    return [[self class] _defaultHuggingPriorities];
}

- (CGSize)_defaultContentCompressionResistancePriorities
{
    return [[self class] _defaultCompressionPriorities];
}

/*
    Updates the priorities of the existing content size constraints after a change of the default priorities
    (-_defaultContentHuggingPriorities or -_defaultContentCompressionResistancePriorities). The priorities set by
    the user are kept.
*/
- (void)_defaultContentPrioritiesDidChange
{
    if (_huggingPriorities && _compressionPriorities)
        return;

    var needsUpdateConstraints = NO;

    for (var orientation = CPLayoutConstraintOrientationHorizontal; orientation <= CPLayoutConstraintOrientationVertical; orientation++)
    {
        var constraint = _contentSizeConstraints[orientation];

        if (!constraint)
            continue;

        var huggingPriority = [self contentHuggingPriorityForOrientation:orientation],
            compressionPriority = [self contentCompressionResistancePriorityForOrientation:orientation];

        if ([constraint huggingPriority] === huggingPriority && [constraint compressPriority] === compressionPriority)
            continue;

        [constraint setHuggingPriority:huggingPriority];
        [constraint setCompressPriority:compressionPriority];
        [self _addOrRemoveContentSizeConstraint:constraint];

        needsUpdateConstraints = YES;
    }

    if (needsUpdateConstraints)
        [self setNeedsUpdateConstraints:YES];
}

- (void)_setNeedsConstraintBasedLayout
{
    _needsConstraintBasedLayout = YES;
}

- (BOOL)_needsConstraintBasedLayout
{
    return _needsConstraintBasedLayout;
}

/*!
    Returns the minimum size of the view that satisfies the constraints it holds.
    @return The minimum size of the view that satisfies the constraints it holds.
    @discussion Determines the best size of the view considering all constraints it holds and those of its subviews, together with a preference(*) for the view itself to be as small as possible.
    (*) This preference's priority of CPLayoutPriorityFittingSizeCompression
*/

- (CGSize)fittingSize
{
    let constraints = [self _getSubtreeConstraints];

    // Add the fitting compression constraints

    let fittingWidthConstraint = [[self widthAnchor] constraintEqualToConstant:0];
    [fittingWidthConstraint setPriority:CPLayoutPriorityFittingSizeCompression];
    [constraints addObject:fittingWidthConstraint];

    let fittingHeightConstraint = [[self heightAnchor] constraintEqualToConstant:0];
    [fittingHeightConstraint setPriority:CPLayoutPriorityFittingSizeCompression];
    [constraints addObject:fittingHeightConstraint];

    let fittingEngine = [[CPLayoutConstraintEngine alloc] initWithDelegate:nil];
    // Computing the fitting size does not change the frames of the subtree.
    [fittingEngine _setObservesVariables:NO];
    [fittingEngine addConstraints:constraints];

    [fittingEngine updateVariables];

    let result = CGSizeMake([[self widthAnchor] valueInEngine:fittingEngine], [[self heightAnchor] valueInEngine:fittingEngine]);

    [constraints enumerateObjectsUsingBlock:function(aConstraint)
    {
        [aConstraint _removeFromCacheEngine:fittingEngine];
    }];

    [CPLayoutAnchor _deleteCachedVariablesFromEngine:fittingEngine];
    [fittingEngine _discard];

    return result;
}

- (void)_getSubtreeConstraintsRecursively:(CPArray)result
{
    [self updateConstraints];
    [result addObjectsFromArray:[self constraints]];

    [[self subviews] enumerateObjectsUsingBlock:function(aView, idx, stop){
        [aView _getSubtreeConstraintsRecursively:result];
    }];
}

- (CPArray)_getSubtreeConstraints
{
    let result = [CPArray array];

    [self _getSubtreeConstraintsRecursively:result];

    return result;
}

- (BOOL)intrinsicContentSizeIsNoInstrinsicMetric
{
    var intrinsic = [self intrinsicContentSize];

    return CGSizeEqualToSize(intrinsic, CGSizeMake(CPViewNoIntrinsicMetric, CPViewNoIntrinsicMetric));
}

/*!
    Returns The natural size for the receiving view, considering only properties of the view itself.

    @return A size indicating the natural size for the receiving view based on its intrinsic properties.

    @discussion The default width and height values of this property are set to CPViewNoIntrinsicMetric. For a custom view, you can override this property and use it to communicate what size you would like your view to be based on its content. You might do this in cases where the layout system cannot determine the size of the view based solely on its current constraints. For example, a text field might override this method and return an intrinsic size based on the text it contains. The intrinsic size you supply must be independent of the content frame, because there’s no way to dynamically communicate a changed width to the layout system based on a changed height. If your custom view has no intrinsic size for a given dimension, you can set the corresponding dimension to the CPViewNoIntrinsicMetric.

    Like Apple, the intrinsic size is the size of the alignment rect (see -alignmentRectInsets), not the size of the frame.
*/
- (CGSize)intrinsicContentSize
{
    return CGSizeMake(CPViewNoIntrinsicMetric, CPViewNoIntrinsicMetric);
}
/*!
The distance (in points) between the bottom of the view’s alignment rectangle and its baseline.

- (float)baselineOffsetFromBottom

@discussion The default value of this property is 0. For views that contain text or other content whose layout benefits from having a custom baseline, you can override this property and provide the correct distance between the bottom of the view’s alignment rectangle and that baseline.
*/
- (float)baselineOffsetFromBottom
{
    return 0.0;
}

/*!
The distance (in points) between the top of the view’s alignment rectangle and its topmost baseline.

- (float)firstBaselineOffsetFromTop

@discussion The default value of this property is 0. For views that contain text, override this property and return
    the distance between the top of the alignment rectangle and the baseline of the first line of text
    (used by -firstBaselineAnchor). Like Apple, the value should not depend on the frame: the controls compute it
    at their intrinsic content size.
*/
- (float)firstBaselineOffsetFromTop
{
    return 0.0;
}

/*!
The distance (in points) between the bottom of the view’s alignment rectangle and its bottommost baseline.

- (float)lastBaselineOffsetFromBottom

@discussion The default value of this property is -baselineOffsetFromBottom (used by -lastBaselineAnchor and -baselineAnchor).
*/
- (float)lastBaselineOffsetFromBottom
{
    return [self baselineOffsetFromBottom];
}

/*!
Returns the view’s alignment rectangle for a given frame.

- (CGRect)alignmentRectForFrame:(CGRect)frame

@param frame The frame whose corresponding alignment rectangle is desired.

@returns The alignment rectangle for the specified frame.

@discussion The constraint-based layout system uses alignment rectangles to align views, rather than their frame. This allows custom views to be aligned based on the location of their content while still having a frame that encompasses any ornamentation they need to draw around their content, such as shadows or reflections.

    The default implementation returns the view’s frame modified by the insets specified by the view’s alignmentRectInsets method. Most custom views can override alignmentRectInsets to specify the location of their content within their frame. Custom views that require arbitrary transformations can override alignmentRectForFrame: and frameForAlignmentRect: to describe the location of their content. These two methods must always be inverses of each other.
*/
- (CGRect)alignmentRectForFrame:(CGRect)frame
{
    return CGRectInsetByInset(frame, [self alignmentRectInsets]);
}

/*!
Returns the view’s frame for a given alignment rectangle.

- (CGRect)frameForAlignmentRect:(CGRect)alignmentRect

@param alignmentRect The alignment rectangle whose corresponding frame is desired.

@returns The frame for the specified alignment rectangle

@discussion The constraint-based layout system uses alignment rectangles to align views, rather than their frame. This allows custom views to be aligned based on the location of their content while still having a frame that encompasses any ornamentation they need to draw around their content, such as shadows or reflections.

    The default implementation returns alignmentRect modified by the insets specified by the view’s alignmentRectInsets method. Most custom views can override alignmentRectInsets to specify the location of their content within their frame. Custom views that require arbitrary transformations can override alignmentRectForFrame: and frameForAlignmentRect: to describe the location of their content. These two methods must always be inverses of each other.
*/
- (CGRect)frameForAlignmentRect:(CGRect)alignmentRect
{
    var invertedInset = CGInsetMakeInvertedCopy([self alignmentRectInsets]);

    return CGRectInsetByInset(alignmentRect, invertedInset);
}

/*!
The insets (in points) from the view’s frame that define its content rectangle.

- (CGInset)alignmentRectInsets

@discussion The default value is an NSEdgeInsets structure with the value 0 for each component. Custom views that draw ornamentation around their content can override this property and return insets that align with the edges of the content, excluding the ornamentation. This allows the constraint-based layout system to align views based on their content, rather than just their frame.

@note Custom views whose content location can’t be expressed by a simple set of insets should override alignmentRectForFrame: and frameForAlignmentRect: to describe their custom transform between alignment rectangle and frame.
*/
- (CGInset)alignmentRectInsets
{
    return CGInsetMakeZero();
}

/*
    Like Apple, -intrinsicContentSize is expressed in the alignment rect: these helpers convert a frame size
    computed by an -intrinsicContentSize implementation to the alignment rect, and back.
    The insets are the -alignmentRectInsets, used by the layout engine (-[CPLayoutAnchor alignmentRectOffset]).
    CPViewNoIntrinsicMetric dimensions are kept.
*/
- (CGSize)_alignmentRectSizeForFrameSize:(CGSize)aSize
{
    var inset = [self alignmentRectInsets],
        width = aSize.width,
        height = aSize.height;

    if (width !== CPViewNoIntrinsicMetric)
        width = MAX(width - inset.left - inset.right, 0);

    if (height !== CPViewNoIntrinsicMetric)
        height = MAX(height - inset.top - inset.bottom, 0);

    return CGSizeMake(width, height);
}

- (CGSize)_frameSizeForAlignmentRectSize:(CGSize)aSize
{
    var inset = [self alignmentRectInsets],
        width = aSize.width,
        height = aSize.height;

    if (width !== CPViewNoIntrinsicMetric)
        width += inset.left + inset.right;

    if (height !== CPViewNoIntrinsicMetric)
        height += inset.top + inset.bottom;

    return CGSizeMake(width, height);
}

/*
    The layout engine converts the constants of the constraints to frame based constants with the alignment metrics
    of the items: -alignmentRectInsets, -firstBaselineOffsetFromTop and -lastBaselineOffsetFromBottom
    (-[CPLayoutAnchor alignmentRectOffset], -[CPLayoutConstraint _frameBasedConstant]).
    The metrics are cached when they are first used, so that their changes can be detected:
    -_updateLayoutEngineAlignmentMetrics (called by -invalidateIntrinsicContentSize) updates the constants of the
    constraints of the view when they change. The baselines are cached separately: they are computed only when
    a baseline anchor is used.
*/
- (CGInset)_layoutEngineAlignmentRectInsets
{
    if (!_layoutEngineAlignmentRectInsets)
        _layoutEngineAlignmentRectInsets = [self alignmentRectInsets];

    return _layoutEngineAlignmentRectInsets;
}

- (float)_layoutEngineFirstBaselineOffsetFromTop
{
    if (_layoutEngineFirstBaselineOffsetFromTop == nil)
        _layoutEngineFirstBaselineOffsetFromTop = [self firstBaselineOffsetFromTop];

    return _layoutEngineFirstBaselineOffsetFromTop;
}

- (float)_layoutEngineLastBaselineOffsetFromBottom
{
    if (_layoutEngineLastBaselineOffsetFromBottom == nil)
        _layoutEngineLastBaselineOffsetFromBottom = [self lastBaselineOffsetFromBottom];

    return _layoutEngineLastBaselineOffsetFromBottom;
}

/*
    The baselines of the controls are computed at their intrinsic content size (see -[CPControl _baselineFrameSize]).
    -invalidateIntrinsicContentSize has just computed it: it is given to the update of the alignment metrics, so that
    it is not computed again. Outside of this update, the intrinsic content size is computed.
*/
- (CGSize)_intrinsicContentSizeForAlignmentMetrics
{
    return _alignmentMetricsIntrinsicContentSize || [self intrinsicContentSize];
}

- (BOOL)_updateLayoutEngineAlignmentMetricsWithIntrinsicContentSize:(CGSize)anIntrinsicContentSize
{
    _alignmentMetricsIntrinsicContentSize = anIntrinsicContentSize;

    var changed = [self _updateLayoutEngineAlignmentMetrics];

    _alignmentMetricsIntrinsicContentSize = nil;

    return changed;
}

- (BOOL)_updateLayoutEngineAlignmentMetrics
{
    var changed = NO;

    // The metrics not used by the engine yet are not computed.
    if (_layoutEngineAlignmentRectInsets)
    {
        var insets = [self alignmentRectInsets];

        if (!CGInsetEqualToInset(insets, _layoutEngineAlignmentRectInsets))
        {
            _layoutEngineAlignmentRectInsets = insets;
            changed = YES;
        }
    }

    if (_layoutEngineFirstBaselineOffsetFromTop != nil)
    {
        var firstBaseline = [self firstBaselineOffsetFromTop];

        if (firstBaseline !== _layoutEngineFirstBaselineOffsetFromTop)
        {
            _layoutEngineFirstBaselineOffsetFromTop = firstBaseline;
            changed = YES;
        }
    }

    if (_layoutEngineLastBaselineOffsetFromBottom != nil)
    {
        var lastBaseline = [self lastBaselineOffsetFromBottom];

        if (lastBaseline !== _layoutEngineLastBaselineOffsetFromBottom)
        {
            _layoutEngineLastBaselineOffsetFromBottom = lastBaseline;
            changed = YES;
        }
    }

    if (!changed)
        return NO;

    // The constraints of the view are installed in the view or in one of its ancestors.
    var view = self;

    while (view)
    {
        [[view _constraintsArray] enumerateObjectsUsingBlock:function(aConstraint, idx, stop)
        {
            if ([[aConstraint firstAnchor] _referenceItem] === self || [[aConstraint secondAnchor] _referenceItem] === self)
                [aConstraint _setNeedsUpdateConstant];
        }];

        view = [view superview];
    }

    return YES;
}

/*
- (void)_addOrRemoveContentSizeConstraint:(CPContentSizeLayoutConstraint)aConstraint
{
    let orientation = [aConstraint orientation];
    let metric = GetInstrinsicMetricInOrientation([self intrinsicContentSize], orientation);

    if (metric !== CPViewNoIntrinsicMetric)
    {
        [self addConstraint:aConstraint];
    }
    else
    {
        [self removeConstraint:aConstraint];
    }
}
*/

// MARK: ConstraintBasedLayout
- (void)_addOrRemoveContentSizeConstraint:(CPContentSizeLayoutConstraint)aConstraint
{
    [self _addOrRemoveContentSizeConstraint:aConstraint withIntrinsicContentSize:[self intrinsicContentSize]];
}

- (void)_addOrRemoveContentSizeConstraint:(CPContentSizeLayoutConstraint)aConstraint withIntrinsicContentSize:(CGSize)anIntrinsicContentSize
{
    let orientation = [aConstraint orientation];
    let metric = GetInstrinsicMetricInOrientation(anIntrinsicContentSize, orientation);

    if (metric !== CPViewNoIntrinsicMetric)
    {
        [self addConstraint:aConstraint];
    }
    else
    {
        [self removeConstraint:aConstraint];
    }
}

/*!
Invalidates the view’s intrinsic content size.

- (void)invalidateIntrinsicContentSize

@discussion Call this when something changes in your custom view that invalidates its intrinsic content size. This allows the constraint-based layout system to take the new intrinsic content size into account in its next layout pass.
*/
// MARK: ConstraintBasedLayout
- (void)invalidateIntrinsicContentSize
{
    // The windowView invalidates the full tree when the window is ordered in, so we don't need to invalidate before that.
    if (CPDOMAvailable && ![_window _hasBeenOrderedIn])
    {
        [self _updateLayoutEngineAlignmentMetrics];

        ENGINE_INFO([self _autolayoutId] + " invalidateIntrinsicContentSize EXIT - WINDOW NOT ORDERED YET");
        return;
    }

    let intrinsicContentSize = [self intrinsicContentSize];

    // The baselines are computed at the intrinsic content size: it is not computed again.
    [self _updateLayoutEngineAlignmentMetricsWithIntrinsicContentSize:intrinsicContentSize];

    if (CGSizeEqualToSize(intrinsicContentSize, _storedIntrinsicContentSize)) {
        ENGINE_INFO([self _autolayoutId] + " invalidateIntrinsicContentSize EXIT - NO SIZE CHANGE");
        return;
    }

    if (intrinsicContentSize.width !== _storedIntrinsicContentSize.width)
    {
        let wConstraint = [self _contentSizeConstraintsInOrientation:CPLayoutConstraintOrientationHorizontal];
        [wConstraint setConstant:GetInstrinsicMetricInOrientation(intrinsicContentSize, CPLayoutConstraintOrientationHorizontal)];
        [self _addOrRemoveContentSizeConstraint:wConstraint withIntrinsicContentSize:intrinsicContentSize];
    }

    if (intrinsicContentSize.height !== _storedIntrinsicContentSize.height)
    {
        let hConstraint = [self _contentSizeConstraintsInOrientation:CPLayoutConstraintOrientationVertical];
        [hConstraint setConstant:GetInstrinsicMetricInOrientation(intrinsicContentSize, CPLayoutConstraintOrientationVertical)];
        [self _addOrRemoveContentSizeConstraint:hConstraint withIntrinsicContentSize:intrinsicContentSize];
    }

    [self setNeedsUpdateConstraints:YES];
    _storedIntrinsicContentSize = CGSizeMakeCopy(intrinsicContentSize);
}

- (void)_setContentSizeConstraints:(CPArray)constraints
{
    if ([self translatesAutoresizingMaskIntoConstraints])
    {
        [CPException raise:CPInternalInconsistencyException format:"Setting contentSize constraints while autoresizing is on"];
    }

    _contentSizeConstraints = constraints;
}

/*!
Sets the priority with which a view resists being made larger than its intrinsic size.

- (void)setContentHuggingPriority:(CPLayoutPriority)aPriority forOrientation:(CPLayoutConstraintOrientation)orientation

@param aPriority The new priority.

@param orientation The orientation for which the content hugging priority should be set.

@discussion Custom views should set default values for both orientations on creation, based on their content, typically to CPLayoutPriorityDefaultLow or CPLayoutPriorityDefaultHigh. When creating user interfaces, the layout designer can modify these priorities for specific views when the overall layout design requires different tradeoffs than the natural priorities of the views being used in the interface.

@note Subclasses should not override this method.
*/
- (void)setContentHuggingPriority:(CPLayoutPriority)aPriority forOrientation:(CPLayoutConstraintOrientation)anOrientation
{
//    if (![[self window] isAutolayoutEnabled])
//      return;

    let contentHuggingPriority = [self contentHuggingPriorityForOrientation:anOrientation];

    if (contentHuggingPriority !== aPriority)
    {
        let huggingPriorities = CGSizeMakeCopy([self _contentHuggingPriorities]);

        if (anOrientation == CPLayoutConstraintOrientationHorizontal)
            huggingPriorities.width = aPriority;
        else
            huggingPriorities.height = aPriority;

        _huggingPriorities = huggingPriorities;

        let constraint = [self _contentSizeConstraintsInOrientation:anOrientation];
        [constraint setHuggingPriority:aPriority];
        [self _addOrRemoveContentSizeConstraint:constraint];

        [self setNeedsUpdateConstraints:YES];
    }
}

/*!
Returns the priority with which a view resists being made larger than its intrinsic size.

- (CPLayoutPriority)contentHuggingPriorityForOrientation:(CPLayoutConstraintOrientation)orientation

@param orientation The orientation of the dimension of the view that might be enlarged.

@returns The priority with which the view should resist being enlarged from its intrinsic size in the specified orientation.

@discussion The constraint-based layout system uses these priorities when determining the best layout for views that are encountering constraints that would require them to be smaller than their intrinsic size.

@note Subclasses should not override this method. Instead, custom views should set default values for their content on creation, typically to CPLayoutPriorityDefaultLow or CPLayoutPriorityDefaultHigh.
*/
- (CPLayoutPriority)contentHuggingPriorityForOrientation:(CPLayoutConstraintOrientation)orientation
{
    var huggingPriorities = [self _contentHuggingPriorities];

    return (orientation == CPLayoutConstraintOrientationHorizontal) ? huggingPriorities.width : huggingPriorities.height;
}

/*!
Sets the priority with which a view resists being made smaller than its intrinsic size.

- (void)setContentCompressionResistancePriority:(CPLayoutPriority)aPriority forOrientation:(CPLayoutConstraintOrientation)orientation

@param aPriority The new priority.

@param orientation The orientation for which the compression resistance priority should be set.

@discussion Custom views should set default values for both orientations on creation, based on their content, typically to CPLayoutPriorityDefaultLow or CPLayoutPriorityDefaultHigh. When creating user interfaces, the layout designer can modify these priorities for specific views when the overall layout design requires different tradeoffs than the natural priorities of the views being used in the interface.

@note Subclasses should not override this method.
*/
- (void)setContentCompressionResistancePriority:(CPLayoutPriority)aPriority forOrientation:(CPLayoutConstraintOrientation)anOrientation
{
//    if (![[self window] isAutolayoutEnabled])
//      return;

    let contentCompressionResistancePriority = [self contentCompressionResistancePriorityForOrientation:anOrientation];

    if (contentCompressionResistancePriority !== aPriority)
    {
        let compressionPriorities = CGSizeMakeCopy([self _contentCompressionResistancePriorities]);

        if (anOrientation == CPLayoutConstraintOrientationHorizontal)
            compressionPriorities.width = aPriority;
        else
            compressionPriorities.height = aPriority;

        _compressionPriorities = compressionPriorities;

        let constraint = [self _contentSizeConstraintsInOrientation:anOrientation];
        [constraint setCompressPriority:aPriority];
        [self _addOrRemoveContentSizeConstraint:constraint];

        [self setNeedsUpdateConstraints:YES];
    }
}

/*!
Returns the priority with which a view resists being made smaller than its intrinsic size.

- (CPLayoutPriority)contentCompressionResistancePriorityForOrientation:(CPLayoutConstraintOrientation)orientation

@param orientation The orientation of the dimension of the view that might be reduced.

@returns The priority with which the view should resist being compressed from its intrinsic size in the specified orientation.

@discussion The constraint-based layout system uses these priorities when determining the best layout for views that are encountering constraints that would require them to be smaller than their intrinsic size.

@note Subclasses should not override this method. Instead, custom views should set default values for their content on creation, typically to CPLayoutPriorityDefaultLow or CPLayoutPriorityDefaultHigh.
*/
- (CPLayoutPriority)contentCompressionResistancePriorityForOrientation:(CPLayoutConstraintOrientation)orientation
{
    var compressionResistancePriorities = [self _contentCompressionResistancePriorities];

    return (orientation == CPLayoutConstraintOrientationHorizontal) ? compressionResistancePriorities.width : compressionResistancePriorities.height;
}

/*!
The constraints held by the view.

- (CPArray)constraints

@discussion This property contains an array of CPLayoutConstraint objects representing the constraints applied to the view. If the view does not have any constraints, this property contains an empty array.
*/
- (CPArray)constraints
{
    let constraints = [_constraintsArray filteredArrayUsingBlock:function(aConstraint, idx, stop) {
        let flags = [aConstraint constraintFlags];
        return ((flags & CPLayoutConstraintPendingRemove) === 0);
    }];

    if (_autoresizingConstraints !== NULL)
    {
        [constraints addObjectsFromArray:_autoresizingConstraints];
    }

    return constraints;
}

/*!
Adds a constraint on the layout of the receiving view or its subviews.

- (void)addConstraint:(CPLayoutConstraint)aConstraint

@param aConstraint The constraint to be added to the view. The constraint may only reference the view itself or its subviews.

@discussion The constraint must involve only views that are within scope of the receiving view. Specifically, any views involved must be either the receiving view itself, or a subview of the receiving view. Constraints that are added to a view are said to be held by that view. The coordinate system used when evaluating the constraint is the coordinate system of the view that holds the constraint.
*/
- (void)addConstraint:(CPLayoutConstraint)aConstraint
{
    [self willChangeValueForKey:"constraints"];
    [self _addConstraint:aConstraint];
    [self didChangeValueForKey:"constraints"];
}

// A constraint pending removal is not active but still
// held by its container (and still in the engine): added again to the same view, the removal is cancelled; added to
// another view, it is removed from its container first.
- (void)_addConstraint:(CPLayoutConstraint)aConstraint
{
    if ([aConstraint isActive])
    {
        return;
    }

    let newConstraintFlags = [aConstraint constraintFlags];
    let exit = NO;

    [_constraintsArray enumerateObjectsUsingBlock: function (oldConstraint, oldIdx, stop) {
        const match = [oldConstraint _matching: aConstraint];

        if ((match & _CPLayoutConstraintMatchIdentical) !== 0)
        {
            [aConstraint removeFlag:CPLayoutConstraintPendingRemove];
            stop(YES);
            exit = YES;
        }
        else if ((match & _CPLayoutConstraintMatchUpdateAllowed) !== 0)
        {
            [self _replaceConstraint: oldConstraint withMatchingConstraint: aConstraint];
            stop(YES);
            exit = YES;
        }
    }];

    if (exit)
    {
        return;
    }

    const oldContainer = [aConstraint container];

    if (oldContainer && [oldContainer isKindOfClass:[CPView class]] && [[oldContainer _constraintsArray] containsObjectIdenticalTo:aConstraint])
    {
        [oldContainer _removeConstraintsNow:@[aConstraint] fromEngine:[oldContainer _layoutEngineIfExists]];
        newConstraintFlags = [aConstraint constraintFlags];
    }

    [aConstraint _setContainer:self];
    [aConstraint resolveConstant];

    newConstraintFlags = [aConstraint constraintFlags];

    if ((newConstraintFlags & CPLayoutConstraintFirstItemSubItem) !== 0)
    {
        [[aConstraint firstItem] _setNeedsConstraintBasedLayout];
    }

    if ((newConstraintFlags & CPLayoutConstraintSecondItemSubItem) !== 0)
    {
        [[aConstraint secondItem] _setNeedsConstraintBasedLayout];
    }

    [aConstraint setPendingFlags:CPLayoutConstraintPendingAdd];
    [_constraintsArray addObject:aConstraint];

    if (![aConstraint isKindOfClass:[CPContentSizeLayoutConstraint class]])
        [self _engageAutolayout];

    [self _setNeedsConstraintBasedLayout];
    [self setNeedsUpdateConstraints:YES];
}

- (void)_replaceConstraint:(CPLayoutConstraint)oldConstraint withMatchingConstraint:(CPLayoutConstraint)newConstraint
{
    var engine = [self _layoutEngineIfExists],
        index = [_constraintsArray indexOfObjectIdenticalTo:oldConstraint];

    [newConstraint _setContainer:self];
    [newConstraint resolveConstant];

    if (engine && [newConstraint _replaceSolverConstraintsFromConstraint:oldConstraint inEngine:engine])
    {
        // The solver constraints are updated in place in -updateConstraints.
        [newConstraint setPendingFlags:CPLayoutConstraintPendingUpdateConstant | CPLayoutConstraintPendingUpdatePriority];
    }
    else
    {
        // The old constraint is not in the engine yet: the new one is added in its place.
        [newConstraint setPendingFlags:CPLayoutConstraintPendingAdd];
    }

    [oldConstraint _setContainer:nil];
    [_constraintsArray replaceObjectAtIndex:index withObject:newConstraint];

    [self setNeedsUpdateConstraints:YES];
}

/*!
Adds multiple constraints on the layout of the receiving view or its subviews.

- (void)addConstraints:(CPArray)constraints

@param An array of constraints to be added to the view. All constraints may only reference the view itself or its subviews.

@discussion All constraints must involve only views that are within scope of the receiving view. Specifically, any views involved must be either the receiving view itself, or a subview of the receiving view. Constraints that are added to a view are said to be held by that view. The coordinate system used when evaluating each constraint is the coordinate system of the view that holds the constraint.
*/
- (void)addConstraints:(CPArray)constraints
{
    [self willChangeValueForKey:"constraints"];

    [constraints enumerateObjectsUsingBlock:function(aConstraint, idx, stop)
    {
        [self _addConstraint:aConstraint];
    }];

    [self didChangeValueForKey:"constraints"];
}

/*!
Removes the specified constraint from the view.

- (void)removeConstraint:(CPLayoutConstraint)aConstraint

@param aConstraint The constraint to remove. Removing a constraint not held by the view has no effect.
*/
- (void)removeConstraint:(CPLayoutConstraint)aConstraint
{
    [self removeConstraints:@[aConstraint]];
}

/*!
Removes the specified constraints from the view.

- (void)removeConstraints:(CPArray)constraints

@param constraints The constraints to remove.
*/
- (void)removeConstraints:(CPArray)constraints
{
    // [nil indexOfObjectIdenticalTo:] returns nil, which is !== CPNotFound: a nil array would remove every constraint.
    if (constraints === nil || [constraints count] === 0)
        return;

    var engine = [self _layoutEngine],
        removeIndexes = [CPIndexSet indexSet];

    [self willChangeValueForKey:"constraints"];

    [_constraintsArray enumerateObjectsUsingBlock:function(aConstraint, idx, stop)
    {
        if ([constraints indexOfObjectIdenticalTo:aConstraint] !== CPNotFound)
        {
            // A constraint removed before reaching the engine is no longer held
            // (inactive) immediately: its container is reset.
            if ([aConstraint isInEngine])
            {
                [aConstraint setPendingFlags:CPLayoutConstraintPendingRemove];
                [self setNeedsUpdateConstraints:YES];
            }
            else
            {
                [aConstraint removePendingFlags];
                [aConstraint _setContainer:nil];
                [removeIndexes addIndex:idx];
            }
        }
    }];

    [_constraintsArray removeObjectsAtIndexes:removeIndexes];

    [self didChangeValueForKey:"constraints"];
}

/*!
A Boolean value indicating whether the view’s autoresizing mask is translated into constraints for the constraint-based layout system.

- (void)setTranslatesAutoresizingMaskIntoConstraints:(BOOL)shouldTranslate

@discussion When this property is set to YES, the view’s superview looks at the view’s autoresizing mask, produces constraints that implement it, and adds those constraints to itself (the superview). If your view has flexible constraints that require dynamic adjustment, set this property to NO and apply the constraints yourself.
*/
- (void)setTranslatesAutoresizingMaskIntoConstraints:(BOOL)shouldTranslate
{
    if (shouldTranslate !== _translatesAutoresizingMaskIntoConstraints)
    {
        _translatesAutoresizingMaskIntoConstraints = shouldTranslate;
        [self setNeedsUpdateConstraints:YES];
    }
}

/*!
Updates the constraints for the receiving view and its subviews.

- (void)setNeedsUpdateConstraints:(BOOL)needsUpdate

@param needsUpdate A Boolean value indicating whether the view’s constraints need to be updated.

@discussion When a property of your view changes in a way that would impact constraints, set the value of this property to YES to indicate that the constraints need to be updated at some point in the future. The next time the layout process happens, the constraint-based layout system uses the value of this property to determine whether it needs to call updateConstraints on the view.
*/
- (void)setNeedsUpdateConstraints:(BOOL)needsUpdate
{
    if (needsUpdate === _needsUpdateConstraints)
        return;

    if (needsUpdate)
        ENGINE_DEBUG([self _autolayoutId] + " setNeedsUpdateConstraints:YES");

    var wasNeeded = [self _needsUpdateConstraintsInSubtree];
    _needsUpdateConstraints = needsUpdate;
    [self _needsUpdateConstraintsInSubtreeDidChangeFrom:wasNeeded];
}

/*
    A view needs to update constraints in its subtree when it needs to update its own constraints, or when
    _subtreeNeedsUpdateConstraint, the number of its direct subviews needing to update constraints in their subtree,
    is not zero. Views refusing constraint based layout are never walked: their subviews do not count.

    Each view is counted at most once by its superview: the count changes only when the state of a subview changes,
    and the change goes up to the ancestors only as long as their own state changes (lighting up or turning off the path).
    The root view (the window view) asks its window for a layout when its state changes to YES.
*/
- (BOOL)_needsUpdateConstraintsInSubtree
{
    return _needsUpdateConstraints || (_subtreeNeedsUpdateConstraint > 0 && ![[self class] refusesConstraintBasedLayout]);
}

- (void)_needsUpdateConstraintsInSubtreeDidChangeFrom:(BOOL)wasNeeded
{
    var isNeeded = [self _needsUpdateConstraintsInSubtree];

    if (isNeeded !== wasNeeded && _superview)
        [_superview _subviewNeedsUpdateConstraintsInSubtreeDidChange:isNeeded];
}

- (void)_subviewNeedsUpdateConstraintsInSubtreeDidChange:(BOOL)isNeeded
{
    // While decoding, the count is computed from the decoded subviews in -_initAutolayoutIvars.
    if (_subtreeNeedsUpdateConstraint == null)
        return;

    var wasNeeded = [self _needsUpdateConstraintsInSubtree];
    _subtreeNeedsUpdateConstraint += isNeeded ? 1 : -1;
    [self _needsUpdateConstraintsInSubtreeDidChangeFrom:wasNeeded];
}

/*!
Updates the constraints for the receiving view and its subviews.

- (void)updateConstraintsForSubtreeIfNeeded

@discussion Whenever a new layout pass is triggered for a view, the system invokes this method to ensure that any constraints for the view and its subviews are updated with information from the current view hierarchy and its constraints. This method is called automatically by the system, but may be invoked manually if you need to examine the most up to date constraints.

@note Subclasses should not override this method.
*/
- (BOOL)updateConstraintsForSubtreeIfNeeded
{
// Recursively update constraints from bottom to top.

    var result = NO;

    if (_subtreeNeedsUpdateConstraint > 0 && ![[self class] refusesConstraintBasedLayout])
    {
        // Walk only the subviews counted in _subtreeNeedsUpdateConstraint, and stop when there is none left.
        // A copy: updating the constraints of a subview may change the hierarchy.
        var subviews = [_subviews copy];

        for (var i = 0, count = subviews.length; i < count && _subtreeNeedsUpdateConstraint > 0; i++)
        {
            var aSubview = subviews[i];

            // A view invalidated after it was visited (e.g. requesting an extra pass) stays counted: next pass.
            if (aSubview._superview === self && [aSubview _needsUpdateConstraintsInSubtree] && [aSubview updateConstraintsForSubtreeIfNeeded])
                result = YES;
        }
    }

    if ([self _updateConstraintsIfNeeded])
        result = YES;

    return result;
}

- (BOOL)_updateConstraintsIfNeeded
{
    if (_needsUpdateConstraints)
    {
        [self updateConstraints];

        if (_requestedExtraUpdateConstraints)
        {
            // The view stays dirty, and counted by its superview: -layoutSubtreeIfNeeded will run another pass for it.
            _requestedExtraUpdateConstraints = NO;
        }
        else if (_needsUpdateConstraints)
        {
            var wasNeeded = [self _needsUpdateConstraintsInSubtree];
            _needsUpdateConstraints = NO;
            [self _needsUpdateConstraintsInSubtreeDidChangeFrom:wasNeeded];
        }

        return YES;
    }

    return NO;
}

/*
    Requests another call of -updateConstraints once the current update constraints pass is done, i.e. once
    the constraints of every view are in the engine (the pass goes from the subviews to their superviews: when a view
    updates its constraints, those held by its ancestors are not up to date yet). Like -[NSView _requestExtraUpdateConstraints].
*/
- (void)_requestExtraUpdateConstraints
{
    _requestedExtraUpdateConstraints = YES;
    [self setNeedsUpdateConstraints:YES];
}

/*!
Update constraints for the view.

- (void)updateConstraints

@discussion Custom views that set up constraints themselves should do so by overriding this method. When your custom view notes that a change has been made to the view that invalidates one of its constraints, it should immediately remove that constraint, and update the needsUpdateConstraints property to note that constraints need to be updated. Before layout is performed, your implementation of updateConstraints will be invoked, allowing you to verify that all necessary constraints for your content are in place at a time when your custom view’s properties are not changing.

@note You may not invalidate any constraints as part of your constraint update phase. You also may not invoke a layout or drawing phase as part of constraint updating.

@note You must call [super updateConstraints] at the end of your implementation.
*/
- (BOOL)updateConstraints
{
    [self _updateAutoresizingConstraints];
    [self _updateDeclaredConstraintsIfNeeded];

    return [self _updateEngineWithPendingConstraintChanges];
}

/*
    Applies the pending changes of the constraints held by the view (added, removed, new constant or priority) to the engine.
    -updateConstraints calls it: in between, -addConstraints: and -removeConstraints: only mark the constraints as pending.
*/
- (BOOL)_updateEngineWithPendingConstraintChanges
{
    var changed = NO,
        addIndexes = [CPIndexSet indexSet],
        removeIndexes = [CPIndexSet indexSet],
        updateConstantIndexes = [CPIndexSet indexSet],
        updatePriorityIndexes = [CPIndexSet indexSet];

    [_constraintsArray enumerateObjectsUsingBlock:function(aConstraint, idx, stop) {
        let flags = [aConstraint constraintFlags];

        if ((flags & CPLayoutConstraintPendingAdd) !== 0)
        {
            [addIndexes addIndex:idx];
            return;
        }
        else if ((flags & CPLayoutConstraintPendingRemove) !== 0)
        {
            [removeIndexes addIndex:idx];
            return;
        }

        if ((flags & CPLayoutConstraintPendingUpdateConstant) !== 0)
        {
            [updateConstantIndexes addIndex:idx];
        }

        if ((flags & CPLayoutConstraintPendingUpdatePriority) !== 0)
        {
            [updatePriorityIndexes addIndex:idx];
        }
    }];

    var engine = [self _layoutEngine];

    if (engine == nil)
        return NO;

    if ([removeIndexes count])
    {
        [engine removeConstraints:[_constraintsArray objectsAtIndexes:removeIndexes]];
        changed = YES;
    }

    if ([addIndexes count])
    {
        [engine addConstraints:[_constraintsArray objectsAtIndexes:addIndexes]];
        changed = YES;
    }

    if ([updateConstantIndexes count])
    {
        [[_constraintsArray objectsAtIndexes:updateConstantIndexes] enumerateObjectsUsingBlock:function(aConstraint, idx, stop) {
            [aConstraint _updateConstantInEngine:engine];
        }];
        changed = YES;
    }

    if ([updatePriorityIndexes count])
    {
        [[_constraintsArray objectsAtIndexes:updatePriorityIndexes] enumerateObjectsUsingBlock:function(aConstraint, idx, stop) {
            [aConstraint _updatePriorityInEngine:engine];
        }];
        changed = YES;
    }

    // reset the flags
    [_constraintsArray enumerateObjectsUsingBlock:function(aConstraint, idx, stop) {
        [aConstraint removePendingFlags];
    }];

    // The removed constraints are no longer held by the receiver (Cocoa meaning of -isActive).
    [[_constraintsArray objectsAtIndexes:removeIndexes] makeObjectsPerformSelector:@selector(_setContainer:) withObject:nil];

    [_constraintsArray removeObjectsAtIndexes:removeIndexes];

    return changed;
}

- (void)_updateDeclaredConstraintsIfNeeded
{
    if (_needsUpdateDeclaredConstraints)
    {
        [self _updateDeclaredConstraints];
    }
}

- (void)_setDeclaredConstraints:(CPArray)anArray
{
    _declaredConstraints = [anArray copy];
}

/*
TODO: use a diff function to compare two arrays of constraints
And get identical, added, removed, constant change, priority change
*/
- (void)_updateDeclaredConstraints
{
    if ((_viewClassFlags & CPViewHasDeclaredConstraints) === 0)
    {
        return;
    }

    const oldDeclaredConstraints = [_declaredConstraints copy];
    const newDeclaredConstraints = [self declaredLayoutConstraints];

    const toAddIndexes = [CPMutableIndexSet indexSet];
    const toRemoveIndexes = [CPMutableIndexSet indexSet];
    const matchArray = [CPMutableArray array];

    let unchangedCount = -1;
    [CPLayoutConstraint diffOld:oldDeclaredConstraints withNew:newDeclaredConstraints toAdd:toAddIndexes toRemove:toRemoveIndexes matches:matchArray unchangedCount:@ref(unchangedCount)];

    const engine = [self _layoutEngine];
    [engine disableOptimization];
#if DEBUG
    const countOld = [oldDeclaredConstraints count], countNew = [newDeclaredConstraints count], countAdd = [toAddIndexes count], countRemove = [toRemoveIndexes count], countUpdates = [matchArray count];
    ENGINE_INFO(`diffed ${countOld} against ${countNew} => add:${countAdd} remove:${countRemove} update:${countUpdates} unchanged:${unchangedCount}`);
#endif
    const constraintsToAdd = [newDeclaredConstraints objectsAtIndexes:toAddIndexes];

    if (oldDeclaredConstraints && [toRemoveIndexes count])
        [self removeConstraints:[oldDeclaredConstraints objectsAtIndexes:toRemoveIndexes]];
    [self addConstraints:constraintsToAdd];

    [engine enableOptimization];

    // Keep track of the constraint objects actually installed: the old ones that were kept
    // (unchanged or updated in place below) plus the added ones. Matched/unchanged new
    // constraints are never installed and must not be remembered.
    const installedDeclaredConstraints = oldDeclaredConstraints ? [oldDeclaredConstraints mutableCopy] : [CPMutableArray array];
    [installedDeclaredConstraints removeObjectsAtIndexes:toRemoveIndexes];
    [installedDeclaredConstraints addObjectsFromArray:constraintsToAdd];
    _declaredConstraints = installedDeclaredConstraints;

    [matchArray enumerateObjectsUsingBlock:function(match, _, _) {
        const oldConstraint = [oldDeclaredConstraints objectAtIndex:match[0]];
        const newConstraint = [newDeclaredConstraints objectAtIndex:match[1]];

        [oldConstraint setConstant:[newConstraint constant]];
        [oldConstraint setPriority:[newConstraint priority]];
    }];
}

// the constraints created while the subtree had no engine (no window) are added to the engine of the
// window at the next constraints update pass.
- (void)_constraintBasedLayoutSubtreeInit
{
    [self invalidateIntrinsicContentSize];

    [self _resetAutoresizingConstraintsNotInEngine];

    if ([self _hasPendingConstraintChanges])
        [self setNeedsUpdateConstraints:YES];

    if (_geometryDirtyMask !== 0)
        [_superview setNeedsLayout];

    [[self subviews] enumerateObjectsUsingBlock:function(aView, idx, stop) {
          // propagate subview display/draw/willdraw flags to superview flags
          [aView _constraintBasedLayoutSubtreeInit];
          [self _addSubtreeClassFlagsOfSubview:aView];
    }];
}

/*
    Adds the flags of the class of aView (CPViewSubtreePropagatedFlags) and the subtree flags of aView to the
    subtree flags of the receiver and of its ancestors. Stops at the first ancestor that already has
    them: its own ancestors have them too.
*/
- (void)_addSubtreeClassFlagsOfSubview:(CPView)aView
{
    var flags = aView._viewClassFlags,
        subtreeFlags = ((flags | (flags >> CPViewSubtreeFlagsShift)) & CPViewSubtreePropagatedFlags) << CPViewSubtreeFlagsShift,
        view = self;

    while (view && (view._viewClassFlags & subtreeFlags) !== subtreeFlags)
    {
        view._viewClassFlags |= subtreeFlags;
        view = view._superview;
    }
}

/*
    Called by -_removeFromSuperview (-removeFromSuperview, -replaceSubview:with:, -setSubviews:, or when the view
    is moved to another superview), while the view is still in its superview.

    Like Apple: the constraints held by the ancestors that refer to the view or to a view of its subtree are removed
    and deactivated. The constraints held by the subtree are kept: they are removed from the engine of the window (if
    any) and will be added to the engine again when the subtree is added to a view using constraint based
    layout. The autoresizing mask constraints of the subtree are removed: they are created again, in particular because
    those of the view refer to its superview.

    As in Apple, the kept constraints of the subtree stay active (-isActive); they are not in an engine (-isInEngine)
    until the next constraints update pass after the subtree is added again.
*/
- (void)_constraintBasedLayoutWillRemoveFromSuperview
{
    var engine = [self _layoutEngineIfExists];

    // 1. The constraints of the ancestors referring to the subtree.
    var ancestor = _superview,
        isInSubtree = function(anItem)
        {
            return anItem && [anItem isKindOfClass:[CPView class]] && [anItem isDescendantOf:self];
        };

    while (ancestor)
    {
        var referring = [[ancestor _constraintsArray] filteredArrayUsingBlock:function(aConstraint)
        {
            return isInSubtree([aConstraint firstItem]) || isInSubtree([aConstraint secondItem]);
        }];

        if ([referring count])
            [ancestor _removeConstraintsNow:referring fromEngine:engine];

        ancestor = ancestor._superview;
    }

    // 2. The constraints of the subtree.
    [self _removeSubtreeConstraintsFromEngineUntilReAdded:engine];
}

/*
    Removes constraints held by the receiver without waiting for the next constraints update pass: they are
    deactivated (removed from anEngine) immediately, and they are no longer held by the receiver.
*/
- (void)_removeConstraintsNow:(CPArray)constraints fromEngine:(CPLayoutConstraintEngine)anEngine
{
    var inEngine = anEngine ? [constraints filteredArrayUsingBlock:function(aConstraint)
    {
        return [aConstraint isInEngine:anEngine];
    }] : @[];

    if ([inEngine count] > 0)
        [anEngine removeConstraints:inEngine];

    [self willChangeValueForKey:"constraints"];

    [constraints enumerateObjectsUsingBlock:function(aConstraint)
    {
        [aConstraint removePendingFlags];
        [aConstraint _setContainer:nil];
        [_constraintsArray removeObjectIdenticalTo:aConstraint];
    }];

    [self didChangeValueForKey:"constraints"];
}

/*
    Removes the constraints of the subtree from anEngine. The constraints held by the views stay held and become
    pending additions; the autoresizing mask constraints are removed (they are created again by -updateConstraints).
    The views of the subtree need to update their constraints when they are added again.
*/
- (void)_removeSubtreeConstraintsFromEngineUntilReAdded:(CPLayoutConstraintEngine)anEngine
{
    if (anEngine)
    {
        var inEngine = [_constraintsArray filteredArrayUsingBlock:function(aConstraint)
        {
            return [aConstraint isInEngine:anEngine];
        }];

        if (_autoresizingConstraints !== NULL)
        {
            [inEngine addObjectsFromArray:[_autoresizingConstraints filteredArrayUsingBlock:function(aConstraint)
            {
                return [aConstraint isInEngine:anEngine];
            }]];
        }

        if ([inEngine count])
            [anEngine removeConstraints:inEngine];
    }

    // The constraints pending removal are removed now; the others are added again at the next pass.
    var pendingRemove = [_constraintsArray filteredArrayUsingBlock:function(aConstraint)
    {
        return ([aConstraint constraintFlags] & CPLayoutConstraintPendingRemove) !== 0;
    }];

    [pendingRemove makeObjectsPerformSelector:@selector(_setContainer:) withObject:nil];
    [_constraintsArray removeObjectsInArray:pendingRemove];

    [_constraintsArray enumerateObjectsUsingBlock:function(aConstraint)
    {
        [aConstraint setPendingFlags:CPLayoutConstraintPendingAdd];
    }];

    [_autoresizingConstraints makeObjectsPerformSelector:@selector(_setContainer:) withObject:nil];
    _autoresizingConstraints = NULL;

    [self _resetLayoutVariables];

    [self setNeedsUpdateConstraints:YES];

    [_subviews enumerateObjectsUsingBlock:function(aView)
    {
        [aView _removeSubtreeConstraintsFromEngineUntilReAdded:anEngine];
    }];
}

/*
    The autoresizing mask constraints that are not in an engine (created while the view had no window, e.g. by
    -fittingSize) are removed: -updateConstraints creates them again, for the current superview and frame.
*/
- (void)_resetAutoresizingConstraintsNotInEngine
{
    if (_autoresizingConstraints === NULL)
        return;

    if ([_autoresizingConstraints indexOfObjectPassingTest:function(aConstraint)
    {
        return [aConstraint isInEngine];
    }] !== CPNotFound)
        return;

    [_autoresizingConstraints makeObjectsPerformSelector:@selector(_setContainer:) withObject:nil];
    _autoresizingConstraints = NULL;

    [self setNeedsUpdateConstraints:YES];
}

/*
    YES when a constraint held by the view has a change not applied to the engine yet (addition, removal,
    constant or priority).
*/
- (BOOL)_hasPendingConstraintChanges
{
    return [_constraintsArray indexOfObjectPassingTest:function(aConstraint)
    {
        return ([aConstraint constraintFlags] & 0x780) !== 0;
    }] !== CPNotFound;
}

- (BOOL)_updateAutoresizingConstraints
{
    if (_translatesAutoresizingMaskIntoConstraints === YES && _autoresizingConstraints === NULL)
    {
        _autoresizingConstraints = [self _constraintsEquivalentToAutoresizingMask];
        [[self _layoutEngine] addConstraints:_autoresizingConstraints];
        [self _setNeedsConstraintBasedLayout];

        return YES;
    }
    else if (_translatesAutoresizingMaskIntoConstraints === NO && _autoresizingConstraints !== NULL)
    {
        [[self _layoutEngine] removeConstraints:_autoresizingConstraints];
        [_autoresizingConstraints makeObjectsPerformSelector:@selector(_setContainer:) withObject:nil];
        _autoresizingConstraints = NULL;

        return YES;
    }

    return NO;
}

- (CPContentSizeLayoutConstraint)_contentSizeConstraintsInOrientation:(CPLayoutConstraintOrientation)anOrientation
{
    let idx = (anOrientation == CPLayoutConstraintOrientationHorizontal) ? 0 : 1;
    let constraint = _contentSizeConstraints[idx];

    if (constraint === NULL)
    {
        let constant = GetInstrinsicMetricInOrientation([self intrinsicContentSize], anOrientation);
        let huggingPriority = [self contentHuggingPriorityForOrientation:anOrientation];
        let compressionResistancePriority = [self contentCompressionResistancePriorityForOrientation:anOrientation];

        constraint = [[CPContentSizeLayoutConstraint alloc] initWithLayoutItem:self value:constant huggingPriority:huggingPriority compressionResistancePriority:compressionResistancePriority orientation:anOrientation];
        _contentSizeConstraints[idx] = constraint;
    }

    return constraint;
}

- (CPArray)_constraintsEquivalentToAutoresizingMask
{
    var superitem = [self _superitem],
        bounds = [superitem bounds],
        frame = [self frame],
        mask = [self autoresizingMask];

    return [CPAutoresizingMaskLayoutConstraint constraintsWithAutoresizingMask:mask subitem:self frame:frame superitem:superitem bounds:bounds];
}

/*!
    @warning Not Implemented
*/
- (BOOL)hasAmbiguousLayout
{
    return NO;
}

/*!
Updates the layout of the receiving view and its subviews based on the current views and constraints.

- (void)layoutSubtreeIfNeeded

@discussion Before displaying a view that uses constraints-based layout the system invokes this method to ensure that the layout of the view and its subviews is up to date. This method updates the layout if needed, first invoking updateConstraintsForSubtreeIfNeeded to ensure that all constraints are up to date. This method is called automatically by the system, but may be invoked manually if you need to examine the most up to date layout.

@note Subclasses should not override this method.
*/

// Does nothing for a view without window (no engine).
- (void)layoutSubtreeIfNeeded
{
    if (_layoutLock || _window == nil || ![self _needsUpdateConstraintsInSubtree])
    {
        return;
    }
    ENGINE_DEBUG([self _autolayoutId] + " layoutSubtreeIfNeeded START");
    _layoutLock = YES;

    let passes = 0,
        needsAnotherPass = NO;

    do
    {
        [_CPDisplayServer lock];
        let didUpdateSomeConstraintsInSubtree = [self updateConstraintsForSubtreeIfNeeded];
        [_CPDisplayServer unlock];

        // Variable callbacks may invalidate constraints while solving (e.g. the window view intrinsic size
        // following the window frame).
        if (didUpdateSomeConstraintsInSubtree)
        {
            [[self _layoutEngine] updateVariables];
            [self _updateGeometryFromLayoutEngine];
        }

        // Another pass for the views invalidated during this pass (including those requesting an extra pass) or while solving.
        needsAnotherPass = [self _needsUpdateConstraintsInSubtree];
    }
    while (needsAnotherPass && ++passes < CPViewMaxUpdateConstraintsPasses);

    if (needsAnotherPass)
        CPLog.warn([self _autolayoutId] + " constraints still need update after " + CPViewMaxUpdateConstraintsPasses + " update constraints passes");

    _layoutLock = NO;
    ENGINE_DEBUG([self _autolayoutId] + " layoutSubtreeIfNeeded END");
}

- (void)layoutSubtreeAtWindowLevelIfNeeded
{
    [[self window] layoutIfNeeded];
}

/*
- (BOOL)_updateConstraintsAtWindowLevelIfNeeded
{
    if (_window)
        return [_window updateConstraintsIfNeeded];
    else
        return [self updateConstraintsForSubtreeIfNeeded];
}
*/

- (void)_updateGeometryDirtyMask:(int)aMask
{
    [_superview setNeedsLayout];
    _geometryDirtyMask |= aMask;
}

/*
    Sets the frames computed by the layout engine of the subviews whose variables changed (called by -layout).
*/
- (void)_updateGeometryOfSubviewsIfNeeded
{
    // Without engine (no window), nothing to apply: an explicit frame change of a subview marks it too.
    if ([self _layoutEngineIfExists] == nil)
        return;

    for (var i = 0, count = _subviews.length; i < count; i++)
    {
        var subview = _subviews[i];

        if (subview._geometryDirtyMask !== 0)
            [subview _updateGeometryIfNeeded];
    }
}

/*
    Applies the values of the variables changed by -updateVariables. The window view, which has no superview,
    sets its frame (and the frame of its window); the superviews of the other changed views lay them out now (see
    -_updateGeometryOfSubviewsIfNeeded), so that the frames are up to date when -layoutSubtreeIfNeeded returns.
*/
- (void)_updateGeometryFromLayoutEngine
{
    var saveInhibitUpdateTrackingAreas = _window._inhibitUpdateTrackingAreas;

    [_window _setInhibitUpdateTrackingAreas:YES];

    var windowView = [_window _windowView];

    [windowView _updateGeometryIfNeeded];
    [windowView _layoutSubtreeTopDownIfNeeded]; // lays out only the views of the window

    [_window _setInhibitUpdateTrackingAreas:saveInhibitUpdateTrackingAreas];

    if (!saveInhibitUpdateTrackingAreas)
        [self _updateTrackingAreasWithRecursion:YES];
}

/*
    Lays out the views of the subtree needing layout, top-down.
*/
- (void)_layoutSubtreeTopDownIfNeeded
{
    if (_needsLayout)
        [self layout];

    if (!_subtreeNeedsLayout)
        return;

    _subtreeNeedsLayout = NO;

    for (var i = 0, count = _subviews.length; i < count; i++)
        [_subviews[i] _layoutSubtreeTopDownIfNeeded];
}

- (void)_updateGeometryIfNeeded
{
    if (_geometryDirtyMask !== 0)
    {
        [self _updateGeometry];
        _geometryDirtyMask = 0;
    }
}

- (void)_resetLayoutVariables
{
    _minXVariable = NULL;
    _minYVariable = NULL;
    _widthVariable = NULL;
    _heightVariable = NULL;
}

// Variable uniqueness is done in the layout engine.
- (Variable)_variableMinX
{
    if (_minXVariable === NULL)
    {
        _minXVariable = [[self leftAnchor] variableInEngine:[self _layoutEngine]];
    }

    return _minXVariable;
}

- (Variable)_variableMinY
{
    if (_minYVariable === NULL)
    {
        _minYVariable = [[self topAnchor] variableInEngine:[self _layoutEngine]];
    }

    return _minYVariable;
}

- (Variable)_variableWidth
{
    if (_widthVariable === NULL)
    {
        _widthVariable = [[self widthAnchor] variableInEngine:[self _layoutEngine]];
    }

    return _widthVariable;
}

- (Variable)_variableHeight
{
    if (_heightVariable === NULL)
    {
        _heightVariable = [[self heightAnchor] variableInEngine:[self _layoutEngine]];
    }

    return _heightVariable;
}

- (CGRect)engine_frame
{
    const engine = [self _layoutEngine];
    const x = [engine valueOfVariable:[self _variableMinX]];
    const y = [engine valueOfVariable:[self _variableMinY]];
    const w = [engine valueOfVariable:[self _variableWidth]];
    const h = [engine valueOfVariable:[self _variableHeight]];

    return CGRectMake(x, y, w, h);
}

- (void)_updateGeometry
{
    ENGINE_DEBUG([self _autolayoutId] + " _updateGeometry");
    _engineIsUpdatingGeometry = YES;
    let engine = [self _layoutEngine];

    if (_geometryDirtyMask & 2) // CPLayoutAnchorTypeAxis
    {
        [self setFrameOrigin:CGPointMake([self _variableMinX].value(), [self _variableMinY].value())];
    }

    if (_geometryDirtyMask & 4) // CPLayoutAnchorTypeDimension
    {
        [self setFrameSize:CGSizeMake([self _variableWidth].value(), [self _variableHeight].value())];
    }

    _engineIsUpdatingGeometry = NO;
}
/*
- (void)_updateSubtreeGeometryIfNeeded
{
    [_subviews enumerateObjectsUsingBlock:function(view, idx, stop)
    {
        [view _updateSubtreeGeometryIfNeeded];
    }];

    [self _updateGeometryIfNeeded];
}
*/
// CPLayoutAnchor Support
- (id)leftAnchor
{
    if (!_leftAnchor)
    {
        _leftAnchor = [CPLayoutXAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeLeft];
#if (DEBUG)
        [_leftAnchor _setName:@"heading"];
#endif
    }

    return _leftAnchor;
}

- (id)leadingAnchor
{
    return [self leftAnchor];
}

- (id)rightAnchor
{
    if (!_rightAnchor)
    {
        _rightAnchor = [CPCompositeLayoutXAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeRight];
#if (DEBUG)
        [_rightAnchor _setName:@"trailing"];
#endif
    }

    return _rightAnchor;
}

- (id)trailingAnchor
{
    return [self rightAnchor];
}

- (id)topAnchor
{
    if (!_topAnchor)
    {
        _topAnchor = [CPLayoutYAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeTop];
#if (DEBUG)
        [_topAnchor _setName:@"top"];
#endif
    }

    return _topAnchor;
}

- (id)bottomAnchor
{
    if (!_bottomAnchor)
    {
        _bottomAnchor = [CPCompositeLayoutYAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeBottom];
#if (DEBUG)
        [_bottomAnchor _setName:@"bottom"];
#endif
    }

    return _bottomAnchor;
}

- (id)firstBaselineAnchor
{
    if (!_firstBaselineAnchor)
    {
        _firstBaselineAnchor = [CPCompositeLayoutYAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeFirstBaseline];
#if (DEBUG)
        [_firstBaselineAnchor _setName:@"firstBaseline"];
#endif
    }

    return _firstBaselineAnchor;
}

- (id)lastBaselineAnchor
{
    if (!_lastBaselineAnchor)
    {
        _lastBaselineAnchor = [CPCompositeLayoutYAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeLastBaseline];
#if (DEBUG)
        [_lastBaselineAnchor _setName:@"baseline"];
#endif
    }

    return _lastBaselineAnchor;
}

- (id)baselineAnchor
{
    return [self lastBaselineAnchor];
}

- (id)widthAnchor
{
    if (!_widthAnchor)
    {
        _widthAnchor = [CPLayoutDimension anchorWithItem:self attribute:CPLayoutAttributeWidth];
#if (DEBUG)
        [_widthAnchor _setName:@"width"];
#endif
    }

    return _widthAnchor;
}

- (id)heightAnchor
{
    if (!_heightAnchor)
    {
        _heightAnchor = [CPLayoutDimension anchorWithItem:self attribute:CPLayoutAttributeHeight];
#if (DEBUG)
        [_heightAnchor _setName:@"height"];
#endif
    }

    return _heightAnchor;
}

- (id)centerXAnchor
{
    if (!_centerXAnchor)
    {
        _centerXAnchor = [CPCompositeLayoutXAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeCenterX];
#if (DEBUG)
        [_centerXAnchor _setName:@"centerX"];
#endif
    }

    return _centerXAnchor;
}

- (id)centerYAnchor
{
    if (!_centerYAnchor)
    {
        _centerYAnchor = [CPCompositeLayoutYAxisAnchor anchorWithItem:self attribute:CPLayoutAttributeCenterY];
#if (DEBUG)
        [_centerYAnchor _setName:@"centerY"];
#endif
    }

    return _centerYAnchor;
}

@end

@implementation CPLayoutConstraint (CPView)

- (void)_replaceCustomViewsIfNeeded
{
    [_firstAnchor _replaceCustomViewsIfNeeded];
    [_secondAnchor _replaceCustomViewsIfNeeded];

    if ([_container isKindOfClass:[_CPCibCustomView class]])
        _container = [_container replacementView];
}

@end

@implementation CPLayoutConstraint (DiffConstraintsAdditions)

_CPLayoutConstraintMatchNoMatch = 0; // No match
_CPLayoutConstraintMatchIdentical = 1 << 0; // identical object with same address
_CPLayoutConstraintMatchEqual = 1 << 1; // Equal ignoring identifier
_CPLayoutConstraintMatchUpdateAllowed = 1 << 2; // Equal except different priority and/or constant, priority not switching to/from required and same non null identifier

- (CPInteger)_matching:(CPLayoutConstraint)aConstraint
{
    let result = _CPLayoutConstraintMatchNoMatch;

    if (aConstraint === NULL || [aConstraint class] !== [self class])
    {
        return _CPLayoutConstraintMatchNoMatch;
    }

    if (self === aConstraint)
    {
        result |= _CPLayoutConstraintMatchIdentical;
    }

    const equal_immutable_props = [[aConstraint firstAnchor] isEqual:_firstAnchor] && ([aConstraint secondAnchor] === _secondAnchor || [[aConstraint secondAnchor] isEqual:_secondAnchor]) && [aConstraint relation] === _relation && [aConstraint multiplier] === _coefficient;

    if (equal_immutable_props)
    {
        if ([aConstraint priority] === _priority && [aConstraint constant] === _constant)
        {
            result |= _CPLayoutConstraintMatchEqual;
        }
        else if (_identifier !== NULL && [aConstraint identifier] === _identifier)
        {
            if ([aConstraint priority] === _priority || (_priority !== CPLayoutPriorityRequired && [aConstraint priority] !== CPLayoutPriorityRequired))
            {
                result |= _CPLayoutConstraintMatchUpdateAllowed;
            }
        }
    }

    return result;
}

+ (void)diffOld:(CPArray)oldConstraints withNew:(CPArray)newConstraints toAdd:(CPMutableIndexSet)newIndexesAdd toRemove:(CPMutableIndexSet)oldIndexesRemove matches:(CPArray)oldNewIndexesMatches unchangedCount:(Function)refCount
{
    if (oldConstraints === NULL && newConstraints === NULL)
    {
        if (refCount !== NULL) refCount(0);
        return;
    }

    const oldCount = [oldConstraints count];
    const newCount = [newConstraints count];

    if (oldConstraints === NULL)
    {
        [newIndexesAdd addIndexesInRange:CPMakeRange(0, newCount)];
        if (refCount !== NULL) refCount(0);
        return;
    }
    else if (newConstraints === NULL)
    {
        [oldIndexesRemove addIndexesInRange:CPMakeRange(0, oldCount)];
        if (refCount !== NULL) refCount(0);
        return;
    }

    const newIndexesUnchanged = [CPMutableIndexSet indexSet];
    const newIndexesMatches = [CPMutableIndexSet indexSet];

    [oldConstraints enumerateObjectsUsingBlock: function (old_constraint, old_idx, stopOld) {
        let found = NO;

        [newConstraints enumerateObjectsUsingBlock:function(new_constraint, new_idx, stopNew) {
            // A new constraint can only be paired with one old constraint.
            if ([newIndexesUnchanged containsIndex:new_idx] || [newIndexesMatches containsIndex:new_idx])
            {
                return;
            }

            let match = [old_constraint _matching:new_constraint];

            if ((match & _CPLayoutConstraintMatchEqual) !== 0) // new constraint identical or not to old one, all properties equal but ignoring identifier.
            {
              [newIndexesUnchanged addIndex:new_idx];
              found = YES;
              stopNew(YES);
            }
            else if ((match & _CPLayoutConstraintMatchUpdateAllowed) !== 0) // new constraint identical or not to old one, can be updated via setPriority: setConstant:
            {
                [oldNewIndexesMatches addObject:@[old_idx, new_idx]];
                [newIndexesMatches addIndex:new_idx];
                found = YES;
                stopNew(YES);
            }
          }];

          if (found === NO)
          {
              [oldIndexesRemove addIndex:old_idx];
          }
    }];

    const tempIndex = [CPMutableIndexSet indexSetWithIndexesInRange:CPMakeRange(0, newCount)];
    [tempIndex removeIndexes:newIndexesUnchanged];
    [tempIndex removeIndexes:newIndexesMatches];
    [newIndexesAdd addIndexes:tempIndex];

    if (refCount !== NULL) refCount([newIndexesUnchanged count]);
}

@end

@implementation CPView (CPLayoutItemProtocol)

- (BOOL)_hasEngineDelegate
{
    return (_viewClassFlags & CPViewHasEngineDelegate) !== 0;
}

- (void)valueOfAnchor:(CPLayoutAnchor)anAnchor didChangeInEngine:(CPLayoutConstraintEngine)anEngine
{
    ENGINE_DEBUG([self _autolayoutId] + ' updated kiwi variable ' + [anAnchor name] + ' to ' + [anAnchor valueInEngine:anEngine], 'red');
    ENGINE_DEBUG('_subtreeClassFlags= ' + _CPViewFlagsToString((_viewClassFlags >> CPViewSubtreeFlagsShift) & CPViewSubtreePropagatedFlags));

    [self _updateGeometryDirtyMask:[anAnchor _anchorType]];
}

- (void)engine:(CPLayoutConstraintEngine)anEngine constraintDidChangeInContainer:(id)aContainer
{

}

- (CPLayoutAnchor)layoutAnchorForAttribute:(CPLayoutAttribute)anAttribute
{
    return _CPLayoutItemAnchorForAttribute(self, anAttribute);
}

- (id)_ancestorSharedWithItem:(id)anItem
{
    return _CPLayoutItemSharedAncestor(self, anItem);
}

- (id)_superitem
{
    return [self superview];
}

- (CPArray)declaredLayoutConstraints
{
    return @[];
}

@end

@implementation CPView (AutolayoutDebug)

- (CPString)_constraintsDebugDescription
{
    let result = [[self constraints] arrayByApplyingBlock:function(cst, idx) {
        return [cst _debugDescription];
    }];

    if ([result count] === 0)
    {
        return "[NO CONSTRAINTS]";
    }

    return [result componentsJoinedByString:"\n"];
}

@end

@implementation CPArray (CPView)

- (CPArray)filteredArrayUsingBlock:(Function)aFunction
{
    var result = @[];

    [self enumerateObjectsUsingBlock:function(obj, idx, stop)
    {
        if (aFunction(obj, idx) == YES)
        {
            [result addObject:obj];
        }
    }];

    return result;
}

@end

/*
    Marks aView and its ancestors as having a subtree needing layout, up to the first ancestor already marked
    _layoutSubtreeTopDownIfNeeded will later walk down this path and layout the views if needed.
*/
var _CPViewMarkSubtreeNeedsLayout = function(aView)
{
    for (var view = aView; view && !view._subtreeNeedsLayout; view = view._superview)
        view._subtreeNeedsLayout = YES;
};

var _CPViewFullScreenModeStateMake = function(aView)
{
    var superview = aView._superview;

    return { autoresizingMask:aView._autoresizingMask, frame:CGRectMakeCopy(aView._frame), index:(superview ? [superview._subviews indexOfObjectIdenticalTo:aView] : 0), superview:superview };
};

var _CPViewGetTransform = function(/*CPView*/ fromView, /*CPView */ toView)
{
    var transform = CGAffineTransformMakeIdentity(),
        sameWindow = YES,
        fromWindow = nil,
        toWindow = nil;

    if (fromView)
    {
        var view = fromView;

        // FIXME: This doesn't handle the case when the outside views are equal.
        // If we have a fromView, "climb up" the view tree until
        // we hit the root node or we hit the toLayer.
        while (view && view != toView)
        {
            var frame = view._frame;

            if (view._isScaled)
            {
                var affineZoom = CGAffineTransformMakeScale(view._scaleSize.width, view._scaleSize.height);
                CGAffineTransformConcatTo(transform, affineZoom, transform);
            }

            transform.tx += CGRectGetMinX(frame);
            transform.ty += CGRectGetMinY(frame);

            if (view._boundsTransform)
            {
                var inverseBoundsTransform = CGAffineTransformMakeCopy(view._boundsTransform);

                if (view._isScaled)
                {
                    var affineZoom = CGAffineTransformMakeScale(view._scaleSize.width, view._scaleSize.height);
                    CGAffineTransformConcatTo(inverseBoundsTransform, affineZoom, inverseBoundsTransform);
                }

                CGAffineTransformConcatTo(transform, inverseBoundsTransform, transform);
            }

            view = view._superview;
        }

        // If we hit toView, then we're done.
        if (view === toView)
        {
            return transform;
        }
        else if (fromView && toView)
        {
            fromWindow = [fromView window];
            toWindow = [toView window];

            if (fromWindow && toWindow && fromWindow !== toWindow)
                sameWindow = NO;
        }
    }

    // FIXME: For now we can do things this way, but eventually we need to do them the "hard" way.
    var view = toView,
        transform2 = CGAffineTransformMakeIdentity();

    while (view && view != fromView)
    {
        var frame = CGRectMakeCopy(view._frame);

        // FIXME : For now we don't care about rotate transform and so on
        if (view._isScaled)
        {
            transform2.a *= 1 / view._scaleSize.width;
            transform2.d *= 1 / view._scaleSize.height;
        }

        transform2.tx += CGRectGetMinX(frame) * transform2.a;
        transform2.ty += CGRectGetMinY(frame) * transform2.d;

        if (view._boundsTransform)
        {
            var inverseBoundsTransform = CGAffineTransformMakeIdentity();
            inverseBoundsTransform.tx -= view._inverseBoundsTransform.tx * transform2.a;
            inverseBoundsTransform.ty -= view._inverseBoundsTransform.ty * transform2.d;

            CGAffineTransformConcatTo(transform2, inverseBoundsTransform, transform2);
        }

        view = view._superview;
    }

    transform2.tx = -transform2.tx;
    transform2.ty = -transform2.ty;

    if (view === fromView)
    {
        // toView is inside of fromView
        return transform2;
    }

    CGAffineTransformConcatTo(transform, transform2, transform);

    return transform;



/*    var views = [],
        view = toView;

    while (view)
    {
        views.push(view);
        view = view._superview;
    }

    var index = views.length;

    while (index--)
    {
        var frame = views[index]._frame;

        transform.tx -= CGRectGetMinX(frame);
        transform.ty -= CGRectGetMinY(frame);
    }*/

    return transform;
};

@implementation CPView (ThemingAdditions)

- (void)_setThemeStateRecursively:(ThemeState)aState
{
    [_subviews makeObjectsPerformSelector:@selector(_setThemeStateRecursively:) withObject:aState];

    [_subviews enumerateObjectsUsingBlock:function(view, idx, stop)
    {
        [view setThemeState:aState];
    }];
}

- (void)_unsetThemeStateRecursively:(ThemeState)aState
{
    [_subviews makeObjectsPerformSelector:@selector(_unsetThemeStateRecursively:) withObject:aState];

    [_subviews enumerateObjectsUsingBlock:function(view, idx, stop)
    {
        [view unsetThemeState:aState];
    }];
}

@end

var _FrameDidExplicitChangeInConstraintBasedLayout = function(view, autoResizingConstraints, updateOrigin, updateSize)
{
    var mask = (updateOrigin * 2) | (updateSize * 4);
    if (![view translatesAutoresizingMaskIntoConstraints])
        [view _updateGeometryDirtyMask:mask];

    if (autoResizingConstraints !== NULL)
    {
        var engine = [view _layoutEngineIfExists];

        if (engine)
        {
            var inEngine = [autoResizingConstraints filteredArrayUsingBlock:function(aConstraint)
            {
                return [aConstraint isInEngine:engine];
            }];

            if ([inEngine count])
                [engine removeConstraints:inEngine];
        }

        [autoResizingConstraints makeObjectsPerformSelector:@selector(_setContainer:) withObject:nil];
        // this will regenerate the autoresizing constraints with the new frame in -updateConstraints
        [view _setAutoresizingConstraints:NULL];
    }

    [view setNeedsUpdateConstraints:YES];
};

function _CPLayoutItemAnchorForAttribute(anItem, anAttribute)
{
    switch (anAttribute)
    {
        case CPLayoutAttributeLeading       :
        case CPLayoutAttributeLeft          : return [anItem leadingAnchor];
        break;
        case CPLayoutAttributeTrailing      :
        case CPLayoutAttributeRight         : return [anItem trailingAnchor];
        break;
        case CPLayoutAttributeTop           : return [anItem topAnchor];
        break;
        case CPLayoutAttributeBottom        : return [anItem bottomAnchor];
        break;
        case CPLayoutAttributeLastBaseline  : return [anItem lastBaselineAnchor];
        break;
        case CPLayoutAttributeBaseline      :
        case CPLayoutAttributeFirstBaseline : return [anItem firstBaselineAnchor];
        break;
        case CPLayoutAttributeWidth         : return [anItem widthAnchor];
        break;
        case CPLayoutAttributeHeight        : return [anItem heightAnchor];
        break;
        case CPLayoutAttributeCenterX       : return [anItem centerXAnchor];
        break;
        case CPLayoutAttributeCenterY       : return [anItem centerYAnchor];
        break;
        default                             : [CPException raise:CPInvalidArgumentException format:@"Unknown attribute %@", anAttribute];
        break;
    }
}

function _CPLayoutItemSharedAncestor(anItem, otherItem)
{
    if (anItem == otherItem)                  // Are they the same view?
        return anItem;

    if (_CPLayoutItemIsDescendantOf(anItem, otherItem))    // Is self a descendant of view?
        return otherItem;

    if (_CPLayoutItemIsDescendantOf(otherItem, anItem))    // Is view a descendant of self?
        return anItem;

    // If neither are descendants of each other and either does not have a
    // superview then they cannot have a common ancestor

    if (![anItem _superitem] || ![otherItem _superitem])
        return nil;

    // Find the common ancestor of superviews
    return _CPLayoutItemSharedAncestor([anItem _superitem], [otherItem _superitem]);
};

function _CPLayoutItemIsDescendantOf(anItem, otherItem)
{
    var item = anItem;

    do
    {
        if (item == otherItem)
            return YES;
    } while(item = [item _superitem])

    return NO;
};

let SetContentSizePriorityInOrientation = function(priorities, value, orientation)
{
    switch (orientation)
    {
        case CPLayoutConstraintOrientationHorizontal : priorities.width = value;
        break;
        case CPLayoutConstraintOrientationVertical : priorities.height = value;
        break;
    }
};

let GetInstrinsicMetricInOrientation = function (intrinsicContentSize, orientation) {
    switch (orientation)
    {
        case CPLayoutConstraintOrientationHorizontal : return intrinsicContentSize.width;
        break;
        case CPLayoutConstraintOrientationVertical : return intrinsicContentSize.height;
        break;
    }
}

let SetIntrinsicContentSizeInOrientation = function(intrinsicContentSize, value, orientation) {
    switch (orientation)
    {
        case CPLayoutConstraintOrientationHorizontal : intrinsicContentSize.width = value;
        break;
        case CPLayoutConstraintOrientationVertical : intrinsicContentSize.height = value;
        break;
    }
};

var _CPLayoutConstraintNeedArchivingBlock = function(cst, idx)
{
    return [cst shouldBeArchived];
};

function _CPViewFlagsToString(flags)
{
    if (flags === 0) return "none";

    let result = "";
    if (flags & CPViewHasCustomDrawRect) result += "drawRect ";
    if (flags & CPViewHasCustomLayoutSubviews) result += "layoutSubviews ";
    if (flags & CPViewHasCustomViewWillLayout) result += "viewWillLayout ";
    if (flags & CPViewHasDeclaredConstraints) result += "declaredConstraints ";
    if (flags & CPViewRefusesConstraintBasedLayout) result += "forced autosize ";
    if (flags & CPViewHasEngineDelegate) result += "engineDelegate "; // Added

    return result;
};

#if DEBUG
// Used by Autolayout debug macros, see AppKit/Autolayout/macros.h
function AutolayoutColor(caller) {
    if (caller === undefined)
        return "white";
    else if ([caller isKindOfClass:[CPWindow class]])
        return "green";
    else if ([caller isKindOfClass:[CPView class]])
        return "yellow";
    else if ([caller isKindOfClass:[CPLayoutConstraint class]])
        return "blue";
    else if ([caller isKindOfClass:[CPLayoutConstraintEngine class]])
        return "cyan";
    else if ([caller isKindOfClass:[CPLayoutAnchor class]])
        return "gray";
    else return "white";
}

#endif
