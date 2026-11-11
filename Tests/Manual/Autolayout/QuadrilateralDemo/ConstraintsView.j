
const EDIT_PRIORITY = 490;

@import "CPMouseTracker.j"

@implementation ColorView : CPView
{
    CPColor         fillColor;
    CPArray         layoutPoints @accessors(readonly);
    CPMouseTracker  mouseTracker;
    CPLayoutPoint   trackingPoint;
    CGPoint         currentLocation;

    CPPopover       popover;
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    fillColor = [CPColor randomColor];
    mouseTracker = [[CPMouseTracker alloc] init];
    layoutPoints = [CPArray array];

    currentLocation = CGPointMakeZero();
    trackingPoint = nil;
    popover = nil;

    return self;
}

- (void)drawString:(CPString)aString inRect:(CGRect)aRect
{
    var ctx = [[CPGraphicsContext currentContext] graphicsPort];

    CGContextSelectFont(ctx, [CPFont boldSystemFontOfSize:20]);
    var metrics = ctx.measureText(aString);
    CGContextShowTextAtPoint(ctx, CGRectGetMinX(aRect) + (CGRectGetWidth(aRect) - metrics.width)/2, CGRectGetMaxY(aRect) -  (CGRectGetHeight(aRect))/2, aString);
}
/*
- (CPLayoutPoint)layoutPointContainingAnchor:(CPLayoutAnchor)anAnchor
{
    var idx = [layoutPoints indexOfObjectPassingTest:function(point, idx)
    {
        return [point xAxisAnchor] == anAnchor || [point yAxisAnchor] == anAnchor;
    }];

    if (idx !== CPNotFound)
        return [layoutPoints objectAtIndex:idx];

    return nil;
}
*/
- (void)drawGridInRect:(CGRect)aRect context:(CGContext)aContext
{
    var x = 0;
    var y = 0;
    var maxY = CGRectGetHeight(aRect);
    var maxX = CGRectGetWidth(aRect);
    var p = [CPBezierPath bezierPath];
    while(x < maxX)
    {
        [p moveToPoint:CGPointMake(x, 0)];
        [p lineToPoint:CGPointMake(x, maxY)];
        x += 100;
    }

    while(y < maxY)
    {
        [p moveToPoint:CGPointMake(0, y)];
        [p lineToPoint:CGPointMake(maxX, y)];
        y += 100;
    }

    [[CPColor grayColor] setStroke];
    [p stroke];
}

- (void)drawRect:(CGRect)aRect
{
    // Please, do not look at the drawing code, it's really quick & dirty.
    var ctx = [[CPGraphicsContext currentContext] graphicsPort];
    [fillColor set];
    CGContextFillRect(ctx, [self bounds]);

    [self drawGridInRect:[self bounds] context:ctx];

    var normal = [CPColor blackColor],
        selected = [CPColor blueColor];
//        moving = [CPColor lightGrayColor];

    var engine = [self _layoutEngine];
    var path = [CPBezierPath bezierPath];
    var rectanglePath = [CPBezierPath bezierPath];
    [path setLineWidth:3];
    [rectanglePath setLineWidth:2];

    [layoutPoints enumerateObjectsUsingBlock:function(point, idx, stop)
    {
        var p = [point locationInEngine:engine];

        if (idx == 0)
        {
            [path moveToPoint:p];
        }
        else if (idx == 4)
        {
            [rectanglePath moveToPoint:p];
        }
        else if (idx < 4)
        {
            [path lineToPoint:p];
        }
        else
        {
            [rectanglePath lineToPoint:p];
        }

        if (idx == 3)
        {
            [path closePath];
        }
        else if (idx == 7)
        {
            [rectanglePath closePath];
        }
    }];

    [normal setStroke];

    [[CPColor colorWithWhite:0.5 alpha:0.2] setFill];
    [rectanglePath fill];

    [rectanglePath stroke];
    [path stroke];

    [layoutPoints enumerateObjectsUsingBlock:function(point, idx, stop)
    {
        var isSelected = (point == trackingPoint);
        //var color =  isSelected ? selected : (([point moving]) ? moving : normal);
        var color =  isSelected ? selected : normal;

        var p = [point locationInEngine:engine];
        var rect = CGRectMake(p.x - 25, p.y - 25, 50, 50);
        var ovalPath = [CPBezierPath bezierPathWithOvalInRect:rect];

        [color setFill];
        [ovalPath fill];

        var priority = isSelected ? EDIT_PRIORITY : [point initialPriority];
        [[CPColor whiteColor] setFill];
        [self drawString:ROUND(priority) inRect:rect];
    }];
}

- (CPPopover)popover
{
    if (popover == nil)
    {
        popover = [[CPPopover alloc] init];
        [popover setBehavior:CPPopoverBehaviorTransient];
        [popover setDelegate:self];
        var vc = [[ContentViewController alloc] init];
        [vc setTarget:self];
        [popover setContentViewController:vc];
    }

    return popover;
}

- (void)closePopover:(id)sender
{
    [popover close];
}

- (void)popoverDidClose:(CPPopover)aPopover
{
    var controller = [popover contentViewController],
        currentLayoutPoint = [controller layoutPoint],
        priority = [controller priority];

    [currentLayoutPoint setInitialPriority:priority];
    [controller setLayoutPoint:nil];
    [self setNeedsDisplay:YES];
    // FIXME/ Why is this necessary ? Is it a problem with CPPopover ?
    [[CPRunLoop currentRunLoop] performSelectors];
}

- (void)popoverWillShow:(CPPopover)aPopover
{
    var controller = [aPopover contentViewController],
        currentLayoutPoint = [controller layoutPoint],
        priority = [currentLayoutPoint initialPriority];

    [controller setPriority:priority];
}

