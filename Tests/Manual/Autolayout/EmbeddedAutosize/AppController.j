/*
 * AppController.j
 * EmbeddedAutosize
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
    var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(200,200,500,500) styleMask:CPTitledWindowMask|CPResizableWindowMask],
        contentView = [theWindow contentView];

    [contentView setBackgroundColor:[CPColor redColor]];

    [theWindow setTitle:@"EmbeddedAutosize"];
    [contentView setIdentifier:@"contentView"];
    // Enable Autolayout in this window.
    [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];

    // Autosize view
    var view = [[AutosizeLayout alloc] initWithFrame:CGRectMake(200, 200, 200, 200)];
    [subview setIdentifier:"blue"];
    [view setColor:[CPColor blueColor]];
    [view setAutoresizingMask:CPViewMinXMargin | CPViewMinYMargin | CPViewWidthSizable | CPViewHeightSizable];
    [view setCenter:[contentView center]];

    var subview = [[ColorView alloc] initWithFrame:CGRectMake(0, 0, 50, 50)];
    [subview setIdentifier:"yellow"];
    [subview setTranslatesAutoresizingMaskIntoConstraints:NO];
    [subview setAutoresizingMask:CPViewMinXMargin | CPViewMinYMargin | CPViewWidthSizable | CPViewHeightSizable];
    [subview setTag:100];
    [subview setColor:[CPColor yellowColor]];

    [contentView addSubview:view];
    [view addSubview:subview];

    [theWindow orderFront:self];
/*
    setTimeout(function() {
        let desc = [[theWindow _layoutEngine] description];
        console.log(desc);
    }, 2000);
*/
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

@implementation AutosizeLayout : ColorView
{
}

+(BOOL)refusesConstraintBasedLayout
{
    return YES;
}

@end
