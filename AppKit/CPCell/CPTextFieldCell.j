/*
 *  CPTextFieldCell.j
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

@import <Foundation/CPNotificationCenter.j>

@import "CPActionCell.j"
@import "CPColor.j"

@class CPAttributedString

@global CPTextFieldSquareBezel
@global CPTextFieldRoundedBezel
@global CPTextFieldStateRounded
@global CPTextFieldStatePlaceholder
@global CPTextDidChangeNotification

/*
    The character drawn in place of each character of the text of a secure
    field: U+2022 BULLET, as CPTextField draws it.
*/
var CPTextFieldCellSecureTextBullet = "\u2022";

/*
    Puts the background element of a text field cell in the bezel element
    while the bezel shows, and back in the view's element, just above the
    bezel, when it does not. Without a DOM the elements have no parents.
*/
function _CPTextFieldCellPlaceBackground(aBackground, aBezel, isInBezel)
{
    if (!CPDOMAvailable || !aBackground || !aBezel)
        return;

    if (isInBezel)
    {
        if (aBackground.parentNode !== aBezel)
            aBezel.appendChild(aBackground);
    }
    else if (aBackground.parentNode === aBezel && aBezel.parentNode)
        aBezel.parentNode.insertBefore(aBackground, aBezel.nextSibling);
}

/*!
    @ingroup appkit
    @class CPTextFieldCell

    A cell that shows text, as canonical AppKit's NSTextFieldCell does: it
    adds to CPActionCell a text colour, a background colour that it draws
    when asked, a bezel style and a placeholder, which it shows in place of
    an empty value.
*/
/*
    2026-12-10: The defaults follow canonical AppKit (macOS 27.3, by probe):
    -init makes a text cell whose value is "Field"; the text colour is
    controlTextColor and the background colour textBackgroundColor, which is
    not drawn; the bezel style is square; there is no placeholder and no
    list of input source locales. Setting the placeholder string clears the
    attributed placeholder and the other way round. The cell measures the
    placeholder while its value is empty. It is never opaque, whatever its
    background. It sets up its field editor with its own text colour, also
    when disabled, and without a background, because the cell draws its own.

    CPTextField does not use this cell; it keeps its own drawing until it
    moves to a cell.
*/
@implementation CPTextFieldCell : CPActionCell
{
    CPColor                 _backgroundColor;
    BOOL                    _drawsBackground;
    CPColor                 _textColor;
    CPTextFieldBezelStyle   _bezelStyle;
    CPString                _placeholderString;
    CPAttributedString      _placeholderAttributedString;
    CPArray                 _allowedInputSourceLocales;
    BOOL                    _wantsNotificationForMarkedText;

    /* Whether the placeholder showed at the field editor's last change */
    BOOL                    _showedPlaceholderWhileEditing;

    /* The control view that edits the text itself, without a field editor */
    CPView                  _textEditingControlView;

    /* Settings from CPTextField; see -_setDrawsSecureText: */
    BOOL                    _drawsSecureText;
    BOOL                    _fontFollowsControlSize;
}

/*
    Sets the values that each initializer shares.
*/
- (void)_initCellDefaults
{
    [super _initCellDefaults];

    _backgroundColor = [CPColor textBackgroundColor];
    _drawsBackground = NO;
    _textColor = [CPColor controlTextColor];
    _bezelStyle = CPTextFieldSquareBezel;
    _placeholderString = nil;
    _placeholderAttributedString = nil;
    _allowedInputSourceLocales = nil;
    _wantsNotificationForMarkedText = NO;
}

/*!
    Initializes a text cell whose value is "Field", as canonical AppKit's
    NSTextFieldCell does.
*/
- (id)init
{
    return [self initTextCell:@"Field"];
}

/*!
    Initializes a text cell. A text field cell is always a text cell:
    canonical AppKit makes -initImageCell: unavailable for it, so this
    initializer ignores anImage and makes the same cell as -init.
    @param anImage ignored
*/
- (id)initImageCell:(CPImage)anImage
{
    return [self initTextCell:@"Field"];
}

