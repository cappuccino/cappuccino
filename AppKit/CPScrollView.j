/*
 * CPScrollView.j
 * AppKit
 *
 * Created by Francisco Tolmasky.
 * Copyright 2008, 280 North, Inc.
 *
 * Modified to match Lion style by Antoine Mercadal 2011
 * <antoine.mercadal@archipelproject.org>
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

@import "CPBox.j"
@import "CPClipView.j"
@import "CPScroller.j"
@import "CPView.j"
@import "CPRulerView.j"
@import "CPCompatibility.j"

@class CPTableView
@class CPRulerView



@protocol CPScrollViewDelegate <CPObject>

@optional
- (void)scrollViewWillScroll:(CPScrollView)aScrollView;
- (void)scrollViewDidScroll:(CPScrollView)aScrollView;

@end


/*! @ignore */
var _isBrowserUsingOverlayScrollers = function()
{
    if (!CPDOMAvailable) return NO;

    /*
        Even if the system supports overlay (Lion) scrollers,
        the browser (e.g. FireFox *cough*) may not.

        To determine if the browser is using overlay scrollbars,
        we put a <p> element inside a shorter <div> and set its
        overflow to scroll. If the browser is using visible scrollers,
        the outer div's clientWidth will less than the offsetWidth, because
        clientWidth does not include scrollbars, whereas offsetWidth does.
        So if clientWidth === offsetWidth, the scrollers must be overlay.
        Even IE gets this right.
    */
    var outer = document.createElement('div'),
        inner = document.createElement('p');

    // position it absolute so it doesn't affect existing DOM elements
    outer.style.position = "absolute";
    outer.style.top = "0px";
    outer.style.left = "0px";
    outer.style.visibility = "hidden";
    outer.style.width = "200px";
    outer.style.height = "150px";
    outer.style.overflow = "scroll";

    inner.style.width = "100%";
    inner.style.height = "200px";
    outer.appendChild(inner);

    document.body.appendChild(outer);

    var usingOverlayScrollers = outer.clientWidth === outer.offsetWidth;

    document.body.removeChild(outer);

    return usingOverlayScrollers;
};

var TIMER_INTERVAL                              = 0.2,
    CPScrollViewDelegate_scrollViewWillScroll_  = 1 << 0,
    CPScrollViewDelegate_scrollViewDidScroll_   = 1 << 1,

    CPScrollViewFadeOutTime                     = 1.3;

var CPScrollViewWillStartLiveScrollNotification = @"CPScrollViewWillStartLiveScrollNotification",
    CPScrollViewDidLiveScrollNotification       = @"CPScrollViewDidLiveScrollNotification",
    CPScrollViewDidEndLiveScrollNotification    = @"CPScrollViewDidEndLiveScrollNotification";

var CPScrollerStyleGlobal                       = CPScrollerStyleOverlay,
    CPScrollerStyleGlobalChangeNotification     = @"CPScrollerStyleGlobalChangeNotification";

var CPScrollViewBorderSuffixes = @[@"no-border", @"line-border", @"bezel-border", @"groove-border"];

/*
    While a theme is compiled, the theme attributes cannot give the inset: the theme
    that holds them is the one being made.
*/
function _CPScrollViewIsCompilingATheme()
{
    return [[[CPBundle mainBundle] objectForInfoDictionaryKey:@"CPApplicationDelegateClass"] isEqualToString:@"BKShowcaseController"];
}

function _CPScrollViewHasBorderType(borderType)
{
    return borderType >= 0 && borderType < CPScrollViewBorderSuffixes.length;
}

function _CPScrollViewInsetBoundsByContentInset(bounds, borderType, contentInset)
{
    switch (borderType)
    {
        case CPNoBorder:
        case CPLineBorder:
        case CPBezelBorder:
            return CGRectInsetByInset(bounds, contentInset);

        case CPGrooveBorder:
            // FIXME: Do something better with this
            bounds = CGRectInsetByInset(bounds, contentInset);
            ++bounds.origin.y;
            --bounds.size.height;
            return bounds;

        default:
            return bounds;
    }
}

// _CPScrollViews will hold all created CPScrollView's in order to propagate changes
// of scroller global style
var _CPScrollViews;

/*
    The default smallest and largest magnifications. These are not arbitrary: they are the
    defaults that Apple documents for NSScrollView's minMagnification and maxMagnification, so a
    scroll view behaves as in Cocoa unless its limits are set. They apply to a scroll view made in
    code, and to one decoded from an archive that has no valid limits.
*/
var CPScrollViewDefaultMinMagnification         = 0.25,
    CPScrollViewDefaultMaxMagnification         = 4.0;

/*!
    @ingroup appkit
    @class CPScrollView

    Used to display views that are too large for the viewing area. the CPScrollView
    places scroll bars on the side of the view to allow the user to scroll and see the entire
    contents of the view.
*/
@implementation CPScrollView : CPView
{
    CPClipView                  _contentView;
    CPClipView                  _headerClipView;
    CPView                      _cornerView;
    CPView                      _bottomCornerView;

    id <CPScrollViewDelegate>   _delegate;
    CPTimer                     _scrollTimer;

    BOOL                        _hasVerticalScroller;
    BOOL                        _hasHorizontalScroller;
    BOOL                        _autohidesScrollers;

    CPScroller                  _verticalScroller;
    CPScroller                  _horizontalScroller;

    CPInteger                   _recursionCount;
    CPInteger                   _implementedDelegateMethods;

    float                       _verticalLineScroll;
    float                       _verticalPageScroll;
    float                       _horizontalLineScroll;
    float                       _horizontalPageScroll;

    CPBorderType                _borderType;

    CPTimer                     _timerScrollersHide;

    int                         _scrollerStyle;
    int                         _scrollerKnobStyle;

    // Ruler Support
    BOOL                        _hasVerticalRuler;
    BOOL                        _hasHorizontalRuler;
    BOOL                        _rulersVisible;

    CPRulerView                 _verticalRuler;
    CPRulerView                 _horizontalRuler;

    // Magnification Support
    BOOL                        _allowsMagnification;
    float                       _minMagnification;
    float                       _maxMagnification;
}


// MARK: -
// MARK: Class methods

+ (void)initialize
{
    if (self !== [CPScrollView class])
        return;

    var globalValue = [[CPBundle mainBundle] objectForInfoDictionaryKey:@"CPScrollersGlobalStyle"];

    if (globalValue == nil || globalValue === -1)
        CPScrollerStyleGlobal = _isBrowserUsingOverlayScrollers() ? CPScrollerStyleOverlay : CPScrollerStyleLegacy
    else
        CPScrollerStyleGlobal = globalValue;

    _CPScrollViews = @[];
}

+ (CPString)defaultThemeClass
{
    return @"scrollview"
}

+ (CPDictionary)themeAttributes
{
    return @{
            @"bottom-corner-color": [CPColor whiteColor],
            @"border-color": [CPColor blackColor],
            @"content-inset-no-border":     CGInsetMake(0, 0, 0, 0),
            @"content-inset-line-border":   CGInsetMake(1, 1, 1, 1),
            @"content-inset-bezel-border":  CGInsetMake(1, 1, 1, 1),
            @"content-inset-groove-border": CGInsetMake(2, 2, 2, 2),
            @"background-color-no-border":     [CPNull null],
            @"background-color-line-border":   [CPNull null],
            @"background-color-bezel-border":  [CPNull null],
            @"background-color-groove-border": [CPNull null]
        };
}

/*! Deprecated
 */
+ (CGSize)contentSizeForFrameSize:(CGSize)frameSize hasHorizontalScroller:(BOOL)hFlag hasVerticalScroller:(BOOL)vFlag borderType:(CPBorderType)borderType
{
    return [self contentSizeForFrameSize:frameSize
                 horizontalScrollerClass:hFlag ? [CPScroller class] : nil
                   verticalScrollerClass:vFlag ? [CPScroller class] : nil
                              borderType:borderType
                             controlSize:CPRegularControlSize
                           scrollerStyle:CPScrollerStyleGlobal];
}

+ (CGSize)contentSizeForFrameSize:(CGSize)frameSize
          horizontalScrollerClass:(Class)horizontalScrollerClass
            verticalScrollerClass:(Class)verticalScrollerClass
                       borderType:(CPBorderType)borderType
                      controlSize:(CPControlSize)controlSize
                    scrollerStyle:(CPScrollerStyle)scrollerStyle
{
    var bounds = [self _insetBounds:CGRectMake(0.0, 0.0, frameSize.width, frameSize.height) borderType:borderType];

    if (horizontalScrollerClass)
        bounds.size.height -= [horizontalScrollerClass scrollerWidthInStyle:scrollerStyle];

    if (verticalScrollerClass)
        bounds.size.width -= [verticalScrollerClass scrollerWidthInStyle:scrollerStyle];

    return bounds.size;
}

/*! Deprecated
 */
+ (CGSize)frameSizeForContentSize:(CGSize)contentSize hasHorizontalScroller:(BOOL)hFlag hasVerticalScroller:(BOOL)vFlag borderType:(CPBorderType)borderType
{
    return [self frameSizeForContentSize:contentSize
                 horizontalScrollerClass:hFlag ? [CPScroller class] : nil
                   verticalScrollerClass:vFlag ? [CPScroller class] : nil
                              borderType:borderType
                             controlSize:CPRegularControlSize
                           scrollerStyle:CPScrollerStyleGlobal];
}

