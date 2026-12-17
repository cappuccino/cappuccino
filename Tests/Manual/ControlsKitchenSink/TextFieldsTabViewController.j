/*
 * TextFieldsTabViewController.j
 * ControlsKitchenSink
 *
 * Copyright (c) 2026 Daniel Böhringer, David Richardson
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

@import "KitchenSinkTabViewController.j"
@import "KitchenSinkColumnsView.j"
@import "KitchenSinkFlowView.j"
@import "LoremIpsum.j"
@import "TableExample.j"

/*
    The Text Fields tab shows the text field family: editable text fields with and without a
    placeholder, a secure text field, a search field, a token field and a combo box
    (CPSecureTextField, CPSearchField, CPTokenField and CPComboBox are text fields). Every field is editable, so the tab checks typing, selection,
    tokenizing and completion.

    Below the fields, a rich text editor fills the rest of the tab. It is a CPTextView in a
    scroll view that shows a horizontal ruler. Its sample text has one paragraph for each
    feature, so each feature is visible without setup: font styles, sizes and colours; centred
    and right alignment; first-line and hanging indents; and a table with left, centre, right
    and decimal tab stops. Click in a paragraph to show its indents and tab stops on the ruler.

    By default the text wraps to a page 720 points (10 inches) wide, as TextEdit's Wrap to Page
    does. The page keeps its width when the window is narrower, so the scroll view shows a
    horizontal scroller, and the right indent marker sits at the page's right edge.

    The controls above the editor set the text view's options. Each check box shows the current
    value of its option and changes it:
    -   Show Ruler: setRulerVisible:. The ruler belongs to the scroll view; the text view keeps
        it in step with the paragraph at the selection.
    -   Rich Text: setRichText:. The font, ruler and style commands need rich text.
    -   Editable: setEditable:. A text view that becomes editable also becomes selectable.
    -   Selectable: setSelectable:. A text view that stops being selectable also stops being
        editable.
    -   Wrap to Window: the text container tracks the width of the text view, which tracks the
        width of the scroll view, so the text wraps to the window and never scrolls sideways.
    The Units pop-up sets the ruler's measurement units. The ruler shows numbers only, as in
    AppKit, so the pop-up is where a viewer sees the unit. It starts at the default, which
    follows the browser language's region.

    The buttons insert sample content at the selection: Lorem Ipsum text, a table from
    Markdown, and images chosen with an open panel. Reset Text restores the sample text. The
    Fonts and Colors buttons open the shared panels, which change the selected text.
*/

/*
    The width of the page when the text does not wrap to the window, in points. 720 points is
    10 inches, so the ruler shows a whole number of inches.
*/
var TextFieldsPageWidth = 720.0;

@implementation TextFieldsTabViewController : KitchenSinkTabViewController
{
    CPTextView      _textView;
    CPScrollView    _editorScrollView;
    CPCheckBox      _rulerCheckBox;
    CPCheckBox      _richTextCheckBox;
    CPCheckBox      _editableCheckBox;
    CPCheckBox      _selectableCheckBox;
    CPCheckBox      _wrapToWindowCheckBox;
    CPPopUpButton   _unitsPopUp;
}

- (CPString)tabIdentifier
{
    return @"TextFields";
}

- (CPString)tabLabel
{
    return @"Text Fields";
}

