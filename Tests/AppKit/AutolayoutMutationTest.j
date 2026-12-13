
@import <AppKit/AppKit.j>
@import <Foundation/Foundation.j>
#include "macros.h"

[CPApplication sharedApplication];

@implementation AutolayoutMutationTest : OJTestCase
{
    CPView contentView;
}

- (void)setUp
{
     var theWindow = [[CPWindow alloc] initWithContentRect:CGRectMake(0, 0, 100, 100) styleMask:CPBorderlessWindowMask];
     contentView = [theWindow contentView];
     [contentView setTranslatesAutoresizingMaskIntoConstraints:YES];
     [contentView _engageAutolayout];
     [theWindow orderFront:nil];
     // The first layout of the window: the window view is sized by its content size constraints.
     [[CPRunLoop mainRunLoop] performSelectors];
}

- (void)testSetPriorityAndLayout
{
     var sub = [[CPView alloc] initWithFrame:CGRectMakeZero()];
     [sub setTranslatesAutoresizingMaskIntoConstraints:NO];
     [contentView addSubview:sub];

     [[[sub leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10] setActive:YES];
     [[[sub topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:10] setActive:YES];
     var width = [[sub widthAnchor] constraintEqualToConstant:50];
     [width setPriority:900];
     [width setActive:YES];
     [[[sub heightAnchor] constraintEqualToConstant:50] setActive:YES];

     [contentView layoutSubtreeIfNeeded];
     OJTAssertEqual(CGRectGetWidth([sub frame]), 50);

     var width2 = [[sub widthAnchor] constraintEqualToConstant:70];
     [width2 setPriority:950];
     [width2 setActive:YES];
     [contentView layoutSubtreeIfNeeded];

     OJTAssertEqual(CGRectGetWidth([sub frame]), 70);
     [width2 setPriority:800];
     [contentView layoutSubtreeIfNeeded];

     OJTAssertFalse([sub needsUpdateConstraints]);
     OJTAssertEqual(CGRectGetWidth([sub frame]), 50);
 }


 - (void)testSetConstantAndLayout
 {
      var sub = [[CPView alloc] initWithFrame:CGRectMakeZero()];
      [sub setTranslatesAutoresizingMaskIntoConstraints:NO];
      [contentView addSubview:sub];

      [[[sub leftAnchor] constraintEqualToAnchor:[contentView leftAnchor] constant:10] setActive:YES];
      [[[sub topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:10] setActive:YES];
      var width = [[sub widthAnchor] constraintEqualToConstant:50];
      [width setActive:YES];
      [[[sub heightAnchor] constraintEqualToConstant:50] setActive:YES];

      [contentView layoutSubtreeIfNeeded];
      OJTAssertEqual(CGRectGetWidth([sub frame]), 50);

      [width setConstant:70];
      [contentView layoutSubtreeIfNeeded];

      OJTAssertFalse([sub needsUpdateConstraints]);
      OJTAssertEqual(CGRectGetWidth([sub frame]), 70);
  }

@end

/*
// Playground test
import Cocoa

import Cocoa
import PlaygroundSupport
import XCTest

class ConstraintTest : XCTestCase {

    var contentView : NSView?

    override func setUp() {
        contentView = NSView(frame:CGRect(x:0, y:0, width:100, height:100))
        contentView?.translatesAutoresizingMaskIntoConstraints = false
    }

    func testSetPriorityAndLayout() -> Void {
        let sub = NSView(frame:.zero)
        sub.translatesAutoresizingMaskIntoConstraints = false
        contentView?.addSubview(sub)
        sub.leftAnchor.constraint(equalTo: (contentView?.leftAnchor)!, constant: 10).isActive = true
        sub.topAnchor.constraint(equalTo: (contentView?.topAnchor)!, constant: 10).isActive = true
        let width = sub.widthAnchor.constraint(equalToConstant: 50)
        width.priority = 900
        width.isActive = true
        sub.heightAnchor.constraint(equalToConstant: 50).isActive = true

        contentView?.layoutSubtreeIfNeeded()
        OJTAssertEqual(sub.frame.width, 50)

        let width2 = sub.widthAnchor.constraint(equalToConstant: 70)
        width2.priority = 950
        width2.isActive = true
        contentView?.layoutSubtreeIfNeeded()

        OJTAssertEqual(sub.frame.width, 70)

        width2.priority = 900
        contentView?.layoutSubtreeIfNeeded()

        OJTAssertFalse(sub.needsUpdateConstraints)
        OJTAssertEqual(sub.frame.width, 50)
    }
}

let suite = XCTestSuite(forTestCaseClass: ConstraintTest.self)
suite.run()
*/
