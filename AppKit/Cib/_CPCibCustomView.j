/*
 * _CPCibCustomView.j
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

@import "CPView.j"


/* @ignore */

@implementation _CPCibCustomView : CPView
{
    CPString    _className;
    CPView      _replacementView @accessors(getter=replacementView);
}

- (CPString)customClassName
{
    return _className;
}

- (void)setCustomClassName:(CPString)aClassName
{
    if (_className === aClassName)
        return;

    _className = aClassName;

    [self setNeedsDisplay:YES];
    [self setNeedsLayout];
}

@end

var _CPCibCustomViewClassNameKey = @"_CPCibCustomViewClassNameKey";

@implementation _CPCibCustomView (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        _className = [aCoder decodeObjectForKey:_CPCibCustomViewClassNameKey];
        _replacementView = nil;
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_className forKey:_CPCibCustomViewClassNameKey];
}

- (CPString)customClassName
{
    return _className;
}

- (id)_cibInstantiate
{
    var theClass = CPClassFromString(_className);

    // If we don't have this class, just use CPView.
    // FIXME: Should we instead throw an exception?
    if (!theClass)
    {
        CPLog("Unknown class \"" + _className + "\" in cib file, using CPView instead.");
        theClass = [CPView class];
    }

    // Hey this is us!
    if (theClass === [self class])
    {
        _className = @"CPView";

        return self;
    }

    var view = [[theClass alloc] initWithFrame:[self frame]];

    if (view)
    {
        [view setBounds:[self bounds]];

        // Since the object replacement logic hasn't had a chance to kick in yet, we need to do it manually:
        var subviews = [self subviews],
            index = 0,
            count = subviews.length;

        for (; index < count; ++index)
            [view addSubview:subviews[index]];

        [view setAutoresizingMask:[self autoresizingMask]];
        [view setAutoresizesSubviews:[self autoresizesSubviews]];

        [view setHitTests:[self hitTests]];
        [view setHidden:[self isHidden]];
        [view setAlphaValue:[self alphaValue]];
        [view setIdentifier:[self identifier]];
// MARK: -
// MARK: ConstraintBasedLayout
        [view setTranslatesAutoresizingMaskIntoConstraints:[self translatesAutoresizingMaskIntoConstraints]];

        // Trying to fix not ready view bug (or running condition)
        view._appearance = self._appearance;
        view._theme      = self._theme;

        if (view._themeState == CPThemeStateNormal)
            view._themeState = self._themeState;

        view._themeAttributes = self._themeAttributes;
        view._themeClass      = [theClass themeClass];

        [view _loadThemeAttributes];

        [_superview replaceSubview:self with:view];
        _replacementView = view;

        var backgroundColor = [self backgroundColor];

        if (backgroundColor)
            [view setBackgroundColor:backgroundColor];
// MARK: -
// MARK: ConstraintBasedLayout
        [view _setInternalConstraints:[self _internalConstraints]];
        [view _setHuggingPriorities:[self _huggingPriorities]];
        [view _setCompressionPriorities:[self _compressionPriorities]];
    }

    return view;
}

@end
