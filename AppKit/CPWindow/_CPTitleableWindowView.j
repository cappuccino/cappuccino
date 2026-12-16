/*
 * _CPTitleableWindowView.j
 * AppKit
 *
 * Created by Alexander Ljungberg.
 * Copyright 2012, SlevenBits Ltd.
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
@import "_CPWindowView.j"


@implementation _CPTitleableWindowView : _CPWindowView
{
    CPTextField _titleField;
    int         _minimumTitleFieldSize;
    int         _titleBarHeight;
}

+ (int)titleBarHeight
{
    var titleBarHeight = [[CPTheme defaultTheme] valueForAttributeWithName:@"title-bar-height" forClass:[self class]];

    /*
        2026-11-30: without a default theme, or with a theme that sets no title bar height,
        this method returned nil. The frame and content rect conversions then gave the
        window no title bar, and the content view started at the top of the window. The
        cause: the method read only the theme and ignored the default value that the
        class and its superclasses declare in +themeAttributes. It now uses that default,
        as a view does for its other theme attributes.
    */
    for (var theClass = self; titleBarHeight == nil && theClass && theClass !== [CPObject class]; theClass = [theClass superclass])
        titleBarHeight = [[theClass themeAttributes] objectForKey:@"title-bar-height"];

    return titleBarHeight;
}

+ (CGRect)contentRectForFrameRect:(CGRect)aFrameRect
{
    var contentRect = [super contentRectForFrameRect:aFrameRect],
        titleBarHeight = [self titleBarHeight];

    contentRect.origin.y += titleBarHeight;
    contentRect.size.height -= titleBarHeight;

    return contentRect;
}

+ (CGRect)frameRectForContentRect:(CGRect)aContentRect
{
    var frameRect = [super frameRectForContentRect:aContentRect],
        titleBarHeight = [self titleBarHeight];

    frameRect.origin.y -= titleBarHeight;
    frameRect.size.height += titleBarHeight;

    return frameRect;
}

- (id)initWithFrame:(CGRect)aFrame styleMask:(unsigned)aStyleMask
{
    self = [super initWithFrame:aFrame styleMask:aStyleMask];

    if (self)
    {
        // We cache some values for optimization
        _titleBarHeight = [[self class] titleBarHeight];

        var titleMargin = [self currentValueForThemeAttribute:@"title-margin"];

        _titleField = [[CPTextField alloc] initWithFrame:CGRectMakeZero()];
// MARK: -
// MARK: ConstraintBasedLayout
        [_titleField setIdentifier:@"titleField"];

        [_titleField setHitTests:NO];
        [_titleField setStringValue:@"Untitled"];
        [_titleField sizeToFit];
        [_titleField setAutoresizingMask:CPViewWidthSizable];
        [self setTitle:@""];

        [self _layoutTheme];

        [_titleField setFrame:CGRectMake(titleMargin, 3.0, CGRectGetWidth([self bounds]) - 2 * titleMargin, CGRectGetHeight([_titleField frame]))];

        [self addSubview:_titleField];

        [self setNeedsLayout];
    }

    return self;
}

- (void)setTitle:(CPString)aTitle
{
    [_titleField setStringValue:aTitle];

    _minimumTitleFieldSize = [_titleField _minimumFrameSize].width;
}

- (void)tile
{
    [super tile];

    var theWindow = [self window],
        bounds = [self bounds],
        width = CGRectGetWidth(bounds),
        titleMargin = [self currentValueForThemeAttribute:@"title-margin"];

    /*
        The title margin is read from the theme at each tile, so the title follows a
        change of theme. It was copied when the view was made, so the title kept the
        old theme's margin.

        The vertical alignment of the title is set by the theme, so just give it all
        available space. By default the title will vertically centre within.
    */
    [_titleField setFrame:CGRectMake(titleMargin, 0, width - 2 * titleMargin, _titleBarHeight)];
}

-(void)_layoutTheme
{
    [self setBackgroundColor:[self valueForThemeAttribute:@"bezel-color"]];

    if (!_titleField)
        return;

    [_titleField setTextColor:[self currentValueForThemeAttribute:@"title-text-color"]];
    [_titleField setFont:[self currentValueForThemeAttribute:@"title-font"]];
    [_titleField setAlignment:[self currentValueForThemeAttribute:@"title-alignment"]];
    [_titleField setVerticalAlignment:[self currentValueForThemeAttribute:@"title-vertical-alignment"]];
    [_titleField setLineBreakMode:[self currentValueForThemeAttribute:@"title-line-break-mode"]];
    [_titleField setTextShadowColor:[self currentValueForThemeAttribute:@"title-text-shadow-color"]];
    [_titleField setTextShadowOffset:[self currentValueForThemeAttribute:@"title-text-shadow-offset"]];
}

- (void)setValue:(id)aValue forThemeAttribute:(CPString)aName
{
    [super setValue:aValue forThemeAttribute:aName];

    [self _layoutTheme];
}

- (void)setValue:(id)aValue forThemeAttribute:(CPString)aName inState:(ThemeState)aState
{
    [super setValue:aValue forThemeAttribute:aName inState:aState];

    if ([self hasThemeState:aState])
        [self _layoutTheme];
}

- (void)setValue:(id)aValue forThemeAttribute:(CPString)aName inStates:(CPArray)states
{
    [super setValue:aValue forThemeAttribute:aName inStates:states];

    if ([self hasThemeStates:states])
        [self _layoutTheme];
}

- (BOOL)setThemeState:(ThemeState)aState
{
    if (![super setThemeState:aState])
        return NO;

    [self _layoutTheme];

    return YES;
}

- (BOOL)unsetThemeState:(ThemeState)aState
{
    if (![super unsetThemeState:aState])
        return NO;

    [self _layoutTheme];

    return YES;
}

- (void)objectDidChangeTheme
{
    [super objectDidChangeTheme];

    if (_themeAttributes)
        [self _layoutTheme];
}

- (CGSize)_minimumResizeSize
{
    var size = [super _minimumResizeSize];

    size.height += [[self class] titleBarHeight];
    return size;
}

- (int)bodyOffset
{
    return [self contentRectForFrameRect:[self frame]].origin.y;
}

@end
