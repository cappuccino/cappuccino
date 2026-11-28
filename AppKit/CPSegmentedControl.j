/*
 * CPSegmentedControl.j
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
@import <Foundation/CPException.j>
@import <Foundation/CPIndexSet.j>

@import "CPControl.j"
@import "CPMenu.j"
@import "CPSegmentedCell.j"
@import "CPSegmentedControl_Constants.j"

@global CPApp

@class _CPSegmentItem

/*!
    @ingroup appkit
    @class CPSegmentedControl

    A horizontal row of segments, each a button. CPSegmentedControl is a
    facade over its cell, a CPSegmentedCell: the cell holds the segments,
    selects them, tracks the pointer and draws them; the control forwards
    its segment methods to the cell, owns the view and its theme, and lays
    the cell out.
*/
/*
    2026-12-09: Sizing. Canonical AppKit never resizes a segmented control
    by itself: code that builds one sizes it with -sizeToFit or with a
    frame, and the segment distribution fills the frame. The earlier form
    of this class widened itself whenever its segments changed;
    applications that relied on that call -sizeToFit now.

    Compatibility. The earlier form had methods that canonical AppKit does
    not: -segments, -setSegments:, -insertSegments:atIndexes:,
    -removeSegmentsAtIndexes:, -selectedTag, -frameForSegment:,
    -bezelFrameForSegment:, -contentFrameForSegment:, -testSegment:, -tile,
    -tileWithChangedSegment:, -trackSegment:, -drawSegmentBezel:highlight:,
    -drawSegment:highlight:, -isTracking, -createEphemeralSubviewNamed: and
    -rectForEphemeralSubviewNamed:. Applications may use them, so they stay,
    and work over the cell. They are kept only for compatibility.
*/
@implementation CPSegmentedControl : CPControl
{
    CPSegmentedCell     _cell;
}

+ (CPString)defaultThemeClass
{
    return "segmented-control";
}

+ (CPDictionary)themeAttributes
{
    return @{
            @"alignment": CPCenterTextAlignment,
            @"vertical-alignment": CPCenterVerticalTextAlignment,
            @"image-position": CPImageLeft,
            @"image-scaling": CPImageScaleNone,
            @"bezel-inset": CGInsetMakeZero(),
            @"content-inset": CGInsetMakeZero(),
            @"left-segment-bezel-color": [CPNull null],
            @"right-segment-bezel-color": [CPNull null],
            @"center-segment-bezel-color": [CPNull null],
            @"divider-bezel-color": [CPNull null],
            @"divider-thickness": 1.0,
            @"menu-indicator-image": [CPNull null],
            @"menu-indicator-width": 0.0,
            @"menu-offset": CGSizeMakeZero()
        };
}

/*!
    Returns the class of the cell that a new control uses: CPSegmentedCell.
*/
+ (Class)cellClass
{
    return [CPSegmentedCell class];
}

/*!
    Creates a select-one or other control with a segment for each label,
    sized to fit them.
    @param labels the labels of the segments
    @param aMode the tracking mode
    @param aTarget the target of the action
    @param anAction the action
*/
+ (id)segmentedControlWithLabels:(CPArray)labels trackingMode:(CPSegmentSwitchTracking)aMode target:(id)aTarget action:(SEL)anAction
{
    var control = [[self alloc] initWithFrame:CGRectMakeZero()];

    [control setSegmentCount:[labels count]];

    for (var i = 0, count = [labels count]; i < count; i++)
        [control setLabel:labels[i] forSegment:i];

    [control setTrackingMode:aMode];
    [control setTarget:aTarget];
    [control setAction:anAction];
    [control sizeToFit];

    return control;
}

