/*
 * AppController.h
 * IntrinsicContentSizeTest
 *
 * Cocoa counterpart of Tests/Manual/Autolayout/IntrinsicContentSizeTest.
 * Resources/MainMenu.xib is a symlink to the xib of the Cappuccino test.
 */

#import <Cocoa/Cocoa.h>

@interface AppController : NSObject

@property (assign) IBOutlet NSWindow *theWindow;

- (IBAction)showAlignRects:(id)sender;

// The name does not match what the action does (the checkbox in the xib is titled "Size To Fit"): it shows the
// intrinsicContentSize rect of each view, it does not resize anything. The selector is kept because the xib is shared
// with the Cappuccino test.
- (IBAction)showIntrinsicSizes:(id)sender;

@end

@interface ContentView : NSView

@property (nonatomic) BOOL showAlignRects;
@property (nonatomic) BOOL showIntrinsicSize;

// The subviews whose rects are drawn: not the checkboxes (tag 999) nor the overlay.
- (NSArray<NSView *> *)measuredSubviews;

@end

// Draws the alignment and intrinsic size rects over the controls.
@interface AlignmentOverlayView : NSView
@end
