/*
 *  DropInArchiveTest.j
 *  AppKit
 *
 *  Created by David Richardson on 31/10/2026.
 *  Copyright David Richardson 2026.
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

@import "DropInArchiveFixtures.j"

/*
    The frameworks must read back what they write. A cib is a build product: an
    application that updates its frameworks is rebuilt, and nib2cib writes its cibs
    again with the frameworks' own encoders. So the archives under test are written
    and read by the same build.

    2026-12-02: two tests here read archives and cibs written by main and compared
    them with main's views after main's layout. They tested that stale build products
    load with newer frameworks, which the build never requires, and a correct change
    to layout failed them. They are removed.

    The reference for a view is the view before it was archived, so a build cannot
    pass by restoring something else. A warning during decoding is a failure. The
    classes under test are those in the drop-in baseline, so a class cannot leave
    this test unnoticed. The test reports every difference it finds.
*/
var fs = require("fs"),
    path = require("path");

@implementation DropInArchiveTest : OJTestCase
{
    CPString    resources;
    CPArray     warnings;
    Function    logWarning;
}

- (void)setUp
{
    // This will init the global var CPApp which are used internally in the AppKit
    [[CPApplication alloc] init];

    resources = path.join(path.dirname(__filename), "Resources");
    warnings = [];
    logWarning = CPLog.warn;

    CPLog.warn = function(aMessage)
    {
        warnings.push(String(aMessage));
    };
}

- (void)tearDown
{
    CPLog.warn = logWarning;
}

- (id)jsonNamed:(CPString)aName
{
    return JSON.parse(fs.readFileSync(path.join(resources, aName), {encoding: 'utf-8'}));
}

- (CPArray)viewClassNames
{
    return Object.keys([self jsonNamed:@"DropInBaseline.json"].construction).filter(function(aClassName)
    {
        return !DropInArchiveExclusion(aClassName);
    });
}

- (void)assertNoDifferences:(CPArray)differences
{
    [self assertTrue:differences.length === 0 message:"\n" + differences.join("\n")];
}

- (void)moveWarningsNamed:(CPString)aName into:(CPArray)differences
{
    warnings.forEach(function(aWarning)
    {
        differences.push(aName + " warned: " + aWarning);
    });

    warnings = [];
}

/*
    A view that is archived and read back must be the same view, with the same
    content.
*/
- (void)testNewArchivesRestoreTheOriginalView
{
    var differences = [];

    [self viewClassNames].forEach(function(aClassName)
    {
        try
        {
            var result = DropInArchiveRoundTrip(objj_getClass(aClassName));

            DropInTreeDifferences(result.original, result.decoded, aClassName, differences);
        }
        catch (anException)
        {
            differences.push(aClassName + ": " + String(anException));
        }

        [self moveWarningsNamed:aClassName into:differences];
    });

    [self assertNoDifferences:differences];
}

@end