/*!
    Creates a control with a segment for each image, sized to fit them.
    @param images the images of the segments
    @param aMode the tracking mode
    @param aTarget the target of the action
    @param anAction the action
*/
+ (id)segmentedControlWithImages:(CPArray)images trackingMode:(CPSegmentSwitchTracking)aMode target:(id)aTarget action:(SEL)anAction
{
    var control = [[self alloc] initWithFrame:CGRectMakeZero()];

    [control setSegmentCount:[images count]];

    for (var i = 0, count = [images count]; i < count; i++)
        [control setImage:images[i] forSegment:i];

    [control setTrackingMode:aMode];
    [control setTarget:aTarget];
    [control setAction:anAction];
    [control sizeToFit];

    return control;
}

- (id)initWithFrame:(CGRect)aRect
{
    self = [super initWithFrame:aRect];

    if (self)
        [self setCell:[[[[self class] cellClass] alloc] init]];

    return self;
}

// MARK: - Cell

/*!
    Returns the cell of the control.
*/
- (CPSegmentedCell)cell
{
    return _cell;
}

/*!
    Sets the cell of the control. The cell takes the control's target,
    action, enabled state and control size. It reads the font from the
    control's theme, where -setFont: puts it.
    @param aCell the new cell
*/
- (void)setCell:(CPSegmentedCell)aCell
{
    if (_cell === aCell)
        return;

    if (_cell)
    {
        [_cell _cancelTracking];
        [self _removeCellDrawingElementsForCell:_cell];
    }

    _cell = aCell;

    [_cell setControlView:self];
    [_cell setTarget:[self target]];
    [_cell setAction:[self action]];
    [_cell setEnabled:[self isEnabled]];
    [self _setCellControlSize:[self controlSize]];

    [self setNeedsLayout];
}

/*
    The cell tells the control that it changed: the control draws it again.
*/
- (void)updateCell:(CPCell)aCell
{
    [self setNeedsLayout];
    [self setNeedsDisplay:YES];

    [self invalidateIntrinsicContentSize];
}

// MARK: - Attributes that the cell shares

- (void)setTarget:(id)aTarget
{
    [super setTarget:aTarget];
    [_cell setTarget:aTarget];
}

- (void)setAction:(SEL)anAction
{
    [super setAction:anAction];
    [_cell setAction:anAction];
}

- (int)sendActionOn:(int)aMask
{
    [_cell sendActionOn:aMask];

    return [super sendActionOn:aMask];
}

- (void)setEnabled:(BOOL)isEnabled
{
    [super setEnabled:isEnabled];
    [_cell setEnabled:isEnabled];
}

/*!
    Sets the control's size.
    @param aControlSize the control's size
*/
- (void)setControlSize:(CPControlSize)aControlSize
{
    [super setControlSize:aControlSize];
    [self _setCellControlSize:aControlSize];
}

/*
    Gives the cell the control size.

    2026-12-09: CPControl's initializer passes CPThemeStateControlSizeRegular,
    a theme state, to -setControlSize: where a CPControlSize belongs. The
    cell takes only a CPControlSize, so a theme state becomes
    CPRegularControlSize here.
*/
- (void)_setCellControlSize:(CPControlSize)aControlSize
{
    [_cell setControlSize:(typeof aControlSize === "number") ? aControlSize : CPRegularControlSize];
}

/*
    Sets the font of the segments. CPControl keeps it as a theme value of
    the control, from which the cell reads it.
*/
- (void)setFont:(CPFont)aFont
{
    [super setFont:aFont];
    [self setNeedsLayout];
}

// MARK: - Sizing

/*!
    Resizes the control to fit its segments: the width of the segments side
    by side, and the height of the control's theme.
*/
- (void)sizeToFit
{
    var size = [_cell cellSize];

    [self setFrameSize:CGSizeMake(size.width, size.height > 0 ? size.height : CGRectGetHeight([self frame]))];
}

// MARK: - Segments and selection

/*!
    Returns the number of segments.
*/
- (CPInteger)segmentCount
{
    return [_cell segmentCount];
}