+ (CGSize)frameSizeForContentSize:(CGSize)contentSize
          horizontalScrollerClass:(Class)horizontalScrollerClass
            verticalScrollerClass:(Class)verticalScrollerClass
                       borderType:(CPBorderType)borderType
                      controlSize:(CPControlSize)controlSize
                    scrollerStyle:(CPScrollerStyle)scrollerStyle
{
    var bounds = [self _insetBounds:CGRectMake(0.0, 0.0, contentSize.width, contentSize.height) borderType:borderType],
        widthInset = contentSize.width - bounds.size.width,
        heightInset = contentSize.height - bounds.size.height,
        frameSize = CGSizeMake(contentSize.width + widthInset, contentSize.height + heightInset);

    if (horizontalScrollerClass)
        frameSize.height += [horizontalScrollerClass scrollerWidthInStyle:scrollerStyle];

    if (verticalScrollerClass)
        frameSize.width += [verticalScrollerClass scrollerWidthInStyle:scrollerStyle];

    return frameSize;
}

/*
    The class method serves the class-level size conversions, which have no scroll view
    and so take the inset from the default theme. A scroll view takes its inset from its
    own theme, in -_insetBounds.
*/
+ (CGRect)_insetBounds:(CGRect)bounds borderType:(CPBorderType)borderType
{
    if (_CPScrollViewIsCompilingATheme() || !_CPScrollViewHasBorderType(borderType))
        return bounds;

    var attributeName = @"content-inset-" + CPScrollViewBorderSuffixes[borderType],
        contentInset = [[CPTheme defaultTheme] valueForAttributeWithName:attributeName forClass:CPScrollView];

    // As this is a class method, we don't have object attributes, so if the theme doesn't declare content insets, we don't automatically get default value.
    // Get it by hand.
    if (!contentInset)
        contentInset = [[self themeAttributes] objectForKey:attributeName];

    return _CPScrollViewInsetBoundsByContentInset(bounds, borderType, contentInset);
}

/*!
    Get the system wide scroller style.
*/
+ (CPScrollerStyle)globalScrollerStyle
{
    return CPScrollerStyleGlobal;
}

/*!
    Set the system wide scroller style.

    @param aStyle the scroller style to set all scroller views to use (CPScrollerStyleLegacy or CPScrollerStyleOverlay)
*/
+ (void)setGlobalScrollerStyle:(CPScrollerStyle)aStyle
{
    CPScrollerStyleGlobal = aStyle;

    // We propagate the new scroller global style to all existing CPScrollView's
    for (var i = 0, count = [_CPScrollViews count]; i < count; i++)
        [_CPScrollViews[i] setScrollerStyle:CPScrollerStyleGlobal];
}


// MARK: -
// MARK: Initialization

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        _verticalLineScroll = 10.0;
        _verticalPageScroll = 10.0;

        _horizontalLineScroll = 10.0;
        _horizontalPageScroll = 10.0;

        _borderType = CPNoBorder;

        _contentView = [[CPClipView alloc] initWithFrame:[self _insetBounds]];
        [self addSubview:_contentView];

        _headerClipView = [[CPClipView alloc] init];
        [self addSubview:_headerClipView];

        _bottomCornerView = [[CPView alloc] init];
        [self addSubview:_bottomCornerView];

        [self setHasVerticalScroller:YES];
        [self setHasHorizontalScroller:YES];
        _scrollerKnobStyle = CPScrollerKnobStyleDefault;
        [self setScrollerStyle:CPScrollerStyleGlobal];

        _hasVerticalRuler = NO;
        _hasHorizontalRuler = NO;
        _rulersVisible = NO;

        _allowsMagnification = NO;
        _minMagnification = CPScrollViewDefaultMinMagnification;
        _maxMagnification = CPScrollViewDefaultMaxMagnification;

        _delegate = nil;
        _scrollTimer = nil;
        _implementedDelegateMethods = 0;

        [_CPScrollViews addObject:self];
    }

    return self;
}


// MARK: -
// MARK: Getters / Setters

/*!
    The delegate of the scroll view
*/
- (id)delegate
{
    return _delegate;
}

/*!
    Sets the delegate of the scroll view.
    Possible delegate methods to implement are listed below.

Notifies the delegate when the scroll view is about to scroll.
@code
- (void)scrollViewWillScroll:(CPScrollView)aScrollView
@endcode

Notifies the delegate when the scroll view has finished scrolling.
@code
- (void)scrollViewDidScroll:(CPScrollView)aScrollView
@endcode

*/
- (void)setDelegate:(id <CPScrollViewDelegate>)aDelegate
{
    if (aDelegate === _delegate)
        return;

    _delegate = aDelegate;
    _implementedDelegateMethods = 0;

    if (_delegate == nil)
        return;

    if ([_delegate respondsToSelector:@selector(scrollViewWillScroll:)])
        _implementedDelegateMethods |= CPScrollViewDelegate_scrollViewWillScroll_;

    if ([_delegate respondsToSelector:@selector(scrollViewDidScroll:)])
        _implementedDelegateMethods |= CPScrollViewDelegate_scrollViewDidScroll_;
}

- (CPScrollerStyle)scrollerStyle
{
    return _scrollerStyle;
}

/*!
    Set the scroller style.

    - CPScrollerStyleLegacy: Standard scrollers like Windows or Mac OS X prior to 10.7
    - CPScrollerStyleOverlay: scrollers like those in Mac OS X 10.7+
*/
- (void)setScrollerStyle:(CPScrollerStyle)aStyle
{
    if (_scrollerStyle === aStyle)
        return;

    _scrollerStyle = aStyle;

    [self _updateScrollerStyle];
}

/*!
    Returns the style of the scroller knob, the bit which moves when scrolling, of the receiver.

    Valid values are:
    <pre>
        CPScrollerKnobStyleLight
        CPScrollerKnobStyleDark
        CPScrollerKnobStyleDefault
    </pre>
*/
- (int)scrollerKnobStyle
{
    return _scrollerKnobStyle;
}

/*!
    Sets the style of the scroller knob, the bit which moves when scrolling.

    Valid values are:
    <pre>
        CPScrollerKnobStyleLight
        CPScrollerKnobStyleDark
        CPScrollerKnobStyleDefault
    </pre>
*/
- (void)setScrollerKnobStyle:(int)newScrollerKnobStyle
{
     if (_scrollerKnobStyle === newScrollerKnobStyle)
        return;

    _scrollerKnobStyle = newScrollerKnobStyle;

   [self _updateScrollerStyle];
}

/*!
    Returns the content view that clips the document.
*/
- (CPClipView)contentView
{
    return _contentView;
}

/*!
    Sets the content view that clips the document.

    @param aContentView the content view
*/
- (void)setContentView:(CPClipView)aContentView
{
    if (_contentView === aContentView || !aContentView)
        return;

    var documentView = [aContentView documentView];

    if (documentView)
        [documentView removeFromSuperview];

    [_contentView removeFromSuperview];

    _contentView = aContentView;

    [_contentView setDocumentView:documentView];

    [self addSubview:_contentView];

    // This will size the content view appropriately, so no need to size it in this method.
    [self reflectScrolledClipView:_contentView];
}

/*!
    Returns the size of the scroll view's content view.
*/
- (CGSize)contentSize
{
    return [_contentView frame].size;
}

/*!
    Returns the view that is scrolled for the user.
*/
- (id)documentView
{
    return [_contentView documentView];
}

/*!
    Sets the view that is scrolled for the user.

    @param aView the view that will be scrolled
*/
- (void)setDocumentView:(CPView)aView
{
    [_contentView setDocumentView:aView];

    // FIXME: This should be observed.
    [self _updateCornerAndHeaderView];
    [self reflectScrolledClipView:_contentView];
}

/*!
    Returns the border type drawn around the view.
*/
- (CPBorderType)borderType
{
    return _borderType;
}

/*!
    Sets the type of border to be drawn around the view.

    Valid types are:
    <pre>
    CPNoBorder
    CPLineBorder
    CPBezelBorder
    CPGrooveBorder</pre>
*/
- (void)setBorderType:(CPBorderType)borderType
{
    if (_borderType == borderType)
        return;

    _borderType = borderType;

    [self reflectScrolledClipView:_contentView];

    /*
        2026-11-25: A CSS theme applies the border background in -layoutSubviews, so a change
        of border type must lay the scroll view out again. Only a redraw was requested, which
        a CSS theme does not use, so the old background stayed until some other layout.
    */
    [self refreshDisplay];
}


/*!
    Returns the scroll view's horizontal scroller.
*/
- (CPScroller)horizontalScroller
{
    return _horizontalScroller;
}

/*!
    Sets the scroll view's horizontal scroller.

    @param aScroller the horizontal scroller for the scroll view
*/
- (void)setHorizontalScroller:(CPScroller)aScroller
{
    if (_horizontalScroller === aScroller)
        return;

    [_horizontalScroller removeFromSuperview];
    [_horizontalScroller setTarget:nil];
    [_horizontalScroller setAction:nil];

    _horizontalScroller = aScroller;

    [_horizontalScroller setTarget:self];
    [_horizontalScroller setAction:@selector(_horizontalScrollerDidScroll:)];

    [self addSubview:_horizontalScroller];

    [self _updateScrollerStyle];
}

