/*
 * CPTextField.j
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

@import "CPControl.j"
@import "CPStringDrawing.j"
@import "CPCompatibility.j"
@import "CPText.j"
@import "CPWindow_Constants.j"
@import "_CPImageAndTextView.j"

@class CPMenuItem
@class CPPasteboard
@class CPScrollView

@global CPApp
@global CPStringPboardType
@global CPCursor

@global document

@protocol CPTextFieldDelegate <CPControlTextEditingDelegate>

@end

var CPTextFieldDelegate_control_didFailToFormatString_errorDescription_ = 1 << 1,
    CPTextFieldDelegate_controlTextDidBeginEditing_                     = 1 << 2,
    CPTextFieldDelegate_controlTextDidChange_                           = 1 << 3,
    CPTextFieldDelegate_controlTextDidEndEditing_                       = 1 << 4,
    CPTextFieldDelegate_controlTextDidFocus_                            = 1 << 5,
    CPTextFieldDelegate_controlTextDidBlur_                             = 1 << 6;


@typedef CPTextFieldBezelStyle
CPTextFieldSquareBezel          = 0;    /*! A textfield bezel with squared corners. */
CPTextFieldRoundedBezel         = 1;    /*! A textfield bezel with rounded corners. */

CPTextFieldDidFocusNotification = @"CPTextFieldDidFocusNotification";
CPTextFieldDidBlurNotification  = @"CPTextFieldDidBlurNotification";

var CPTextFieldDOMCurrentElement = nil,
    CPTextFieldDOMTextAreaElement = nil,
    CPTextFieldDOMStandardInputElement = nil,
    CPTextFieldDOMPasswordInputElement = nil,
    CPTextFieldInputOwner = nil,
    CPTextFieldTextDidChangeValue = nil,
    CPTextFieldInputResigning = NO,
    CPTextFieldInputDidBlur = NO,
    CPTextFieldInputIsActive = NO,
    CPTextFieldCachedSelectStartFunction = nil,
    CPTextFieldCachedDragFunction = nil,
    CPTextFieldBlurHandler = nil,
    CPTextFieldInputFunction = nil,
    CPTexFieldCurrentCSSSelectableField = nil,
    CPTextFieldLastValidationFailureEvent = nil,
    CPTextFieldLastValidationFailureString = nil,
    CPTextFieldLastValidationFailureField = nil,
    CPTextFieldLastValidationFailureResult = NO;

var CPSecureTextFieldCharacter = "\u2022";

function CPTextFieldBlurFunction(anEvent, owner, domElement, inputElement, resigning, didBlurRef)
{
    if (owner && domElement != inputElement.parentNode)
        return;

    var ownerWindow = [owner window];

    if (!resigning && [ownerWindow isKeyWindow] && [ownerWindow firstResponder] === owner)
    {
        /*
        Previously we had code here which would force the input to regain focus if the input lost focus without the CPTextField having actually lost first responder status. This typically happened because the user clicked away from the input in the browser, without clicking on something that could become the first responder. In the browser, clicking outside of an input blurs it, but in Cocoa and Cappuccino it does not (unless you actually click something that will become the first responder).

        That refocusing code has now been removed because we simply prevent the default action on clicks in the browser instead, which combined with the fix in 58d5d7d7, successfully prevents unintentional focus loss in (at least) Safari 9.1.1, Chrome 51 and Safari for iOS 9.3 when you click outside of a text field.

        Now we can still lose focus unexpectedly: this is when the 'done' button is tapped on the virtual keyboard of a mobile device. In this case we actually do want to resign first responder status, because that is what the done button should do (and if we did not the keyboard would go away and then immediately come back which looks dumb and isn't what the user wanted).
        */
        [ownerWindow makeFirstResponder:nil];
    }

    CPTextFieldHandleBlur(anEvent, @ref(owner));
    @deref(didBlurRef) = YES;

    return true;
}

function CPTextFieldHandleBlur(anEvent, ownerRef)
{
    @deref(ownerRef) = nil;

    [[CPRunLoop currentRunLoop] limitDateForMode:CPDefaultRunLoopMode];
}

function _CPTextFieldDetachInputElement(anElement)
{
    if (!anElement || !anElement.parentNode)
        return;

    var wasResigning = CPTextFieldInputResigning;
    CPTextFieldInputResigning = YES;

    try
    {
        anElement.parentNode.removeChild(anElement);
    }
    catch (e)
    {
        // Bereits durch einen Blur-Handler entfernt – nichts zu tun.
    }

    CPTextFieldInputResigning = wasResigning;
    CPTextFieldInputDidBlur = NO;
}

@implementation CPString (CPTextFieldAdditions)

/*!
    Returns the string (\c self).
*/
- (CPString)string
{
    return self;
}

@end

CPTextFieldStateRounded     = CPThemeState("rounded");
CPTextFieldStatePlaceholder = CPThemeState("placeholder");

/*!
    @ingroup appkit
    This control displays editable text in a Cappuccino application.
*/
@implementation CPTextField : CPControl
{
    BOOL                        _isEditing;

    BOOL                        _isEditable;
    BOOL                        _isSelectable;
    BOOL                        _isSecure;
    BOOL                        _willBecomeFirstResponderByClick;
    BOOL                        _invokedByUserEvent;
    CPRange                     _contextMenuSelectedRange;

    BOOL                        _drawsBackground;

    CPColor                     _textFieldBackgroundColor;

    CPString                    _placeholderString;
    CPString                    _stringValue;

    id <CPTextFieldDelegate>    _delegate;
    unsigned                    _implementedDelegateMethods;

    // NS-style Display Properties
    CPTextFieldBezelStyle       _bezelStyle;
    BOOL                        _isBordered;
    BOOL                        _usesSingleLineMode;
    BOOL                        _wraps;
    BOOL                        _scrolls;
}

+ (Class)_binderClassForBinding:(CPString)aBinding
{
    if (aBinding === CPValueBinding)
        return [_CPTextFieldValueBinder class];
    else if ([aBinding hasPrefix:CPDisplayPatternValueBinding])
        return [_CPTextFieldPatternValueBinder class];
    else if ([aBinding hasPrefix:CPEditableBinding])
        return [CPMultipleValueAndBinding class];

    return [super _binderClassForBinding:aBinding];
}

/*
    2026-12-01: the constructors without a theme passed the active theme to the ones with a
    theme, which set it on the field. A theme set on a view is kept, not inherited, so the
    field would keep the theme in force when it was made through every later theme switch.
    They now pass nil, and a field made without a theme inherits its theme. A non-nil theme is
    set on the field.
*/
+ (CPTextField)textFieldWithStringValue:(CPString)aStringValue placeholder:(CPString)aPlaceholder width:(float)aWidth
{
    return [self textFieldWithStringValue:aStringValue placeholder:aPlaceholder width:aWidth theme:nil];
}

+ (CPTextField)textFieldWithStringValue:(CPString)aStringValue placeholder:(CPString)aPlaceholder width:(float)aWidth theme:(CPTheme)aTheme
{
    var theme     = aTheme || [CPTheme defaultTheme],
        minSize   = theme ? [theme valueForAttributeWithName:@"min-size" forClass:CPTextField] : CGSizeMake(0,0),
        textField = [[self alloc] initWithFrame:CGRectMake(0.0, 0.0, aWidth, minSize.height)];

    if (aTheme)
        [textField setTheme:aTheme];
    [textField setStringValue:aStringValue];
    [textField setPlaceholderString:aPlaceholder];
    [textField setBordered:YES];
    [textField setBezeled:YES];
    [textField setEditable:YES];

    [textField sizeToFit];

    return textField;
}

+ (CPTextField)roundedTextFieldWithStringValue:(CPString)aStringValue placeholder:(CPString)aPlaceholder width:(float)aWidth
{
    return [self roundedTextFieldWithStringValue:aStringValue placeholder:aPlaceholder width:aWidth theme:nil];
}

+ (CPTextField)roundedTextFieldWithStringValue:(CPString)aStringValue placeholder:(CPString)aPlaceholder width:(float)aWidth theme:(CPTheme)aTheme
{
    var theme     = aTheme || [CPTheme defaultTheme],
        minSize   = theme ? [theme valueForAttributeWithName:@"min-size" forClass:CPTextField] : CGSizeMake(0,0),
        textField = [[self alloc] initWithFrame:CGRectMake(0.0, 0.0, aWidth, minSize.height)];

    if (aTheme)
        [textField setTheme:aTheme];
    [textField setStringValue:aStringValue];
    [textField setPlaceholderString:aPlaceholder];
    [textField setBezelStyle:CPTextFieldRoundedBezel];
    [textField setBordered:YES];
    [textField setBezeled:YES];
    [textField setEditable:YES];

    [textField sizeToFit];

    return textField;
}

+ (CPTextField)labelWithTitle:(CPString)aTitle
{
    return [self labelWithTitle:aTitle theme:[CPTheme defaultTheme]];
}

+ (CPTextField)labelWithTitle:(CPString)aTitle theme:(CPTheme)aTheme
{
    var textField = [[self alloc] init];

    [textField setStringValue:aTitle];
    [textField sizeToFit];

    return textField;
}

+ (CPString)defaultThemeClass
{
    return "textfield";
}

+ (CPDictionary)themeAttributes
{
    return @{
            @"bezel-inset": CGInsetMakeZero(),
            @"content-inset": CGInsetMake(1.0, 0.0, 0.0, 0.0),
            @"bezel-color": [CPNull null],
            @"min-size": CGSizeMake(0, 29),
            @"background-inset": CGInsetMakeZero()
        };
}


// MARK: -
// MARK: Control Size

- (void)setControlSize:(CPControlSize)aControlSize
{
    [super setControlSize:aControlSize];

    if ([self isBezeled])
        [self _sizeToControlSize];
}


// MARK: -