/*!
    Sets the number of segments. New segments are added at the end with
    default settings; segments past the new count are removed.
    @param aCount the new number of segments, from 0 to 2048
*/
- (void)setSegmentCount:(CPInteger)aCount
{
    [_cell setSegmentCount:aCount];
}

/*!
    Returns the index of the segment selected last, or -1.
*/
- (CPInteger)selectedSegment
{
    return [_cell selectedSegment];
}

/*!
    Selects a segment, or deselects every segment with -1.
    @param aSegment the index of the segment, or -1
*/
- (void)setSelectedSegment:(CPInteger)aSegment
{
    [_cell setSelectedSegment:aSegment];
}

/*!
    Returns the index of the selected segment, as -selectedSegment does.
    Canonical AppKit gives it so that a segmented control can drive a tab
    view with -[CPTabView takeSelectedTabViewItemFromSender:].
*/
- (CPInteger)indexOfSelectedItem
{
    return [self selectedSegment];
}

/*!
    Selects the first segment with a tag. Returns YES if there is one.
    @param aTag the tag
*/
- (BOOL)selectSegmentWithTag:(CPInteger)aTag
{
    return [_cell selectSegmentWithTag:aTag];
}

/*!
    Returns how the control selects segments as the user presses them.
*/
- (CPSegmentSwitchTracking)trackingMode
{
    return [_cell trackingMode];
}

/*!
    Sets how the control selects segments as the user presses them.
    @param aMode the tracking mode
*/
- (void)setTrackingMode:(CPSegmentSwitchTracking)aMode
{
    [_cell setTrackingMode:aMode];
}

/*!
    Returns the look of the segments.
*/
- (CPSegmentStyle)segmentStyle
{
    return [_cell segmentStyle];
}

/*!
    Sets the look of the segments.
    @param aStyle the segment style
*/
- (void)setSegmentStyle:(CPSegmentStyle)aStyle
{
    [_cell setSegmentStyle:aStyle];
}

/*!
    Returns how the segments without a fixed width share the width of the
    control. The default is CPSegmentDistributionFill.
*/
- (CPSegmentDistribution)segmentDistribution
{
    return [_cell _segmentDistribution];
}

/*!
    Sets how the segments without a fixed width share the width of the
    control.
    @param aDistribution the distribution
*/
- (void)setSegmentDistribution:(CPSegmentDistribution)aDistribution
{
    [_cell _setSegmentDistribution:aDistribution];
}

/*!
    Returns whether the control sends its action when a drag rests over a
    segment.
*/
- (BOOL)isSpringLoaded
{
    return [_cell _isSpringLoaded];
}

/*!
    Sets whether the control sends its action when a drag rests over a
    segment.
    @param isSpringLoaded YES to make the control spring-loaded
*/
- (void)setSpringLoaded:(BOOL)isSpringLoaded
{
    [_cell _setSpringLoaded:isSpringLoaded];
}

/*!
    Returns the colour of the bezel of the selected segment, or nil for the
    colour of the theme.
*/
- (CPColor)selectedSegmentBezelColor
{
    return [_cell _selectedSegmentBezelColor];
}

/*!
    Sets the colour of the bezel of the selected segment, in looks that use
    one; nil for the colour of the theme.
    @param aColor the colour, or nil
*/
- (void)setSelectedSegmentBezelColor:(CPColor)aColor
{
    [_cell _setSelectedSegmentBezelColor:aColor];
}

/*!
    Returns what the control is for.
*/
- (CPSegmentedControlRole)role
{
    return [_cell _role];
}

/*!
    Sets what the control is for.
    @param aRole the role
*/
- (void)setRole:(CPSegmentedControlRole)aRole
{
    [_cell _setRole:aRole];
}

/*!
    Returns the shape of the control's border.
*/
- (CPControlBorderShape)borderShape
{
    return [_cell _borderShape];
}

/*!
    Sets the shape of the control's border.
    @param aShape the border shape
*/
- (void)setBorderShape:(CPControlBorderShape)aShape
{
    [_cell _setBorderShape:aShape];
}