/*!
    Returns \c YES if the scroll view can have a horizontal scroller.
*/
- (BOOL)hasHorizontalScroller
{
    return _hasHorizontalScroller;
}

/*!
    Specifies whether the scroll view can have a horizontal scroller.

    @param hasHorizontalScroller \c YES lets the scroll view
    allocate a horizontal scroller if necessary.
*/
- (void)setHasHorizontalScroller:(BOOL)shouldHaveHorizontalScroller
{
    if (_hasHorizontalScroller === shouldHaveHorizontalScroller)
        return;

    _hasHorizontalScroller = shouldHaveHorizontalScroller;

    if (_hasHorizontalScroller && !_horizontalScroller)
    {
        var bounds = [self _insetBounds];

        [self setHorizontalScroller:[[CPScroller alloc] initWithFrame:CGRectMake(0.0, 0.0, MAX(CGRectGetWidth(bounds), [_horizontalScroller scrollerWidth] + 1), [_horizontalScroller scrollerWidth])]];
    }

    [self reflectScrolledClipView:_contentView];
}

/*!
    Returns the scroll view's vertical scroller.
*/
- (CPScroller)verticalScroller
{
    return _verticalScroller;
}

/*!
    Sets the scroll view's vertical scroller.

    @param aScroller the vertical scroller
*/
- (void)setVerticalScroller:(CPScroller)aScroller
{
    if (_verticalScroller === aScroller)
        return;

    [_verticalScroller removeFromSuperview];
    [_verticalScroller setTarget:nil];
    [_verticalScroller setAction:nil];

    _verticalScroller = aScroller;

    [_verticalScroller setTarget:self];
    [_verticalScroller setAction:@selector(_verticalScrollerDidScroll:)];

    [self addSubview:_verticalScroller];

    [self _updateScrollerStyle];
}

/*!
    Returns \c YES if the scroll view can have a vertical scroller.
*/
- (BOOL)hasVerticalScroller
{
    return _hasVerticalScroller;
}

/*!
    Specifies whether the scroll view can have a vertical scroller.
    It allocates it if necessary.

    @param hasVerticalScroller \c YES allows the scroll view to
    display a vertical scroller
*/
- (void)setHasVerticalScroller:(BOOL)shouldHaveVerticalScroller
{
    if (_hasVerticalScroller === shouldHaveVerticalScroller)
        return;

    _hasVerticalScroller = shouldHaveVerticalScroller;

    if (_hasVerticalScroller && !_verticalScroller)
    {
        var bounds = [self _insetBounds];

        [self setVerticalScroller:[[CPScroller alloc] initWithFrame:CGRectMake(0.0, 0.0, [_verticalScroller scrollerWidth], MAX(CGRectGetHeight(bounds), [_verticalScroller scrollerWidth] + 1))]];
    }

    [self reflectScrolledClipView:_contentView];
}

/*!
    Returns \c YES if the scroll view hides its scroll bars when not necessary.
*/
- (BOOL)autohidesScrollers
{
    return _autohidesScrollers;
}

/*!
    Sets whether the scroll view hides its scroll bars when not needed.

    @param autohidesScrollers \c YES causes the scroll bars
    to be hidden when not needed.
*/
- (void)setAutohidesScrollers:(BOOL)autohidesScrollers
{
    if (_autohidesScrollers == autohidesScrollers)
        return;

    _autohidesScrollers = autohidesScrollers;

    [self reflectScrolledClipView:_contentView];
}

- (CPView)bottomCornerView
{
    return _bottomCornerView;
}

- (void)setBottomCornerView:(CPView)aBottomCornerView
{
    if (_bottomCornerView === aBottomCornerView)
        return;

    [_bottomCornerView removeFromSuperview];

    [aBottomCornerView setFrame:[self _bottomCornerViewFrame]];
    [self addSubview:aBottomCornerView];

    _bottomCornerView = aBottomCornerView;

    [self _updateCornerAndHeaderView];
}

/*!
    Returns how much the document moves when scrolled.
*/
- (float)lineScroll
{
    return [self horizontalLineScroll];
}

/*!
    Sets how much the document moves when scrolled. Sets the vertical and horizontal scroll.

    @param aLineScroll the amount to move the document when scrolled
*/
- (void)setLineScroll:(float)aLineScroll
{
    [self setHorizontalLineScroll:aLineScroll];
    [self setVerticalLineScroll:aLineScroll];
}

/*!
    Returns how much the document moves horizontally when scrolled.
*/
- (float)horizontalLineScroll
{
    return _horizontalLineScroll;
}

/*!
    Sets how much the document moves when scrolled horizontally.

    @param aLineScroll the amount to move horizontally when scrolled.
*/
- (void)setHorizontalLineScroll:(float)aLineScroll
{
    _horizontalLineScroll = aLineScroll;
}

/*!
    Returns how much the document moves vertically when scrolled.
*/
- (float)verticalLineScroll
{
    return _verticalLineScroll;
}

/*!
    Sets how much the document moves when scrolled vertically.

    @param aLineScroll the new amount to move vertically when scrolled.
*/
- (void)setVerticalLineScroll:(float)aLineScroll
{
    _verticalLineScroll = aLineScroll;
}

/*!
    Returns the vertical and horizontal page scroll amount.
*/
- (float)pageScroll
{
    return [self horizontalPageScroll];
}

/*!
    Sets the horizontal and vertical page scroll amount.

    @param aPageScroll the new horizontal and vertical page scroll amount
*/
- (void)setPageScroll:(float)aPageScroll
{
    [self setHorizontalPageScroll:aPageScroll];
    [self setVerticalPageScroll:aPageScroll];
}

/*!
    Returns the horizontal page scroll amount.
*/
- (float)horizontalPageScroll
{
    return _horizontalPageScroll;
}

/*!
    Sets the horizontal page scroll amount.

    @param aPageScroll the new horizontal page scroll amount
*/
- (void)setHorizontalPageScroll:(float)aPageScroll
{
    _horizontalPageScroll = aPageScroll;
}

/*!
    Returns the vertical page scroll amount.
*/
- (float)verticalPageScroll
{
    return _verticalPageScroll;
}

/*!
    Sets the vertical page scroll amount.

    @param aPageScroll the new vertical page scroll amount
*/
- (void)setVerticalPageScroll:(float)aPageScroll
{
    _verticalPageScroll = aPageScroll;
}


// MARK: -
// MARK: Magnification

/*!
    Returns \c YES if the user may change the magnification. The default is \c NO. As in Cocoa,
    -setMagnification: and -setMagnification:centeredAtPoint: change it in code either way.
*/
- (BOOL)allowsMagnification
{
    return _allowsMagnification;
}

/*!
    Sets whether the user may change the magnification.
*/
- (void)setAllowsMagnification:(BOOL)shouldAllowMagnification
{
    _allowsMagnification = !!shouldAllowMagnification;
}

/*!
    Returns the smallest magnification. The default is 0.25, as in Cocoa.
*/
- (float)minMagnification
{
    return _minMagnification;
}

/*!
    Sets the smallest magnification.
*/
- (void)setMinMagnification:(float)aMagnification
{
    _minMagnification = aMagnification;
}

/*!
    Returns the largest magnification. The default is 4.0, as in Cocoa.
*/
- (float)maxMagnification
{
    return _maxMagnification;
}

/*!
    Sets the largest magnification.
*/
- (void)setMaxMagnification:(float)aMagnification
{
    _maxMagnification = aMagnification;
}

/*!
    Returns the magnification of the document view: 1.0 at actual size, 2.0 at twice the size.
*/
- (float)magnification
{
    var boundsWidth = CGRectGetWidth([_contentView bounds]);

    return boundsWidth ? CGRectGetWidth([_contentView frame]) / boundsWidth : 1.0;
}

/*!
    Sets the magnification, keeping the centre of the visible part of the document in place.
    @param aMagnification the magnification, limited to the minimum and maximum magnification
*/
- (void)setMagnification:(float)aMagnification
{
    var visibleRect = [_contentView bounds];

    [self setMagnification:aMagnification centeredAtPoint:CGPointMake(CGRectGetMidX(visibleRect), CGRectGetMidY(visibleRect))];
}

/*!
    Sets the magnification, and scrolls so that aPoint is at the centre of the visible area. As
    in Cocoa, the clip view's bounds are scaled: at a magnification of 2.0 its bounds are half its
    frame, so the document view is drawn at twice its size. A document view that resizes its width
    with the clip view, as a text view that wraps to the window does, takes the new bounds width.
    @param aMagnification the magnification, limited to the minimum and maximum magnification
    @param aPoint the point in the clip view's bounds, which are the document view's coordinates,
    to show at the centre
*/
- (void)setMagnification:(float)aMagnification centeredAtPoint:(CGPoint)aPoint
{
    var magnification = MIN(MAX(aMagnification, _minMagnification), _maxMagnification),
        frameSize = [_contentView frameSize];

    /*
        If the limits are not numbers, the clamp above gives NaN. The clip view's bounds would
        then become NaN, which the browser ignores, and -magnification would still report 1.0,
        so the zoom would silently do nothing. This happened with scroll views loaded from cibs
        whose limits were never set; see -initWithCoder: and -encodeWithCoder:. A magnification
        that is not a positive number is therefore ignored.
    */
    if (!(magnification > 0.0) || !frameSize.width || !frameSize.height)
        return;

    var boundsSize = CGSizeMake(frameSize.width / magnification, frameSize.height / magnification),
        documentView = [self documentView];

    [_contentView setBoundsSize:boundsSize];

    // The clip view applies its scale to its element when it is marked for display.
    [_contentView setNeedsDisplay:YES];

    if ([documentView autoresizingMask] & CPViewWidthSizable)
        [documentView setFrameSize:CGSizeMake(boundsSize.width, [documentView frameSize].height)];

    [_contentView scrollToPoint:CGPointMake(aPoint.x - boundsSize.width / 2.0, aPoint.y - boundsSize.height / 2.0)];
    [self reflectScrolledClipView:_contentView];
}