// MARK: - Colours

/*!
    Returns the colour of the background, which the cell draws when
    -drawsBackground is YES.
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
    Returns YES if the cell draws its background colour behind its text.
*/
- (BOOL)drawsBackground
{
    return _drawsBackground;
}

- (void)setDrawsBackground:(BOOL)shouldDrawBackground
{
    _drawsBackground = !!shouldDrawBackground;
    [self _updateControlView];
}

/*!
    Returns the colour of the text.
*/
- (CPColor)textColor
{
    return _textColor;
}

- (void)setTextColor:(CPColor)aColor
{
    _textColor = aColor;
    [self _updateControlView];
}

/*!
    Returns NO: canonical AppKit's text field cell reports itself never
    opaque, whatever its background.
*/
- (BOOL)isOpaque
{
    return NO;
}

// MARK: - Bezel style

/*!
    Returns the bezel style: square or rounded. The style shows only when
    the cell is bezeled; setting it does not make the cell bezeled.
*/
- (CPTextFieldBezelStyle)bezelStyle
{
    return _bezelStyle;
}

- (void)setBezelStyle:(CPTextFieldBezelStyle)aStyle
{
    _bezelStyle = aStyle;
    [self _updateControlView];
}

// MARK: - Placeholder

/*!
    Returns the placeholder: the text shown, in the placeholder colour,
    while the value is empty.
*/
- (CPString)placeholderString
{
    return _placeholderString;
}

/*!
    Sets the placeholder, and clears the attributed placeholder.
*/
- (void)setPlaceholderString:(CPString)aString
{
    _placeholderString = aString;
    _placeholderAttributedString = nil;
    [self _updateControlView];
}

/*!
    Returns the attributed placeholder.
*/
- (CPAttributedString)placeholderAttributedString
{
    return _placeholderAttributedString;
}

/*!
    Sets the attributed placeholder, and clears the plain one.

    2026-12-10: The cell draws text as plain text in its own font, so it
    shows the characters of an attributed placeholder in the placeholder
    colour, without their attributes.
*/
- (void)setPlaceholderAttributedString:(CPAttributedString)anAttributedString
{
    _placeholderAttributedString = anAttributedString;
    _placeholderString = nil;
    [self _updateControlView];
}

/*
    Returns the placeholder text that the cell would show, or nil.
*/
- (CPString)_placeholderText
{
    if (_placeholderString)
        return _placeholderString;

    return _placeholderAttributedString ? [_placeholderAttributedString string] : nil;
}

/*
    Returns YES while the cell shows its placeholder: its value is empty and
    it has one.
*/
- (BOOL)_showsPlaceholder
{
    return [self _showsPlaceholderInView:[self _themeView]];
}

/*
    Returns YES while the cell shows its placeholder in aView.

    2026-12-17: Canonical AppKit keeps the placeholder in an empty field
    while it is edited, until the first character is typed. While a field
    editor edits the cell in aView, the text that counts is the editor's:
    the cell's value changes only when editing ends, so the placeholder
    shows as editing of an empty cell begins, and shows again when every
    character is deleted.
*/
- (BOOL)_showsPlaceholderInView:(CPView)aView
{
    var placeholder = [self _placeholderText];

    if (!placeholder || placeholder.length === 0)
        return NO;

    if ([super _isEditingTextInView:aView])
        return ![_fieldEditor string];

    return ![self stringValue];
}

/*
    The cell draws its placeholder under the field editor, which draws no
    background of its own (see -setUpFieldEditorAttributes:).
*/
- (BOOL)_drawsTitleWhileEditing
{
    return [self _showsPlaceholder];
}

/*
    The title is the placeholder while the value is empty, so that the cell
    draws and measures it.
*/
- (CPString)_titleString
{
    if ([self _showsPlaceholder])
        return [self _placeholderText];

    if (_drawsSecureText)
        return Array(([self stringValue] || @"").length + 1).join(CPTextFieldCellSecureTextBullet);

    return [super _titleString];
}