/*!
    In momentary accelerator mode, returns the value of the pressed segment:
    1.0 while a segment is pressed, 0.0 otherwise.
    @throws CPGenericException in any other tracking mode
*/
/*
    2026-12-09: Canonical AppKit raises NSGenericException outside
    momentary accelerator mode (macOS 27.3), and reports pressure from 1.0
    to near 2.0 where the hardware has it. See CPSegmentedCell+Tracking.j for
    why Cappuccino reports 1.0.
*/
- (double)doubleValueForSelectedSegment
{
    if ([self trackingMode] !== CPSegmentSwitchTrackingMomentaryAccelerator)
        [CPException raise:CPGenericException reason:@"-doubleValueForSelectedSegment is only valid for trackingMode=CPSegmentSwitchTrackingMomentaryAccelerator"];

    return [_cell _doubleValueForSelectedSegment];
}

// MARK: - Segment settings

- (void)setWidth:(float)aWidth forSegment:(CPInteger)aSegment
{
    [_cell setWidth:aWidth forSegment:aSegment];
}

- (float)widthForSegment:(CPInteger)aSegment
{
    return [_cell widthForSegment:aSegment];
}

- (void)setImage:(CPImage)anImage forSegment:(CPInteger)aSegment
{
    [_cell setImage:anImage forSegment:aSegment];
}

- (CPImage)imageForSegment:(CPInteger)aSegment
{
    return [_cell imageForSegment:aSegment];
}

- (void)setImageScaling:(CPImageScaling)aScaling forSegment:(CPInteger)aSegment
{
    [_cell setImageScaling:aScaling forSegment:aSegment];
}

- (CPImageScaling)imageScalingForSegment:(CPInteger)aSegment
{
    return [_cell imageScalingForSegment:aSegment];
}

- (void)setLabel:(CPString)aLabel forSegment:(CPInteger)aSegment
{
    [_cell setLabel:aLabel forSegment:aSegment];
}

- (CPString)labelForSegment:(CPInteger)aSegment
{
    return [_cell labelForSegment:aSegment];
}

- (void)setMenu:(CPMenu)aMenu forSegment:(CPInteger)aSegment
{
    [_cell setMenu:aMenu forSegment:aSegment];
}

- (CPMenu)menuForSegment:(CPInteger)aSegment
{
    return [_cell menuForSegment:aSegment];
}

- (void)setShowsMenuIndicator:(BOOL)shouldShow forSegment:(CPInteger)aSegment
{
    [_cell _setShowsMenuIndicator:shouldShow forSegment:aSegment];
}

- (BOOL)showsMenuIndicatorForSegment:(CPInteger)aSegment
{
    return [_cell _showsMenuIndicatorForSegment:aSegment];
}

- (void)setSelected:(BOOL)isSelected forSegment:(CPInteger)aSegment
{
    [_cell setSelected:isSelected forSegment:aSegment];
}

- (BOOL)isSelectedForSegment:(CPInteger)aSegment
{
    return [_cell isSelectedForSegment:aSegment];
}

- (void)setEnabled:(BOOL)isEnabled forSegment:(CPInteger)aSegment
{
    [_cell setEnabled:isEnabled forSegment:aSegment];
}

- (BOOL)isEnabledForSegment:(CPInteger)aSegment
{
    return [_cell isEnabledForSegment:aSegment];
}

- (void)setToolTip:(CPString)aToolTip forSegment:(CPInteger)aSegment
{
    [_cell setToolTip:aToolTip forSegment:aSegment];
}

- (CPString)toolTipForSegment:(CPInteger)aSegment
{
    return [_cell toolTipForSegment:aSegment];
}

- (void)setTag:(CPInteger)aTag forSegment:(CPInteger)aSegment
{
    [_cell setTag:aTag forSegment:aSegment];
}

- (CPInteger)tagForSegment:(CPInteger)aSegment
{
    return [_cell tagForSegment:aSegment];
}