// MARK: -
// MARK: Rulers

- (BOOL)hasHorizontalRuler
{
    return _hasHorizontalRuler;
}

- (void)setHasHorizontalRuler:(BOOL)shouldHaveHorizontalRuler
{
    if (_hasHorizontalRuler === shouldHaveHorizontalRuler)
        return;

    _hasHorizontalRuler = shouldHaveHorizontalRuler;

    if (_hasHorizontalRuler && !_horizontalRuler)
    {
        _horizontalRuler = [[CPRulerView alloc] initWithScrollView:self orientation:CPRulerOrientationHorizontal];
    }

    [self tile];
}

- (BOOL)hasVerticalRuler
{
    return _hasVerticalRuler;
}

- (void)setHasVerticalRuler:(BOOL)shouldHaveVerticalRuler
{
    if (_hasVerticalRuler === shouldHaveVerticalRuler)
        return;

    _hasVerticalRuler = shouldHaveVerticalRuler;

    if (_hasVerticalRuler && !_verticalRuler)
    {
        _verticalRuler = [[CPRulerView alloc] initWithScrollView:self orientation:CPRulerOrientationVertical];
    }

    [self tile];
}

- (BOOL)rulersVisible
{
    return _rulersVisible;
}

- (void)setRulersVisible:(BOOL)areRulersVisible
{
    if (_rulersVisible === areRulersVisible)
        return;

    _rulersVisible = areRulersVisible;

    [self tile];
}

- (CPRulerView)horizontalRulerView
{
    return _horizontalRuler;
}

- (void)setHorizontalRulerView:(CPRulerView)aRulerView
{
    if (_horizontalRuler === aRulerView)
        return;

    [_horizontalRuler removeFromSuperview];
    _horizontalRuler = aRulerView;

    if (_horizontalRuler)
    {
        [_horizontalRuler setScrollView:self];
        [self addSubview:_horizontalRuler];
    }

    [self tile];
}

- (CPRulerView)verticalRulerView
{
    return _verticalRuler;
}

- (void)setVerticalRulerView:(CPRulerView)aRulerView
{
    if (_verticalRuler === aRulerView)
        return;

    [_verticalRuler removeFromSuperview];
    _verticalRuler = aRulerView;

    if (_verticalRuler)
    {
        [_verticalRuler setScrollView:self];
        [self addSubview:_verticalRuler];
    }

    [self tile];
}


// MARK: -
// MARK: Privates

/* @ignore */
- (void)_updateScrollerStyle
{
    if (_hasHorizontalScroller)
    {
        [_horizontalScroller setStyle:_scrollerStyle];
        [_horizontalScroller unsetThemeState:CPThemeStateSelected];

        switch (_scrollerKnobStyle)
        {
            case CPScrollerKnobStyleLight:
                [_horizontalScroller unsetThemeState:CPThemeStateScrollerKnobDark];
                [_horizontalScroller setThemeState:CPThemeStateScrollerKnobLight];
                break;

            case CPScrollerKnobStyleDark:
                [_horizontalScroller unsetThemeState:CPThemeStateScrollerKnobLight];
                [_horizontalScroller setThemeState:CPThemeStateScrollerKnobDark];
                break;

            default:
                [_horizontalScroller unsetThemeState:CPThemeStateScrollerKnobLight];
                [_horizontalScroller unsetThemeState:CPThemeStateScrollerKnobDark];
        }
    }

    if (_hasVerticalScroller)
    {
        [_verticalScroller setStyle:_scrollerStyle];
        [_verticalScroller unsetThemeState:CPThemeStateSelected];

        switch (_scrollerKnobStyle)
        {
            case CPScrollerKnobStyleLight:
                [_verticalScroller unsetThemeState:CPThemeStateScrollerKnobDark];
                [_verticalScroller setThemeState:CPThemeStateScrollerKnobLight];
                break;

            case CPScrollerKnobStyleDark:
                [_verticalScroller unsetThemeState:CPThemeStateScrollerKnobLight];
                [_verticalScroller setThemeState:CPThemeStateScrollerKnobDark];
                break;

            default:
                [_verticalScroller unsetThemeState:CPThemeStateScrollerKnobLight];
                [_verticalScroller unsetThemeState:CPThemeStateScrollerKnobDark];
        }
    }

    if (_scrollerStyle == CPScrollerStyleOverlay)
    {
        if (_timerScrollersHide)
            [_timerScrollersHide invalidate];

        _timerScrollersHide = [CPTimer scheduledTimerWithTimeInterval:CPScrollViewFadeOutTime target:self selector:@selector(_hideScrollers:) userInfo:nil repeats:NO];
        [[self bottomCornerView] setHidden:YES];
    }
    else
        [[self bottomCornerView] setHidden:NO];

    [self reflectScrolledClipView:_contentView];
}

/*
    @ignore
    2026-12-03: the inset came from the class method, which reads the default theme. A
    scroll view whose theme was not the default theme laid out its clip view and scrollers
    with the default theme's inset. The cause was that a class method has no view and so
    no theme of its own. The inset now comes from the scroll view's own theme.
*/
- (CGRect)_insetBounds
{
    var bounds = [self bounds];

    if (_CPScrollViewIsCompilingATheme() || !_CPScrollViewHasBorderType(_borderType))
        return bounds;

    var contentInset = [self valueForThemeAttribute:@"content-inset-" + CPScrollViewBorderSuffixes[_borderType]];

    return _CPScrollViewInsetBoundsByContentInset(bounds, _borderType, contentInset);
}

/*
    @ignore
    Lays out the scrollers in aFrame, the area left for the content and the scrollers,
    and returns the frame left for the content. Each scroller gets its frame at its edge
    whether it is shown or hidden. In the legacy style, a shown scroller takes its width
    from the content; in the overlay style, it lies over the content. A gap keeps an
    overlay scroller clear of the other scroller.
*/
- (CGRect)_layoutScrollersInFrame:(CGRect)aFrame
                  showingVertical:(BOOL)showVertical
                showingHorizontal:(BOOL)showHorizontal
                      verticalGap:(BOOL)verticalGap
                    horizontalGap:(BOOL)horizontalGap
{
    var isLegacy = _scrollerStyle === CPScrollerStyleLegacy,
        overlay = isLegacy ? 0.0 : [CPScroller scrollerOverlay],
        verticalScrollerWidth = [_verticalScroller scrollerWidth],
        horizontalScrollerHeight = [_horizontalScroller scrollerWidth],
        contentFrame = CGRectMakeCopy(aFrame);

    if (isLegacy)
    {
        if (showVertical)
            contentFrame.size.width -= verticalScrollerWidth;

        if (showHorizontal)
            contentFrame.size.height -= horizontalScrollerHeight;
    }

    if (_verticalScroller)
    {
        var verticalScrollerX = CGRectGetMaxX(aFrame) - (isLegacy ? verticalScrollerWidth : overlay),
            verticalScrollerY = MAX(CGRectGetMinY(contentFrame), MAX(CGRectGetMaxY([self _cornerViewFrame]), CGRectGetMaxY([self _headerClipViewFrame]))),
            verticalScrollerHeight = CGRectGetMaxY(contentFrame) - verticalScrollerY;

        if (verticalGap)
            verticalScrollerHeight -= horizontalScrollerHeight;

        [_verticalScroller setFrame:CGRectMake(verticalScrollerX, verticalScrollerY, verticalScrollerWidth, verticalScrollerHeight)];
    }

    if (_horizontalScroller)
    {
        var horizontalScrollerY = CGRectGetMaxY(aFrame) - (isLegacy ? horizontalScrollerHeight : overlay),
            horizontalScrollerWidth = CGRectGetWidth(contentFrame);

        if (horizontalGap)
            horizontalScrollerWidth -= verticalScrollerWidth;

        [_horizontalScroller setFrame:CGRectMake(CGRectGetMinX(contentFrame), horizontalScrollerY, horizontalScrollerWidth, horizontalScrollerHeight)];
    }

    return contentFrame;
}

/* @ignore */
- (void)_updateCornerAndHeaderView
{
    var documentView = [self documentView],
        currentHeaderView = [self _headerView],
        documentHeaderView = [documentView respondsToSelector:@selector(headerView)] ? [documentView headerView] : nil;

    if (currentHeaderView !== documentHeaderView)
    {
        [currentHeaderView removeFromSuperview];
        [_headerClipView setDocumentView:documentHeaderView];
    }

    var documentCornerView = [documentView respondsToSelector:@selector(cornerView)] ? [documentView cornerView] : nil;

    if (_cornerView !== documentCornerView)
    {
        [_cornerView removeFromSuperview];

        _cornerView = documentCornerView;

        if (_cornerView)
        {
            [_cornerView setHidden:![self _shouldShowCornerView]];
            [self addSubview:_cornerView];
        }
    }

    [self reflectScrolledClipView:_contentView];
    [documentHeaderView setNeedsLayout];
    [documentHeaderView setNeedsDisplay:YES];
}

