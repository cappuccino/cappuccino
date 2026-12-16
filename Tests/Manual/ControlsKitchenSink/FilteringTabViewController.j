/*
 * FilteringTabViewController.j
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

@import "PeriodicTable.j"

/*
    The Filtering tab shows row filtering with a predicate editor, the kind of filter that a
    smart playlist or a mail rule builds. The table lists the 118 chemical elements. Each row
    of the editor is one condition, such as "Category is Noble gas" or "Atomic Mass is greater
    than 50", and the top row says whether all or any of the conditions must be true. The table
    shows only the elements that match, and the line below the editor counts them.

    From top to bottom:
    -   A search field filters by name or symbol, the simple filter of most web pages.
    -   The "Try an Example" menu fills in the editor with a working filter. This shows a filter
        before the viewer builds one, and it tests the editor's round trip from a predicate back
        to its rows (setObjectValue:).
    -   The predicate editor (CPPredicateEditor) has one row template for each kind of value:
        text (name, symbol), numbers (atomic number, atomic mass), fixed choices (category,
        state) and a yes or no value (radioactive). Its formatting dictionary gives the key
        paths their display names.
    -   The status line counts the matching elements, and shows the predicate in its text form,
        for the developer. A line below it explains what a predicate is: a filter held as data,
        like a SQL WHERE clause or a LINQ Where expression. Like a LINQ expression tree, a
        CPPredicate can be evaluated against objects in memory or translated for a data store.
    -   The table is bound to an array controller. The search and the editor together set the
        array controller's filter predicate. Click a column heading to sort. The Category
        column sorts in the order of the periodic table, not of the alphabet: its sort
        descriptor is a CPSortDescriptor subclass that compares the rows itself.

    CPPredicateEditor is a subclass of CPRuleEditor, so the tab also exercises the rule editor.
    The rule editor's own delegate-driven form, which builds rows without templates, has no
    manual test here.
*/

/*
    Shows a yes or no value as text in the table.
*/
@implementation FilteringYesNoTransformer : CPValueTransformer
{
}

+ (Class)transformedValueClass
{
    return [CPString class];
}

+ (BOOL)allowsReverseTransformation
{
    return NO;
}

- (id)transformedValue:(id)aValue
{
    return aValue ? @"Yes" : @"No";
}

@end

/*
    Sorts elements by category in the order of the periodic table, from the alkali metals to
    the actinides. The names of the categories say nothing about that order, so the descriptor
    overrides compareObject:toObject: and compares the places of the two categories in
    [PeriodicTable categories]. It has no state of its own, so reversedSortDescriptor, which a
    second click on the column heading uses, needs no override.
*/
@implementation FilteringCategorySortDescriptor : CPSortDescriptor
{
}

- (CPComparisonResult)compareObject:(id)lhsObject toObject:(id)rhsObject
{
    var categories = [PeriodicTable categories],
        lhsIndex = [categories indexOfObject:[lhsObject valueForKeyPath:[self key]]],
        rhsIndex = [categories indexOfObject:[rhsObject valueForKeyPath:[self key]]],
        result = lhsIndex < rhsIndex ? CPOrderedAscending : (lhsIndex > rhsIndex ? CPOrderedDescending : CPOrderedSame);

    return [self ascending] ? result : -result;
}

@end

@implementation FilteringTabViewController : KitchenSinkTabViewController
{
    CPArrayController   _arrayController;
    CPPredicateEditor   _predicateEditor;
    CPSearchField       _searchField;
    CPPopUpButton       _examplesPopUp;
    CPTextField         _countField;
    CPTextField         _predicateField;
    CPArray             _examples;
}

- (id)init
{
    if (self = [super init])
    {
        _arrayController = [[CPArrayController alloc] init];
        [_arrayController setContent:[PeriodicTable elements]];
        [_arrayController setEditable:NO];

        // Each example is a title and the predicate it puts in the editor.
        _examples = [
            [@"Noble Gases", [CPPredicate predicateWithFormat:@"category == %@", PeriodicTableNobleGas]],
            [@"Liquids at Room Temperature", [CPPredicate predicateWithFormat:@"state == %@", @"Liquid"]],
            [@"Radioactive Gases", [CPPredicate predicateWithFormat:@"state == %@ AND radioactive == %@", @"Gas", YES]],
            [@"Alkali or Alkaline Earth Metals", [CPPredicate predicateWithFormat:@"category == %@ OR category == %@", PeriodicTableAlkaliMetal, PeriodicTableAlkalineEarthMetal]],
            [@"Halogens Heavier Than 50", [CPPredicate predicateWithFormat:@"category == %@ AND mass > %@", PeriodicTableHalogen, 50]],
            [@"Symbols Beginning with C", [CPPredicate predicateWithFormat:@"symbol BEGINSWITH[c] %@", @"c"]],
            [@"All Elements", [CPPredicate predicateWithFormat:@"number > %@", 0]]
        ];
    }

    return self;
}