- (void)setAlignment:(CPTextAlignment)anAlignment forSegment:(CPInteger)aSegment
{
    [_cell _setAlignment:anAlignment forSegment:aSegment];
}

- (CPTextAlignment)alignmentForSegment:(CPInteger)aSegment
{
    return [_cell _alignmentForSegment:aSegment];
}

// MARK: - Drawing and tracking

- (void)layoutSubviews
{
    [_cell drawWithFrame:[self bounds] inView:self];
}

/*
    The cell adds its own cursor rectangle, as NSControl has its cell do.
*/
- (void)resetCursorRects
{
    [_cell resetCursorRect:[self bounds] inView:self];
}

- (void)mouseDown:(CPEvent)anEvent
{
    if (![self isEnabled])
        return;

    [_cell trackMouse:anEvent inRect:[self bounds] ofView:self untilMouseUp:[[_cell class] prefersTrackingUntilMouseUp]];
}

/*
    The cell's tracking ended. It tracks until the release, so the control
    has nothing left to track.
*/
- (void)_cell:(CPCell)aCell didStopTrackingWithResult:(BOOL)aResult mouseIsUp:(BOOL)mouseIsUp
{
}

- (void)viewWillMoveToWindow:(CPWindow)aWindow
{
    [_cell _cancelTracking];
    [super viewWillMoveToWindow:aWindow];
}

// MARK: - Kept for compatibility

/*!
    Returns the tag of the selected segment, or -1 if no segment is
    selected. Kept for compatibility; canonical AppKit has no such method.
*/
- (int)selectedTag
{
    var segment = [self selectedSegment];

    return segment === -1 ? -1 : [self tagForSegment:segment];
}

/*!
    Returns a description of each segment, as an object with the
    properties label, image, menu, selected, enabled, tag, width and frame.
    The objects are copies; a change to one does not reach the control.
    Kept for compatibility.
*/
- (CPArray)segments
{
    var segments = [];

    for (var i = 0, count = [self segmentCount]; i < count; i++)
    {
        var segment = [[_CPSegmentItem alloc] init];

        [segment setLabel:[self labelForSegment:i]];
        [segment setImage:[self imageForSegment:i]];
        [segment setMenu:[self menuForSegment:i]];
        [segment setSelected:[self isSelectedForSegment:i]];
        [segment setEnabled:[self isEnabledForSegment:i]];
        [segment setTag:[self tagForSegment:i]];
        [segment setWidth:[self widthForSegment:i]];
        [segment setFrame:[self frameForSegment:i]];

        segments.push(segment);
    }

    return segments;
}

/*!
    Replaces the segments with segments described by the objects of an
    array, as -segments returns them. Kept for compatibility.
    @param segments objects with the properties of -segments
*/
- (void)setSegments:(CPArray)segments
{
    [self setSegmentCount:0];
    [self insertSegments:segments atIndexes:[CPIndexSet indexSetWithIndexesInRange:CPMakeRange(0, [segments count])]];
}

/*!
    Inserts segments described by the objects of an array, as -segments
    returns them, at indexes. Kept for compatibility.
    @param segments objects with the properties of -segments
    @param indices the indexes of the new segments
*/
- (void)insertSegments:(CPArray)segments atIndexes:(CPIndexSet)indices
{
    if ([segments count] === 0)
        return;

    [_cell _insertSegmentsAtIndexes:indices];

    var control = self,
        i = 0;

    [indices enumerateIndexesUsingBlock:function(anIndex, stop)
    {
        [control _setSegmentAtIndex:anIndex fromDescription:segments[i++]];
    }];
}