- (void)loadView
{
    var containerView = [[KitchenSinkColumnsView alloc] initWithFrame:CGRectMake(0.0, 0.0, 560.0, 460.0)],
        margin = 15.0,
        availableWidth = CGRectGetWidth([containerView bounds]),
        boxWidth = (availableWidth - (margin * 3.0)) / 2.0,
        innerX = 15.0,
        startY = 15.0,
        gapY = 32.0,
        controlWidth = boxWidth - (innerX * 2.0),
        fieldHeight = 25.0,
        boxTopY = 20.0;

    // --- Text fields ---
    var textBox = [[CPBox alloc] initWithFrame:CGRectMake(margin, boxTopY, boxWidth, 100.0)];
    [textBox setTitle:@"Text Fields"];

    var textContent = [textBox contentView],
        currentY = startY;

    var placeholderField = [[CPTextField alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [placeholderField setEditable:YES];
    [placeholderField setBezeled:YES];
    [placeholderField setPlaceholderString:@"Placeholder"];
    [placeholderField setToolTip:@"Type something here. It has a placeholder."];
    [placeholderField setAutoresizingMask:CPViewWidthSizable];
    [textContent addSubview:placeholderField];
    currentY += gapY;

    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [textField setEditable:YES];
    [textField setBezeled:YES];
    [textField setStringValue:@"Text Field"];
    [textField setToolTip:@"A standard editable text field."];
    [textField setAutoresizingMask:CPViewWidthSizable];
    [textContent addSubview:textField];
    currentY += gapY;

    var secureField = [[CPSecureTextField alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [secureField setEditable:YES];
    [secureField setBezeled:YES];
    [secureField setPlaceholderString:@"Password"];
    [secureField setToolTip:@"A secure text field: it shows a bullet for each character."];
    [secureField setAutoresizingMask:CPViewWidthSizable];
    [textContent addSubview:secureField];
    currentY += gapY;

    var textBoxHeight = currentY + 15.0;

    // --- Search, token and combo box fields ---
    var specialBox = [[CPBox alloc] initWithFrame:CGRectMake(margin + boxWidth + margin, boxTopY, boxWidth, 100.0)];
    [specialBox setTitle:@"Search, Token and Combo Box"];

    var specialContent = [specialBox contentView];
    currentY = startY;

    var searchField = [[CPSearchField alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [searchField setPlaceholderString:@"Search..."];
    [searchField setToolTip:@"CPSearchField includes a search icon and clear button."];
    [searchField setAutoresizingMask:CPViewWidthSizable];
    [specialContent addSubview:searchField];
    currentY += gapY;

    var tokenField = [[CPTokenField alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [tokenField setObjectValue:["Token", "Field"]];
    [tokenField setEditable:YES];
    [tokenField setToolTip:@"CPTokenField tokenizes inputs separated by commas."];
    [tokenField setAutoresizingMask:CPViewWidthSizable];
    [specialContent addSubview:tokenField];
    currentY += gapY;

    var comboBox = [[CPComboBox alloc] initWithFrame:CGRectMake(innerX, currentY, controlWidth, fieldHeight)];
    [comboBox setPlaceholderString:@"Combo Box"];
    [comboBox addItemsWithObjectValues:["Alpha", "Beta", "Gamma"]];
    [comboBox setToolTip:@"Type a new value or select one from the dropdown."];
    [comboBox setAutoresizingMask:CPViewWidthSizable];
    [specialContent addSubview:comboBox];
    currentY += gapY;

    var boxHeight = MAX(textBoxHeight, currentY + 15.0);
    [textBox setFrameSize:CGSizeMake(boxWidth, boxHeight)];
    [specialBox setFrameSize:CGSizeMake(boxWidth, boxHeight)];

    [containerView setLeftColumn:textBox rightColumn:specialBox margin:margin];

    // --- Rich text editor ---
    var editorY = boxTopY + boxHeight + margin,
        editorBox = [[CPBox alloc] initWithFrame:CGRectMake(margin, editorY, availableWidth - 2.0 * margin, CGRectGetHeight([containerView bounds]) - editorY - margin)];
    [editorBox setTitle:@"Rich Text with Ruler"];

    var editorContent = [[KitchenSinkFlowView alloc] initWithFrame:[[editorBox contentView] frame]];
    [editorBox setContentView:editorContent];

    _rulerCheckBox = [self _optionCheckBoxWithTitle:@"Show Ruler" action:@selector(rulerOptionChanged:)];
    _richTextCheckBox = [self _optionCheckBoxWithTitle:@"Rich Text" action:@selector(richTextOptionChanged:)];
    _editableCheckBox = [self _optionCheckBoxWithTitle:@"Editable" action:@selector(editableOptionChanged:)];
    _selectableCheckBox = [self _optionCheckBoxWithTitle:@"Selectable" action:@selector(selectableOptionChanged:)];
    _wrapToWindowCheckBox = [self _optionCheckBoxWithTitle:@"Wrap to Window" action:@selector(wrapToWindowOptionChanged:)];

    [editorContent addFlowView:_rulerCheckBox];
    [editorContent addFlowView:_richTextCheckBox];
    [editorContent addFlowView:_editableCheckBox];
    [editorContent addFlowView:_selectableCheckBox];
    [editorContent addFlowView:_wrapToWindowCheckBox];

    var unitsLabel = [CPTextField labelWithTitle:@"Ruler Units:"];
    [editorContent addFlowView:unitsLabel];

    _unitsPopUp = [[CPPopUpButton alloc] initWithFrame:CGRectMake(0.0, 0.0, 120.0, fieldHeight) pullsDown:NO];

    var units = [[@"Inches", CPRulerViewUnitInches], [@"Centimetres", CPRulerViewUnitCentimeters], [@"Points", CPRulerViewUnitPoints], [@"Picas", CPRulerViewUnitPicas]];

    for (var i = 0; i < units.length; i++)
    {
        [_unitsPopUp addItemWithTitle:units[i][0]];
        [[_unitsPopUp lastItem] setRepresentedObject:units[i][1]];
    }

    [_unitsPopUp setToolTip:@"Sets the measurement units of the ruler."];
    [_unitsPopUp setTarget:self];
    [_unitsPopUp setAction:@selector(unitsChanged:)];
    [editorContent addFlowView:_unitsPopUp];

    [editorContent addFlowBreak];

    [editorContent addFlowView:[self _editorButtonWithTitle:@"Insert Lorem Ipsum" toolTip:@"Inserts Lorem Ipsum paragraphs at the selection." target:self action:@selector(insertLoremIpsum:)]];
    [editorContent addFlowView:[self _editorButtonWithTitle:@"Insert Table" toolTip:@"Inserts a table, made from Markdown, at the selection. Needs rich text." target:self action:@selector(insertTableExample:)]];
    [editorContent addFlowView:[self _editorButtonWithTitle:@"Insert Image…" toolTip:@"Inserts images chosen in an open panel. Needs rich text." target:self action:@selector(insertImage:)]];
    [editorContent addFlowView:[self _editorButtonWithTitle:@"Reset Text" toolTip:@"Restores the sample text. Undo cannot bring back the text it replaces." target:self action:@selector(resetText:)]];
    [editorContent addFlowView:[self _editorButtonWithTitle:@"Fonts…" toolTip:@"Opens the font panel, which changes the font of the selected text." target:[CPFontManager sharedFontManager] action:@selector(orderFrontFontPanel:)]];
    [editorContent addFlowView:[self _editorButtonWithTitle:@"Colors…" toolTip:@"Opens the colour panel, which colours the selected text." target:CPApp action:@selector(orderFrontColorPanel:)]];

    _editorScrollView = [[CPScrollView alloc] initWithFrame:CGRectMake(0.0, 0.0, 400.0, 200.0)];
    [_editorScrollView setBorderType:CPBezelBorder];
    [_editorScrollView setAutohidesScrollers:YES];
    [_editorScrollView setHasVerticalScroller:YES];
    [_editorScrollView setHasHorizontalScroller:YES];
    [editorContent setFillView:_editorScrollView];

    _textView = [[CPTextView alloc] initWithFrame:CGRectMake(0.0, 0.0, [_editorScrollView contentSize].width, [_editorScrollView contentSize].height)];
    [_textView setRichText:YES];
    [_textView setEditable:YES];
    [_textView setAllowsUndo:YES];
    [_textView setUsesFontPanel:YES];
    [[_textView textStorage] replaceCharactersInRange:CPMakeRange(0, 0) withAttributedString:[self _sampleText]];

    [_editorScrollView setDocumentView:_textView];
    [self _setWrapsToWindow:NO];

    [_editorScrollView setPostsFrameChangedNotifications:YES];
    [[CPNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(editorScrollViewFrameDidChange:)
                                                 name:CPViewFrameDidChangeNotification
                                               object:_editorScrollView];

    // The text view needs its enclosing scroll view before it can show the ruler.
    [_textView setRulerVisible:YES];
    [_textView setSelectedRange:CPMakeRange(0, 0)];

    [containerView setBottomView:editorBox];
    [self setView:containerView];

    [self synchronizeDependentControlStates];
}

- (CPCheckBox)_optionCheckBoxWithTitle:(CPString)aTitle action:(SEL)anAction
{
    var checkBox = [CPCheckBox checkBoxWithTitle:aTitle];

    [checkBox setTarget:self];
    [checkBox setAction:anAction];

    return checkBox;
}

- (CPButton)_editorButtonWithTitle:(CPString)aTitle toolTip:(CPString)aToolTip target:(id)aTarget action:(SEL)anAction
{
    var button = [CPButton buttonWithTitle:aTitle];

    [button setToolTip:aToolTip];
    [button setTarget:aTarget];
    [button setAction:anAction];

    return button;
}

/*
    Switches between wrapping to the window and wrapping to a page of fixed width.

    To wrap to the window, the text container tracks the width of the text view, and the text
    view resizes with the scroll view.

    To wrap to the page, the text container has the page width and does not track the text
    view. The text view is as wide as the page with its insets, and a narrower window scrolls.
    CPTextView never makes itself narrower than its clip view, so a window wider than the page
    leaves space to the right of the page. An NSTextView can be narrower than its clip view.

    Autoresizing cannot keep the text view at the page width or the clip view's width,
    whichever is wider: it would make the text view narrower than the page in a narrow window,
    or keep a width that a wider window gave it. So the text view does not resize its width
    with the scroll view. Instead, each change to the scroll view's frame sets its width again.
    See editorScrollViewFrameDidChange:.
*/
- (void)_setWrapsToWindow:(BOOL)shouldWrap
{
    var textContainer = [_textView textContainer],
        contentSize = [_editorScrollView contentSize];

    if (shouldWrap)
    {
        [textContainer setWidthTracksTextView:YES];
        [_textView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];
        [_textView setFrameSize:CGSizeMake(contentSize.width, [_textView frameSize].height)];
    }
    else
    {
        [textContainer setWidthTracksTextView:NO];
        [textContainer setContainerSize:CGSizeMake(TextFieldsPageWidth + 2.0 * [textContainer lineFragmentPadding], [textContainer containerSize].height)];
        [_textView setAutoresizingMask:CPViewHeightSizable];
        [self _fitTextViewToPage];
    }

    [_textView updateRuler];
}

/*
    Sets the text view to the width of the page with its insets. CPTextView widens it to the
    clip view's width if that is wider.
*/
- (void)_fitTextViewToPage
{
    var containerWidth = [[_textView textContainer] containerSize].width;

    [_textView setFrameSize:CGSizeMake(containerWidth + 2.0 * [_textView textContainerInset].width, [_textView frameSize].height)];
}

- (void)editorScrollViewFrameDidChange:(CPNotification)aNotification
{
    if (![[_textView textContainer] widthTracksTextView])
        [self _fitTextViewToPage];
}

/*
    The sample text gives each feature a paragraph of its own, and names the feature in it.
*/
- (CPAttributedString)_sampleText
{
    var bodyFont = [CPFont systemFontOfSize:13.0],
        boldFont = [CPFont boldSystemFontOfSize:13.0],
        italicFont = [[CPFontManager sharedFontManager] convertFont:bodyFont toHaveTrait:CPItalicFontMask],
        text = [[CPMutableAttributedString alloc] initWithString:@""];

    var plainStyle = [[CPParagraphStyle defaultParagraphStyle] mutableCopy];

    var centredStyle = [[CPParagraphStyle defaultParagraphStyle] mutableCopy];
    [centredStyle setAlignment:CPCenterTextAlignment];

    var rightStyle = [[CPParagraphStyle defaultParagraphStyle] mutableCopy];
    [rightStyle setAlignment:CPRightTextAlignment];

    var firstLineStyle = [[CPParagraphStyle defaultParagraphStyle] mutableCopy];
    [firstLineStyle setFirstLineHeadIndent:36.0];

    var hangingStyle = [[CPParagraphStyle defaultParagraphStyle] mutableCopy];
    [hangingStyle setFirstLineHeadIndent:0.0];
    [hangingStyle setHeadIndent:36.0];

    var tableStyle = [[CPParagraphStyle defaultParagraphStyle] mutableCopy];
    [tableStyle setTabStops:[
        [[CPTextTab alloc] initWithType:CPLeftTabStopType location:20.0],
        [[CPTextTab alloc] initWithType:CPCenterTabStopType location:170.0],
        [[CPTextTab alloc] initWithType:CPRightTabStopType location:290.0],
        [[CPTextTab alloc] initWithType:CPDecimalTabStopType location:380.0]
    ]];

    var append = function(aString, aFont, aStyle, otherAttributes)
    {
        var attributes = [CPMutableDictionary dictionaryWithObjectsAndKeys:aFont, CPFontAttributeName, aStyle, CPParagraphStyleAttributeName];

        if (otherAttributes)
            [attributes addEntriesFromDictionary:otherAttributes];

        [text appendAttributedString:[[CPAttributedString alloc] initWithString:aString attributes:attributes]];
    };

    append(@"A Centred Heading\n", [CPFont boldSystemFontOfSize:16.0], centredStyle);

    append(@"This paragraph shows ", bodyFont, plainStyle);
    append(@"bold", boldFont, plainStyle);
    append(@", ", bodyFont, plainStyle);
    append(@"italic", italicFont, plainStyle);
    append(@", ", bodyFont, plainStyle);
    append(@"underlined", bodyFont, plainStyle, @{ CPUnderlineStyleAttributeName: CPUnderlineStyleSingle });
    append(@", ", bodyFont, plainStyle);
    append(@"larger", [CPFont systemFontOfSize:18.0], plainStyle);
    append(@" and ", bodyFont, plainStyle);
    append(@"coloured", bodyFont, plainStyle, @{ CPForegroundColorAttributeName: [CPColor colorWithRed:0.80 green:0.20 blue:0.25 alpha:1.0] });
    append(@" text.\n", bodyFont, plainStyle);

    append(@"This paragraph has a first-line indent. Its first line starts 36 points in, and the lines after it wrap back to the left margin. On the ruler, the first-line indent marker stands apart from the left indent marker.\n", bodyFont, firstLineStyle);

    append(@"This paragraph has a hanging indent. Its first line starts at the left margin, and the lines after it wrap to 36 points in. On the ruler, the left indent marker stands to the right of the first-line indent marker.\n", bodyFont, hangingStyle);

    append(@"This line is aligned to the right.\n", bodyFont, rightStyle);

    append(@"\tLeft\tCentre\tRight\tDecimal\n", boldFont, tableStyle);
    append(@"\tApples\tred\t12\t3.5\n", bodyFont, tableStyle);
    append(@"\tBananas\tyellow\t120\t12.25\n", bodyFont, tableStyle);
    append(@"\tCherries\tdark red\t1,440\t0.125\n", bodyFont, tableStyle);

    append(@"Click in a paragraph to show its indents and tab stops on the ruler. Drag a marker to change them. Control-click a tab stop to change its type.", bodyFont, plainStyle);

    return text;
}

// --------------------------------------------------------------------------------
// Editor options
// --------------------------------------------------------------------------------

- (void)rulerOptionChanged:(id)sender
{
    [_textView setRulerVisible:[sender state] === CPOnState];
    [self synchronizeDependentControlStates];
}

- (void)richTextOptionChanged:(id)sender
{
    [_textView setRichText:[sender state] === CPOnState];
    [self synchronizeDependentControlStates];
}

- (void)editableOptionChanged:(id)sender
{
    [_textView setEditable:[sender state] === CPOnState];
    [self synchronizeDependentControlStates];
}

- (void)selectableOptionChanged:(id)sender
{
    [_textView setSelectable:[sender state] === CPOnState];
    [self synchronizeDependentControlStates];
}

- (void)wrapToWindowOptionChanged:(id)sender
{
    [self _setWrapsToWindow:[sender state] === CPOnState];
    [self synchronizeDependentControlStates];
}

- (void)unitsChanged:(id)sender
{
    [[_editorScrollView horizontalRulerView] setMeasurementUnits:[[sender selectedItem] representedObject]];
}

// --------------------------------------------------------------------------------
// Editor content
// --------------------------------------------------------------------------------

/*
    The insert actions act at the text view's selection, as Edit menu items would, so they
    first make the text view the first responder. The text view inserts only while it is
    editable, and inserts a table or an image only in rich text.
*/
- (void)insertLoremIpsum:(id)sender
{
    [[_textView window] makeFirstResponder:_textView];
    [_textView insertText:[LoremIpsum text]];
}

- (void)insertTableExample:(id)sender
{
    [[_textView window] makeFirstResponder:_textView];
    [_textView insertText:[TableExample attributedString]];
}

- (void)insertImage:(id)sender
{
    [[_textView window] makeFirstResponder:_textView];
    [_textView insertImage:sender];
}

/*
    Reset Text replaces the text storage directly, so it works in a text view that is not
    editable. It is not an edit the user can undo, so it also removes the text view's undo
    actions, which refer to text that no longer exists.
*/
- (void)resetText:(id)sender
{
    var textStorage = [_textView textStorage];

    [textStorage replaceCharactersInRange:CPMakeRange(0, [textStorage length]) withAttributedString:[self _sampleText]];
    [[_textView undoManager] removeAllActionsWithTarget:_textView];
    [_textView setSelectedRange:CPMakeRange(0, 0)];
    [_textView scrollRangeToVisible:CPMakeRange(0, 0)];
}

/*
    Each control shows the text view's current value, because one option can change another:
    an editable text view is selectable, and a text view that is not selectable is not editable.
    While the window's controls are disabled, the text view is not editable, so Editable shows
    off until they are enabled again.
*/
- (void)synchronizeDependentControlStates
{
    if (!_textView)
        return;

    [_rulerCheckBox setState:[_textView isRulerVisible] ? CPOnState : CPOffState];
    [_richTextCheckBox setState:[_textView isRichText] ? CPOnState : CPOffState];
    [_editableCheckBox setState:[_textView isEditable] ? CPOnState : CPOffState];
    [_selectableCheckBox setState:[_textView isSelectable] ? CPOnState : CPOffState];
    [_wrapToWindowCheckBox setState:[[_textView textContainer] widthTracksTextView] ? CPOnState : CPOffState];

    var ruler = [_editorScrollView horizontalRulerView];

    if (ruler)
        [_unitsPopUp selectItemAtIndex:[_unitsPopUp indexOfItemWithRepresentedObject:[ruler measurementUnits]]];
}

@end