/* @ignore */
- (CPView)_headerView
{
    return [_headerClipView documentView];
}

/* @ignore */
- (CGRect)_cornerViewFrame
{
    if (!_cornerView)
        return CGRectMakeZero();

    var bounds = [self _insetBounds],
        frame = [_cornerView frame];

    frame.origin.x = CGRectGetMaxX(bounds) - CGRectGetWidth(frame);
    frame.origin.y = CGRectGetMinY(bounds);

    return frame;
}

/* @ignore */
- (CGRect)_headerClipViewFrame
{
    var headerView = [self _headerView];

    if (!headerView)
        return CGRectMakeZero();

    var frame = [self _insetBounds];

    frame.size.height = CGRectGetHeight([headerView frame]);

    if ([self _shouldShowCornerView])
        frame.size.width -= CGRectGetWidth([self _cornerViewFrame]);

    return frame;
}

/* @ignore */
- (CGRect)_bottomCornerViewFrame
{
    if ([[self horizontalScroller] isHidden] || [[self verticalScroller] isHidden])
        return CGRectMakeZero();

    var verticalFrame = [[self verticalScroller] frame],
        bottomCornerFrame = CGRectMakeZero();

    bottomCornerFrame.origin.x = CGRectGetMinX(verticalFrame);
    bottomCornerFrame.origin.y = CGRectGetMaxY(verticalFrame);
    bottomCornerFrame.size.width = [_verticalScroller scrollerWidth];
    bottomCornerFrame.size.height = [_horizontalScroller scrollerWidth];

    return bottomCornerFrame;
}

/* @ignore */
- (void)_verticalScrollerDidScroll:(CPScroller)aScroller
{
    var value = [aScroller floatValue],
        documentFrame = [[_contentView documentView] frame],
        contentBounds = [_contentView bounds];


    switch ([_verticalScroller hitPart])
    {
        case CPScrollerDecrementLine:
            contentBounds.origin.y -= _verticalLineScroll;
            break;

        case CPScrollerIncrementLine:
            contentBounds.origin.y += _verticalLineScroll;
            break;

        case CPScrollerDecrementPage:
            contentBounds.origin.y -= CGRectGetHeight(contentBounds) - _verticalPageScroll;
            break;

        case CPScrollerIncrementPage:
            contentBounds.origin.y += CGRectGetHeight(contentBounds) - _verticalPageScroll;
            break;

        // We want integral bounds!
        case CPScrollerKnobSlot:
        case CPScrollerKnob:
        default:
            contentBounds.origin.y = ROUND(value * (CGRectGetHeight(documentFrame) - CGRectGetHeight(contentBounds)));
    }

    [self _sendDelegateMessages];

    [_contentView scrollToPoint:contentBounds.origin];

    [[CPNotificationCenter defaultCenter] postNotificationName:CPScrollViewDidLiveScrollNotification object:self];
}

/* @ignore */
- (void)_horizontalScrollerDidScroll:(CPScroller)aScroller
{
   var value = [aScroller floatValue],
       documentFrame = [[self documentView] frame],
       contentBounds = [_contentView bounds];

    switch ([_horizontalScroller hitPart])
    {
        case CPScrollerDecrementLine:
            contentBounds.origin.x -= _horizontalLineScroll;
            break;

        case CPScrollerIncrementLine:
            contentBounds.origin.x += _horizontalLineScroll;
            break;

        case CPScrollerDecrementPage:
            contentBounds.origin.x -= CGRectGetWidth(contentBounds) - _horizontalPageScroll;
            break;

        case CPScrollerIncrementPage:
            contentBounds.origin.x += CGRectGetWidth(contentBounds) - _horizontalPageScroll;
            break;

        // We want integral bounds!
        case CPScrollerKnobSlot:
        case CPScrollerKnob:
        default:
            contentBounds.origin.x = ROUND(value * (CGRectGetWidth(documentFrame) - CGRectGetWidth(contentBounds)));
    }

    [self _sendDelegateMessages];

    [_contentView scrollToPoint:contentBounds.origin];
    [_headerClipView scrollToPoint:CGPointMake(contentBounds.origin.x, 0.0)];

    [[CPNotificationCenter defaultCenter] postNotificationName:CPScrollViewDidLiveScrollNotification object:self];
}

/* @ignore */
- (void)_sendDelegateMessages
{
    if (_implementedDelegateMethods == 0)
        return;

    if (!_scrollTimer)
    {
        [[CPNotificationCenter defaultCenter] postNotificationName:CPScrollViewWillStartLiveScrollNotification object:self];
        [self _scrollViewWillScroll];
        _scrollTimer = [CPTimer scheduledTimerWithTimeInterval:TIMER_INTERVAL target:self selector:@selector(_scrollViewDidScroll) userInfo:nil repeats:YES];
    }
    else
        [_scrollTimer setFireDate:[CPDate dateWithTimeIntervalSinceNow:TIMER_INTERVAL]];
}

/* @ignore */
- (void)_hideScrollers:(CPTimer)theTimer
{
    if ([_verticalScroller allowFadingOut])
        [_verticalScroller fadeOut];
    if ([_horizontalScroller allowFadingOut])
        [_horizontalScroller fadeOut];
    _timerScrollersHide = nil;
}

/* @ignore */
- (void)_respondToScrollWheelEventWithDeltaX:(float)deltaX deltaY:(float)deltaY
{
    var documentFrame = [[self documentView] frame],
        contentBounds = [_contentView bounds],
        contentFrame = [_contentView frame],
        enclosingScrollView = [self enclosingScrollView];

    // We want integral bounds!
    contentBounds.origin.x = ROUND(contentBounds.origin.x + deltaX);
    contentBounds.origin.y = ROUND(contentBounds.origin.y + deltaY);

    var constrainedOrigin = [_contentView constrainScrollPoint:CGPointCreateCopy(contentBounds.origin)],
        extraX = contentBounds.origin.x - constrainedOrigin.x,
        extraY = contentBounds.origin.y - constrainedOrigin.y;

    [self _sendDelegateMessages];

    [_contentView scrollToPoint:constrainedOrigin];
    [_headerClipView scrollToPoint:CGPointMake(constrainedOrigin.x, 0.0)];

    [[CPNotificationCenter defaultCenter] postNotificationName:CPScrollViewDidLiveScrollNotification object:self];

    if (extraX || extraY)
        [enclosingScrollView _respondToScrollWheelEventWithDeltaX:extraX deltaY:extraY];
}

/* @ignore */
- (void)_scrollViewWillScroll
{
    if (_implementedDelegateMethods & CPScrollViewDelegate_scrollViewWillScroll_)
        [_delegate scrollViewWillScroll:self];
}

/* @ignore */
- (void)_scrollViewDidScroll
{
    [_scrollTimer invalidate];
    _scrollTimer = nil;

    if (_implementedDelegateMethods & CPScrollViewDelegate_scrollViewDidScroll_)
        [_delegate scrollViewDidScroll:self];
    
    [[CPNotificationCenter defaultCenter] postNotificationName:CPScrollViewDidEndLiveScrollNotification object:self];
}

/*! @ignore*/
- (void)_didReceiveDefaultStyleChange:(CPNotification)aNotification
{
    [self setScrollerStyle:CPScrollerStyleGlobal];
}



// MARK: -
// MARK: Utilities

/*!
    Lays out the scroll view's components.
*/
- (void)tile
{
    [self reflectScrolledClipView:_contentView];
}

