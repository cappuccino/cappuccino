/*
 * NSSplitViewController.j
 * nib2cib
 *
 * Created by David Richardson on 2026-12-03.
 * Copyright 2026, David Richardson.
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

/*
    A xib holds a split view controller only as a view controller whose custom class is
    NSSplitViewController, with a view outlet to its split view; it cannot hold split view
    items. NSViewController.j decodes it, and NSClassSwapper writes its class name mapped
    to CPSplitViewController.

    2026-12-03: the mapping (CP_NSMapClassName) maps a name only when the CP class exists
    in nib2cib, which loads only the classes its plugins import. No plugin imported
    CPSplitViewController, so the cib named NSSplitViewController and the controller loaded
    as a plain CPViewController. This file imports the class, with CPSplitViewItem.
*/
@import <AppKit/CPSplitViewController.j>