- (DOMElement)_inputElement
{
    if (!CPDOMAvailable) return nil;

    if (!CPTextFieldDOMTextAreaElement)
    {
        CPTextFieldDOMTextAreaElement                  = document.createElement("textarea");
        CPTextFieldDOMTextAreaElement.style.position   = "absolute";
        CPTextFieldDOMTextAreaElement.style.border     = "0px";
        CPTextFieldDOMTextAreaElement.style.padding    = "0px";
        CPTextFieldDOMTextAreaElement.style.margin     = "0px";
        CPTextFieldDOMTextAreaElement.style.background = "transparent";
        CPTextFieldDOMTextAreaElement.style.outline    = "none";
        CPTextFieldDOMTextAreaElement.style.resize     = "none";
        CPTextFieldDOMTextAreaElement.style.overflow   = "hidden";
        CPTextFieldDOMTextAreaElement.spellcheck       = NO;
    }

    if (!CPTextFieldDOMStandardInputElement)
    {
        CPTextFieldDOMStandardInputElement                  = document.createElement("input");
        CPTextFieldDOMStandardInputElement.style.position   = "absolute";
        CPTextFieldDOMStandardInputElement.style.border     = "0px";
        CPTextFieldDOMStandardInputElement.style.padding    = "0px";
        CPTextFieldDOMStandardInputElement.style.margin     = "0px";
        CPTextFieldDOMStandardInputElement.style.whiteSpace = "pre";
        CPTextFieldDOMStandardInputElement.style.background = "transparent";
        CPTextFieldDOMStandardInputElement.style.outline    = "none";
        CPTextFieldDOMStandardInputElement.spellcheck       = NO;
    }

    if (!CPTextFieldDOMPasswordInputElement)
    {
        CPTextFieldDOMPasswordInputElement                  = document.createElement("input");
        CPTextFieldDOMPasswordInputElement.style.position   = "absolute";
        CPTextFieldDOMPasswordInputElement.style.border     = "0px";
        CPTextFieldDOMPasswordInputElement.style.padding    = "0px";
        CPTextFieldDOMPasswordInputElement.style.margin     = "0px";
        CPTextFieldDOMPasswordInputElement.style.whiteSpace = "pre";
        CPTextFieldDOMPasswordInputElement.style.background = "transparent";
        CPTextFieldDOMPasswordInputElement.style.outline    = "none";
        CPTextFieldDOMPasswordInputElement.type             = "password";
        CPTextFieldDOMPasswordInputElement.spellcheck       = NO;
    }

    if (!CPTextFieldBlurHandler)
    {
        CPTextFieldBlurHandler = function(anEvent)
        {
            return CPTextFieldBlurFunction(
                        anEvent,
                        CPTextFieldInputOwner,
                        CPTextFieldInputOwner ? CPTextFieldInputOwner._DOMElement : nil,
                        CPTextFieldDOMCurrentElement,
                        CPTextFieldInputResigning,
                        @ref(CPTextFieldInputDidBlur));
        };
    }

    if (!CPTextFieldInputFunction)
    {
        if (!CPFeatureIsCompatible(CPInputOnInputEventFeature))
            return;

        CPTextFieldInputFunction = function(anEvent)
        {
            if (!CPTextFieldInputOwner)
                return;

            var cappEvent = [CPEvent keyEventWithType:CPKeyUp
                                             location:CGPointMakeZero()
                                        modifierFlags:0
                                            timestamp:[CPEvent currentTimestamp]
                                         windowNumber:[[CPApp keyWindow] windowNumber]
                                              context:nil
                                           characters:nil
                          charactersIgnoringModifiers:nil
                                            isARepeat:NO
                                              keyCode:nil
                                          isActionKey:NO];

            [CPTextFieldInputOwner keyUp:cappEvent];

            [[CPRunLoop currentRunLoop] limitDateForMode:CPDefaultRunLoopMode];
        };

        CPTextFieldDOMPasswordInputElement.oninput = CPTextFieldInputFunction;
        CPTextFieldDOMPasswordInputElement.onblur = CPTextFieldBlurHandler;

        CPTextFieldDOMStandardInputElement.oninput = CPTextFieldInputFunction;
        CPTextFieldDOMPasswordInputElement.onblur = CPTextFieldBlurHandler;

        CPTextFieldDOMTextAreaElement.oninput = CPTextFieldInputFunction;
        CPTextFieldDOMTextAreaElement.onblur = CPTextFieldBlurHandler;
    }


    if ([self isSecure])
        CPTextFieldDOMCurrentElement = CPTextFieldDOMPasswordInputElement;
    else if (_usesSingleLineMode)
        CPTextFieldDOMCurrentElement = CPTextFieldDOMStandardInputElement;
    else
        CPTextFieldDOMCurrentElement = CPTextFieldDOMTextAreaElement;

    return CPTextFieldDOMCurrentElement;
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    if (self)
    {
        [self setStringValue:@""];
        [self setPlaceholderString:@""];

        _sendActionOn = CPKeyUpMask | CPKeyDownMask;
    }

    return self;
}

// MARK: Controlling Editability and Selectability

/*!
    Sets whether or not the receiver text field can be edited. If NO, any
    ongoing edit is ended.
*/
- (void)setEditable:(BOOL)shouldBeEditable
{
    if (_isEditable === shouldBeEditable)
        return;

    _isEditable = shouldBeEditable;

    if (shouldBeEditable)
        _isSelectable = YES;

    if (_isEditable)
        [self setThemeState:CPThemeStateEditable];
    else
        [self unsetThemeState:CPThemeStateEditable];

    [self _defaultContentPrioritiesDidChange];
    [self invalidateIntrinsicContentSize];

    // We only allow first responder status if the field is enabled, and editable or selectable.
    if (!(shouldBeEditable && ![self isSelectable]) && [[self window] firstResponder] === self)
        [[self window] makeFirstResponder:nil];

    if (shouldBeEditable)
        [self setThemeState:CPThemeStateEditable];
    else
        [self unsetThemeState:CPThemeStateEditable];

    [self updateTrackingAreas];
}

/*!
    Returns \c YES if the textfield is currently editable by the user.
*/
- (BOOL)isEditable
{
    return _isEditable;
}

/*!
    Sets whether the field reacts to events. If NO, any ongoing edit is
    ended.
*/
- (void)setEnabled:(BOOL)shouldBeEnabled
{
    [super setEnabled:shouldBeEnabled];

    // We only allow first responder status if the field is enabled.
    if (!shouldBeEnabled && [[self window] firstResponder] === self)
        [[self window] makeFirstResponder:nil];

    [self updateTrackingAreas];
}

/*!
    Sets whether the field's text is selectable by the user.
    @param aFlag \c YES makes the text selectable
*/
- (void)setSelectable:(BOOL)aFlag
{
    _isSelectable = aFlag;

    [self updateTrackingAreas];
}

/*!
    Returns \c YES if the field's text is selectable by the user.
*/
- (BOOL)isSelectable
{
    return _isSelectable;
}

/*!
    Sets whether the field's text is secure.
    @param aFlag \c YES makes the text secure
*/
- (void)setSecure:(BOOL)aFlag
{
    _isSecure = aFlag;
}

/*!
    Returns \c YES if the field's text is secure (password entry).
*/
- (BOOL)isSecure
{
    return _isSecure;
}

// Setting the Bezel Style
/*!
    Sets whether the textfield will have a bezeled border.
    @param shouldBeBezeled \c YES means the textfield will draw a bezeled border
*/
- (void)setBezeled:(BOOL)shouldBeBezeled
{
    if (shouldBeBezeled)
        [self setThemeState:CPThemeStateBezeled];
    else
        [self unsetThemeState:CPThemeStateBezeled];
// MARK: -
// MARK: ConstraintBasedLayout
    [self invalidateIntrinsicContentSize];
}

/*!
    Returns \c YES if the textfield draws a bezeled border.
*/
- (BOOL)isBezeled
{
    return [self hasThemeState:CPThemeStateBezeled];
}

/*!
    Sets the textfield's bezel style.
    @param aBezelStyle the constant for the desired bezel style
*/
- (void)setBezelStyle:(CPTextFieldBezelStyle)aBezelStyle
{
    var shouldBeRounded = aBezelStyle === CPTextFieldRoundedBezel;

    if (shouldBeRounded)
        [self setThemeState:CPTextFieldStateRounded];
    else
        [self unsetThemeState:CPTextFieldStateRounded];
// MARK: -
// MARK: ConstraintBasedLayout
    [self invalidateIntrinsicContentSize];
}

/*!
    Returns the textfield's bezel style.
*/
- (CPTextFieldBezelStyle)bezelStyle
{
    if ([self hasThemeState:CPTextFieldStateRounded])
        return CPTextFieldRoundedBezel;

    return CPTextFieldSquareBezel;
}

/*!
    Sets whether the textfield will have a border drawn.
    @param shouldBeBordered \c YES makes the textfield draw a border
*/
- (void)setBordered:(BOOL)shouldBeBordered
{
    if (shouldBeBordered)
        [self setThemeState:CPThemeStateBordered];
    else
        [self unsetThemeState:CPThemeStateBordered];
// MARK: -
// MARK: ConstraintBasedLayout
    [self invalidateIntrinsicContentSize];
}

/*!
    Returns \c YES if the textfield has a border.
*/
- (BOOL)isBordered
{
    return [self hasThemeState:CPThemeStateBordered];
}

/*!
    Sets whether the textfield will have a background drawn.
    @param shouldDrawBackground \c YES makes the textfield draw a background
*/
- (void)setDrawsBackground:(BOOL)shouldDrawBackground
{
    if (_drawsBackground == shouldDrawBackground)
        return;

    _drawsBackground = shouldDrawBackground;

    [self setNeedsLayout];
    [self setNeedsDisplay:YES];
}

/*!
    Returns \c YES if the textfield draws a background.
*/
- (BOOL)drawsBackground
{
    return _drawsBackground;
}

/*!
    Sets the background color, which is shown for non-bezeled text fields with drawsBackground set to YES
    @param aColor The background color
*/
- (void)setBackgroundColor:(CPColor)aColor
{
    if (_backgroundColor == aColor)
        return;

    _textFieldBackgroundColor = aColor;

    [self setNeedsLayout];
    [self setNeedsDisplay:YES];
}

/*!
    Returns the background color.
*/
- (CPColor)backgroundColor
{
    return _textFieldBackgroundColor;
}

/*! @ignore */
- (void)_setUsesSingleLineMode:(BOOL)aFlag
{
    _usesSingleLineMode = aFlag;
}

/*! @ignore */
- (void)_setWraps:(BOOL)aFlag
{
    _wraps = aFlag;
}

/*! @ignore */
- (void)_setScrolls:(BOOL)aFlag
{
    _scrolls = aFlag;
}

/*! @ignore */
- (BOOL)acceptsFirstResponder
{
    return [self isEnabled] && ([self isEditable] || [self isSelectable]) && [self _isWithinUsablePlatformRect];
}

/*! @ignore */
- (BOOL)becomeFirstResponder
{
    if (![self isEnabled] || ![super becomeFirstResponder])
        return NO;

    // As long as we are the first responder we need to monitor the key status of our window.
    [self _setObserveWindowKeyNotifications:YES];

    _isEditing = NO;

    if ([[self window] isKeyWindow] && [self isEditable])
        return [self _becomeFirstKeyResponder];

    return YES;
}

