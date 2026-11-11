/*
 * AppController.j
 * SimpleWindow
 *
 * Created by You on June 11, 2018.
 * Copyright 2018, Your Company All rights reserved.
 */

@import <Foundation/Foundation.j>
@import <AppKit/AppKit.j>

@implementation AppController : CPObject
{
}

- (void)applicationDidFinishLaunching:(CPNotification)aNotification
{
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(200, 200, 500, 500) styleMask:CPTitledWindowMask|CPResizableWindowMask],
        contentView = [theWindow contentView];

    [contentView setBackgroundColor:[CPColor redColor]];

    [theWindow setTitle:@"SimpleWindow"];
    [contentView setIdentifier:@"contentView"];
    // Enable Autolayout in this window.
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];

    var view = [[ColorView alloc] initWithFrame:CGRectMake(0, 0, 200, 200)];
    [view setColor:[CPColor blueColor]];
    [view setIdentifier:@"blueColor"];
    [view setCenter:[contentView center]];
    [view setAutoresizingMask:CPViewMinXMargin | CPViewMaxXMargin | CPViewMinYMargin | CPViewMaxYMargin];

    [contentView addSubview:view];

    [theWindow orderFront:self];

    setTimeout(function() {
        [[theWindow _layoutEngine] print];
    }, 5000);
}

@end


@implementation ColorView : CPView
{
    CPColor color @accessors(setter=setColor:);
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

@end