/*
    The colour of the text in aView.

    2026-12-10: Outside the placeholder, the cell's own text colour applies
    while the cell is enabled, unless it is the default control text
    colour, in which case the theme's "text-color" and CPCell's documented
    defaults apply as for any cell. A disabled cell draws its text in the
    disabled colour, as Apple documents for NSCell.

    2026-12-17: The placeholder is drawn in the theme's "text-color" in the
    placeholder state, and in placeholderTextColor when the view's theme
    gives no colour. Problem: the cell drew every placeholder in
    placeholderTextColor, so a text field drawn by its cell would lose the
    placeholder colour that each theme gives it, as Aristo3 does for HUD
    panels. Cause: the cell did not ask the theme. The theme state of a
    cell that shows its placeholder holds the placeholder state (see
    -_themeStateInView:).
*/
- (CPColor)_textColorInView:(CPView)aView
{
    if ([self _showsPlaceholder])
        return [self _themeValueForAttribute:@"text-color" inView:aView] || [CPColor placeholderTextColor];

    if (_textColor && _textColor !== [CPColor controlTextColor] && [self isEnabled])
        return _textColor;

    return [super _textColorInView:aView];
}

// MARK: - Settings from CPTextField

/*
    Sets whether the cell draws a bullet for each character of its text,
    for -[CPTextField setSecure:].

    2026-12-17: CPTextField can hide the text of any field with -setSecure:,
    which canonical AppKit's NSTextField does not have; canonical AppKit
    hides text with NSSecureTextField and its cell. A text field that draws
    through its cell keeps that setting working through this one.
*/
- (void)_setDrawsSecureText:(BOOL)flag
{
    _drawsSecureText = !!flag;
    [self _updateControlView];
}

/*
    Sets whether the font that the cell falls back on, when neither the
    cell nor the theme gives one, is the system font for the cell's control
    size.

    2026-12-17: Canonical AppKit documents that a cell's control size does
    not change its font, so CPCell falls back on the system font at the
    default size. CPControl falls back on the system font for its control
    size, and Cappuccino's themes rely on it: Aristo3 gives a text field no
    font outside tables, so a small field draws its text small. A text
    field that draws through its cell keeps that.
*/
- (void)_setFontFollowsControlSize:(BOOL)flag
{
    _fontFollowsControlSize = !!flag;
    [self _updateControlView];
}

/*!
    Returns the font of the cell: the font set on the cell, or the theme
    font of the view, or the system font, at the default size or at the
    size for the cell's control size (see -_setFontFollowsControlSize:).
*/
- (CPFont)font
{
    if (!_fontFollowsControlSize || [self type] !== CPTextCellType)
        return [super font];

    return _font
        || [self _themeValueForAttribute:@"font" inView:[self _themeView]]
        || [CPFont systemFontForControlSize:[self controlSize]];
}

// MARK: - Theme state

/*
    Returns the theme state of the cell in aView: the state that CPCell
    gives, with the cell's own bezel, border, bezel style, editability and
    placeholder in place of the view's.

    2026-12-17: The theme values of a text field are keyed on the bezeled,
    bordered, rounded, editable and placeholder states, which CPTextField
    sets on itself. The cell holds the same settings, so it gives the
    states from them, as CPCell does for enabled and highlighted. The
    rounded state follows the bezel style alone, as it does in CPTextField;
    the themes key the rounded values on the bezeled state as well. The
    editing state stays the view's while the view edits the text itself.
*/
- (ThemeState)_themeStateInView:(CPView)aView
{
    var state = [super _themeStateInView:aView]
            .without(CPThemeStateBezeled)
            .without(CPThemeStateBordered)
            .without(CPTextFieldStateRounded)
            .without(CPThemeStateEditable)
            .without(CPTextFieldStatePlaceholder);

    if ([self isBezeled])
        state = state.and(CPThemeStateBezeled);

    if ([self isBordered])
        state = state.and(CPThemeStateBordered);

    if (_bezelStyle === CPTextFieldRoundedBezel)
        state = state.and(CPTextFieldStateRounded);

    if ([self isEditable])
        state = state.and(CPThemeStateEditable);

    if ([self _showsPlaceholder])
        state = state.and(CPTextFieldStatePlaceholder);

    return state;
}