/*
    A text field can be the first responder without necessarily being the focus of keyboard input. For example, it might be the first responder of window A but window B is the main and key window. It's important we don't put a focused input field into a text field in a non-key window, even if that field is the first responder, because the key window might also have a first responder text field which the user will expect to receive keyboard input.

    Since a first responder but non-key window text field can't receive input it should not even look like an active text field (Cocoa has a "slightly active" text field look it uses when another window is the key window, but Cappuccino doesn't today.)

    It's also possible for a text field to be non-editable but selectable in which case it can also become the first responder -
    this is what allows text to be copied from it.
*/
- (BOOL)_becomeFirstKeyResponder
{
    // If the text field is still not completely on screen, refuse to become
    // first responder, because the browser will scroll it into view out of our control.
    if (![self _isWithinUsablePlatformRect])
        return NO;

    // A selectable but non-editable text field may be the first responder, but never the
    // first key responder (first key responder indicating editability.)
    if (![self isEditable])
        return NO;

    [self setThemeState:CPThemeStateEditing];

    [self _updatePlaceholderState];

    [self setNeedsLayout];

    _stringValue = [self stringValue];


    if (CPDOMAvailable)
    {
        [self _setCSSStyleForInputElement];

        var element = [self _inputElement];
        element.value = _stringValue;

        if (element.parentNode !== _DOMElement)
        {
            var previousOwner = CPTextFieldInputOwner;

            // Otherwise Chrome will fire the blur during appendChild (NotFoundError).
            _CPTextFieldDetachInputElement(element);

            try
            {
                _DOMElement.appendChild(element);
            }
            catch (e)
            {
                // Race with the Blur-Handler: retry once and yield silently.
                _CPTextFieldDetachInputElement(element);

                try
                {
                    _DOMElement.appendChild(element);
                }
                catch (e2)
                {
                    [self unsetThemeState:CPThemeStateEditing];
                    [self _updatePlaceholderState];
                    [self setNeedsLayout];
                    return NO;
                }
            }

            if (previousOwner && previousOwner !== self)
            {
                [previousOwner unsetThemeState:CPThemeStateEditing];
                [previousOwner setNeedsLayout];
            }
        }

        CPTextFieldInputIsActive = YES;

        if (document.attachEvent)
        {
            CPTextFieldCachedSelectStartFunction = [[self window] platformWindow]._DOMBodyElement.onselectstart;
            CPTextFieldCachedDragFunction = [[self window] platformWindow]._DOMBodyElement.ondrag;

            [[self window] platformWindow]._DOMBodyElement.ondrag = function () {};
            [[self window] platformWindow]._DOMBodyElement.onselectstart = function () {};
        }

        CPTextFieldInputOwner = self;

        [[CPRunLoop mainRunLoop] performBlock:function()
        {
            if (CPTextFieldInputOwner !== self)
                return;

            // This will prevent to jump to the focused element
            var previousScrollingOrigin = [self _scrollToVisibleRectAndReturnPreviousOrigin];

            element.focus();

            [self _restorePreviousScrollingOrigin:previousScrollingOrigin];

            // Select the text if the textfield became first responder through keyboard interaction
            if (!_willBecomeFirstResponderByClick)
            {
                [self _selectText:self immediately:YES];
            }
            else
            {
                var x            = [self convertPointFromBase:[[CPApp currentEvent] locationInWindow]].x,
                    contentInset = [self currentValueForThemeAttribute:@"content-inset"],
                    text         = [self stringValue],
                    font         = [self font];

                switch ([self alignment]) {
                    case CPCenterTextAlignment:

                        var contentWidth = [self bounds].size.width - contentInset.left - contentInset.right,
                            textWidth    = [text sizeWithFont:font].width;

                        x -= (contentWidth - textWidth) / 2 + contentInset.left;

                        break;

                    case CPRightTextAlignment:

                        var contentWidth = [self bounds].size.width - contentInset.left - contentInset.right,
                            textWidth    = [text sizeWithFont:font].width;

                        x -= (contentWidth - textWidth) + contentInset.left;

                        break;

                    default: // CPLeftTextAlignment, CPJustifiedTextAlignment, CPNaturalTextAlignment

                        x -= contentInset.left;

                        break;
                }

                var position = [CPPlatformString charPositionOfString:text withFont:font forPoint:CGPointMake(x, 0)];

                [self setSelectedRange:CPMakeRange(position, 0)];
            }

            _willBecomeFirstResponderByClick = NO;

            [self textDidFocus:[CPNotification notificationWithName:CPTextFieldDidFocusNotification object:self userInfo:nil]];
        } argument:nil order:0 modes:[CPDefaultRunLoopMode]];
    }

    return YES;
}

/*!
    Set the selection css style for the DOM element of the textField
    @ignore
*/
- (void)_setEnableCSSSelection:(BOOL)shouldEnable
{
    if (!CPDOMAvailable)
        return;

    if (CPTexFieldCurrentCSSSelectableField)
        CPTexFieldCurrentCSSSelectableField._DOMElement.style[CPBrowserStyleProperty(@"user-select")] = @"none";

    CPTexFieldCurrentCSSSelectableField = self;
    _DOMElement.style[CPBrowserStyleProperty(@"user-select")] = shouldEnable ? @"text" : @"none";
}

/*
    Returns the CSS string of the text colour for the shared input element, in the receiver's
    effective appearance and current theme state. The shared element is styled when it moves
    into a field, which can happen outside layout, so the method sets the appearance itself.
*/
- (CPString)_inputElementTextColorCSSString
{
    var previousDrawingValues = _CPViewBeginDrawing(self);

    try
    {
        return [[self currentValueForThemeAttribute:@"text-color"] cssString];
    }
    finally
    {
        _CPViewEndDrawing(previousDrawingValues);
    }
}

/*!
    Set the css style for the input element of the textField
    @ignore
*/
- (void)_setCSSStyleForInputElement
{
    if (!CPDOMAvailable)
        return;

    var element       = [self _inputElement],
        font          = [self font],
        lineHeight    = [font defaultLineHeightForFont],
        contentRect   = [self contentRectForBounds:[self bounds]],
        verticalAlign = [self currentValueForThemeAttribute:"vertical-alignment"],
        left          = CGRectGetMinX(contentRect);

    switch (verticalAlign)
    {
        case CPTopVerticalTextAlignment:
            var topPoint = CEIL(CGRectGetMinY(contentRect)) + "px";
            break;

        case CPCenterVerticalTextAlignment:
            var topPoint = CEIL((CGRectGetMidY(contentRect) - (lineHeight / 2))) + "px";
            break;

        case CPBottomVerticalTextAlignment:
            var topPoint = CEIL((CGRectGetMaxY(contentRect) - lineHeight)) + "px";
            break;

        default:
            var topPoint = CEIL(CGRectGetMinY(contentRect)) + "px";
            break;
    }

    /*
        The text colour resolved in the current drawing appearance. The method also runs when
        the field becomes first responder and from -[CPComboBox takeStringValueFromList],
        outside layout, where the drawing appearance is the application's. A named colour
        then took the application's value in a field of another appearance. The colour now
        resolves in the field's appearance.
    */
    element.style.color = [self _inputElementTextColorCSSString];

    switch ([self alignment])
    {
        case CPCenterTextAlignment:
            element.style.textAlign = "center";
            break;

        case CPRightTextAlignment:
            element.style.textAlign = "right";
            break;

        case CPNaturalTextAlignment:
            element.style.textAlign = "";
            break;

        default:
            element.style.textAlign = "left";
    }

    var isTextArea  = element.nodeName.toUpperCase() == "TEXTAREA";

    element.style.zIndex        = 1000;
    element.style.top           = topPoint;
    element.style.lineHeight    = ROUND(lineHeight) + "px";
    element.style.height        = isTextArea ? CGRectGetHeight(contentRect) + "px" : ROUND(lineHeight) + "px";
    element.style.width         = CGRectGetWidth(contentRect) + "px";
    element.style.left          = left + "px";
    element.style.verticalAlign = "top";
    element.style.cursor        = "auto";
    element.style.font          = [font cssString];

    if (isTextArea)
        element.style.whiteSpace = _wraps ? "pre" : "nowrap";
}

/*! @ignore */
- (BOOL)resignFirstResponder
{
    if (CPDOMAvailable)
    {
        // We might have been the first responder without actually editing.
        if (_isEditing && CPTextFieldInputOwner === self)
        {
            var element = [self _inputElement],
                newValue = element.value,
                error = @"";

            if (newValue !== _stringValue)
            {
                [self _setStringValue:newValue];
            }

            // If there is a formatter, always give it a chance to reject the resignation,
            // even if the value has not changed.
            if ([self _valueIsValid:newValue] === NO)
            {
                // This will prevent to jump to the focused element
                var previousScrollingOrigin = [self _scrollToVisibleRectAndReturnPreviousOrigin];

                element.focus();

                [self _restorePreviousScrollingOrigin:previousScrollingOrigin];

                return NO;
            }
        }
    }

    // When we are no longer the first responder we don't worry about the key status of our window anymore.
    [self _setObserveWindowKeyNotifications:NO];

    if ([[self window] isKeyWindow])
        [self _resignFirstKeyResponder];

    _isEditing = NO;

    if ([self isEditable])
    {
        [self textDidEndEditing:[CPNotification notificationWithName:CPControlTextDidEndEditingNotification object:self userInfo:@{"CPTextMovement": [self _currentTextMovement]}]];

        if ([self sendsActionOnEndEditing])
            [self sendAction:[self action] to:[self target]];
    }

    [self textDidBlur:[CPNotification notificationWithName:CPTextFieldDidBlurNotification object:self userInfo:nil]];

    return YES;
}

- (void)_resignFirstKeyResponder
{
    [self unsetThemeState:CPThemeStateEditing];

    // Cache the formatted string
    _stringValue = [self stringValue];

    _willBecomeFirstResponderByClick = NO;

    [self _updatePlaceholderState];
    [self setNeedsLayout];

    if (!CPDOMAvailable) return;

    var element = [self _inputElement];

    CPTextFieldInputResigning = YES;

    if (CPTextFieldInputIsActive)
        element.blur();

    if (!CPTextFieldInputDidBlur)
        CPTextFieldBlurHandler();

    if (element.parentNode == _DOMElement)
    {
        try
        {
            element.parentNode.removeChild(element);
        }
        catch (e)
        {
            // Bereits durch den Blur-Handler entfernt.
        }
    }

    // Previosly, we unflagged CPTextFieldInputDidBlur and CPTextFieldInputResigning before
    // the call to removeChild. This resulted in DOM exceptions in Chrome under certain conditions.
    // See https://stackoverflow.com/questions/21926083/failed-to-execute-removechild-on-node
    // for why we need to unflag CPTextFieldInputDidBlur and CPTextFieldInputResigning
    // only after removing the element.

    CPTextFieldInputDidBlur = NO;
    CPTextFieldInputResigning = NO;

    CPTextFieldInputIsActive = NO;

    if (document.attachEvent)
    {
        [[self window] platformWindow]._DOMBodyElement.ondrag = CPTextFieldCachedDragFunction;
        [[self window] platformWindow]._DOMBodyElement.onselectstart = CPTextFieldCachedSelectStartFunction;

        CPTextFieldCachedSelectStartFunction = nil;
        CPTextFieldCachedDragFunction = nil;
    }
}

