/*
 * _CPCibWindowTemplate.j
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

@import <Foundation/CPObject.j>
@import <Foundation/CPObjJRuntime.j>

@import "CGGeometry.j"
@import "CPView.j"
@import "CPWindow_Constants.j"

@class CPViewController

@class CPToolbar
@class _CPCibCustomView
@class CPWindow

@implementation _CPCibWindowTemplate : CPObject
{
    CGSize      _minSize;
    CGSize      _maxSize;
    CGRect      _screenRect;

    id          _viewClass;
    unsigned    _wtFlags;
    CPString    _windowClass;
    CGRect      _windowRect;
    unsigned    _windowStyleMask;

    CPString    _windowTitle;
    CPView      _windowView;

    BOOL        _windowAutorecalculatesKeyViewLoop;
    BOOL        _windowIsFullPlatformWindow;

    CPAppearance _windowAppearance;

    CPViewController _windowContentViewController;
}

- (id)init
{
    self = [super init];

    if (self)
    {
        _windowClass = @"CPWindow";
        _windowRect = CGRectMake(0.0, 0.0, 400.0, 200.0);
        _windowStyleMask = CPTitledWindowMask | CPClosableWindowMask | CPMiniaturizableWindowMask | CPResizableWindowMask;

        _windowTitle = @"Window";
        _windowView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 400.0, 200.0)];

        _windowIsFullPlatformWindow = NO;

        _wtFlags = CPWindowPositionFlexibleLeft | CPWindowPositionFlexibleRight | CPWindowPositionFlexibleTop | CPWindowPositionFlexibleBottom;
    }

    return self;
}

- (CPString)customClassName
{
    return _windowClass;
}

- (void)setCustomClassName:(CPString)aClassName
{
    _windowClass = aClassName;
}

- (CPString)windowClass
{
    return _windowClass;
}

- (id)_cibInstantiate
{
    var windowClass = CPClassFromString([self windowClass]);

    if (!windowClass)
    {
        CPLog.warn("Unknown class \"%@\" in cib file, using CPWindow instead.", [self windowClass]);
        windowClass = [CPWindow class];
    }

    var theWindow = [[windowClass alloc] initWithContentRect:_windowRect styleMask:_windowStyleMask];

    /*
        Set the appearance before the content view, so that the insertion of the content view
        applies the window's appearance in one walk.
    */
    if (_windowAppearance)
        [theWindow setAppearance:_windowAppearance];

    if (_minSize)
        [theWindow setMinSize:_minSize];

    if (_maxSize)
        [theWindow setMaxSize:_maxSize];

    //[result setHidesOnDeactivate:(_wtFlags&0x80000000)?YES:NO];
    [theWindow setTitle:_windowTitle];

    var contentViewAutoresizesSubviews = [_windowView autoresizesSubviews];

    [_windowView setAutoresizesSubviews:NO];
// MARK: -
// MARK: ConstraintBasedLayout
    var constraints = [_windowView _constraintsArray];

    [constraints enumerateObjectsUsingBlock:function(aConstraint, idx, stop)
    {
        var firstItem = [aConstraint firstItem];
        if (firstItem && [firstItem isKindOfClass:[_CPCibCustomView class]])
            [aConstraint _setFirstItem:[firstItem replacementView]];

        var secondItem = [aConstraint secondItem];
        if (secondItem && [secondItem isKindOfClass:[_CPCibCustomView class]])
            [aConstraint _setSecondItem:[secondItem replacementView]];
    }];

    [theWindow setContentView:_windowView];
    [_windowView setAutoresizesSubviews:contentViewAutoresizesSubviews];

    /*
        The content view of the template is the view of the content view controller when both
        come from the same archive; the window then keeps the template's frame.
    */
    if (_windowContentViewController)
    {
        if ([_windowContentViewController view] === _windowView)
            [theWindow _setContentViewControllerWithoutResize:_windowContentViewController];
        else
            [theWindow setContentViewController:_windowContentViewController];
    }

    if ([_viewClass isKindOfClass:[CPToolbar class]])
       [theWindow setToolbar:_viewClass];

    [theWindow setAutorecalculatesKeyViewLoop:_windowAutorecalculatesKeyViewLoop];
    [theWindow setFullPlatformWindow:_windowIsFullPlatformWindow];

    theWindow._positioningMask = _wtFlags;
    theWindow._positioningScreenRect = _screenRect;
// MARK: -
// MARK: ConstraintBasedLayout
    [theWindow setAutolayoutEnabled:NO];
    [theWindow _setNeedsLayout:NO];
    [theWindow _setLayoutEngine:nil];

    return theWindow;
}

@end