// MARK: - Input

/*!
    Sets whether the cell's field editor reports marked text, as an input
    method composes it.

    2026-12-10: Stored for compatibility. The browser composes marked text
    in the field editor's own element and reports it through its
    composition events, so the setting changes nothing in Cappuccino.
*/
- (void)setWantsNotificationForMarkedText:(BOOL)flag
{
    _wantsNotificationForMarkedText = !!flag;
}

/*!
    Returns the locale identifiers of the keyboard input sources allowed
    while the cell has the keyboard focus, or nil for all.

    2026-12-10: Stored for compatibility. A web page cannot choose the
    user's input source, so the list does not restrict input.
*/
- (CPArray)allowedInputSourceLocales
{
    return _allowedInputSourceLocales;
}

- (void)setAllowedInputSourceLocales:(CPArray)someLocales
{
    _allowedInputSourceLocales = someLocales ? [someLocales copy] : nil;
}

// MARK: - Editing

/*
    Sets the control view that edits the cell's text itself, without a
    field editor, or nil when it stops.

    2026-12-17: CPTextField edits its text in a DOM input element of its
    own, which it keeps while it draws through its cell; the field editor
    comes when editing moves onto the cell. While the input element is over
    the text, the cell treats that view as the view in which it edits: it
    hides its title there, and shows it only as the placeholder while the
    value is empty. Other views that draw the cell still show its title.
    The view is recorded, not taken from -controlView, because drawing in
    any view makes that view the control view. The control view updates
    the cell's value as the user types, and each change lays it out again,
    so the placeholder follows the value without a field editor's
    notifications.
*/
- (void)_setTextEditingControlView:(CPView)aView
{
    if (_textEditingControlView === aView)
        return;

    var previousView = _textEditingControlView;

    _textEditingControlView = aView;

    [previousView setNeedsLayout];
    [aView setNeedsLayout];
}

/*
    Returns the control view that edits the cell's text itself, or nil.
*/
- (CPView)_textEditingControlView
{
    return _textEditingControlView;
}

/*
    Returns YES while a field editor edits the cell's text in aView, or
    while aView edits the text itself.
*/
- (BOOL)_isEditingTextInView:(CPView)aView
{
    if ([super _isEditingTextInView:aView])
        return YES;

    return !!aView && aView === _textEditingControlView;
}

/*
    Starts editing as CPCell does, and follows the field editor's changes
    while it edits.

    2026-12-17: The cell draws its placeholder under the editor while the
    editor's text is empty, so it must be drawn again when the first
    character is typed and when the last one is deleted. The editor posts
    CPTextDidChangeNotification for each change; the cell lays its view
    out again only when the placeholder appears or disappears.
*/
- (BOOL)_beginEditingWithFrame:(CGRect)aRect inView:(CPView)aView editor:(CPText)textObject delegate:(id)aDelegate
{
    if (![super _beginEditingWithFrame:aRect inView:aView editor:textObject delegate:aDelegate])
        return NO;

    var center = [CPNotificationCenter defaultCenter];

    /* A session with the same editor is taken over; it is observed once. */
    [center removeObserver:self name:CPTextDidChangeNotification object:textObject];
    [center addObserver:self selector:@selector(_fieldEditorTextDidChange:) name:CPTextDidChangeNotification object:textObject];

    _showedPlaceholderWhileEditing = [self _showsPlaceholderInView:aView];

    return YES;
}

/*
    Stops following the field editor's changes, and ends editing as CPCell
    does.
*/
- (void)endEditing:(CPText)textObject
{
    var editor = textObject || _fieldEditor;

    if (editor)
        [[CPNotificationCenter defaultCenter] removeObserver:self name:CPTextDidChangeNotification object:editor];

    [super endEditing:textObject];
}

