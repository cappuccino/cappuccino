/*
 * CPContentSizeLayoutConstraint.j
 * AppKit
 *
 * Created by Romain Brestac on April 26, 2018.
 * Copyright 2026, Romain Brestac. All rights reserved.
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

@import <Foundation/_CGGeometry.j>
@import "CPLayoutConstraint.j"
@import "CPLayoutAnchor.j"

@class CPLayoutConstraintEngine

const CPContentSizeLayoutConstraintPendingHuggingPriorityUpdate = 1 << 0,
      CPContentSizeLayoutConstraintPendingCompressPriorityUpdate = 1 << 1;

@implementation CPContentSizeLayoutConstraint : CPLayoutConstraint
{
    CPLayoutPriority _huggingPriority  @accessors(getter=huggingPriority);
    CPLayoutPriority _compressPriority @accessors(getter=compressPriority);
    CPInteger        _contentSizeConstraintFlags;
}

+ (CPSet)keyPathsForValuesAffectingValueForKey:(CPString)aKey
{
    if (aKey == @"description")
    {
        return [CPSet setWithObjects:@"constant", @"huggingPriority", @"compressPriority"];
    }

    return [CPSet set];
}

- (id)initWithLayoutItem:(id)anItem value:(float)value huggingPriority:(CPLayoutPriority)huggingPriority compressionResistancePriority:(CPLayoutPriority)compressionResistancePriority orientation:(CPLayoutConstraintOrientation)anOrientation
{
    self = [super init];

    if (self)
    {
        _huggingPriority = huggingPriority;
        _compressPriority = compressionResistancePriority;
        _constant = value;
        // The container is set by -[CPView addConstraint:] (-_addOrRemoveContentSizeConstraint:). With the
        // Cocoa meaning of -isActive (held by a view), a container set here would make the constraint look active and
        // the view would not add it.
        // _container = anItem;
        var attribute = (anOrientation === CPLayoutConstraintOrientationHorizontal) ? CPLayoutAttributeWidth : CPLayoutAttributeHeight;
        _firstAnchor = [CPLayoutDimension anchorWithItem:anItem attribute:attribute];
        _secondAnchor = nil;
        _contentSizeConstraintFlags = 0;
        _shouldBeArchived = NO;
    }

    return self;
}

- (CPLayoutConstraintOrientation)orientation
{
    return ([_firstAnchor attribute] == CPLayoutAttributeHeight) ? CPLayoutConstraintOrientationVertical : CPLayoutConstraintOrientationHorizontal;
}

- (CPString)_constraintType
{
    return @"SizeConstraint";
}

- (id)copy
{
    return [[[self class] alloc] initWithLayoutItem:[self firstItem] value:_constant huggingPriority:_huggingPriority compressionResistancePriority:_compressPriority orientation:[self orientation]];
}

- (BOOL)isEqual:(id)anObject
{
    if (anObject === self)
    {
        return YES;
    }

    if (!anObject || [anObject class] !== [self class] || [[anObject firstAnchor] isEqual:[self firstAnchor]] || [anObject constant] !== _constant || [anObject huggingPriority] !== _huggingPriority || [anObject compressPriority] !== _compressPriority)
    {
        return NO;
    }

    return YES;
}

- (Constraint)_createSolverConstraintsForRelation:(CPLayoutRelation)aRelation inEngine:(CPLayoutConstraintEngine)anEngine
{
    let variable         = [self variableInEngine:anEngine],
        priority         = (aRelation == CPLayoutRelationGreaterThanOrEqual) ? [self compressPriority] : [self huggingPriority],
        constant         = [self _frameBasedConstant];

    _solverConstant = constant;

    let relation = aRelation;

    return [CPLayoutConstraintEngine _solverConstraintWithExpression:variable relation:relation expression:constant priority:priority];
}

- (CPArray)_solverRelations
{
    if (_huggingPriority > 0 && _huggingPriority === _compressPriority)
        return [CPLayoutRelationEqual];

    let relations = [];

    if (_huggingPriority > 0)
        relations.push(CPLayoutRelationLessThanOrEqual);

    if (_compressPriority > 0)
        relations.push(CPLayoutRelationGreaterThanOrEqual);

    return relations;
}

- (CPArray)_createSolverConstraintsInEngine:(CPLayoutConstraintEngine)anEngine
{
    // if hugging and compression priorities are equal, we simplify to one solver constraint 'size == constant' with the common priority
    if (_huggingPriority > 0 && _huggingPriority === _compressPriority)
        return [[self _createSolverConstraintsForRelation:CPLayoutRelationEqual inEngine:anEngine]];

    let constraints = [];

    if (_huggingPriority > 0)
    {
        let constraint = [self _createSolverConstraintsForRelation:CPLayoutRelationLessThanOrEqual inEngine:anEngine];
        constraints.push(constraint);
    }

    if (_compressPriority > 0)
    {
        let constraint = [self _createSolverConstraintsForRelation:CPLayoutRelationGreaterThanOrEqual inEngine:anEngine];
        constraints.push(constraint);
    }

    return constraints;
}

- (void)setCompressPriority:(CPInteger)aPriority
{
    var priority = MAX(MIN(aPriority, CPLayoutPriorityRequired), 0);

    if (priority !== _compressPriority)
    {
        /*
        if ([self isActive])
        {
            if (_compressPriority === CPLayoutPriorityRequired || priority === CPLayoutPriorityRequired)
            {
                [CPException raise:CPInvalidArgumentException format:@"Priority cannot switch between required and not required"];
            }

            _constraintFlags |= CPLayoutConstraintPendingUpdatePriority;
            _contentSizeConstraintFlags |= CPContentSizeLayoutConstraintPendingCompressPriorityUpdate;
        }
        */

        // A content size constraint is always held by its view (always active):
        // the priority can switch between required and not required as long as it is not in the engine.
        if ([self isInEngine])
        {
            if (_compressPriority === CPLayoutPriorityRequired || priority === CPLayoutPriorityRequired)
            {
                [CPException raise:CPInvalidArgumentException format:@"Priority cannot switch between required and not required"];
            }

            _constraintFlags |= CPLayoutConstraintPendingUpdatePriority;
            _contentSizeConstraintFlags |= CPContentSizeLayoutConstraintPendingCompressPriorityUpdate;
        }

        _compressPriority = priority;
    }
}