- (void)_setObserveWindowKeyNotifications:(BOOL)shouldObserve
{
    if (shouldObserve)
    {
        [[CPNotificationCenter defaultCenter] addObserver:self selector:@selector(_windowDidResignKey:) name:CPWindowDidResignKeyNotification object:[self window]];
        [[CPNotificationCenter defaultCenter] addObserver:self selector:@selector(_windowDidBecomeKey:) name:CPWindowDidBecomeKeyNotification object:[self window]];
    }
    else
    {
        [[CPNotificationCenter defaultCenter] removeObserver:self name:CPWindowDidResignKeyNotification object:[self window]];
        [[CPNotificationCenter defaultCenter] removeObserver:self name:CPWindowDidBecomeKeyNotification object:[self window]];
    }
}

- (void)_removeObservers
{
    if (!_isObserving)
        return;

    [super _removeObservers];
    [self _setObserveWindowKeyNotifications:NO];
}

- (void)_addObservers
{
    if (_isObserving)
        return;

    [super _addObservers];

    if ([[self window] firstResponder] === self)
        [self _setObserveWindowKeyNotifications:YES];
}

- (void)_windowDidResignKey:(CPNotification)aNotification
{
    if (![[self window] isKeyWindow])
        [self _resignFirstKeyResponder];
}

- (void)_windowDidBecomeKey:(CPNotification)aNotification
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    var wind = [self window];

    if ([wind isKeyWindow] && [wind firstResponder] === self)
        if (![self _becomeFirstKeyResponder])
            [wind makeFirstResponder:nil];
}

- (BOOL)_valueIsValid:(CPString)aValue
{
    if (CPDOMAvailable)
    {
        var error = @"";

        if ([self _setStringValue:aValue isNewValue:NO errorDescription:@ref(error)] === NO)
        {
            var acceptInvalidValue = NO;

            if (_implementedDelegateMethods & CPTextFieldDelegate_control_didFailToFormatString_errorDescription_)
            {
                var currentEvent = [CPApp currentEvent];

                if (currentEvent &&
                    CPTextFieldLastValidationFailureField === self &&
                    CPTextFieldLastValidationFailureString === aValue &&
                    CPTextFieldLastValidationFailureEvent === currentEvent)
                {
                    acceptInvalidValue = CPTextFieldLastValidationFailureResult;
                }
                else
                {
                    acceptInvalidValue = [_delegate control:self didFailToFormatString:aValue errorDescription:error];

                    CPTextFieldLastValidationFailureField = self;
                    CPTextFieldLastValidationFailureString = aValue;
                    CPTextFieldLastValidationFailureEvent = currentEvent;
                    CPTextFieldLastValidationFailureResult = acceptInvalidValue;
                }
            }

            if (acceptInvalidValue === NO)
                return NO;
        }
    }

    return YES;
}

/*!
    Text fields require panels to become key window, so this returns \c YES
    if the text field is ready to become the first responder as well.
*/
- (BOOL)needsPanelToBecomeKey
{
    return [self acceptsFirstResponder];
}

/*!
    Only text fields that can become first responder accept first mouse.
*/
- (BOOL)acceptsFirstMouse:(CPEvent)anEvent
{
    return [self acceptsFirstResponder];
}

- (void)_didEdit
{
    if (!_isEditing)
    {
        _isEditing = YES;
        [self textDidBeginEditing:[CPNotification notificationWithName:CPControlTextDidBeginEditingNotification object:self userInfo:nil]];
    }

    [self textDidChange:[CPNotification notificationWithName:CPControlTextDidChangeNotification object:self userInfo:nil]];
}

- (void)mouseDown:(CPEvent)anEvent
{
    if (![self isEnabled])
        return [[self nextResponder] mouseDown:anEvent];

    // Don't track! (ever?)
    if ([self isEditable] && [self isEnabled])
    {
        _willBecomeFirstResponderByClick = YES;
        [[self window] makeFirstResponder:self];
    }
    else if ([self isSelectable])
    {
        [self _setEnableCSSSelection:YES];
        if (document.attachEvent)
        {
            CPTextFieldCachedSelectStartFunction = [[self window] platformWindow]._DOMBodyElement.onselectstart;
            CPTextFieldCachedDragFunction = [[self window] platformWindow]._DOMBodyElement.ondrag;

            [[self window] platformWindow]._DOMBodyElement.ondrag = function () {};
            [[self window] platformWindow]._DOMBodyElement.onselectstart = function () {};
        }
        return [[[anEvent window] platformWindow] _propagateCurrentDOMEvent:YES];
    }
    else
        return [[self nextResponder] mouseDown:anEvent];
}

- (void)mouseUp:(CPEvent)anEvent
{
    if (![self isEnabled] || !([self isSelectable] || [self isEditable]))
        [[self nextResponder] mouseUp:anEvent];
    else if ([self isSelectable])
    {
        if (document.attachEvent)
        {
            [[self window] platformWindow]._DOMBodyElement.ondrag = CPTextFieldCachedDragFunction;
            [[self window] platformWindow]._DOMBodyElement.onselectstart = CPTextFieldCachedSelectStartFunction;

            CPTextFieldCachedSelectStartFunction = nil;
            CPTextFieldCachedDragFunction = nil;
        }

        // TODO clickCount === 2 should select the clicked word.

        if ([[CPApp currentEvent] clickCount] === 3)
        {
            [self selectText:nil];
            return;
        }

        return [[[anEvent window] platformWindow] _propagateCurrentDOMEvent:YES];
    }
}

/*!
    Returns the standard context menu of an editable or selectable text field: Cut, Copy and
    Select All. There is no Paste item: the browser allows a page to read the system clipboard
    outside its own clipboard events only after a confirmation, so pasting stays with the key
    equivalent and the browser's Edit menu. Each call returns a new menu, which an application
    can extend and set with -setMenu:.
*/
+ (CPMenu)defaultMenu
{
    var menu = [CPMenu new];

    // FIXME I18N
    [menu addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
    [menu addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [menu addItem:[CPMenuItem separatorItem]];
    [menu addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];

    return menu;
}

/*!
    Returns the menu the receiver shows for a right click. A menu set with -setMenu: comes first.
    Otherwise an enabled field that is editable or selectable shows +defaultMenu, aimed at the
    receiver. A data view of a table view shows no menu of its own, so that the table view's menu
    stays available.
*/
- (CPMenu)menuForEvent:(CPEvent)anEvent
{
    var menu = [self _contextMenu];

    if (menu)
        return menu;

    if (![self isEnabled] || !([self isEditable] || [self isSelectable]) || [self hasThemeState:CPThemeStateTableDataView])
        return nil;

    menu = [[self class] defaultMenu];

    /*
        The field's selection is gone by the time a menu item sends its action: in a browser test
        Copy found an empty selection and copied nothing, though the menu had enabled it. The
        selection is kept here and restored before Cut or Copy.
    */
    _contextMenuSelectedRange = [self isEditable] ? CPMakeRangeCopy([self selectedRange]) : nil;

    /*
        The items are enabled here, not by automatic validation, because Cut and Copy also need
        the Clipboard API. Validation through the responder chain would apply that condition to
        the application's Edit menu too, and so block the key equivalents, which work without it.
    */
    [menu setAutoenablesItems:NO];

    var canWriteToSystemClipboard = _CPPasteboardCanWriteToSystemClipboard(),
        items = [menu itemArray];

    for (var i = 0, count = [items count]; i < count; i++)
    {
        var item = items[i],
            action = [item action];

        if ([item isSeparatorItem])
            continue;

        [item setTarget:self];

        var isEnabled = !![self validateUserInterfaceItem:item];

        if (action === @selector(cut:) || action === @selector(copy:))
            isEnabled = isEnabled && canWriteToSystemClipboard;

        [item setEnabled:isEnabled];
    }

    return menu;
}

/*
    Restores the selection the field had when its default context menu opened, when aSender is
    an item of that menu. The kept selection is used once.
*/
- (void)_restoreContextMenuSelectionForSender:(id)aSender
{
    var range = _contextMenuSelectedRange;

    _contextMenuSelectedRange = nil;

    if (!range || range.length < 1 || ![aSender isKindOfClass:[CPMenuItem class]] || [aSender target] !== self)
        return;

    [self setSelectedRange:range];
}

/*
    Returns the context menu set with -setMenu:. A subclass whose -menu answers another menu
    overrides this method.
*/
- (CPMenu)_contextMenu
{
    return [self menu];
}

- (void)rightMouseDown:(CPEvent)anEvent
{
    if ([self menuForEvent:anEvent] || [[self nextResponder] isKindOfClass:CPView])
        [super rightMouseDown:anEvent];
    else
        [[[anEvent window] platformWindow] _propagateContextMenuDOMEvent:YES];
}

- (void)mouseDragged:(CPEvent)anEvent
{
    if (![self isEnabled] || !([self isSelectable] || [self isEditable]))
        [[self nextResponder] mouseDragged:anEvent];
    else if ([self isSelectable])
        return [[[anEvent window] platformWindow] _propagateCurrentDOMEvent:YES];
}

- (void)keyUp:(CPEvent)anEvent
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    if (CPDOMAvailable)
    {
        var newValue = [self _inputElement].value;

        if (newValue !== _stringValue)
        {
            [self _setStringValue:newValue];
            [self _didEdit];
        }

        [[[self window] platformWindow] _propagateCurrentDOMEvent:YES];
    }
}

- (void)keyDown:(CPEvent)anEvent
{
    // Has to be enabled, and it also has to be editable or selectable.
    if (![self isEnabled] || !([self isEditable] || [self isSelectable]))
        return;

    if ([self isEditable] && !_isEditing)
    {
        _isEditing = YES;
        [self textDidBeginEditing:[CPNotification notificationWithName:CPControlTextDidBeginEditingNotification object:self userInfo:nil]];
    }

    // CPTextField uses an HTML input element to take the input so we need to
    // propagate the dom event so the element is updated. This has to be done
    // before interpretKeyEvents: though so individual commands have a chance
    // to override this (escape to clear the text in a search field for example).
    [[[self window] platformWindow] _propagateCurrentDOMEvent:YES];

    // Set a flag so that key handling methods (such as deleteBackward:)
    // know they were invoked from a user event.
    _invokedByUserEvent = !!anEvent._DOMEvent;
    [self interpretKeyEvents:[anEvent]];
    _invokedByUserEvent = NO;

    [[CPRunLoop currentRunLoop] limitDateForMode:CPDefaultRunLoopMode];
}

/*!
    Invoke the action specified by aSelector on the current responder.

    This is implemented by CPResponder and by default it passes any unrecognized
    actions on to the next responder but text fields apparently aren't supposed
    to do that according to this documentation by Apple:

    http://developer.apple.com/mac/library/documentation/cocoa/reference/NSTextInputClient_Protocol/Reference/Reference.html#//apple_ref/occ/intfm/NSTextInputClient/doCommandBySelector:
*/
- (void)doCommandBySelector:(SEL)aSelector
{
    if ([self respondsToSelector:aSelector])
        [self performSelector:aSelector];
}

- (void)insertNewline:(id)sender
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    var newValue = [self _inputElement].value;

    if (newValue !== _stringValue)
    {
        [self _setStringValue:newValue];
        [self _didEdit];
    }

    if ([self _valueIsValid:_stringValue])
    {
        // If _isEditing == YES then the target action can also be called via
        // resignFirstResponder, and it is possible that the target action
        // itself will change this textfield's responder status, so start by
        // setting the _isEditing flag to NO to prevent the target action being
        // called twice (once below and once from resignFirstResponder).
        if (_isEditing)
        {
            _isEditing = NO;
            [self textDidEndEditing:[CPNotification notificationWithName:CPControlTextDidEndEditingNotification object:self userInfo:@{"CPTextMovement": [self _currentTextMovement]}]];
        }

        // If there is no target action, or the sendAction call returns
        // success.
        if (![self action] || [self sendAction:[self action] to:[self target]])
        {
            [self selectAll:nil];
        }
    }

    [[[self window] platformWindow] _propagateCurrentDOMEvent:NO];
}