var _CPCibWindowTemplateMinSizeKey                          = @"_CPCibWindowTemplateMinSizeKey",
    _CPCibWindowTemplateMaxSizeKey                          = @"_CPCibWindowTemplateMaxSizeKey",

    _CPCibWindowTemplateViewClassKey                        = @"_CPCibWindowTemplateViewClassKey",
    _CPCibWindowTemplateWTFlagsKey                          = @"_CPCibWindowTemplateWTFlagsKey",
    _CPCibWindowTemplateWindowClassKey                      = @"_CPCibWindowTemplateWindowClassKey",

    _CPCibWindowTemplateWindowRectKey                       = @"_CPCibWindowTemplateWindowRectKey",
    _CPCibWindowTemplateScreenRectKey                       = @"_CPCibWindowTemplateScreenRectKey",
    _CPCibWindowTemplateWindowStyleMaskKey                  = @"_CPCibWindowTempatStyleMaskKey",
    _CPCibWindowTemplateWindowTitleKey                      = @"_CPCibWindowTemplateWindowTitleKey",
    _CPCibWindowTemplateWindowViewKey                       = @"_CPCibWindowTemplateWindowViewKey",

    _CPCibWindowTemplateWindowAutorecalculatesKeyViewLoop   = @"_CPCibWindowTemplateWindowAutorecalculatesKeyViewLoop",
    _CPCibWindowTemplateWindowIsFullPlatformWindowKey       = @"_CPCibWindowTemplateWindowIsFullPlatformWindowKey",
    _CPCibWindowTemplateWindowAppearanceKey                 = @"_CPCibWindowTemplateWindowAppearanceKey",
    _CPCibWindowTemplateWindowContentViewControllerKey      = @"_CPCibWindowTemplateWindowContentViewControllerKey";

@implementation _CPCibWindowTemplate (Coding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super init];

    if (self)
    {
        if ([aCoder containsValueForKey:_CPCibWindowTemplateMinSizeKey])
            _minSize = [aCoder decodeSizeForKey:_CPCibWindowTemplateMinSizeKey];
        if ([aCoder containsValueForKey:_CPCibWindowTemplateMaxSizeKey])
            _maxSize = [aCoder decodeSizeForKey:_CPCibWindowTemplateMaxSizeKey];

        _viewClass = [aCoder decodeObjectForKey:_CPCibWindowTemplateViewClassKey];

        _windowClass = [aCoder decodeObjectForKey:_CPCibWindowTemplateWindowClassKey];
        _wtFlags = [aCoder decodeIntForKey:_CPCibWindowTemplateWTFlagsKey];
        _windowRect = [aCoder decodeRectForKey:_CPCibWindowTemplateWindowRectKey];
        if ([aCoder containsValueForKey:_CPCibWindowTemplateScreenRectKey])
            _screenRect = [aCoder decodeRectForKey:_CPCibWindowTemplateScreenRectKey];
        _windowStyleMask = [aCoder decodeIntForKey:_CPCibWindowTemplateWindowStyleMaskKey];

        _windowTitle = [aCoder decodeObjectForKey:_CPCibWindowTemplateWindowTitleKey];
        _windowView = [aCoder decodeObjectForKey:_CPCibWindowTemplateWindowViewKey];
// MARK: -
// MARK: ConstraintBasedLayout
        // If the content view does not have archived constraints, assume this window
        // does not want to enable Autolayout. By switching the contentView translate flag
        // from the default YES to NO, we tell the window to not engage Autolayout
        // see CPWindow -engageAutolayoutIfNeeded.
        if ([_windowView _internalConstraints] == nil)
            [_windowView setTranslatesAutoresizingMaskIntoConstraints:NO];

        _windowAutorecalculatesKeyViewLoop = [aCoder decodeBoolForKey:_CPCibWindowTemplateWindowAutorecalculatesKeyViewLoop];
        _windowIsFullPlatformWindow = [aCoder decodeBoolForKey:_CPCibWindowTemplateWindowIsFullPlatformWindowKey];
        _windowAppearance = [aCoder decodeObjectForKey:_CPCibWindowTemplateWindowAppearanceKey];
        _windowContentViewController = [aCoder decodeObjectForKey:_CPCibWindowTemplateWindowContentViewControllerKey];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    if (_minSize)
        [aCoder encodeSize:_minSize forKey:_CPCibWindowTemplateMinSizeKey];
    if (_maxSize)
        [aCoder encodeSize:_maxSize forKey:_CPCibWindowTemplateMaxSizeKey];

    [aCoder encodeObject:_viewClass forKey:_CPCibWindowTemplateViewClassKey];

    [aCoder encodeObject:_windowClass forKey:_CPCibWindowTemplateWindowClassKey];
    [aCoder encodeInt:_wtFlags forKey:_CPCibWindowTemplateWTFlagsKey];
    [aCoder encodeRect:_windowRect forKey:_CPCibWindowTemplateWindowRectKey];
    /*
        A template made in code has no screen rect, and encoding a nil rect raised. The window
        positions itself against the screen rect only when there is one.
    */
    if (_screenRect)
        [aCoder encodeRect:_screenRect forKey:_CPCibWindowTemplateScreenRectKey];
    [aCoder encodeInt:_windowStyleMask forKey:_CPCibWindowTemplateWindowStyleMaskKey];

    [aCoder encodeObject:_windowTitle forKey:_CPCibWindowTemplateWindowTitleKey];
    [aCoder encodeObject:_windowView forKey:_CPCibWindowTemplateWindowViewKey];

    if (_windowAutorecalculatesKeyViewLoop)
        [aCoder encodeObject:_windowAutorecalculatesKeyViewLoop forKey:_CPCibWindowTemplateWindowAutorecalculatesKeyViewLoop];

    if (_windowIsFullPlatformWindow)
        [aCoder encodeObject:_windowIsFullPlatformWindow forKey:_CPCibWindowTemplateWindowIsFullPlatformWindowKey];

    if (_windowAppearance)
        [aCoder encodeObject:_windowAppearance forKey:_CPCibWindowTemplateWindowAppearanceKey];

    if (_windowContentViewController)
        [aCoder encodeObject:_windowContentViewController forKey:_CPCibWindowTemplateWindowContentViewControllerKey];
}

@end