- (CPString)tabIdentifier
{
    return @"Filtering";
}

- (CPString)tabLabel
{
    return @"Filtering";
}

- (void)loadView
{
    var containerView = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 560.0, 460.0)],
        margin = 15.0,
        width = CGRectGetWidth([containerView bounds]) - 2.0 * margin,
        y = margin;

    var introField = [CPTextField labelWithTitle:@"Build conditions to filter the table, as in a smart playlist or a mail rule. Each row is one condition."];
    [introField setFrame:CGRectMake(margin, y, width, 20.0)];
    [introField setAutoresizingMask:CPViewWidthSizable];
    [containerView addSubview:introField];
    y += 28.0;

    _searchField = [[CPSearchField alloc] initWithFrame:CGRectMake(margin, y, 220.0, 30.0)];
    [_searchField setPlaceholderString:@"Search name or symbol"];
    [_searchField setSendsSearchStringImmediately:YES];
    [_searchField setTarget:self];
    [_searchField setAction:@selector(filterDidChange:)];
    [containerView addSubview:_searchField];

    _examplesPopUp = [[CPPopUpButton alloc] initWithFrame:CGRectMake(margin + 232.0, y + 2.0, 240.0, 25.0) pullsDown:YES];
    [_examplesPopUp addItemWithTitle:@"Try an Example"];

    for (var i = 0; i < _examples.length; i++)
    {
        [_examplesPopUp addItemWithTitle:_examples[i][0]];
        [[_examplesPopUp lastItem] setRepresentedObject:_examples[i][1]];
    }

    [_examplesPopUp setToolTip:@"Fills in the editor with a working filter."];
    [_examplesPopUp setTarget:self];
    [_examplesPopUp setAction:@selector(chooseExample:)];
    [containerView addSubview:_examplesPopUp];
    y += 40.0;

    var editorHeight = 150.0,
        editorScrollView = [[CPScrollView alloc] initWithFrame:CGRectMake(margin, y, width, editorHeight)];
    [editorScrollView setBorderType:CPBezelBorder];
    [editorScrollView setAutohidesScrollers:YES];
    [editorScrollView setHasHorizontalScroller:NO];
    [editorScrollView setAutoresizingMask:CPViewWidthSizable];

    _predicateEditor = [[CPPredicateEditor alloc] initWithFrame:CGRectMake(0.0, 0.0, [editorScrollView contentSize].width, editorHeight)];
    [_predicateEditor setRowHeight:25.0];
    [_predicateEditor setAutoresizingMask:CPViewWidthSizable];
    [_predicateEditor setRowTemplates:[self _rowTemplates]];
    [_predicateEditor setFormattingDictionary:@{
        @"name": @"Name",
        @"symbol": @"Symbol",
        @"number": @"Atomic Number",
        @"mass": @"Atomic Mass",
        @"category": @"Category",
        @"state": @"State",
        @"radioactive": @"Radioactive"
    }];
    [_predicateEditor setTarget:self];
    [_predicateEditor setAction:@selector(filterDidChange:)];

    [editorScrollView setDocumentView:_predicateEditor];
    [containerView addSubview:editorScrollView];

    [[CPNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(predicateEditorRowsDidChange:)
                                                 name:CPRuleEditorRowsDidChangeNotification
                                               object:_predicateEditor];
    y += editorHeight + 8.0;

    _countField = [CPTextField labelWithTitle:@""];
    [_countField setFrame:CGRectMake(margin, y, width, 20.0)];
    [_countField setFont:[CPFont boldSystemFontOfSize:12.0]];
    [_countField setAutoresizingMask:CPViewWidthSizable];
    [containerView addSubview:_countField];
    y += 20.0;

    _predicateField = [CPTextField labelWithTitle:@""];
    [_predicateField setFrame:CGRectMake(margin, y, width, 18.0)];
    [_predicateField setFont:[CPFont systemFontOfSize:11.0]];
    [_predicateField setTextColor:[CPColor secondaryLabelColor]];
    [_predicateField setLineBreakMode:CPLineBreakByTruncatingTail];
    [_predicateField setAutoresizingMask:CPViewWidthSizable];
    [containerView addSubview:_predicateField];
    y += 18.0;

    var explanationField = [CPTextField labelWithTitle:@"A predicate is a filter held as data, like a SQL WHERE clause or a LINQ Where expression."];
    [explanationField setFrame:CGRectMake(margin, y, width, 18.0)];
    [explanationField setFont:[CPFont systemFontOfSize:11.0]];
    [explanationField setTextColor:[CPColor secondaryLabelColor]];
    [explanationField setLineBreakMode:CPLineBreakByTruncatingTail];
    [explanationField setAutoresizingMask:CPViewWidthSizable];
    [containerView addSubview:explanationField];
    y += 26.0;

    var tableScrollView = [[CPScrollView alloc] initWithFrame:CGRectMake(margin, y, width, CGRectGetHeight([containerView bounds]) - y - margin)];
    [tableScrollView setBorderType:CPBezelBorder];
    [tableScrollView setAutohidesScrollers:YES];
    [tableScrollView setAutoresizingMask:CPViewWidthSizable | CPViewHeightSizable];

    var tableView = [[CPTableView alloc] initWithFrame:[tableScrollView bounds]];
    [tableView setUsesAlternatingRowBackgroundColors:YES];
    [tableView setAllowsMultipleSelection:YES];

    [self _addColumnWithKey:@"number" title:@"Number" width:70.0 alignment:CPRightTextAlignment transformer:nil toTableView:tableView];
    [self _addColumnWithKey:@"symbol" title:@"Symbol" width:60.0 alignment:CPLeftTextAlignment transformer:nil toTableView:tableView];
    [self _addColumnWithKey:@"name" title:@"Name" width:130.0 alignment:CPLeftTextAlignment transformer:nil toTableView:tableView];
    [self _addColumnWithKey:@"category" title:@"Category" width:170.0 alignment:CPLeftTextAlignment transformer:nil toTableView:tableView];
    [self _addColumnWithKey:@"state" title:@"State" width:80.0 alignment:CPLeftTextAlignment transformer:nil toTableView:tableView];
    [self _addColumnWithKey:@"mass" title:@"Atomic Mass" width:100.0 alignment:CPRightTextAlignment transformer:nil toTableView:tableView];
    [self _addColumnWithKey:@"radioactive" title:@"Radioactive" width:90.0 alignment:CPLeftTextAlignment transformer:[[FilteringYesNoTransformer alloc] init] toTableView:tableView];

    [[tableView tableColumnWithIdentifier:@"category"] setSortDescriptorPrototype:[FilteringCategorySortDescriptor sortDescriptorWithKey:@"category" ascending:YES]];

    [tableView bind:CPSelectionIndexesBinding toObject:_arrayController withKeyPath:@"selectionIndexes" options:nil];
    [tableView bind:@"sortDescriptors" toObject:_arrayController withKeyPath:@"sortDescriptors" options:nil];

    [tableScrollView setDocumentView:tableView];
    [containerView addSubview:tableScrollView];

    [self setView:containerView];

    // Start with a working filter, so the first view of the tab shows what the editor does.
    [_predicateEditor setObjectValue:_examples[0][1]];
    [self filterDidChange:self];
}