/*
    Gives the segment at anIndex the settings of aDescription, an object
    with the properties of -segments.
*/
- (void)_setSegmentAtIndex:(CPInteger)anIndex fromDescription:(id)aDescription
{
    if ([aDescription respondsToSelector:@selector(label)])
        [self setLabel:[aDescription label] forSegment:anIndex];

    if ([aDescription respondsToSelector:@selector(image)])
        [self setImage:[aDescription image] forSegment:anIndex];

    if ([aDescription respondsToSelector:@selector(menu)])
        [self setMenu:[aDescription menu] forSegment:anIndex];

    if ([aDescription respondsToSelector:@selector(enabled)])
        [self setEnabled:[aDescription enabled] forSegment:anIndex];

    if ([aDescription respondsToSelector:@selector(tag)])
        [self setTag:[aDescription tag] forSegment:anIndex];

    if ([aDescription respondsToSelector:@selector(width)])
        [self setWidth:[aDescription width] forSegment:anIndex];

    if ([aDescription respondsToSelector:@selector(selected)] && [aDescription selected])
        [self setSelected:YES forSegment:anIndex];
}

/*!
    Removes the segments at indexes. Kept for compatibility.
    @param indices the indexes of the segments to remove
*/
- (void)removeSegmentsAtIndexes:(CPIndexSet)indices
{
    if ([indices count] === 0)
        return;

    [_cell _removeSegmentsAtIndexes:indices];
}

/*!
    Returns the frame of a segment's bezel, in the control's coordinates.
    Kept for compatibility.
    @param aSegment the index of the segment
*/
- (CGRect)frameForSegment:(unsigned)aSegment
{
    return [self bezelFrameForSegment:aSegment];
}

/*!
    Returns the frame of a segment's bezel, in the control's coordinates.
    Kept for compatibility.
    @param aSegment the index of the segment
*/
- (CGRect)bezelFrameForSegment:(unsigned)aSegment
{
    var cell = _cell,
        bounds = [self bounds],
        view = self;

    return [_cell _performWithActiveView:self function:function()
    {
        var frames = [cell _segmentFramesInFrame:bounds inView:view];

        return frames[aSegment] || CGRectMakeZero();
    }];
}

/*!
    Returns the frame of a segment's content, in the control's coordinates.
    Kept for compatibility.
    @param aSegment the index of the segment
*/
- (CGRect)contentFrameForSegment:(unsigned)aSegment
{
    var cell = _cell,
        bezelFrame = [self bezelFrameForSegment:aSegment],
        view = self;

    return [_cell _performWithActiveView:self function:function()
    {
        return [cell _contentFrameForSegment:aSegment bezelFrame:bezelFrame inView:view];
    }];
}

/*!
    Returns the index of the segment at aPoint, in the control's
    coordinates, or -1. Kept for compatibility.
    @param aPoint the point
*/
- (unsigned)testSegment:(CGPoint)aPoint
{
    var cell = _cell,
        bounds = [self bounds],
        view = self;

    return [_cell _performWithActiveView:self function:function()
    {
        return [cell _segmentAtPoint:aPoint inFrame:bounds view:view];
    }];
}

/*!
    Lays the segments out again. Kept for compatibility; it does not resize
    the control (see -sizeToFit).
*/
- (void)tile
{
    [self setNeedsLayout];

    [self invalidateIntrinsicContentSize];
}

/*!
    Lays the segments out again. Kept for compatibility; it does not resize
    the control (see -sizeToFit).
    @param aSegment ignored
*/
- (void)tileWithChangedSegment:(CPInteger)aSegment
{
    [self setNeedsLayout];

    [self invalidateIntrinsicContentSize];
}

/*!
    Starts tracking a press. Kept for compatibility; -mouseDown: calls the
    cell itself.
    @param anEvent the event of the press
*/
- (void)trackSegment:(CPEvent)anEvent
{
    if ([anEvent type] === CPLeftMouseDown)
        [self mouseDown:anEvent];
}

/*!
    Highlights a segment, or removes the highlight. Kept for compatibility,
    for controls that track the pointer themselves.
    @param aSegment the index of the segment
    @param shouldHighlight YES to highlight it
*/
- (void)drawSegmentBezel:(int)aSegment highlight:(BOOL)shouldHighlight
{
    [_cell _setTrackedSegment:shouldHighlight ? aSegment : -1];
}