- (void)rightMouseDown:(CPEvent)theEvent
{
    if ([theEvent type] !== CPRightMouseDown)
        return;

    var clickedPoint = [self layoutPointAtLocation:[self convertPointFromBase:[theEvent locationInWindow]]];

    if (clickedPoint)
    {
        [[[self popover] contentViewController] setLayoutPoint:clickedPoint];

        var p = [clickedPoint locationInEngine:[self _layoutEngine]];
        [[self popover] showRelativeToRect:CGRectMake(p.x-25, p.y-25, 50, 50) ofView:self preferredEdge:1];
    }
}

- (void)mouseDown:(CPEvent)theEvent
{
    if ([theEvent type] !== CPLeftMouseDown)
        return;

    if ([theEvent modifierFlags] & CPControlKeyMask)
    {
        [self rightMouseDown:theEvent];
    }
    else if ([theEvent modifierFlags] & CPCommandKeyMask)
    {
        CPLog.debug("ContentView\n" + [[[self superview] constraints] description]);
        CPLog.debug("\n\nContainer\n" + [[self constraints] description]);
        CPLog.debug("\n\nContainer\n" + [[[self constraints] arrayByApplyingBlock:function(cst){ return [cst _solverConstraintsInEngine:[self _layoutEngine]].toString();}] componentsJoinedByString:@"\n"]);
    }
    else
    {
        [mouseTracker trackWithEvent:theEvent inView:self withDelegate:self];
    }
}

- (BOOL)mouseTracker:(CPMouseTracker)tracker shouldStartTrackingWithEvent:(CPEvent)anEvent
{
    var locationInWindow = [anEvent locationInWindow];
    trackingPoint = [self layoutPointAtLocation:[self convertPointFromBase:locationInWindow]];

    if (trackingPoint == nil)
        return NO;

    currentLocation = locationInWindow;
    [trackingPoint setPriority:EDIT_PRIORITY];

    return YES;
}

- (BOOL)mouseTracker:(CPMouseTracker)tracker shouldContinueTrackingWithEvent:(CPEvent)anEvent
{
    if (trackingPoint == nil)
        return NO;

    var locationInWindow = [anEvent locationInWindow],
        moveOffset = CGPointMake(locationInWindow.x - currentLocation.x, locationInWindow.y - currentLocation.y);

    [trackingPoint moveByOffset:moveOffset inEngine:[self _layoutEngine]];
    currentLocation = locationInWindow;

    [[self window] setNeedsLayout];
    [self setNeedsDisplay:YES];

    return YES;
}

- (void)mouseTracker:(CPMouseTracker)tracker didStopTrackingWithEvent:(CPEvent)anEvent
{
    [layoutPoints enumerateObjectsUsingBlock:function(point, idx, stop)
    {
        if (point == trackingPoint) {
            [point resetPriority];
            trackingPoint = nil;
        } else {
            [point updateStayConstraintsInEngine:[self _layoutEngine]];
        }
        //[point setMoving:NO];
    }];

    [[self window] setNeedsLayout];
    [self setNeedsDisplay:YES];

    currentLocation = CGPointMakeZero();
}

- (CPLayoutPoint)layoutPointAtLocation:(CGPoint)localEventPoint
{
    var idx = [layoutPoints indexOfObjectPassingTest:function(point, idx, stop)
    {
        var location = [point locationInEngine:[self _layoutEngine]],
            grabrect = CGRectMake(location.x - 25, location.y - 25, 50, 50);

        return CGRectContainsPoint(grabrect, localEventPoint);
    }];

    return (idx !== CPNotFound) ? [layoutPoints objectAtIndex:idx] : nil;
}

@end

@implementation ContentViewController : CPViewController
{
    CPLayoutPoint layoutPoint @accessors;
    CPInteger priority @accessors;
    id target @accessors;
}

+ (void)initialize
{
    var transformer = [[CPFloatToIntegerTransformer alloc] init];
    [CPValueTransformer setValueTransformer:transformer forName:@"FloatToInt"];
}

-(id)initWithCibName:(id)aName owner:(id)anOwner
{
    self = [super initWithCibName:aName owner:anOwner];

    priority = 0;

    return self;
}

- (void)setPriority:(CPInteger)p
{
    if (priority !== p)
    {
        priority = p;
        CPLog.debug(_cmd + priority);
    }
}

- (void)viewDidLoad
{
    CPLog.debug(_cmd);

    [[self view] setFrame:CGRectMake(0, 0, 290, 42)];
    var slider = [[CPSlider alloc] initWithFrame:CGRectMake(10, 10, 150, 22)];
    [slider setIdentifier:@"Slider"];
    [slider setContinuous:YES];
    [slider setMaxValue:999];
    [[self view] addSubview:slider];
    [[self view] setNeedsLayout];

    var textField = [[CPTextField alloc] initWithFrame:CGRectMake(170, 10, 50, 22)];
    [textField setIdentifier:@"TextField"];
    [textField setFont:[CPFont boldSystemFontOfSize:20]];
    [[self view] addSubview:textField];

    var oc = [[CPObjectController alloc] init];
    [oc bind:CPContentBinding toObject:self withKeyPath:@"self" options:nil];
    [textField bind:CPValueBinding toObject:oc withKeyPath:@"selection.priority" options:@{CPValueTransformerNameBindingOption:"FloatToInt"}];
    [slider bind:CPValueBinding toObject:oc withKeyPath:@"selection.priority" options:nil];

    var ok = [[CPButton alloc] initWithFrame:CGRectMake(230, 7, 50, 28)];
    [ok setIdentifier:@"OKButton"];
    [ok setTitle:"OK"];
    [ok setTarget:target];
    [ok setAction:@selector(closePopover:)];
    [[self view] addSubview:ok];
}

@end