/*
    Lays out the editing view again when the field editor's change shows or
    hides the placeholder.
*/
- (void)_fieldEditorTextDidChange:(CPNotification)aNotification
{
    var showsPlaceholder = [self _showsPlaceholderInView:_editingView];

    if (showsPlaceholder === _showedPlaceholderWhileEditing)
        return;

    _showedPlaceholderWhileEditing = showsPlaceholder;

    [_editingView setNeedsLayout];
}

/*!
    Sets up the field editor from the cell, as CPCell does, then gives it
    the cell's text colour and no background of its own.
    @param textObject the field editor
    @return textObject
*/
- (CPText)setUpFieldEditorAttributes:(CPText)textObject
{
    textObject = [super setUpFieldEditorAttributes:textObject];

    if (!textObject)
        return textObject;

    if (_textColor && [textObject respondsToSelector:@selector(setTextColor:)])
        [textObject setTextColor:_textColor];

    if ([textObject respondsToSelector:@selector(setDrawsBackground:)])
        [textObject setDrawsBackground:NO];

    return textObject;
}

// MARK: - Geometry

/*!
    Returns the rectangle in which the cell draws its text. With a
    "content-inset" in the view's theme, it is the frame inset by that
    alone, as CPTextField places its text; otherwise as CPCell gives it.

    2026-12-17: CPCell adds a spacing of its own between a border or bezel
    and the text, inside the theme's inset. A text field theme's
    "content-inset" is the whole distance from the frame to the text, so
    the spacing would place the text further in than CPTextField does.
*/
- (CGRect)titleRectForBounds:(CGRect)aRect
{
    if ([self _themeValueForAttribute:@"content-inset" inView:[self _themeView]])
        return [self drawingRectForBounds:aRect];

    return [super titleRectForBounds:aRect];
}

// MARK: - Drawing

/*
    Draws the bezel, and then the background when the cell draws one.

    2026-12-17: The bezel and the background are laid out as CPTextField
    lays them out:
    - A text field theme gives "bezel-color" for every kind of field: for
      plain fields too (a transparent edge, and the focus ring while
      editing) and for bordered ones, in their states. When the view's
      theme gives a bezel colour in the cell's state, the cell draws it
      whether or not it is bezeled. A CSS colour covers the frame; a plain
      or image colour lies at the theme's "bezel-inset". Without a theme
      bezel colour, CPCell's bezel and border apply.
    - The background lies at the theme's "background-inset", or inside the
      bezel or border, and above the bezel's own fill. CPTextField's
      background view is a subview of the field, whose element carries
      the bezel, so CSS places it inside the bezel's border. While the
      bezel shows, the background element is a child of the bezel element
      for the same reason, and its frame is relative to the bezel's.
*/
- (void)_drawBorderWithFrame:(CGRect)aFrame inView:(CPView)aView
{
    var bezelColor = [self _themeValueForAttribute:@"bezel-color" inView:aView],
        bezelFrame = nil;

    if (bezelColor)
    {
        var bezel = [aView _cellDrawingElement:@"border" forCell:self tagName:@"div"],
            bezelInset = [self _themeValueForAttribute:@"bezel-inset" inView:aView],
            isCSSBased = [bezelColor isCSSBased];

        bezelFrame = (!isCSSBased && bezelInset) ? CGRectInsetByInset(aFrame, bezelInset) : CGRectMakeCopy(aFrame);

        _CPCellRestoreCSSColor(bezel);
        _CPCellSetElementFrame(bezel, bezelFrame);

        if (isCSSBased)
        {
            bezel.style.background = "";
            bezel.style.border = "";
            _CPCellApplyCSSColor(bezel, bezelColor, aView);
        }
        else
            _CPCellApplyPlainColor(bezel, bezelColor, YES);
    }
    else
        [super _drawBorderWithFrame:aFrame inView:aView];

    var background = [aView _cellDrawingElement:@"background" forCell:self tagName:@"div"];

    _CPTextFieldCellPlaceBackground(background, [aView _cellDrawingElement:@"border" forCell:self], !!bezelFrame);

    if (!_drawsBackground || !_backgroundColor)
    {
        _CPCellHideElement(background);
        return;
    }

    var backgroundInset = [self _themeValueForAttribute:@"background-inset" inView:aView],
        frame = backgroundInset ? CGRectInsetByInset(aFrame, backgroundInset)
                                : (([self isBezeled] || [self isBordered]) ? [self drawingRectForBounds:aFrame] : CGRectMakeCopy(aFrame));

    if (bezelFrame)
        frame = CGRectOffset(frame, -CGRectGetMinX(bezelFrame), -CGRectGetMinY(bezelFrame));

    _CPCellRestoreCSSColor(background);
    _CPCellSetElementFrame(background, frame);

    if ([_backgroundColor isCSSBased])
    {
        background.style.background = "";
        background.style.border = "";
        _CPCellApplyCSSColor(background, _backgroundColor, aView);
    }
    else
        _CPCellApplyPlainColor(background, _backgroundColor, YES); /* fills, as a bezel does */
}