/*!
    Does nothing; the cell draws every segment. Kept for compatibility.
*/
- (void)drawSegment:(int)aSegment highlight:(BOOL)shouldHighlight
{
}

/*!
    Returns YES while the control tracks a press. Kept for compatibility.
*/
- (BOOL)isTracking
{
    return [_cell _isTracking];
}

/*!
    Returns the frame of an ephemeral subview. The control has none of its
    own; the cell draws into the control's element. Kept for compatibility.
*/
- (CGRect)rectForEphemeralSubviewNamed:(CPString)aName
{
    return [super rectForEphemeralSubviewNamed:aName];
}

/*!
    Creates an ephemeral subview. The control has none of its own. Kept for
    compatibility.
*/
- (CPView)createEphemeralSubviewNamed:(CPString)aName
{
    return [super createEphemeralSubviewNamed:aName];
}

/*
    Kept for compatibility: the earlier form tracked through -mouseDown:
    and a no-op -mouseUp:.
*/
- (void)mouseUp:(CPEvent)anEvent
{
}

/*
    Selects the first segment with a label. Used by the selected label
    binding.
*/
- (BOOL)_selectSegmentWithLabel:(CPString)aLabel
{
    for (var i = 0, count = [self segmentCount]; i < count; i++)
    {
        if ([self labelForSegment:i] == aLabel)
        {
            [self setSelectedSegment:i];
            return YES;
        }
    }

    return NO;
}

@end
// MARK: -
// MARK: ConstraintBasedLayout
@implementation CPSegmentedControl (ConstraintBasedLayout)

+ (CGSize)_defaultHuggingPriorities
{
    return CGSizeMake(CPLayoutPriorityDefaultHigh, CPLayoutPriorityDefaultHigh);
}

- (CGSize)intrinsicContentSize
{
    if (!_cell)
        return CGSizeMake(CPViewNoIntrinsicMetric, CPViewNoIntrinsicMetric);

    var size = [_cell cellSize];

    return [self _alignmentRectSizeForFrameSize:CGSizeMake(size.width, size.height)];
}

- (CGSize)_baselineFrameSize
{
    var size = _cell ? [_cell cellSize] : CGSizeMakeZero();

    return CGSizeMake([self frameSize].width, size.height > 0 ? size.height : [self frameSize].height);
}

- (CGRect)_baselineTextRectForFrameSize:(CGSize)aSize
{
    if ([self segmentCount] === 0)
        return nil;

    // Same vertical geometry as -contentFrameForSegment:.
    var contentInset = [_cell _themeValueForAttribute:@"content-inset" forSegment:0 inView:self] || CGInsetMakeZero();

    return CGRectMake(0.0, contentInset.top, aSize.width, aSize.height - contentInset.top - contentInset.bottom);
}

@end

var CPSegmentedControlCellKey = @"CPSegmentedControlCellKey";

/*
    2026-12-09: The control archives its cell, which holds the segments and
    their settings, as canonical AppKit's control does. Archives of the
    earlier form, which held the segments themselves, are not read: a cib is
    a build product, rebuilt with the current nib2cib.
*/
@implementation CPSegmentedControl (CPCoding)

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super initWithCoder:aCoder];

    if (self)
        [self setCell:[aCoder decodeObjectForKey:CPSegmentedControlCellKey] || [[[[self class] cellClass] alloc] init]];

    return self;
}

- (void)encodeWithCoder:(CPCoder)aCoder
{
    [super encodeWithCoder:aCoder];

    [aCoder encodeObject:_cell forKey:CPSegmentedControlCellKey];
}

@end

@implementation CPSegmentedControl (BindingSupport)

+ (Class)_binderClassForBinding:(CPString)aBinding
{
    if ([self _isSelectionBinding:aBinding])
        return [_CPSegmentedControlBinder class];

    return [super _binderClassForBinding:aBinding];
}