/*!
    Resizes the scroll view to contain the specified clip view.

    @param aClipView the clip view to resize to
*/
- (void)reflectScrolledClipView:(CPClipView)aClipView
{
    if (_contentView !== aClipView)
        return;

    if (_recursionCount > 5)
        return;

    ++_recursionCount;

    var documentView = [self documentView];

    if (!documentView)
    {
        if (_autohidesScrollers)
        {
            [_verticalScroller setHidden:YES];
            [_horizontalScroller setHidden:YES];
        }

        [self _layoutScrollersInFrame:[self _insetBounds]
                  showingVertical:_verticalScroller && ![_verticalScroller isHidden]
                showingHorizontal:_horizontalScroller && ![_horizontalScroller isHidden]
                      verticalGap:NO
                    horizontalGap:NO];

        [_contentView setFrame:[self _insetBounds]];
        [_headerClipView setFrame:CGRectMakeZero()];

        --_recursionCount;

        return;
    }

    var documentFrame = [documentView frame], // the size of the whole document
        contentFrame = [self _insetBounds], // assume it takes up the entire size of the scrollview (no scrollers)
        headerClipViewFrame = [self _headerClipViewFrame],
        headerClipViewHeight = CGRectGetHeight(headerClipViewFrame);

    contentFrame.origin.y += headerClipViewHeight;
    contentFrame.size.height -= headerClipViewHeight;

    // Adjust content view based on horizontal / vertical ruler presence
    var showHorizontalRuler = _rulersVisible && _hasHorizontalRuler && _horizontalRuler,
        showVerticalRuler = _rulersVisible && _hasVerticalRuler && _verticalRuler;

    var horizRulerThickness = showHorizontalRuler ? [_horizontalRuler requiredThickness] : 0.0,
        vertRulerThickness = showVerticalRuler ? [_verticalRuler requiredThickness] : 0.0;

    if (showHorizontalRuler)
    {
        if ([_horizontalRuler superview] !== self)
            [self addSubview:_horizontalRuler];
        [_horizontalRuler setHidden:NO];
    }
    else if (_horizontalRuler)
    {
        [_horizontalRuler setHidden:YES];
    }

    if (showVerticalRuler)
    {
        if ([_verticalRuler superview] !== self)
            [self addSubview:_verticalRuler];
        [_verticalRuler setHidden:NO];
    }
    else if (_verticalRuler)
    {
        [_verticalRuler setHidden:YES];
    }

    contentFrame.origin.y += horizRulerThickness;
    contentFrame.size.height -= horizRulerThickness;

    contentFrame.origin.x += vertRulerThickness;
    contentFrame.size.width -= vertRulerThickness;

    var difference = CGSizeMake(CGRectGetWidth(documentFrame) - CGRectGetWidth(contentFrame), CGRectGetHeight(documentFrame) - CGRectGetHeight(contentFrame)),
        verticalScrollerWidth = [_verticalScroller scrollerWidth],
        horizontalScrollerHeight = [_horizontalScroller scrollerWidth],
        hasVerticalScroll = difference.height > 0.0,
        hasHorizontalScroll = difference.width > 0.0,
        shouldShowVerticalScroller = _hasVerticalScroller && (!_autohidesScrollers || hasVerticalScroll),
        shouldShowHorizontalScroller = _hasHorizontalScroller && (!_autohidesScrollers || hasHorizontalScroll);

    // Now we have to account for the shown scrollers affecting the deltas.
    if (shouldShowVerticalScroller)
    {
        if (_scrollerStyle === CPScrollerStyleLegacy)
            difference.width += verticalScrollerWidth;
        hasHorizontalScroll = difference.width > 0.0;
        shouldShowHorizontalScroller = _hasHorizontalScroller && (!_autohidesScrollers || hasHorizontalScroll);
    }

    if (shouldShowHorizontalScroller)
    {
        if (_scrollerStyle === CPScrollerStyleLegacy)
            difference.height += horizontalScrollerHeight;
        hasVerticalScroll = difference.height > 0.0;
        shouldShowVerticalScroller = _hasVerticalScroller && (!_autohidesScrollers || hasVerticalScroll);
    }

    // We now definitively know which scrollers are shown or not, as well as whether they are showing scroll values.
    [_verticalScroller setHidden:!shouldShowVerticalScroller];
    [_verticalScroller setEnabled:hasVerticalScroll];

    [_horizontalScroller setHidden:!shouldShowHorizontalScroller];
    [_horizontalScroller setEnabled:hasHorizontalScroll];

    var scrollPoint = [_contentView bounds].origin,
        wasShowingVerticalScroller = ![_verticalScroller isHidden],
        wasShowingHorizontalScroller = ![_horizontalScroller isHidden];

    /*
        2026-12-02: Layout set the frame of a scroller only while the scroller was shown,
        so a hidden scroller kept the frame from its creation. -tile must lay out the
        scrollers, and a hidden scroller is still a component of the scroll view. After a
        theme change, a hidden scroller kept the old theme's content inset. Layout now
        gives each scroller its frame; the hidden state only decides whether the content
        gives up room for it.
    */
    contentFrame = [self _layoutScrollersInFrame:contentFrame
                                 showingVertical:shouldShowVerticalScroller
                               showingHorizontal:shouldShowHorizontalScroller
                                     verticalGap:_scrollerStyle === CPScrollerStyleOverlay && hasHorizontalScroll
                                   horizontalGap:_scrollerStyle === CPScrollerStyleOverlay && hasVerticalScroll];

    if (shouldShowVerticalScroller)
    {
        var documentHeight = CGRectGetHeight(documentFrame);

        [_verticalScroller setFloatValue:(difference.height <= 0.0) ? 0.0 : scrollPoint.y / difference.height];
        [_verticalScroller setKnobProportion:documentHeight > 0 ? CGRectGetHeight(contentFrame) / documentHeight : 1.0];
    }
    else if (wasShowingVerticalScroller)
    {
        [_verticalScroller setFloatValue:0.0];
        [_verticalScroller setKnobProportion:1.0];
    }

    if (shouldShowHorizontalScroller)
    {
        var documentWidth = CGRectGetWidth(documentFrame);

        [_horizontalScroller setFloatValue:(difference.width <= 0.0) ? 0.0 : scrollPoint.x / difference.width];
        [_horizontalScroller setKnobProportion:documentWidth > 0 ? CGRectGetWidth(contentFrame) / documentWidth : 1.0];
    }
    else if (wasShowingHorizontalScroller)
    {
        [_horizontalScroller setFloatValue:0.0];
        [_horizontalScroller setKnobProportion:1.0];
    }

    [_contentView setFrame:contentFrame];
    [_headerClipView setFrame:[self _headerClipViewFrame]];
    [[_headerClipView documentView] setNeedsDisplay:YES];
    
    if ([self _shouldShowCornerView])
    {
        [_cornerView setFrame:[self _cornerViewFrame]];
        [_cornerView setHidden:NO];
    }
    else
        [_cornerView setHidden:YES];

    if (_scrollerStyle === CPScrollerStyleLegacy)
    {
        var bottomCornerFrame = [self _bottomCornerViewFrame];
        [[self bottomCornerView] setFrame:bottomCornerFrame];
        [[self bottomCornerView] setHidden:CGRectIsEmpty(bottomCornerFrame)];
        [[self bottomCornerView] setBackgroundColor:[self currentValueForThemeAttribute:@"bottom-corner-color"]];
    }

    // Position and redraw rulers to track viewport updates
    if (showHorizontalRuler)
    {
        [_horizontalRuler setFrame:CGRectMake(
            CGRectGetMinX(contentFrame), 
            CGRectGetMinY(contentFrame) - horizRulerThickness, 
            CGRectGetWidth(contentFrame), 
            horizRulerThickness
        )];
        
        [_horizontalRuler setNeedsDisplay:YES];
    }

    if (showVerticalRuler)
    {
        [_verticalRuler setFrame:CGRectMake(
            CGRectGetMinX(contentFrame) - vertRulerThickness, 
            CGRectGetMinY(contentFrame), 
            vertRulerThickness, 
            CGRectGetHeight(contentFrame)
        )];
        
        [_verticalRuler setNeedsDisplay:YES];
    }

    --_recursionCount;
}

/*!
    Momentarily display the scrollers if the scroller style is CPScrollerStyleOverlay.
*/
- (void)flashScrollers
{
    if (_scrollerStyle === CPScrollerStyleLegacy)
        return;

    if (_hasHorizontalScroller)
    {
        [_horizontalScroller setHidden:NO];
        [_horizontalScroller fadeIn];
    }

    if (_hasVerticalScroller)
    {
        [_verticalScroller setHidden:NO];
        [_verticalScroller fadeIn];
    }

    if (_timerScrollersHide)
        [_timerScrollersHide invalidate];

    _timerScrollersHide = [CPTimer scheduledTimerWithTimeInterval:CPScrollViewFadeOutTime target:self selector:@selector(_hideScrollers:) userInfo:nil repeats:NO];
}

/* @ignore */
- (void)resizeSubviewsWithOldSize:(CGSize)aSize
{
    [self reflectScrolledClipView:_contentView];
}

- (CGRect)documentVisibleRect
{
    return [_contentView documentVisibleRect];
}

// MARK: -
// MARK: Overrides

- (void)_removeObservers
{
    if (!_isObserving)
        return;

    [[CPNotificationCenter defaultCenter] removeObserver:self
                                                    name:CPScrollerStyleGlobalChangeNotification
                                                  object:nil];

    [super _removeObservers];
}

- (void)_addObservers
{
    if (_isObserving)
        return;

    [[CPNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_didReceiveDefaultStyleChange:)
                                                 name:CPScrollerStyleGlobalChangeNotification
                                               object:nil];

    [super _addObservers];
}

- (void)drawRect:(CGRect)aRect
{
    [super drawRect:aRect];

    if ([self isCSSBased] || (_borderType == CPNoBorder))
        return;

    var strokeRect = [self bounds],
        context = [[CPGraphicsContext currentContext] graphicsPort];

    CGContextSetLineWidth(context, 1);

    switch (_borderType)
    {
        case CPLineBorder:
            CGContextSetStrokeColor(context, [self currentValueForThemeAttribute:@"border-color"]);
            CGContextStrokeRect(context, CGRectInset(strokeRect, 0.5, 0.5));
            break;

        case CPBezelBorder:
            [self _drawGrayBezelInContext:context bounds:strokeRect];
            break;

        case CPGrooveBorder:
            [self _drawGrooveInContext:context bounds:strokeRect];
            break;

        default:
            break;
    }
}

