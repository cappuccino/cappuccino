/*
 * _CPDisplayServer.j
 * AppKit
 *
 * Created by Francisco Tolmasky.
 * Copyright 2009, 280 North, Inc.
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

@import <Foundation/CPRunLoop.j>
@import "CPDOMDisplayServer.j"

PREPARE_DOM_OPTIMIZATION();

var displayObjects      = [],
    displayObjectsByUID = { },

    layoutObjects       = [],
    layoutObjectsByUID  = { },
    layoutHead          = 0, // index of the next layout object to lay out (see _CPDisplayServerLayoutIfNeeded).

    runLoop             = [CPRunLoop mainRunLoop],
    locked              = 0,
    retain              = 0;

function _CPDisplayServerAddDisplayObject(anObject)
{
    if (locked > 0) return;

    var UID = [anObject UID];

    if (typeof displayObjectsByUID[UID] !== "undefined")
        return;

    var index = displayObjects.length;

    displayObjectsByUID[UID] = index;
    displayObjects[index] = anObject;
}

function _CPDisplayServerAddLayoutObject(anObject)
{
    if (locked > 0) return;

    var UID = [anObject UID];

    if (typeof layoutObjectsByUID[UID] !== "undefined")
        return;

    var index = layoutObjects.length;

    layoutObjectsByUID[UID] = index;
    layoutObjects[index] = anObject;
}

/*
    Lays out the layout objects, including those added meanwhile, without displaying.
    -[CPView layoutSubtreeIfNeeded] calls it to apply the frames of the views changed by the layout engine
    (the superviews of the changed views lay out their subviews, see -[CPView layout]), while the layout objects may
    already be laid out by +[_CPDisplayServer run] or by an outer -layoutSubtreeIfNeeded: all of them share layoutHead.
*/

function _CPDisplayServerLayoutIfNeeded()
{
    while (layoutHead < layoutObjects.length)
    {
        var object = layoutObjects[layoutHead++];

        delete layoutObjectsByUID[[object UID]];
        [object layoutIfNeeded];
    }

    layoutObjects = [];
    layoutObjectsByUID = { };
    layoutHead = 0;
}

@implementation _CPDisplayServer : CPObject
{
}

// Lock input
+ (void)lock
{
    locked++;
}

// Unlock input
+ (void)unlock
{
    locked = MAX(locked - 1, 0);
}

// Lock output
+ (void)retain
{
    retain++;
}

// Unlock output
+ (void)release
{
    retain = MAX(retain - 1, 0);
}

+ (void)run
{
    while ((displayObjects.length || layoutObjects.length) && retain === 0)
    {
        var index = 0;

        _CPDisplayServerLayoutIfNeeded();

        index = 0;

        for (; index < displayObjects.length; ++index)
        {
            if (layoutObjects.length)
                break;

            var object = displayObjects[index];

            delete displayObjectsByUID[[object UID]];
            [object displayIfNeeded];
        }

        if (index === displayObjects.length)
        {
            displayObjects = [];
            displayObjectsByUID = { };
        }
        else
            displayObjects.splice(0, index);
    }

    [runLoop performSelector:@selector(run) target:self argument:nil order:0 modes:[CPDefaultRunLoopMode]];
}

@end

[_CPDisplayServer run];