- (void)insertNewlineIgnoringFieldEditor:(id)sender
{
    [self _insertCharacterIgnoringFieldEditor:CPNewlineCharacter];
}

- (void)insertTabIgnoringFieldEditor:(id)sender
{
    [self _insertCharacterIgnoringFieldEditor:CPTabCharacter];
}

- (void)_insertCharacterIgnoringFieldEditor:(CPString)aCharacter
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    if (!CPDOMAvailable)
        return;

    var oldValue = _stringValue,
        range = [self selectedRange],
        element = [self _inputElement];

    // we don't need to do this in case of textarea
    // or we will end up with 2 carriage returns
    if (aCharacter != CPNewlineCharacter || element.nodeName.toUpperCase() != "TEXTAREA" || !CPFeatureIsCompatible(CPAltEnterTextAreaFeature))
        element.value = [element.value stringByReplacingCharactersInRange:[self selectedRange] withString:aCharacter];

    [self _setStringValue:element.value];

    // NOTE: _stringValue is now the current input element value
    if (oldValue !== _stringValue)
    {
        [self _didEdit];
    }
}

- (void)textDidBlur:(CPNotification)note
{
    // this looks to prevent false propagation of notifications for other objects
    if ([note object] != self)
        return;

    if (_implementedDelegateMethods & CPTextFieldDelegate_controlTextDidBlur_)
        [_delegate controlTextDidBlur:note];

    [[CPNotificationCenter defaultCenter] postNotification:note];
}

- (void)textDidFocus:(CPNotification)note
{
    // this looks to prevent false propagation of notifications for other objects
    if ([note object] !== self)
        return;

    if (_implementedDelegateMethods & CPTextFieldDelegate_controlTextDidFocus_)
        [_delegate controlTextDidFocus:note];

    [[CPNotificationCenter defaultCenter] postNotification:note];
}

- (void)textDidChange:(CPNotification)note
{
    if ([note object] !== self)
        return;

    [self _continuouslyReverseSetBinding];

    if (_implementedDelegateMethods & CPTextFieldDelegate_controlTextDidChange_)
        [_delegate controlTextDidChange:note];

    [super textDidChange:note];
}

- (void)validateEditing
{
    if (!CPDOMAvailable)
        return;

    var element = [self _inputElement];
    
    if (element)
        [self _setStringValue:element.value isNewValue:YES errorDescription:nil];
}

- (void)textDidBeginEditing:(CPNotification)note
{
    //this looks to prevent false propagation of notifications for other objects
    if ([note object] != self)
        return;

    if (_implementedDelegateMethods & CPTextFieldDelegate_controlTextDidBeginEditing_)
        [_delegate controlTextDidBeginEditing:[[CPNotification alloc] initWithName:CPControlTextDidBeginEditingNotification object:self userInfo:@{"CPFieldEditor": [note object]}]];

    [super textDidBeginEditing:note];
}

- (void)textDidEndEditing:(CPNotification)note
{
    //this looks to prevent false propagation of notifications for other objects
    if ([note object] != self)
        return;

    [super textDidEndEditing:note];

    if (_implementedDelegateMethods & CPTextFieldDelegate_controlTextDidEndEditing_)
        [_delegate controlTextDidEndEditing:note];
}

/*!
    Returns the string in the text field.
*/
- (id)objectValue
{
    return [super objectValue];
}

/*
    Sets the internal string value without updating the value in the input element.
    This should only be invoked when the underlying text element's value has changed.
*/
- (BOOL)_setStringValue:(CPString)aValue
{
    return [self _setStringValue:aValue isNewValue:YES errorDescription:nil];
}

/*!
    Sets the internal string value without updating the value in the input element.
    If there is a formatter and formatting fails, returns NO. Otherwise returns YES.
*/
- (BOOL)_setStringValue:(CPString)aValue isNewValue:(BOOL)isNewValue errorDescription:(CPStringRef)anError
{
    _stringValue = aValue;

    var objectValue = aValue,
        formatter = [self formatter],
        result = YES;

    if (formatter)
    {
        var object = nil;

        if ([formatter getObjectValue:@ref(object) forString:aValue errorDescription:anError])
            objectValue = object;
        else
        {
            objectValue = undefined;  // Mark the value as invalid
            result = NO;
        }

        isNewValue |= objectValue !== [super objectValue];
    }

    if (isNewValue)
    {
        [self willChangeValueForKey:@"objectValue"];
        [super setObjectValue:objectValue];
        [self _updatePlaceholderState];
        [self didChangeValueForKey:@"objectValue"];
    }

    return result;
}

- (void)setObjectValue:(id)aValue
{
    [self _setObjectValue:aValue useFormatter:YES];
}

// MARK: ConstraintBasedLayout
- (void)_setObjectValue:(id)aValue useFormatter:(BOOL)useFormatter
{
    var previousStringValue = _stringValue;

    [super setObjectValue:aValue];

    var formatter = [self formatter];

    if (useFormatter && formatter)
    {
        // If there is a formatter, make sure the object value can be formatted successfully
        var formattedString = [self hasThemeState:CPThemeStateEditing] ? [formatter editingStringForObjectValue:aValue] : [formatter stringForObjectValue:aValue];

        if (formattedString == nil)
        {
            var value = nil;

            // Formatting failed, get an "empty" object by formatting an empty string.
            // If that fails, the value is undefined.
            if ([formatter getObjectValue:@ref(value) forString:@"" errorDescription:nil] === NO)
                value = undefined;

            [super setObjectValue:value];
            _stringValue = (value == nil) ? @"" : String(value);
        }
        else
            _stringValue = formattedString;
    }
    else
        _stringValue = [self stringValue];

    if (CPDOMAvailable && (CPTextFieldInputOwner === self || [[self window] firstResponder] === self) && [[self window] isKeyWindow])
        [self _inputElement].value = _stringValue;

    [self _updatePlaceholderState];

// MARK: -
// MARK: ConstraintBasedLayout
    if (_stringValue !== previousStringValue)
        [self invalidateIntrinsicContentSize];
}

- (void)_updatePlaceholderState
{
    if (!_stringValue || _stringValue.length === 0)
        [self setThemeState:CPTextFieldStatePlaceholder];
    else
        [self unsetThemeState:CPTextFieldStatePlaceholder];
}

/*!
    Sets a placeholder string for the receiver.  The placeholder is displayed until editing begins,
    and after editing ends, if the text field has an empty string value
*/
- (void)setPlaceholderString:(CPString)aStringValue
{
    if (_placeholderString === aStringValue)
        return;

    _placeholderString = aStringValue;

    // Only update things if we need to show the placeholder
    if ([self hasThemeState:CPTextFieldStatePlaceholder])
    {
        [self setNeedsLayout];
        [self setNeedsDisplay:YES];
    }
// MARK: -
// MARK: ConstraintBasedLayout
    [self invalidateIntrinsicContentSize];
}

/*!
    Returns the receiver's placeholder string
*/
- (CPString)placeholderString
{
    return _placeholderString;
}

/*!
    For non-bezeled text fields (typically a label), sizeToFit has two behaviors, depending
    on the line break mode of the receiver.

    For non-bezeled receivers with a non-wrapping line break mode, sizeToFit will change the frame of the
    receiver to perfectly fit the current text in stringValue in the current font, respecting
    the current theme value for content-inset. For receivers with a wrapping line break mode,
    sizeToFit will wrap the text within the current width (respecting the current content-inset),
    so it will ONLY change the HEIGHT.

    For bezeled text fields (typically editable fields), sizeToFit will ONLY change the HEIGHT
    of the text field. It will not change the width of the text field. sizeToFit will attempt to
    change the height to fit a single line of text, respecting the current theme values for min-size,
    max-size and content-inset.

    The logic behind this decision is that most of the time you do not know what content will be placed
    in a bezeled text field, so you want to just choose a fixed width and leave it at that size.
    However, since you don't know how tall it needs to be if you change the font, sizeToFit will still be
    useful for making the textfield an appropriate height.
*/
- (void)sizeToFit
{
    [self setFrameSize:[self _minimumFrameSize]];
}

- (CGSize)_minimumFrameSize
{
    var frameSize = [self frameSize],
        contentInset = [self currentValueForThemeAttribute:@"content-inset"],
        minSize = [self currentValueForThemeAttribute:@"min-size"],
        maxSize = [self currentValueForThemeAttribute:@"max-size"],
        lineBreakMode = [self lineBreakMode],
        text = (_stringValue || @" "),
        textSize = CGSizeMakeCopy(frameSize),
        font = [self font];

    textSize.width -= contentInset.left + contentInset.right;
    textSize.height -= contentInset.top + contentInset.bottom;

    if (frameSize.width !== 0 &&
        ![self isBezeled]     &&
        (lineBreakMode === CPLineBreakByWordWrapping || lineBreakMode === CPLineBreakByCharWrapping))
    {
        textSize = [text sizeWithFont:font inWidth:textSize.width];
    }
    else
    {
        textSize = [text sizeWithFont:font];

        // Account for possible fractional pixels at right edge
        textSize.width += 1;
    }

    // Account for possible fractional pixels at bottom edge
    textSize.height += 1;

    frameSize.height = textSize.height + contentInset.top + contentInset.bottom;

    if ([self isBezeled])
    {
        frameSize.height = MAX(frameSize.height, minSize.height);

        if (maxSize.width > 0.0)
            frameSize.width = MIN(frameSize.width, maxSize.width);

        if (maxSize.height > 0.0)
            frameSize.height = MIN(frameSize.height, maxSize.height);
    }
    else
        frameSize.width = textSize.width + contentInset.left + contentInset.right;

    frameSize.width = MAX(frameSize.width, minSize.width);

    return frameSize;
}

/*!
    Make the receiver the first responder and select all the text in the field.
*/
- (void)selectText:(id)sender
{
    [self _selectText:sender immediately:NO];
}