- (void)_drawGrayBezelInContext:(CGContext)context bounds:(CGRect)aRect
{
    var minX = CGRectGetMinX(aRect),
        maxX = CGRectGetMaxX(aRect),
        minY = CGRectGetMinY(aRect),
        maxY = CGRectGetMaxY(aRect),
        y = minY + 0.5;

    // Slightly darker line on top.
    CGContextSetStrokeColor(context, [CPColor colorWithWhite:142.0 / 255.0 alpha:1.0]);
    CGContextBeginPath(context);
    CGContextMoveToPoint(context, minX, y);
    CGContextAddLineToPoint(context, maxX, y);
    CGContextStrokePath(context);

    // The rest of the border.
    CGContextSetStrokeColor(context, [CPColor colorWithWhite:192.0 / 255.0 alpha:1.0]);

    var x = maxX - 0.5;

    CGContextBeginPath(context);
    CGContextMoveToPoint(context, x, minY + 1.0);
    CGContextAddLineToPoint(context, x, maxY);
    CGContextMoveToPoint(context, x - 0.5, maxY - 0.5);
    CGContextAddLineToPoint(context, minX, maxY - 0.5);

    x = minX + 0.5;

    CGContextMoveToPoint(context, x, maxY);
    CGContextAddLineToPoint(context, x, minY + 1.0);

    CGContextStrokePath(context);
}

- (void)_drawGrooveInContext:(CGContext)context bounds:(CGRect)aRect
{
    var minX = CGRectGetMinX(aRect),
        maxX = CGRectGetMaxX(aRect),
        minY = CGRectGetMinY(aRect),
        maxY = CGRectGetMaxY(aRect);

    CGContextBeginPath(context);
    CGContextSetStrokeColor(context, [CPColor colorWithWhite:159.0 / 255.0 alpha:1.0]);

    var y = minY + 0.5;

    CGContextMoveToPoint(context, minX, y);
    CGContextAddLineToPoint(context, maxX, y);

    var x = maxX - 1.5;

    CGContextMoveToPoint(context, x, minY + 2.0);
    CGContextAddLineToPoint(context, x, maxY - 1.0);

    y = maxY - 1.5;

    CGContextMoveToPoint(maxX - 1.0, y);
    CGContextAddLineToPoint(minX + 2.0, y);

    x = minX + 0.5;

    CGContextMoveToPoint(context, x, maxY);
    CGContextAddLineToPoint(context, x, minY);

    CGContextStrokePath(context);

    CGContextBeginPath(context);
    CGContextSetStrokeColor(context, [CPColor whiteColor]);

    var rect = CGRectOffset(aRect, 1.0, 1.0);

    rect.size.width -= 1.0;
    rect.size.height -= 1.0;
    CGContextStrokeRect(context, CGRectInset(rect, 0.5, 0.5));

    CGContextBeginPath(context);
    CGContextSetStrokeColor(context, [CPColor colorWithWhite:192.0 / 255.0 alpha:1.0]);

    y = minY + 2.5;

    CGContextMoveToPoint(context, minX + 2.0, y);
    CGContextAddLineToPoint(context, maxX - 2.0, y);
    CGContextStrokePath(context);
}

/*!
    Handles a scroll wheel event from the user.

    @param anEvent the scroll wheel event
*/
- (void)scrollWheel:(CPEvent)anEvent
{
    if (_timerScrollersHide)
        [_timerScrollersHide invalidate];
    if (![_verticalScroller isHidden])
        [_verticalScroller fadeIn];
    if (![_horizontalScroller isHidden])
        [_horizontalScroller fadeIn];
    if (![_horizontalScroller isHidden] || ![_verticalScroller isHidden])
        _timerScrollersHide = [CPTimer scheduledTimerWithTimeInterval:CPScrollViewFadeOutTime target:self selector:@selector(_hideScrollers:) userInfo:nil repeats:NO];

    var deltaX = [anEvent scrollingDeltaX],
        deltaY = [anEvent scrollingDeltaY];

    if (![anEvent hasPreciseScrollingDeltas])
    {
        deltaX *= (_horizontalLineScroll || 1.0);
        deltaY *= (_verticalLineScroll || 1.0);
    }

    [self _respondToScrollWheelEventWithDeltaX:deltaX deltaY:deltaY];
}

- (void)scrollPageUp:(id)sender
{
    var contentBounds = [_contentView bounds];
    [self moveByOffset:CGSizeMake(0.0, -(CGRectGetHeight(contentBounds) - _verticalPageScroll))];
}

- (void)scrollPageDown:(id)sender
{
    var contentBounds = [_contentView bounds];
    [self moveByOffset:CGSizeMake(0.0, CGRectGetHeight(contentBounds) - _verticalPageScroll)];
}

- (void)scrollToBeginningOfDocument:(id)sender
{
    [_contentView scrollToPoint:CGPointMakeZero()];
    [_headerClipView scrollToPoint:CGPointMakeZero()];
}

- (void)scrollToEndOfDocument:(id)sender
{
    var contentBounds = [_contentView bounds],
        documentFrame = [[self documentView] frame],
        scrollPoint = CGPointMake(0.0, CGRectGetHeight(documentFrame) - CGRectGetHeight(contentBounds));

    [_contentView scrollToPoint:scrollPoint];
    [_headerClipView scrollToPoint:CGPointMakeZero()];
}

- (void)moveLeft:(id)sender
{
    [self moveByOffset:CGSizeMake(-_horizontalLineScroll, 0.0)];
}

- (void)moveRight:(id)sender
{
    [self moveByOffset:CGSizeMake(_horizontalLineScroll, 0.0)];
}

- (void)moveUp:(id)sender
{
    [self moveByOffset:CGSizeMake(0.0, -_verticalLineScroll)];
}

- (void)moveDown:(id)sender
{
    [self moveByOffset:CGSizeMake(0.0, _verticalLineScroll)];
}

- (void)moveByOffset:(CGSize)aSize
{
    var documentFrame = [[self documentView] frame],
        contentBounds = [_contentView bounds];

    contentBounds.origin.x += aSize.width;
    contentBounds.origin.y += aSize.height;

    [_contentView scrollToPoint:contentBounds.origin];
    [_headerClipView scrollToPoint:CGPointMake(contentBounds.origin.x, 0)];
}

- (BOOL)_shouldShowCornerView
{
    return (_scrollerStyle === CPScrollerStyleLegacy && _verticalScroller && ![_verticalScroller isHidden]);
}
@end

// MARK: -
// MARK: ConstraintBasedLayout
@implementation CPScrollView (ConstraintBasedLayout)

+ (BOOL)refusesConstraintBasedLayout
{
    return YES;
}

@end
#pragma mark -

@implementation CPScrollView (CSSTheming)

- (void)layoutSubviews
{
    /*
        2026-12-02: A theme change marks the scroll view for layout, but layout did not
        tile. The content insets are theme values that only tiling reads, so after a theme
        change the clip view and any visible scroller kept the old theme's frames. Layout
        now tiles, so it reads them again.
    */
    [self tile];

    if (![self isCSSBased])
        return;

    /*
        2026-11-25: The background is set for every border type. It was not set for
        CPNoBorder, so a scroll view whose border type changed to CPNoBorder kept the
        background, and with it the border, of its previous border type.
    */
    [self setBackgroundColor:[self currentValueForThemeAttribute:@"background-color-"+CPScrollViewBorderSuffixes[_borderType]]];

    if (_scrollerStyle === CPScrollerStyleLegacy)
        [[self bottomCornerView] setBackgroundColor:[self currentValueForThemeAttribute:@"bottom-corner-color"]];
}

- (BOOL)isCSSBased
{
    return [[self theme] isCSSBased];
}

- (void)refreshDisplay
{
    if ([self isCSSBased])
        [self setNeedsLayout:YES];
    else
        [self setNeedsDisplay:YES];
}

@end

// pragma mark -

@implementation CPScrollView (FirstResponder)

// Those 4 next methods are needed to (un)set CPThemeStateFirstResponder based on content view

- (void)viewWillMoveToWindow:(CPWindow)aWindow
{
    [super viewWillMoveToWindow:aWindow];

    [self _stopObservingFirstResponderForWindow:[self window]];

    if (aWindow)
        [self _startObservingFirstResponderForWindow:aWindow];
}

- (void)_startObservingFirstResponderForWindow:(CPWindow)aWindow
{
    [[CPNotificationCenter defaultCenter] addObserver:self selector:@selector(_firstResponderDidChange:) name:_CPWindowDidChangeFirstResponderNotification object:aWindow];
}

- (void)_stopObservingFirstResponderForWindow:(CPWindow)aWindow
{
    [[CPNotificationCenter defaultCenter] removeObserver:self name:_CPWindowDidChangeFirstResponderNotification object:aWindow];
}

- (void)_firstResponderDidChange:(CPNotification)aNotification
{
    var responder = [[self window] firstResponder],
        // FIXME: We add focus ring only on table views right now. When focus ring management will be added, this must be adapted.
        shouldAddFocusRing = [responder isKindOfClass:[CPTableView class]],
        found;

    while (!(found = (responder === self)) && responder)
        responder = [responder superview];

    if (found && shouldAddFocusRing)
        [self setThemeState:CPThemeStateFirstResponder];
    else
        [self unsetThemeState:CPThemeStateFirstResponder];
}

@end

// MARK: -

