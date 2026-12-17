/*
 * CPSecureTextFieldCellTest.j
 * AppKit Tests
 *
 * Tests of CPSecureTextFieldCell against canonical AppKit's
 * NSSecureTextFieldCell: the bullets it draws in place of its text, its
 * placeholder, copying and coding. The test environment has no DOM: the
 * drawing elements are plain objects with the same style properties.
 */

@import <AppKit/AppKit.j>

@implementation CPSecureTextFieldCellTest : OJTestCase
{
    CPView  view;
}

- (void)setUp
{
    /* Sets the global CPApp, which AppKit uses. */
    [[CPApplication alloc] init];

    view = [[CPView alloc] initWithFrame:CGRectMake(0.0, 0.0, 200.0, 40.0)];
}

- (CPString)titleOf:(CPSecureTextFieldCell)aCell
{
    [aCell drawWithFrame:CGRectMake(0.0, 0.0, 100.0, 20.0) inView:view];

    return [view _cellDrawingElement:@"title" forCell:aCell].textContent;
}

- (void)testASecureCellIsATextFieldCell
{
    [self assertTrue:[[[CPSecureTextFieldCell alloc] init] isKindOfClass:CPTextFieldCell]];
}

- (void)testTheCellEchosBulletsByDefault
{
    [self assertTrue:[[[CPSecureTextFieldCell alloc] initTextCell:@""] echosBullets]];
}

- (void)testTheCellDrawsABulletForEachCharacter
{
    var cell = [[CPSecureTextFieldCell alloc] initTextCell:@"secret"];

    [self assert:@"••••••" equals:[self titleOf:cell]];
    [self assert:@"secret" equals:[cell stringValue]];
}

- (void)testWithoutBulletsTheCellDrawsNoCharacters
{
    var cell = [[CPSecureTextFieldCell alloc] initTextCell:@"secret"];

    [cell setEchosBullets:NO];

    [self assert:@"" equals:[self titleOf:cell]];
    [self assert:@"secret" equals:[cell stringValue]];
}

- (void)testAnEmptyCellDrawsItsPlaceholder
{
    var cell = [[CPSecureTextFieldCell alloc] initTextCell:@""];

    [cell setPlaceholderString:@"Password"];

    [self assert:@"Password" equals:[self titleOf:cell]];
}

- (void)testACopyKeepsTheSetting
{
    var cell = [[CPSecureTextFieldCell alloc] initTextCell:@"secret"];

    [cell setEchosBullets:NO];

    [self assertFalse:[[cell copy] echosBullets]];
}

- (void)testCodingKeepsTheSettingAndTheText
{
    var cell = [[CPSecureTextFieldCell alloc] initTextCell:@"secret"];

    [cell setEchosBullets:NO];

    var decoded = [CPKeyedUnarchiver unarchiveObjectWithData:[CPKeyedArchiver archivedDataWithRootObject:cell]];

    [self assertFalse:[decoded echosBullets]];
    [self assert:@"secret" equals:[decoded stringValue]];
}

@end
