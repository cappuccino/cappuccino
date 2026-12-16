/*
 * AppController.j
 * CPLayoutConstraintPerfTest
 *
 * Created by You on January 23, 2013.
 * Copyright 2013, Your Company All rights reserved.
 */
@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>

CPLogRegister(CPLogConsole);

@implementation ColorView : CPView
{
    CPColor color @accessors(property=color);
}

- (id)initWithFrame:(CGRect)aFrame
{
    self = [super initWithFrame:aFrame];

    color = [CPColor blackColor];

    return self;
}

- (void)drawRect:(CGRect)aRect
{
    var ctx = [[CPGraphicsContext currentContext] graphicsPort];
    [color set];

    CGContextFillRect(ctx, [self bounds]);
}

- (void)mouseDown:(CPEvent)anEvent
{
    if ([anEvent type] !== CPLeftMouseDown)
        return;

    [[[self window] _layoutEngine] print];
}

@end

@implementation AutosizeWindow : CPWindow
{
}

@end

@implementation AutolayoutWindow : CPWindow
{
}

@end

@implementation AppController : CPObject
{
    CPWindow theWindow;
    CPWindow constraintsWindow;
    CPWindow autoSizeWindow;
    CPInteger viewCount;
    CPInteger depth;
}

- (void)print:(id)sender
{
    [[constraintsWindow _layoutEngine] print];
}

- (void)applicationDidFinishLaunching:(CPNotification)aNotification
{
    constraintsWindow = NULL;
    autoSizeWindow = NULL;
    viewCount = 2;
    depth = 2;

    theWindow = [[CPWindow alloc] initWithContentRect:CGRectMakeZero() styleMask:CPBorderlessBridgeWindowMask];
    [theWindow orderFront:self];

    var button = [[CPButton alloc] initWithFrame:CGRectMake(50, 50, 100, 24)];
    [button setTitle:"Log Solver"];
    [button setTarget:self];
    [button setAction:@selector(print:)];
    [[theWindow contentView] addSubview:button];

    var label1 = [[CPTextField alloc] initWithFrame:CGRectMake(200, 50, 100, 24)];
    [label1 setTag:1];
    [label1 setEditable:NO];
    [label1 setAlignment:CPRightTextAlignment];
    [label1 setVerticalAlignment:CPCenterVerticalTextAlignment];
    [label1 setFont:[CPFont boldSystemFontOfSize:16]];
    [[theWindow contentView] addSubview:label1];

    var stepper1 = [[CPStepper alloc] initWithFrame:CGRectMake(310, 50, 40, 24)];
    [stepper1 setObjectValue:viewCount];
    [stepper1 setTarget:self];
    [stepper1 setAction:@selector(setViewCount:)];
    [[theWindow contentView] addSubview:stepper1];

    var label2 = [[CPTextField alloc] initWithFrame:CGRectMake(400, 50, 100, 24)];
    [label2 setTag:2];
    [label2 setEditable:NO];
    [label2 setAlignment:CPRightTextAlignment];
    [label2 setVerticalAlignment:CPCenterVerticalTextAlignment];
    [label2 setFont:[CPFont boldSystemFontOfSize:16]];
    [[theWindow contentView] addSubview:label2];

    var stepper2 = [[CPStepper alloc] initWithFrame:CGRectMake(510, 50, 40, 24)];
    [stepper2 setObjectValue:depth];
    [stepper2 setTarget:self];
    [stepper2 setAction:@selector(setDepth:)];
    [[theWindow contentView] addSubview:stepper2];

    [self updateLabels];
    [self setupWindows];
}

- (void)updateLabels
{
    [[[theWindow contentView] viewWithTag:1] setStringValue:"subviews = " + Math.pow(viewCount, 2)];
    [[[theWindow contentView] viewWithTag:2] setStringValue:"depth = " + depth];
}

- (void)setViewCount:(id)sender
{
    viewCount = [sender objectValue];
    [self updateLabels];
    [self setupWindows];
}

- (void)setDepth:(id)sender
{
    depth = [sender objectValue];
    [self updateLabels];
    [self setupWindows];
}

- (void)setupWindows
{
    if (autoSizeWindow !== NULL) {
        [autoSizeWindow close];
    }

    if (constraintsWindow !== NULL) {
        [constraintsWindow close];
    }

    autoSizeWindow = [[AutosizeWindow alloc] initWithContentRect:CGRectMake(0, 120, 600, 600) styleMask:CPResizableWindowMask];
    [autoSizeWindow setTitle:"Autosize"];
    var autosizeContentView = [autoSizeWindow contentView];

    constraintsWindow = [[AutolayoutWindow alloc] initWithContentRect:CGRectMake(610, 120, 600, 600) styleMask:CPResizableWindowMask];
    [constraintsWindow setTitle:"Autolayout"];
    var constraintContentView = [constraintsWindow contentView];

    // Enable Autolayout on this window.
    [constraintContentView setTranslatesAutoresizingMaskIntoConstraints:YES];
    [constraintContentView setIdentifier:@"ContentView"];

    var xmasks = [CPViewMaxXMargin, CPViewMinXMargin | CPViewMaxXMargin, CPViewMinXMargin],
        ymasks = [CPViewMaxYMargin, CPViewMinYMargin | CPViewMaxYMargin, CPViewMinYMargin];

    var NewViewBlock = function(num, rect, level, idx, hue)
    {
        var xmask = xmasks[(idx % num)],
            ymask = ymasks[FLOOR(idx / num)];

        var mask = xmask | ymask | CPViewWidthSizable | CPViewHeightSizable;

        var view = [[ColorView alloc] initWithFrame:rect];
        var alt = (Math.floor(idx / num) + (idx % num)) % 2 == 0;
        var color = [CPColor colorWithHue:hue saturation:1 brightness:(alt ? 1 : 0.5)];
        [view setColor:color];

        [view setAutoresizingMask:mask];
        [view setIdentifier:[CPString stringWithFormat:@"view_%d_%d" , (depth - level), idx]];

        return view;
    };
    const hue1 = Math.random();
    const hue2 = Math.random();
    [self recursivelyAddNumViews:viewCount toSuperview:autosizeContentView maxDepth:depth hue:hue1 withBlock:NewViewBlock];
    [self recursivelyAddNumViews:viewCount toSuperview:constraintContentView maxDepth:depth hue:hue2 withBlock:NewViewBlock];

    [autoSizeWindow orderFront:self];
    [constraintsWindow orderFront:self];

    CPLog.debug("constraintsWindow autolayout is " + ([constraintsWindow isAutolayoutEnabled] ? "on" : "off"));
    CPLog.debug("autoSizeWindow autolayout is " + ([autoSizeWindow isAutolayoutEnabled] ? "on" : "off"));
}

- (void)recursivelyAddNumViews:(CPInteger)num toSuperview:(CPView)aSuperview maxDepth:(int)maxDepth hue:hue withBlock:(Function)aBlock
{
    if (maxDepth == 0)
        return;

    var size = CGRectGetWidth([aSuperview frame]) / num;

    for (var i = 0; i < (num*num); i++)
    {
        var x = (i % num) * size,
            y = FLOOR(i / num) * size,
            rect = CGRectMake(x, y, size, size);

        var subview = aBlock(num, rect, maxDepth, i, hue);

        [aSuperview addSubview:subview];

        [self recursivelyAddNumViews:num toSuperview:subview maxDepth:(maxDepth-1) hue:hue withBlock:aBlock];
    }
}

@end