+ (BOOL)_isSelectionBinding:(CPString)aBinding
{
    return (aBinding === CPSelectedIndexBinding || aBinding === CPSelectedLabelBinding || aBinding === CPSelectedTagBinding);
}

+ (BOOL)isBindingExclusive:(CPString)aBinding
{
    return [self _isSelectionBinding:aBinding];
}

- (void)bind:(CPString)aBinding toObject:(id)anObject withKeyPath:(CPString)aKeyPath options:(CPDictionary)options
{
    if ([[self class] _isSelectionBinding:aBinding] && [self trackingMode] !== CPSegmentSwitchTrackingSelectOne)
    {
        CPLog.warn("Binding " + aBinding + " needs CPSegmentSwitchTrackingSelectOne tracking mode");
        return;
    }

    [super bind:aBinding toObject:anObject withKeyPath:aKeyPath options:options];
}

- (void)_reverseSetBinding
{
    [_CPSegmentedControlBinder _reverseSetValueFromExclusiveBinderForObject:self];
}

@end

var CPSegmentedControlNoSelectionPlaceholder = "CPSegmentedControlNoSelectionPlaceholder";

@implementation _CPSegmentedControlBinder : CPBinder
{
}

- (void)_updatePlaceholdersWithOptions:(CPDictionary)options
{
    [super _updatePlaceholdersWithOptions:options];

    [self _setPlaceholder:CPSegmentedControlNoSelectionPlaceholder forMarker:CPMultipleValuesMarker isDefault:YES];
    [self _setPlaceholder:CPSegmentedControlNoSelectionPlaceholder forMarker:CPNoSelectionMarker isDefault:YES];
    [self _setPlaceholder:CPSegmentedControlNoSelectionPlaceholder forMarker:CPNotApplicableMarker isDefault:YES];
    [self _setPlaceholder:CPSegmentedControlNoSelectionPlaceholder forMarker:CPNullMarker isDefault:YES];
}

- (void)setPlaceholderValue:(id)aValue withMarker:(CPString)aMarker forBinding:(CPString)aBinding
{
    if (aValue == CPSegmentedControlNoSelectionPlaceholder)
        [_source setSelected:NO forSegment:[_source selectedSegment]];
    else
        [self setValue:aValue forBinding:aBinding];
}

- (void)setValue:(id)aValue forBinding:(CPString)aBinding
{
    if (aBinding == CPSelectedIndexBinding)
        [_source setSelectedSegment:aValue];
    else if (aBinding == CPSelectedTagBinding)
        [_source selectSegmentWithTag:aValue];
    else if (aBinding == CPSelectedLabelBinding)
        [_source _selectSegmentWithLabel:aValue];
}

- (id)valueForBinding:(CPString)aBinding
{
    var selectedIndex = [_source selectedSegment];

    if (aBinding == CPSelectedIndexBinding)
        return selectedIndex;
    else if (aBinding == CPSelectedTagBinding)
        return [_source tagForSegment:selectedIndex];
    else if (aBinding == CPSelectedLabelBinding)
        return [_source labelForSegment:selectedIndex];
}

@end

/*
    The description of a segment that -segments returns and that
    -setSegments: and -insertSegments:atIndexes: take. Kept for
    compatibility; nib2cib also builds these from the segments of a xib.
*/
@implementation _CPSegmentItem : CPObject
{
    CPImage     image       @accessors;
    CPString    label       @accessors;
    CPMenu      menu        @accessors;
    BOOL        selected    @accessors;
    BOOL        enabled     @accessors;
    int         tag         @accessors;
    int         width       @accessors;

    CGRect      frame       @accessors;
}

- (id)init
{
    if (self = [super init])
    {
        image        = nil;
        label        = @"";
        menu         = nil;
        selected     = NO;
        enabled      = YES;
        tag          = -1;
        width        = 0;

        frame        = CGRectMakeZero();
    }
    return self;
}

@end