- (void)_selectText:(id)sender immediately:(BOOL)immediately
{
    // Selecting the text in a field makes it the first responder
    if ([self isEditable] || [self isSelectable])
    {
        var wind = [self window];

        if (CPDOMAvailable)
        {
            if ([self isEditable])
            {
                var element = [self _inputElement];

                if ([wind firstResponder] === self)
                {
                    if (immediately)
                        element.select();
                    else
                        [[CPRunLoop mainRunLoop] performBlock:function(){ element.select(); } argument:nil order:0 modes:[CPDefaultRunLoopMode]];
                }
                else if (wind != nil && [wind makeFirstResponder:self])
                    [self _selectText:sender immediately:immediately];
            }
            else
            {
                [self setSelectedRange:CPMakeRange(0, _stringValue.length)];
            }
        }
        else
        {
            // Even if we can't actually select the text we need to preserve the first
            // responder side effect.
            if (wind != nil && [wind firstResponder] !== self)
                [wind makeFirstResponder:self];
        }
    }

}

- (void)copy:(id)sender
{
    // First write to the Cappuccino clipboard.
    var stringToCopy = nil;

    if ([self isEditable])
    {
        [self _restoreContextMenuSelectionForSender:sender];

        var selectedRange = [self selectedRange];

        if (selectedRange.length < 1)
            return;

        stringToCopy = [_stringValue substringWithRange:selectedRange];
    }
    else
    {
        // selectedRange won't work if we're displaying our text using a <div>. Instead we have to ask the browser
        // what's selected and hope it's right in a Cappuccino context as well.
        if (CPDOMAvailable)
        {
            stringToCopy = [[[self window] platformWindow] _selectedText];
        }
    }

    var pasteboard = [CPPasteboard generalPasteboard];

    [pasteboard declareTypes:[CPStringPboardType] owner:nil];
    [pasteboard setString:stringToCopy forType:CPStringPboardType];

    if ([CPPlatform isBrowser])
    {
        // Then also allow the browser to capture the copied text into the system clipboard.
        [[[self window] platformWindow] _propagateCurrentDOMEvent:YES];
    }

    /*
        A key equivalent comes with the browser's own clipboard event, which puts the text on the
        system clipboard. A click on a menu item does not, so the text goes there through the
        asynchronous Clipboard API. Without it, a paste with the key equivalent would insert the
        old contents of the system clipboard.
    */
    if (stringToCopy && [[CPApp currentEvent] type] !== CPKeyDown)
        _CPPasteboardWriteStringToSystemClipboard(stringToCopy, "CPTextField");
}

- (void)cut:(id)sender
{
    if (![self isEnabled])
        return;

    [self copy:sender];

    if (![self isEditable])
        return;

    if (![[CPApp currentEvent] _platformIsEffectingCutOrPaste])
    {
        [self deleteBackward:sender];
    }
    else
    {
        // Allow the browser's standard cut handling. This should also result in the deleteBackward: happening.
        [[[self window] platformWindow] _propagateCurrentDOMEvent:YES];

        // If we don't have an oninput listener, we won't detect the change made by the cut and need to fake a key up "soon".
        if (!CPFeatureIsCompatible(CPInputOnInputEventFeature))
            [CPTimer scheduledTimerWithTimeInterval:0.0 target:self selector:@selector(keyUp:) userInfo:nil repeats:NO];
    }
}

- (void)paste:(id)sender
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    if (![[CPApp currentEvent] _platformIsEffectingCutOrPaste])
    {
        var pasteboard = [CPPasteboard generalPasteboard];

        if (![[pasteboard types] containsObject:CPStringPboardType])
            return;

        [self deleteBackward:sender];

        var selectedRange = [self selectedRange],
            pasteString = [pasteboard stringForType:CPStringPboardType],
            newValue = [_stringValue stringByReplacingCharactersInRange:selectedRange withString:pasteString];

        [self setStringValue:newValue];
        [self _didEdit];
        [self setSelectedRange:CPMakeRange(selectedRange.location + pasteString.length, 0)];
    }
    // If we don't have an oninput listener, we won't detect the change made by the cut and need to fake a key up "soon".
    else
    {
        // Allow the browser's standard paste handling.
        [[[self window] platformWindow] _propagateCurrentDOMEvent:YES];

        if (!CPFeatureIsCompatible(CPInputOnInputEventFeature))
            [CPTimer scheduledTimerWithTimeInterval:0.0 target:self selector:@selector(keyUp:) userInfo:nil repeats:NO];
    }
}

- (CPRange)selectedRange
{
    // TODO Need a way to figure out the selected range if we're not using an input. Need
    // to get whole document selection and somehow see which part is inside of this text field.
    if ([[self window] firstResponder] !== self)
        return CPMakeRange(0, 0);

    if (CPDOMAvailable)
    {
        // we wrap this in try catch because firefox will throw an exception in certain instances
        try
        {
            var inputElement = [self _inputElement],
                selectionStart = inputElement.selectionStart,
                selectionEnd = inputElement.selectionEnd;

            if ([selectionStart isKindOfClass:CPNumber])
                return CPMakeRange(selectionStart, selectionEnd - selectionStart);

            // browsers which don't support selectionStart/selectionEnd (aka IE).
            var theDocument = inputElement.ownerDocument || inputElement.document,
                selectionRange = theDocument.selection.createRange(),
                range = inputElement.createTextRange();

            if (range.inRange(selectionRange))
            {
                range.setEndPoint('EndToStart', selectionRange);
                return CPMakeRange(range.text.length, selectionRange.text.length);
            }
        }
        catch (e)
        {
            // fall through to the return
        }
    }

    return CPMakeRange(0, 0);
}

- (void)setSelectedRange:(CPRange)aRange
{
    if (![[self window] firstResponder] === self)
        return;

    if (!CPDOMAvailable)
        return;

    if (![self isEditable])
    {
        // No input element - selectable text field only.
        var contentView = [self layoutEphemeralSubviewNamed:@"content-view"
                                         positioned:CPWindowAbove
                    relativeToEphemeralSubviewNamed:@"bezel-view"];

        if (contentView)
            [contentView setSelectedRange:aRange];
    }
    else
    {
        // Input element
        var inputElement = [self _inputElement];

        try
        {
            if ([inputElement.selectionStart isKindOfClass:CPNumber])
            {
                inputElement.selectionStart = aRange.location;
                inputElement.selectionEnd = CPMaxRange(aRange);
            }
            else
            {
                // browsers which don't support selectionStart/selectionEnd (aka IE).
                var theDocument = inputElement.ownerDocument || inputElement.document,
                    existingRange = theDocument.selection.createRange(),
                    range = inputElement.createTextRange();

                if (range.inRange(existingRange))
                {
                    range.collapse(true);
                    range.move('character', aRange.location);
                    range.moveEnd('character', aRange.length);
                    range.select();
                }
            }
        }
        catch (e)
        {
        }
    }
}

- (void)selectAll:(id)sender
{
    [self selectText:sender];
}

- (void)deleteBackward:(id)sender
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    var selectedRange = [self selectedRange];

    if (selectedRange.length === 0)
    {
        if (selectedRange.location < 1)
            return;

        // Delete a single element backward from the insertion point if there's no selection.
        selectedRange.location -= 1;
        selectedRange.length += 1;
    }

    [self _replaceCharactersInRange:selectedRange withCharacters:@""];
}

- (void)delete:(id)sender
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    // delete: only works when there's a selection (as opposed to deleteForward: and deleteBackward:).
    var selectedRange = [self selectedRange];

    if (selectedRange.length < 1)
        return;

    [self _replaceCharactersInRange:selectedRange withCharacters:@""];
}

- (void)deleteForward:(id)sender
{
    if (!([self isEnabled] && [self isEditable]))
        return;

    var selectedRange = [self selectedRange];

    if (selectedRange.length === 0)
    {
        if (selectedRange.location >= _stringValue.length)
            return;

        // Delete a single element forward from the insertion point if there's no selection.
        selectedRange.length += 1;
    }

    [self _replaceCharactersInRange:selectedRange withCharacters:@""];
}

- (void)_replaceCharactersInRange:(CPRange)range withCharacters:(CPString)characters
{
    var newValue = [_stringValue stringByReplacingCharactersInRange:range withString:characters];

    if (_invokedByUserEvent)
    {
        [self _setStringValue:newValue];
    }
    else
    {
        [self _setObjectValue:newValue useFormatter:NO];
        [self setSelectedRange:CPMakeRange(range.location, 0)];

        if (CPDOMAvailable)
        {
            // Since we just performed the deletion manually, we don't need the browser to do anything else.
            [[[self window] platformWindow] _propagateCurrentDOMEvent:NO];
        }
    }

    [self _didEdit];
}

// MARK: Setting the Delegate

- (void)setDelegate:(id <CPTextFieldDelegate>)aDelegate
{
    if (_delegate === aDelegate)
        return;

    _delegate = aDelegate;
    _implementedDelegateMethods = 0;

    if ([_delegate respondsToSelector:@selector(control:didFailToFormatString:errorDescription:)])
        _implementedDelegateMethods |= CPTextFieldDelegate_control_didFailToFormatString_errorDescription_;

    if ([_delegate respondsToSelector:@selector(controlTextDidBeginEditing:)])
        _implementedDelegateMethods |= CPTextFieldDelegate_controlTextDidBeginEditing_;

    if ([_delegate respondsToSelector:@selector(controlTextDidChange:)])
        _implementedDelegateMethods |= CPTextFieldDelegate_controlTextDidChange_;

    if ([_delegate respondsToSelector:@selector(controlTextDidEndEditing:)])
        _implementedDelegateMethods |= CPTextFieldDelegate_controlTextDidEndEditing_;

    if ([_delegate respondsToSelector:@selector(controlTextDidFocus:)])
        _implementedDelegateMethods |= CPTextFieldDelegate_controlTextDidFocus_;

    if ([_delegate respondsToSelector:@selector(controlTextDidBlur:)])
        _implementedDelegateMethods |= CPTextFieldDelegate_controlTextDidBlur_;
}

- (id)delegate
{
    return _delegate;
}

- (CGRect)contentRectForBounds:(CGRect)bounds
{
    var contentInset = [self currentValueForThemeAttribute:@"content-inset"];

    return CGRectInsetByInset(bounds, contentInset);
}

- (CGRect)bezelRectForBounds:(CGRect)bounds
{
    var bezelInset = [self currentValueForThemeAttribute:@"bezel-inset"];

    return CGRectInsetByInset(bounds, bezelInset);
}

- (CGRect)rectForEphemeralSubviewNamed:(CPString)aName
{
    if (aName === "bezel-view")
        return [self bezelRectForBounds:[self bounds]];

    else if (aName === "background-view")
    {
        var backgroundInset = [self currentValueForThemeAttribute:@"background-inset"];

        return CGRectInsetByInset([self bounds], backgroundInset);
    }
    else if (aName === "content-view")
        return [self contentRectForBounds:[self bounds]];

    return [super rectForEphemeralSubviewNamed:aName];
}