/*
    One template for each kind of value. The compound template makes the top row, which says
    whether all or any of the conditions must be true. Text comparisons ignore case.
*/
- (CPArray)_rowTemplates
{
    var keyPaths = function(names)
    {
        return names.map(function(aName) { return [CPExpression expressionForKeyPath:aName]; });
    };

    var constants = function(values)
    {
        return values.map(function(aValue) { return [CPExpression expressionForConstantValue:aValue]; });
    };

    var compoundTemplate = [[CPPredicateEditorRowTemplate alloc] initWithCompoundTypes:[CPAndPredicateType, CPOrPredicateType]];

    var textTemplate = [[CPPredicateEditorRowTemplate alloc] initWithLeftExpressions:keyPaths([@"name", @"symbol"])
                                                        rightExpressionAttributeType:CPStringAttributeType
                                                                            modifier:CPDirectPredicateModifier
                                                                           operators:[CPContainsPredicateOperatorType, CPBeginsWithPredicateOperatorType, CPEndsWithPredicateOperatorType, CPEqualToPredicateOperatorType]
                                                                             options:CPCaseInsensitivePredicateOption];

    var numberTemplate = [[CPPredicateEditorRowTemplate alloc] initWithLeftExpressions:keyPaths([@"number", @"mass"])
                                                          rightExpressionAttributeType:CPDoubleAttributeType
                                                                              modifier:CPDirectPredicateModifier
                                                                             operators:[CPEqualToPredicateOperatorType, CPNotEqualToPredicateOperatorType, CPLessThanPredicateOperatorType, CPGreaterThanPredicateOperatorType, CPLessThanOrEqualToPredicateOperatorType, CPGreaterThanOrEqualToPredicateOperatorType]
                                                                               options:0];

    var categoryTemplate = [[CPPredicateEditorRowTemplate alloc] initWithLeftExpressions:keyPaths([@"category"])
                                                                        rightExpressions:constants([PeriodicTable categories])
                                                                                modifier:CPDirectPredicateModifier
                                                                               operators:[CPEqualToPredicateOperatorType, CPNotEqualToPredicateOperatorType]
                                                                                 options:0];

    var stateTemplate = [[CPPredicateEditorRowTemplate alloc] initWithLeftExpressions:keyPaths([@"state"])
                                                                     rightExpressions:constants([PeriodicTable states])
                                                                             modifier:CPDirectPredicateModifier
                                                                            operators:[CPEqualToPredicateOperatorType, CPNotEqualToPredicateOperatorType]
                                                                              options:0];

    var radioactiveTemplate = [[CPPredicateEditorRowTemplate alloc] initWithLeftExpressions:keyPaths([@"radioactive"])
                                                               rightExpressionAttributeType:CPBooleanAttributeType
                                                                                   modifier:CPDirectPredicateModifier
                                                                                  operators:[CPEqualToPredicateOperatorType]
                                                                                    options:0];

    return [compoundTemplate, textTemplate, numberTemplate, categoryTemplate, stateTemplate, radioactiveTemplate];
}