- (void)setHuggingPriority:(CPInteger)aPriority
{
    var priority = MAX(MIN(aPriority, CPLayoutPriorityRequired), 0);

    if (priority !== _huggingPriority)
    {
        /*
        if ([self isActive])
        {
            if (_huggingPriority === CPLayoutPriorityRequired || priority === CPLayoutPriorityRequired)
            {
                [CPException raise:CPInvalidArgumentException format:@"Priority cannot switch between required and not required"];
            }

            _constraintFlags |= CPLayoutConstraintPendingUpdatePriority;
            _contentSizeConstraintFlags |= CPContentSizeLayoutConstraintPendingHuggingPriorityUpdate;
        }
        */

        // A content size constraint is always held by its view (always active):
        // the priority can switch between required and not required as long as it is not in the engine.
        if ([self isInEngine])
        {
            if (_huggingPriority === CPLayoutPriorityRequired || priority === CPLayoutPriorityRequired)
            {
                [CPException raise:CPInvalidArgumentException format:@"Priority cannot switch between required and not required"];
            }

            _constraintFlags |= CPLayoutConstraintPendingUpdatePriority;
            _contentSizeConstraintFlags |= CPContentSizeLayoutConstraintPendingHuggingPriorityUpdate;
        }

        _huggingPriority = priority;
    }
}

- (BOOL)_hasRequiredPriority
{
    return _huggingPriority === CPLayoutPriorityRequired || _compressPriority === CPLayoutPriorityRequired;
}

- (void)_updatePriorityInEngine:(CPLayoutConstraintEngine)anEngine
{
    let engine_constraints = [self _solverConstraintsInEngine:anEngine createIfNeeded:NO];
    let relations = [self _solverRelations];

    let sameRelations = relations.length === engine_constraints.length && engine_constraints.every(function(constraint, i)
    {
        return [CPLayoutConstraintEngine _relationOfSolverConstraint:constraint] === relations[i];
    });

    if (!sameRelations)
    {
        [self _replaceSolverConstraints:engine_constraints inEngine:anEngine];
        return;
    }

    if (relations[0] === CPLayoutRelationEqual)
    {
        [anEngine _updateSolverConstraint:engine_constraints[0] toPriority:_huggingPriority];
        return;
    }

    for (let i = 0; i < engine_constraints.length; i++) {
        let constraint = engine_constraints[i],
            relation = [CPLayoutConstraintEngine _relationOfSolverConstraint:constraint];

        if ((_contentSizeConstraintFlags & CPContentSizeLayoutConstraintPendingHuggingPriorityUpdate) !== 0 && relation === CPLayoutRelationLessThanOrEqual)
        {
            [anEngine _updateSolverConstraint:constraint toPriority:_huggingPriority];
        }
        else if ((_contentSizeConstraintFlags & CPContentSizeLayoutConstraintPendingCompressPriorityUpdate) !== 0 && relation === CPLayoutRelationGreaterThanOrEqual)
        {
            [anEngine _updateSolverConstraint:constraint toPriority:_compressPriority];
        }
    }
}

- (void)_replaceSolverConstraints:(CPArray)solverConstraints inEngine:(CPLayoutConstraintEngine)anEngine
{
    [anEngine _removeSolverConstraints:solverConstraints];

    let newSolverConstraints = [self _createSolverConstraintsInEngine:anEngine],
        error = [anEngine _addSolverConstraints:newSolverConstraints];

    [self _cacheSolverConstraints:(error === NULL ? newSolverConstraints : NULL) forEngine:anEngine];

    if (error !== NULL)
        CPLog.warn("Could not replace the solver constraints of " + [self description] + ": " + error);
}

- (void)resolveConstant
{
}

- (Variable)variableInEngine:(CPLayoutConstraintEngine)anEngine
{
    return [_firstAnchor variableInEngine:anEngine];
}

- (double)valueForOrientation
{
    return [_firstAnchor valueInLayoutSpace];
}

- (CPString)description
{
    return [CPString stringWithFormat:@"%@:[%@(%@)] hugging=%@ compressionResistance=%@%@", [self orientation] ? "V" : "H", [[self firstItem] _autolayoutId], _constant, _huggingPriority, _compressPriority, [self isActive] ? "" : " [inactive]"];
}

- (void)removePendingFlags
{
    [super removePendingFlags];
    _contentSizeConstraintFlags = 0;
}

@end

@implementation CPContentSizeLayoutConstraint (AutolayoutDebug)

- (CPString)_debugDescription
{
    let description = [super _debugDescription];
    if (_contentSizeConstraintFlags & CPContentSizeLayoutConstraintPendingHuggingPriorityUpdate) description = "UPDATE_HUGGING " + description;
    if (_contentSizeConstraintFlags & CPContentSizeLayoutConstraintPendingCompressPriorityUpdate) description = "UPDATE_COMPRESSION " + description;

    return description;
}

@end