- (CPView)createEphemeralSubviewNamed:(CPString)aName
{
    if (aName === "bezel-view")
    {
        var view = [[CPView alloc] initWithFrame:CGRectMakeZero()];

        [view setHitTests:NO];

        return view;
    }
    else if (aName === "background-view")
    {
        var view = [[CPView alloc] initWithFrame:CGRectMakeZero()];

        [view setHitTests:NO];

        return view;
    }
    else
    {
        var view = [[_CPImageAndTextView alloc] initWithFrame:CGRectMakeZero()];

        [view setHitTests:NO];

        return view;
    }

    return [super createEphemeralSubviewNamed:aName];
}

- (void)layoutSubviews
{
    var bezelColor = [self currentValueForThemeAttribute:@"bezel-color"];

    if ([bezelColor isCSSBased])
    {
        // CSS Styling
        // We don't need bezelView as we apply CSS styling directly on the text field view itself

        // We need to call [super setBackgroundColor:] as we have redefined it here
        [super setBackgroundColor:bezelColor];

        var contentView    = [self layoutEphemeralSubviewNamed:@"content-view"
                                                    positioned:CPWindowAbove
                               relativeToEphemeralSubviewNamed:nil],
            backgroundView = [self layoutEphemeralSubviewNamed:@"background-view"
                                                    positioned:CPWindowBelow
                               relativeToEphemeralSubviewNamed:@"content-view"];

        [backgroundView setBackgroundColor:(_drawsBackground ? _textFieldBackgroundColor : [CPColor clearColor])];
    }
    else
    {
        var bezelView = [self layoutEphemeralSubviewNamed:@"bezel-view"
                                               positioned:CPWindowBelow
                          relativeToEphemeralSubviewNamed:@"content-view"];

        [bezelView setBackgroundColor:bezelColor];

        var contentView = [self layoutEphemeralSubviewNamed:@"content-view"
                                                 positioned:CPWindowAbove
                            relativeToEphemeralSubviewNamed:@"bezel-view"];
    }

    if (contentView)
    {
        [contentView setHidden:(_stringValue && _stringValue.length > 0) && [self hasThemeState:CPThemeStateEditing]];

        var string = "";

        if ([self hasThemeState:CPTextFieldStatePlaceholder])
            string = [self placeholderString];
        else
        {
            string = _stringValue;

            if ([self isSecure])
                string = secureStringForString(string);
        }

        [contentView setText:string];

        [contentView setTextColor:[self currentValueForThemeAttribute:@"text-color"]];
        [contentView setFont:[self font]];
        [contentView setAlignment:[self currentValueForThemeAttribute:@"alignment"]];
        [contentView setVerticalAlignment:[self currentValueForThemeAttribute:@"vertical-alignment"]];
        [contentView setLineBreakMode:[self currentValueForThemeAttribute:@"line-break-mode"]];
        [contentView setTextShadowColor:[self currentValueForThemeAttribute:@"text-shadow-color"]];
        [contentView setTextShadowOffset:[self currentValueForThemeAttribute:@"text-shadow-offset"]];
    }

    if (_isEditing)
        [self _setCSSStyleForInputElement];
}

// MARK: Overrides

/*!
    Sets the font of the receiver.

    @param aFont - A CPFont object.
*/
- (void)setFont:(CPFont)aFont
{
    if ([self currentValueForThemeAttribute:@"font"] === aFont)
        return;

    // Apply the font to the default/normal state
    [self setValue:aFont forThemeAttribute:@"font"];

    // Apply to standard editing and border states
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeStateEditing];
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeStateBezeled];
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeStateBordered];
    [self setValue:aFont forThemeAttribute:@"font" inState:CPTextFieldStateRounded];

    // Use CPThemeState() function to create composite states instead of array literals
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeState(CPTextFieldStateRounded, CPThemeStateEditing)];

    // Apply across all standard control size states
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeStateControlSizeRegular];
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeStateControlSizeSmall];
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeStateControlSizeMini];

    // Apply to table data view states (ensuring Interface Builder-style lists respect the font)
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeStateTableDataView];
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeState(CPThemeStateTableDataView, CPThemeStateSelectedDataView)];
    [self setValue:aFont forThemeAttribute:@"font" inState:CPThemeState(CPThemeStateTableDataView, CPThemeStateSelectedDataView, CPThemeStateFirstResponder, CPThemeStateKeyWindow)];

    [self _layoutSubviewsInEffectiveAppearance];
// MARK: -
// MARK: ConstraintBasedLayout
    [self invalidateIntrinsicContentSize];
}

- (void)takeValueFromKeyPath:(CPString)aKeyPath ofObjects:(CPArray)objects
{
    var count = objects.length,
        value = [objects[0] valueForKeyPath:aKeyPath];

    [self setStringValue:value];
    [self setPlaceholderString:@""];

    while (count-- > 1)
        if (value !== [objects[count] valueForKeyPath:aKeyPath])
        {
            [self setPlaceholderString:@"Multiple Values"];
            [self setStringValue:@""];
        }
}

// MARK: Overrides

/*!
    Sets the text color of the receiver.

    @param aColor - A CPColor object.
*/
- (void)setTextColor:(CPColor)aColor
{
    var previousAttribute = _themeAttributes && _themeAttributes[@"text-color"];

    // We don't want to change the text-color of the placeHolder of the textField
    var placeholderColor = [self valueForThemeAttribute:@"text-color" inState:CPTextFieldStatePlaceholder];

    // If the text field is a cell based table data view, we need to fix the color for all possible states
    if ([self hasThemeState:CPThemeStateTableDataView])
    {
        [self setTextColor:aColor inThemeStates:[CPThemeStateTableDataView]];
        [self setTextColor:aColor inThemeStates:[CPThemeStateTableDataView, CPThemeStateSelectedDataView]];
        [self setTextColor:aColor inThemeStates:[CPThemeStateTableDataView, CPThemeStateSelectedDataView, CPThemeStateFirstResponder, CPThemeStateKeyWindow]];
    }
    else
    {
        if ([self hasThemeState:CPTextFieldStateRounded])
        {
            [self setTextColor:aColor inThemeStates:[CPTextFieldStateRounded]];
            [self setTextColor:aColor inThemeStates:[CPTextFieldStateRounded, CPThemeStateEditing]];
        }

        [self setTextColor:aColor inThemeStates:[CPThemeStateNormal]];
        [self setTextColor:aColor inThemeStates:[CPThemeStateEditing]];
    }

    [self setValue:placeholderColor forThemeAttribute:@"text-color" inState:CPTextFieldStatePlaceholder];

    // layout only when the color changed
    if (_themeAttributes[@"text-color"] !== previousAttribute)
        [self _layoutSubviewsInEffectiveAppearance];
}

- (void)viewDidHide
{
    [super viewDidHide];

    if ([[self window] firstResponder] === self)
        [self _resignFirstKeyResponder];
}

- (void)viewDidUnhide
{
    [super viewDidUnhide];

    if ([self isEditable] && [[self window] firstResponder] === self)
        [self _becomeFirstKeyResponder];
}

- (BOOL)validateUserInterfaceItem:(id /*<CPValidatedUserInterfaceItem>*/)anItem
{
    var theAction = [anItem action];

    if (![self isEditable] && (theAction == @selector(cut:) || theAction == @selector(paste:) || theAction == @selector(delete:)))
        return NO;

    // FIXME - [self selectedRange] is always empty if we're not an editable field, so we must assume yes here.
    if (![self isEditable])
        return YES;

    if (theAction == @selector(copy:) || theAction == @selector(cut:) || theAction == @selector(delete:))
        return [self selectedRange].length;

    return YES;
}

// MARK: Private

- (BOOL)_isWithinUsablePlatformRect
{
    // Make sure the text field is completely within the platform window
    // so the browser will not scroll it into view.

    var wind = [self window];

    // If the field is not yet within a window, it can't be first responder
    if (!wind)
        return NO;

    var scrollView = [self enclosingScrollView],
        previousContentViewBoundsOrigin;

    // Here we scroll to the textField, otherwise the textField could not be in the usable platformRect
    var previousScrollingOrigin = [self _scrollToVisibleRectAndReturnPreviousOrigin];

    var frame = [self convertRectToBase:[self contentRectForBounds:[self bounds]]],
        usableRect = [[wind platformWindow] usableContentFrame];

    frame.origin = [wind convertBaseToGlobal:frame.origin];

    // Here we restore the previous scrolling posiition
    [self _restorePreviousScrollingOrigin:previousScrollingOrigin];

    return (CGRectGetMinX(frame) >= CGRectGetMinX(usableRect) &&
            CGRectGetMaxX(frame) <= CGRectGetMaxX(usableRect) &&
            CGRectGetMinY(frame) >= CGRectGetMinY(usableRect) &&
            CGRectGetMaxY(frame) <= CGRectGetMaxY(usableRect));
}

/*!
    @ignore
*/
- (CGPoint)_scrollToVisibleRectAndReturnPreviousOrigin
{
    var scrollView = [self enclosingScrollView],
        previousContentViewBoundsOrigin;

    // Here we scroll to the textField, otherwise the textField could not be in the usable platformRect
    if ([scrollView isKindOfClass:[CPScrollView class]])
    {
        previousContentViewBoundsOrigin = CGPointMakeCopy([[scrollView contentView] boundsOrigin]);

        if (![[self superview] scrollRectToVisible:[self frame]])
            previousContentViewBoundsOrigin = nil;
    }

    return previousContentViewBoundsOrigin;
}

/*!
    @ignore
*/
- (void)_restorePreviousScrollingOrigin:(CGPoint)scrollingOrigin
{
    if (scrollingOrigin)
        [[[self enclosingScrollView] contentView] setBoundsOrigin:scrollingOrigin];
}

@end
// MARK: -
// MARK: ConstraintBasedLayout
@implementation CPTextField (ConstraintBasedLayout)

- (CGSize)_defaultContentHuggingPriorities
{
    if (![self isEditable])
        return CGSizeMake(271, CPLayoutPriorityDefaultHigh);

    return CGSizeMake(CPLayoutPriorityDefaultLow, CPLayoutPriorityDefaultHigh);
}

- (CGSize)intrinsicContentSize
{
    var size = [self _singleLineFrameSize];

    if ([self isEditable])
        size.width = CPViewNoIntrinsicMetric;

    return [self _alignmentRectSizeForFrameSize:size];
}

- (CGSize)_singleLineFrameSize
{
    var contentInset = [self currentValueForThemeAttribute:@"content-inset"],
        minSize = [self currentValueForThemeAttribute:@"min-size"],
        maxSize = [self currentValueForThemeAttribute:@"max-size"],
        text = _stringValue || [self placeholderString] || @" ",
        textSize = [text sizeWithFont:[self font]],
        // Account for possible fractional pixels at right and bottom edges
        size = CGSizeMake(textSize.width + 1 + contentInset.left + contentInset.right,
                          textSize.height + 1 + contentInset.top + contentInset.bottom);

    if ([self isBezeled])
    {
        size.height = MAX(size.height, minSize.height);

        if (maxSize.width > 0.0)
            size.width = MIN(size.width, maxSize.width);

        if (maxSize.height > 0.0)
            size.height = MIN(size.height, maxSize.height);
    }

    size.width = MAX(size.width, minSize.width);

    return size;
}