- (void)_addColumnWithKey:(CPString)aKey title:(CPString)aTitle width:(float)aWidth alignment:(CPTextAlignment)anAlignment transformer:(CPValueTransformer)aTransformer toTableView:(CPTableView)aTableView
{
    var column = [[CPTableColumn alloc] initWithIdentifier:aKey],
        dataView = [[CPTextField alloc] initWithFrame:CGRectMakeZero()];

    [[column headerView] setStringValue:aTitle];
    [column setWidth:aWidth];
    [column setEditable:NO];
    [column setSortDescriptorPrototype:[CPSortDescriptor sortDescriptorWithKey:aKey ascending:YES]];

    [dataView setAlignment:anAlignment];
    [column setDataView:dataView];

    [aTableView addTableColumn:column];
    [column bind:CPValueBinding
        toObject:_arrayController
     withKeyPath:@"arrangedObjects." + aKey
         options:aTransformer ? [CPDictionary dictionaryWithObject:aTransformer forKey:CPValueTransformerBindingOption] : nil];
}

// --------------------------------------------------------------------------------
// Filtering
// --------------------------------------------------------------------------------

- (void)chooseExample:(id)sender
{
    var predicate = [[sender selectedItem] representedObject];

    if (!predicate)
        return;

    [_predicateEditor setObjectValue:predicate];
    [self filterDidChange:sender];
}

- (void)predicateEditorRowsDidChange:(CPNotification)aNotification
{
    [self filterDidChange:_predicateEditor];
}

/*
    The search and the editor filter together: an element is shown when it matches both.
*/
- (void)filterDidChange:(id)sender
{
    var editorPredicate = [_predicateEditor objectValue],
        searchString = [_searchField stringValue],
        searchPredicate = [searchString length] ? [CPPredicate predicateWithFormat:@"name CONTAINS[c] %@ OR symbol ==[c] %@", searchString, searchString] : nil,
        predicate = nil;

    if (editorPredicate && searchPredicate)
        predicate = [CPCompoundPredicate andPredicateWithSubpredicates:[searchPredicate, editorPredicate]];
    else
        predicate = editorPredicate || searchPredicate;

    [_arrayController setFilterPredicate:predicate];

    var shownCount = [[_arrayController arrangedObjects] count],
        totalCount = [[_arrayController content] count];

    [_countField setStringValue:[CPString stringWithFormat:@"Showing %d of %d elements", shownCount, totalCount]];
    [_predicateField setStringValue:predicate ? @"Predicate: " + [predicate predicateFormat] : @"No filter"];
}

@end