@end

var CPTextFieldCellBackgroundColorKey           = @"CPTextFieldCellBackgroundColorKey",
    CPTextFieldCellDrawsBackgroundKey           = @"CPTextFieldCellDrawsBackgroundKey",
    CPTextFieldCellTextColorKey                 = @"CPTextFieldCellTextColorKey",
    CPTextFieldCellBezelStyleKey                = @"CPTextFieldCellBezelStyleKey",
    CPTextFieldCellPlaceholderStringKey         = @"CPTextFieldCellPlaceholderStringKey",
    CPTextFieldCellPlaceholderAttributedKey     = @"CPTextFieldCellPlaceholderAttributedStringKey",
    CPTextFieldCellInputSourceLocalesKey        = @"CPTextFieldCellAllowedInputSourceLocalesKey";

@implementation CPTextFieldCell (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
    {
        if ([aCoder containsValueForKey:CPTextFieldCellBackgroundColorKey])
            _backgroundColor = [aCoder decodeObjectForKey:CPTextFieldCellBackgroundColorKey];

        if ([aCoder containsValueForKey:CPTextFieldCellTextColorKey])
            _textColor = [aCoder decodeObjectForKey:CPTextFieldCellTextColorKey];

        _drawsBackground = [aCoder decodeBoolForKey:CPTextFieldCellDrawsBackgroundKey];
        _bezelStyle = [aCoder decodeIntForKey:CPTextFieldCellBezelStyleKey];
        _placeholderString = [aCoder decodeObjectForKey:CPTextFieldCellPlaceholderStringKey];
        _placeholderAttributedString = [aCoder decodeObjectForKey:CPTextFieldCellPlaceholderAttributedKey];
        _allowedInputSourceLocales = [aCoder decodeObjectForKey:CPTextFieldCellInputSourceLocalesKey];
    }

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    if (_backgroundColor)
        [aCoder encodeObject:_backgroundColor forKey:CPTextFieldCellBackgroundColorKey];

    if (_textColor)
        [aCoder encodeObject:_textColor forKey:CPTextFieldCellTextColorKey];

    [aCoder encodeBool:_drawsBackground forKey:CPTextFieldCellDrawsBackgroundKey];
    [aCoder encodeInt:_bezelStyle forKey:CPTextFieldCellBezelStyleKey];

    if (_placeholderString)
        [aCoder encodeObject:_placeholderString forKey:CPTextFieldCellPlaceholderStringKey];

    if (_placeholderAttributedString)
        [aCoder encodeObject:_placeholderAttributedString forKey:CPTextFieldCellPlaceholderAttributedKey];

    if (_allowedInputSourceLocales)
        [aCoder encodeObject:_allowedInputSourceLocales forKey:CPTextFieldCellInputSourceLocalesKey];
}

@end