- (CGRect)_baselineTextRectForFrameSize:(CGSize)aSize
{
    return [self contentRectForBounds:CGRectMake(0.0, 0.0, aSize.width, aSize.height)];
}

@end

var secureStringForString = function(aString)
{
    // This is true for when aString === "" and null/undefined.
    if (!aString)
        return "";

    return Array(aString.length + 1).join(CPSecureTextFieldCharacter);
};


var CPTextFieldIsEditableKey            = "CPTextFieldIsEditableKey",
    CPTextFieldIsSelectableKey          = "CPTextFieldIsSelectableKey",
    CPTextFieldIsBorderedKey            = "CPTextFieldIsBorderedKey",
    CPTextFieldIsBezeledKey             = "CPTextFieldIsBezeledKey",
    CPTextFieldBezelStyleKey            = "CPTextFieldBezelStyleKey",
    CPTextFieldDrawsBackgroundKey       = "CPTextFieldDrawsBackgroundKey",
    CPTextFieldLineBreakModeKey         = "CPTextFieldLineBreakModeKey",
    CPTextFieldAlignmentKey             = "CPTextFieldAlignmentKey",
    CPTextFieldBackgroundColorKey       = "CPTextFieldBackgroundColorKey",
    CPTextFieldPlaceholderStringKey     = "CPTextFieldPlaceholderStringKey",
    CPTextFieldUsesSingleLineMode       = "CPTextFieldUsesSingleLineMode",
    CPTextFieldWraps                    = "CPTextFieldWraps",
    CPTextFieldScrolls                  = "CPTextFieldScrolls",
    CPTextFieldDelegateKey              = "CPTextFieldDelegateKey";


@implementation CPTextField (CPCoding)

/*!
    Initializes the textfield with data from a coder.
    @param aCoder the coder from which to read the textfield data
    @return the initialized textfield
*/
- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        [self setEditable:[aCoder decodeBoolForKey:CPTextFieldIsEditableKey]];
        [self setSelectable:[aCoder decodeBoolForKey:CPTextFieldIsSelectableKey]];

        [self setDrawsBackground:[aCoder decodeBoolForKey:CPTextFieldDrawsBackgroundKey]];
        [self setBackgroundColor:[aCoder decodeObjectForKey:CPTextFieldBackgroundColorKey]];

        [self setLineBreakMode:[aCoder decodeIntForKey:CPTextFieldLineBreakModeKey]];
        [self setAlignment:[aCoder decodeIntForKey:CPTextFieldAlignmentKey]];

        [self setPlaceholderString:[aCoder decodeObjectForKey:CPTextFieldPlaceholderStringKey]];

        [self _setUsesSingleLineMode:[aCoder decodeBoolForKey:CPTextFieldUsesSingleLineMode]];
        [self _setWraps:[aCoder decodeBoolForKey:CPTextFieldWraps]];
        [self _setScrolls:[aCoder decodeBoolForKey:CPTextFieldScrolls]];

        [self setDelegate:[aCoder decodeObjectForKey:CPTextFieldDelegateKey]];
        [self updateTrackingAreas];
    }

    return self;
}

/*!
    Encodes the data of this textfield into the provided coder.
    @param aCoder the coder into which the data will be written
*/
- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeBool:_isEditable forKey:CPTextFieldIsEditableKey];
    [aCoder encodeBool:_isSelectable forKey:CPTextFieldIsSelectableKey];

    [aCoder encodeBool:_drawsBackground forKey:CPTextFieldDrawsBackgroundKey];

    [aCoder encodeObject:_textFieldBackgroundColor forKey:CPTextFieldBackgroundColorKey];

    [aCoder encodeInt:[self lineBreakMode] forKey:CPTextFieldLineBreakModeKey];
    [aCoder encodeInt:[self alignment] forKey:CPTextFieldAlignmentKey];

    [aCoder encodeObject:_placeholderString forKey:CPTextFieldPlaceholderStringKey];

    [aCoder encodeBool:_usesSingleLineMode forKey:CPTextFieldUsesSingleLineMode];
    [aCoder encodeBool:_wraps forKey:CPTextFieldWraps];
    [aCoder encodeBool:_scrolls forKey:CPTextFieldScrolls];

    [aCoder encodeConditionalObject:_delegate forKey:CPTextFieldDelegateKey];
}

@end

@implementation _CPTextFieldValueBinder : CPBinder

+ (void)unbind:(CPString)aBinding forObject:(id)anObject
{
    var theBinding = [self getBinding:aBinding forObject:anObject],
        notificationCenter = [CPNotificationCenter defaultCenter];

    if (theBinding)
    {
        [notificationCenter removeObserver:[theBinding._info objectForKey:CPObservedObjectKey]
                                      name:CPControlTextDidBeginEditingNotification
                                    object:anObject];

        [notificationCenter removeObserver:[theBinding._info objectForKey:CPObservedObjectKey]
                                      name:CPControlTextDidEndEditingNotification
                                    object:anObject];

        [super unbind:aBinding forObject:anObject];
    }
}

- (id)initWithBinding:(CPString)aBinding name:(CPString)aName to:(id)aDestination keyPath:(CPString)aKeyPath options:(CPDictionary)options from:(id)aSource
{
    self = [super initWithBinding:aBinding
                             name:aName
                               to:aDestination
                          keyPath:aKeyPath
                          options:options
                             from:aSource];

    var notificationCenter = [CPNotificationCenter defaultCenter];

    // This gives us support for the CPEditorRegistration informal protocol
    if ([aDestination respondsToSelector:@selector(_objectDidBeginEditing:)])
    {
        [notificationCenter addObserver:aDestination
                               selector:@selector(_objectDidBeginEditing:)
                                   name:CPControlTextDidBeginEditingNotification
                                 object:aSource];
    }

    if ([aDestination respondsToSelector:@selector(_objectDidEndEditing:)])
    {
        [notificationCenter addObserver:aDestination
                               selector:@selector(_objectDidEndEditing:)
                                   name:CPControlTextDidEndEditingNotification
                                 object:aSource];
    }

    return self;
}

- (void)_updatePlaceholdersWithOptions:(CPDictionary)options forBinding:(CPString)aBinding
{
    [super _updatePlaceholdersWithOptions:options];

    [self _setPlaceholder:@"Multiple Values" forMarker:CPMultipleValuesMarker isDefault:YES];
    [self _setPlaceholder:@"No Selection" forMarker:CPNoSelectionMarker isDefault:YES];
    [self _setPlaceholder:@"Not Applicable" forMarker:CPNotApplicableMarker isDefault:YES];
    [self _setPlaceholder:@"" forMarker:CPNullMarker isDefault:YES];
}

- (void)setPlaceholderValue:(id)aValue withMarker:(CPString)aMarker forBinding:(CPString)aBinding
{
    [_source setPlaceholderString:aValue];
    [_source setObjectValue:nil];
}

- (void)setValue:(id)aValue forBinding:(CPString)aBinding
{
    if (!aValue || (aValue.isa && [aValue isMemberOfClass:CPNull]))
        [_source setPlaceholderString:[self _placeholderForMarker:CPNullMarker]];

    [_source setObjectValue:aValue];
}

- (void)reverseSetValueFor:(CPString)aBinding
{
    var destination = [_info objectForKey:CPObservedObjectKey],
        keyPath     = [_info objectForKey:CPObservedKeyPathKey],
        options     = [_info objectForKey:CPOptionsKey],
        newValue    = [self valueForBinding:aBinding],
        value       = [destination valueForKeyPath:keyPath];

    if (CPIsControllerMarker(value) && newValue == nil)
        return;

    newValue = [self reverseTransformValue:newValue withOptions:options];

    [self suppressSpecificNotificationFromObject:destination keyPath:keyPath];
    [destination setValue:newValue forKeyPath:keyPath];
    [self unsuppressSpecificNotificationFromObject:destination keyPath:keyPath];
}

@end

@implementation _CPTextFieldPatternValueBinder : CPValueWithPatternBinding

- (void)setPlaceholderValue:(id)aValue withMarker:(CPString)aMarker forBinding:(CPString)aBinding
{
    [_source setPlaceholderString:aValue];
    [_source setObjectValue:nil];
}

- (void)setValue:(id)aValue forBinding:(CPString)aBinding
{
    if (!aValue || (aValue.isa && [aValue isMemberOfClass:CPNull]))
        [_source setPlaceholderString:[self _placeholderForMarker:CPNullMarker]];

    [_source setObjectValue:aValue];
}

@end

@implementation CPTextField (CPTrackingArea)
{
    CPTrackingArea      _textFieldTrackingArea;
}

- (void)updateTrackingAreas
{
    if (_textFieldTrackingArea)
    {
        [self removeTrackingArea:_textFieldTrackingArea];
        _textFieldTrackingArea = nil;
    }

    /*
        The I-beam area was the bounds inset by the content inset, not the content rect. A
        subclass that narrows its content rect, such as CPSearchField, which keeps its text
        between its buttons, kept an I-beam area over the parts it excludes, and that area
        overlapped the cursor areas of the subclass's own controls. The area now takes the
        content rect, which places the text and the editing input.
    */
    if ([self isEnabled] && (_isEditable || _isSelectable))
    {
        _textFieldTrackingArea = [[CPTrackingArea alloc] initWithRect:[self contentRectForBounds:[self bounds]]
                                                              options:CPTrackingCursorUpdate | CPTrackingActiveInKeyWindow
                                                                owner:self
                                                             userInfo:nil];

        [self addTrackingArea:_textFieldTrackingArea];
    }

    [super updateTrackingAreas];
}

- (void)cursorUpdate:(CPEvent)anEvent
{
    [[CPCursor IBeamCursor] set];
}

@end

// MARK: -

@implementation CPTextField (TableDataView)

// We overide here _CPObject+Theme setValue:forThemeAttribute as CPTextField can be used as tableView data view
// So, when outside a table data view, setValue:forThemeAttribute should store the value with the CPThemeStateNormal (default behavior)
// When inside a table data view, it should store the value with the CPThemeStateTableDataView. If not, the value won't be used if the
// theme defined a value for this attribute for state CPThemeStateTableDataView

- (void)setValue:(id)aValue forThemeAttribute:(CPString)aName
{
    [super setValue:aValue forThemeAttribute:aName];
    [super setValue:aValue forThemeAttribute:aName inState:CPThemeStateTableDataView];
}

@end

// MARK: -

@implementation CPTextField (Deprecated)

- (void)setTextFieldBackgroundColor:(CPColor)aColor
{
    CPLog.error("[CPTextField setTextFieldBackgroundColor:] is deprecated, use [CPTextField setBackgroundColor:] instead.");

    [self setBackgroundColor:aColor];
}

- (CPColor)textFieldBackgroundColor
{
    CPLog.info("[CPTextField textFieldBackgroundColor] is deprecated, use [CPTextField backgroundColor] instead.");

    return [self backgroundColor];
}

@end