var CPScrollViewContentViewKey          = @"CPScrollViewContentView",
    CPScrollViewHeaderClipViewKey       = @"CPScrollViewHeaderClipViewKey",
    CPScrollViewVLineScrollKey          = @"CPScrollViewVLineScroll",
    CPScrollViewHLineScrollKey          = @"CPScrollViewHLineScroll",
    CPScrollViewVPageScrollKey          = @"CPScrollViewVPageScroll",
    CPScrollViewHPageScrollKey          = @"CPScrollViewHPageScroll",
    CPScrollViewHasVScrollerKey         = @"CPScrollViewHasVScroller",
    CPScrollViewHasHScrollerKey         = @"CPScrollViewHasHScroller",
    CPScrollViewVScrollerKey            = @"CPScrollViewVScroller",
    CPScrollViewHScrollerKey            = @"CPScrollViewHScroller",
    CPScrollViewAutohidesScrollerKey    = @"CPScrollViewAutohidesScroller",
    CPScrollViewCornerViewKey           = @"CPScrollViewCornerViewKey",
    CPScrollViewBottomCornerViewKey     = @"CPScrollViewBottomCornerViewKey",
    CPScrollViewBorderTypeKey           = @"CPScrollViewBorderTypeKey",
    CPScrollViewScrollerStyleKey        = @"CPScrollViewScrollerStyleKey",
    CPScrollViewScrollerKnobStyleKey    = @"CPScrollViewScrollerKnobStyleKey",

    // Ruler Coding Keys
    CPScrollViewHasVRulerKey            = @"CPScrollViewHasVRuler",
    CPScrollViewHasHRulerKey            = @"CPScrollViewHasHRuler",
    CPScrollViewRulersVisibleKey        = @"CPScrollViewRulersVisible",
    CPScrollViewVRulerKey               = @"CPScrollViewVRuler",
    CPScrollViewHRulerKey               = @"CPScrollViewHRuler",
    CPScrollViewAllowsMagnificationKey  = @"CPScrollViewAllowsMagnification",
    CPScrollViewMinMagnificationKey     = @"CPScrollViewMinMagnification",
    CPScrollViewMaxMagnificationKey     = @"CPScrollViewMaxMagnification";

@implementation CPScrollView (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    if (self = [super initWithCoder:aCoder])
    {
        _verticalLineScroll     = [aCoder decodeFloatForKey:CPScrollViewVLineScrollKey];
        _verticalPageScroll     = [aCoder decodeFloatForKey:CPScrollViewVPageScrollKey];

        _horizontalLineScroll   = [aCoder decodeFloatForKey:CPScrollViewHLineScrollKey];
        _horizontalPageScroll   = [aCoder decodeFloatForKey:CPScrollViewHPageScrollKey];

        _contentView            = [aCoder decodeObjectForKey:CPScrollViewContentViewKey];
        _headerClipView         = [aCoder decodeObjectForKey:CPScrollViewHeaderClipViewKey];

        if (!_headerClipView)
        {
            _headerClipView = [[CPClipView alloc] init];
            [self addSubview:_headerClipView];
        }

        _verticalScroller       = [aCoder decodeObjectForKey:CPScrollViewVScrollerKey];
        _horizontalScroller     = [aCoder decodeObjectForKey:CPScrollViewHScrollerKey];

        _hasVerticalScroller    = [aCoder decodeBoolForKey:CPScrollViewHasVScrollerKey];
        _hasHorizontalScroller  = [aCoder decodeBoolForKey:CPScrollViewHasHScrollerKey];
        _autohidesScrollers     = [aCoder decodeBoolForKey:CPScrollViewAutohidesScrollerKey];

        _borderType             = [aCoder decodeIntForKey:CPScrollViewBorderTypeKey];

        _cornerView             = [aCoder decodeObjectForKey:CPScrollViewCornerViewKey];
        _bottomCornerView       = [aCoder decodeObjectForKey:CPScrollViewBottomCornerViewKey];

        // Magnification decoding
        _allowsMagnification    = [aCoder decodeBoolForKey:CPScrollViewAllowsMagnificationKey];
        _minMagnification       = [aCoder decodeFloatForKey:CPScrollViewMinMagnificationKey];
        _maxMagnification       = [aCoder decodeFloatForKey:CPScrollViewMaxMagnificationKey];

        /*
            Cibs compiled by nib2cib can hold limits that are not numbers. nib2cib builds a
            scroll view from a xib through NSScrollView's -NS_initWithCoder:, which does not run
            -initWithFrame:, so the limits are never set; it then archives the scroll view with
            -encodeWithCoder: below, which wrote the unset limits into the cib. nib2cib belongs
            to the legacy toolchain, which is frozen, so the problem is handled here: a limit
            that is missing or not a positive number gets the Cocoa default. Without this, a
            scroll view loaded from such a cib could not change its magnification.
        */
        if (!(_minMagnification > 0.0))
            _minMagnification = CPScrollViewDefaultMinMagnification;

        if (!(_maxMagnification > 0.0))
            _maxMagnification = CPScrollViewDefaultMaxMagnification;

        // Ruler decoding
        _hasVerticalRuler       = [aCoder decodeBoolForKey:CPScrollViewHasVRulerKey];
        _hasHorizontalRuler     = [aCoder decodeBoolForKey:CPScrollViewHasHRulerKey];
        _rulersVisible          = [aCoder decodeBoolForKey:CPScrollViewRulersVisibleKey];

        _verticalRuler          = [aCoder decodeObjectForKey:CPScrollViewVRulerKey];
        _horizontalRuler        = [aCoder decodeObjectForKey:CPScrollViewHRulerKey];

        // A ruler does not archive its scroll view, which owns it.
        [_verticalRuler setScrollView:self];
        [_horizontalRuler setScrollView:self];

        _delegate = nil;
        _scrollTimer = nil;
        _implementedDelegateMethods = 0;

        _scrollerStyle = [aCoder decodeObjectForKey:CPScrollViewScrollerStyleKey] || CPScrollerStyleGlobal;
        _scrollerKnobStyle = [aCoder decodeObjectForKey:CPScrollViewScrollerKnobStyleKey] || CPScrollerKnobStyleDefault;

        [_CPScrollViews addObject:self];
    }

    return self;
}

/*!
    Do final init that can only be done when we are sure all subviews have been initialized.
*/
- (void)awakeFromCib
{
    [super awakeFromCib];

    [self _updateScrollerStyle];
    [self _updateCornerAndHeaderView];
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_contentView           forKey:CPScrollViewContentViewKey];
    [aCoder encodeObject:_headerClipView        forKey:CPScrollViewHeaderClipViewKey];

    [aCoder encodeObject:_verticalScroller      forKey:CPScrollViewVScrollerKey];
    [aCoder encodeObject:_horizontalScroller    forKey:CPScrollViewHScrollerKey];

    [aCoder encodeFloat:_verticalLineScroll     forKey:CPScrollViewVLineScrollKey];
    [aCoder encodeFloat:_verticalPageScroll     forKey:CPScrollViewVPageScrollKey];
    [aCoder encodeFloat:_horizontalLineScroll   forKey:CPScrollViewHLineScrollKey];
    [aCoder encodeFloat:_horizontalPageScroll   forKey:CPScrollViewHPageScrollKey];

    [aCoder encodeBool:_hasVerticalScroller     forKey:CPScrollViewHasVScrollerKey];
    [aCoder encodeBool:_hasHorizontalScroller   forKey:CPScrollViewHasHScrollerKey];
    [aCoder encodeBool:_autohidesScrollers      forKey:CPScrollViewAutohidesScrollerKey];

    [aCoder encodeObject:_cornerView            forKey:CPScrollViewCornerViewKey];
    [aCoder encodeObject:_bottomCornerView      forKey:CPScrollViewBottomCornerViewKey];

    [aCoder encodeInt:_borderType               forKey:CPScrollViewBorderTypeKey];

    [aCoder encodeInt:_scrollerStyle            forKey:CPScrollViewScrollerStyleKey];
    [aCoder encodeInt:_scrollerKnobStyle        forKey:CPScrollViewScrollerKnobStyleKey];

    // Magnification encoding
    [aCoder encodeBool:_allowsMagnification     forKey:CPScrollViewAllowsMagnificationKey];

    /*
        nib2cib archives scroll views with this method, after building them from a xib through
        NSScrollView's -NS_initWithCoder:, which does not run -initWithFrame:. Their limits are
        then unset, and writing them put values that are not numbers into the cib. nib2cib
        belongs to the legacy toolchain, which is frozen, so the problem is handled here: only
        limits that are positive numbers are written, and -initWithCoder: supplies the defaults
        for the rest.
    */
    if (_minMagnification > 0.0)
        [aCoder encodeFloat:_minMagnification   forKey:CPScrollViewMinMagnificationKey];

    if (_maxMagnification > 0.0)
        [aCoder encodeFloat:_maxMagnification   forKey:CPScrollViewMaxMagnificationKey];

    // Ruler encoding
    [aCoder encodeBool:_hasVerticalRuler        forKey:CPScrollViewHasVRulerKey];
    [aCoder encodeBool:_hasHorizontalRuler      forKey:CPScrollViewHasHRulerKey];
    [aCoder encodeBool:_rulersVisible           forKey:CPScrollViewRulersVisibleKey];

    [aCoder encodeObject:_verticalRuler         forKey:CPScrollViewVRulerKey];
    [aCoder encodeObject:_horizontalRuler       forKey:CPScrollViewHRulerKey];
}


@end
