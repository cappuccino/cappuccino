/*
 * CPLayoutConstraintEngine.j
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

@import <Foundation/CPObject.j>
@import <Foundation/CPRunLoop.j>
@import <Foundation/CPBundle.j>
@import <Foundation/CPIndexSet.j>
@import <Foundation/CPMapTable.j>

@import "CPLayoutConstraint.j"
@import "kiwi.js"

var kiwi = globalThis.__CPKiwi;
delete globalThis.__CPKiwi;

@global AutolayoutColor
@global CPDOMAvailable
@class CPView
@typedef Solver

var OperatorForRelation = function(relation) {
    switch(relation)
    {
        case CPLayoutRelationLessThanOrEqual    : return kiwi.Operator.Le;
            break;
        case CPLayoutRelationGreaterThanOrEqual : return kiwi.Operator.Ge;
            break;
        case CPLayoutRelationEqual              : return kiwi.Operator.Eq;
            break;
        default:
            ENGINE_ERROR("Unkown relation " + relation);
    }
};

@implementation CPLayoutConstraintEngine : CPObject
{
    Solver        _simplexSolver        @accessors(getter=solver);
    id            _delegate             @accessors(getter=delegate, setter=_setDelegate:);
    CPString      _identifier           @accessors(property=identifier);
    BOOL          _optimize;
    // NO for a disposable engine (-[CPView fittingSize])
    BOOL          _observesVariables    @accessors(getter=_observesVariables, setter=_setObservesVariables:);
}

+ (void)initialize
{
    if (self !== [CPLayoutConstraintEngine class])
    {
        return;
    }
}

+ (Constraint)_solverConstraintWithExpression:(id)lhs relation:(CPLayoutRelation)aRelation expression:(id)rhs priority:(CPLayoutPriority)aPriority
{
    return new kiwi.Constraint(lhs, OperatorForRelation(aRelation), rhs, [self _strengthForPriority:aPriority]);
}

+ (CPLayoutRelation)_relationOfSolverConstraint:(Constraint)aConstraint
{
    switch (aConstraint.op())
    {
        case kiwi.Operator.Le: return CPLayoutRelationLessThanOrEqual;
        case kiwi.Operator.Ge: return CPLayoutRelationGreaterThanOrEqual;
        default:               return CPLayoutRelationEqual;
    }
}

+ (Expression)expressionFromConstant:(int)aConstant
{
    return new kiwi.Expression(aConstant);
};

+ (Expression)expressionFromVariable:(id)aVariable
{
    return new kiwi.Expression(aVariable);
};

+ (int)_strengthForPriority:(CPLayoutPriority)aPriority
{
    return StrengthForPriority(aPriority);
}

- (id)initWithDelegate:(id)aDelegate
{
    self = [super init];

    _delegate = aDelegate;
    _optimize = YES;
    _observesVariables = YES; // Added

    _simplexSolver = new kiwi.Solver();

    return self;
}

- (void)updateVariables
{
    var updatedGroups = _simplexSolver.getUpdatedGroups();

    updatedGroups.forEach((mask, view) => {
        [view _updateGeometryDirtyMask:mask];
    });
}

- (void)optimize {
    if (_optimize) _simplexSolver.optimize();
}

- (void)disableOptimization
{
    _optimize = NO;
}

- (void)enableOptimization
{
    _optimize = YES;
    _simplexSolver.optimize();
}

/*
- (BOOL)hasConstraintInSolver:(CPLayoutConstraint)aConstraint
{
    var engine_constraints = [aConstraint _solverConstraintsInEngine:self createIfNeeded:NO];
    var count = 0;

    for (var i = 0; i < engine_constraints.length; i++) {
        if (_simplexSolver.hasConstraint(engine_constraints[i]))
        {
            count++;
        }
    }

    return count > 0 && count == engine_constraints.length;
}
*/

// ‼️ HOT PATH
/*
    Adds aDelta to the constant of the right hand side of the solver constraint (lhs op rhs + constant).
    The other constants of the solver constraint expression (e.g. the constants of the anchors) are kept.
*/
- (void)_updateSolverConstraint:(JSObject)aSolverConstraint byAddingToConstant:(float)aDelta
{
    try {
        _simplexSolver.updateConstantBy(aSolverConstraint, aDelta);
        ENGINE_INFO("updated constraint constant: " + aSolverConstraint.toString());
    } catch (err) {
        ENGINE_ERROR("Solver Error: " + err.message);
    }
}

- (void)_updateSolverConstraint:(JSObject)aSolverConstraint toPriority:(CPLayoutPriority)aPriority
{
    let strength = StrengthForPriority(aPriority);

    try {
        _simplexSolver.updateStrengthTo(aSolverConstraint, strength);
        ENGINE_INFO("updated constraint strength: " + aSolverConstraint.toString());
    } catch (err) {
        ENGINE_ERROR("Solver Error: " + err.message);
    }
}

- (BOOL)addConstraints:(CPArray)constraints
{
    let solver_constraints = [CPMutableArray array];
#if (DEBUG)
    let owners = new Set();
#endif
    let constraintToSolverConstraintsTable = [[CPMapTable alloc] init];

    [constraints enumerateObjectsUsingBlock:function(aConstraint, idx) {
        var s_constraints = [aConstraint _solverConstraintsInEngine:self];
        [constraintToSolverConstraintsTable setObject:s_constraints forKey:aConstraint];
        [solver_constraints addObjectsFromArray:s_constraints];
#if (DEBUG)
        let container = [[aConstraint container] _autolayoutId];
        owners.add(container);
#endif
    }];

    let error = [self _addSolverConstraints:solver_constraints];

    let enumerator = [constraintToSolverConstraintsTable keyEnumerator];
    let layoutConstraint = nil;
    while (layoutConstraint = [enumerator nextObject]) {
        let solverConstraints = [constraintToSolverConstraintsTable objectForKey:layoutConstraint];
        [layoutConstraint _cacheSolverConstraints:solverConstraints forEngine:self];
    }

    if (error === NULL)
    {

#if (DEBUG)
        ENGINE_INFO(owners.values().join(",") + " added " + solver_constraints.length + " constraints to the kiwi solver");
#endif

        [constraints enumerateObjectsUsingBlock:function(aConstraint, idx) {
            [_delegate engine:self constraintDidChangeInContainer:[aConstraint container]];
        }];
    }
    else
    {
        [constraints enumerateObjectsUsingBlock:function(aConstraint, idx) {
            [aConstraint _cacheSolverConstraints:NULL forEngine:self];
        }];

        let description = "Could not add:\n\n\t";
        description += [[constraints arrayByApplyingBlock:function(cst) { return [cst description]; }] componentsJoinedByString:"\n\t"];
        description += "\n\n";

        if (error === "unsatisfiable constraint")
        {
            let conflicting_old = [];
            let conflicting_new = NULL;
            let calculated = NO;

            [constraints enumerateObjectsUsingBlock:function (aConstraint, idx, stop) {
                conflicting_old = [self _getCalculatedConflictingSolverConstraintsForConstraint:aConstraint];
                if (conflicting_old.length > 0) {
                    calculated = YES;
                    conflicting_new = aConstraint;
                    stop(YES);
                }
            }];

            if (!calculated)
            {
                [constraints enumerateObjectsUsingBlock:function (aConstraint, idx, stop) {
                    conflicting_old = [self _getPossibleConflictingSolverConstraintsForConstraint:aConstraint];
                    if (conflicting_old.length > 0) {
                        conflicting_new = aConstraint;
                        stop(YES);
                    }
                }];
            }

            let warnings = GetConflictingConstraintWarning(conflicting_new, conflicting_old, calculated);

            ENGINE_WARN("Unable to simultaneously satisfy constraints.\n" + warnings + "You can fix the problem by changing the current required priority to a lower priority.");
        }
        else
        {
            ENGINE_WARN(description + "Error:" + error);
        }
    }

    return (error === NULL);
}

- (BOOL)removeConstraints:(CPArray)constraints
{
    let solver_constraints = [];

    [constraints enumerateObjectsUsingBlock:function(aConstraint, idx) {
        var csts = [aConstraint _solverConstraintsInEngine:self];
        solver_constraints = [...solver_constraints, ...csts];
    }];

    let removed = [self _removeSolverConstraints:solver_constraints];

    if (removed)
    {
        [constraints enumerateObjectsUsingBlock:function(aConstraint, idx) {
            [aConstraint _cacheSolverConstraints:NULL forEngine:self];
            [_delegate engine:self constraintDidChangeInContainer:[aConstraint container]];
        }];
    }

    return removed;
}

- (BOOL)addConstraint:(CPLayoutConstraint)aConstraint
{
    return [self addConstraints:@[aConstraint]];
}

- (BOOL)removeConstraint:(CPLayoutConstraint)aConstraint
{
    return [self removeConstraints:@[aConstraint]];
}

- (CPString)_addSolverConstraints:(JSObject)solverConstraints
{
    var result = NULL;

    try {
        _simplexSolver.addConstraints(solverConstraints, _optimize);
    } catch (err) {
        result = err.message;
    } finally {
        return result;
    }
}

- (BOOL)_removeSolverConstraints:(JSObject)solverConstraints
{
    var result = NO;

    try {
        _simplexSolver.removeConstraints(solverConstraints, _optimize);
        ENGINE_INFO("removed " + solverConstraints.length + " constraints from the kiwi solver");
        result = YES;
    } catch (err) {
        let description = solverConstraints.map(cst => cst.toString());

        if (err.message == "unsatisfiable constraint")
        {
            ENGINE_WARN("Unable to simultaneously satisfy constraints.\nThe following constraint conflicts with an existing constraint.\n" + description + "\nYou can fix the problem by changing the current required priority to a lower priority.");
        }
        else
        {
            ENGINE_WARN("could not remove " + description + " with error " + err);
        }

        result = NO;
    } finally {
        return result;
    }
}

- (CPArray)getSolverConstraints
{
  return _simplexSolver.getConstraints();
}

- (void)_discard
{
    let constraints = [self getSolverConstraints];
    let count = constraints.length;
    while (count--) {
        _simplexSolver.removeConstraint(constraints[count], false);
    }

    _simplexSolver = NULL;
    _delegate = NULL;
}

- (Variable)variableWithName:(CPString)aName value:(float)aValue anchor:(id)anAnchor
{
    if ([anAnchor _anchorType] == 8) // CPLayoutAnchorTypeComposite
        [CPException raise:CPInvalidArgumentException format:@"The anchor %@ is not a simple anchor with one variable. This should never happen", anAnchor];

    let anchorDelegate = [anAnchor delegate];
    let anchorType = [anAnchor _anchorType];
    let ownerId = [[anAnchor _referenceItem] _autolayoutId];
#if (DEBUG)
    let variable = new kiwi.Variable(aName, {encodeName:true, encodeOwner:true});
#else
    let variable = new kiwi.Variable(aName);
#endif
    variable.setValue(aValue); // The callback is not set yet so this will not trigger it.
    variable.setOwner(ownerId);

    if (anchorDelegate !== NULL && _observesVariables)
    {
        if ([anchorDelegate isKindOfClass:[CPView class]] && ![anchorDelegate _hasEngineDelegate])
        {
            variable.addToGroup(anchorDelegate, anchorType);
        }
        else
        {
            variable.subscribe(function() {
                [anchorDelegate valueOfAnchor:anAnchor didChangeInEngine:self];
            });
        }
    }

    return variable;
}

- (float)valueOfVariable:(Variable)aVariable
{
    return aVariable.value();
}

- (CPString)description
{
    return _simplexSolver.toString()
}

- (void)print
{
    console.log(_simplexSolver.toString());
}

- (CPArray)_getCalculatedConflictingSolverConstraintsForConstraint:(CPLayoutConstraint)aConstraint
{
    if ([aConstraint priority] !== CPLayoutPriorityRequired)
    {
        return @[];
    }

    let anchors = [[aConstraint firstAnchor] _constituentAnchors];

    // Simple case where constraint is 'x == N'
    if ([anchors count] !== 1 || [aConstraint secondAnchor] !== nil)
    {
        return @[];
    }

    let anchor = [anchors objectAtIndex:0];

    if ([anchor _anchorType] === 8)
    {
        return @[];
    }

    let variable = [anchor variableInEngine:self];
    let relation = [aConstraint relation];
    let constant = -1 * [aConstraint _solverConstant];

    let conflicting = GetConflictingSolverConstraintsForConstraint(_simplexSolver.getConstraints(), variable, OperatorForRelation(relation), constant);

    if (conflicting.length === 0)
    {
        return @[];
    }

    return [CPArray arrayWithArray:conflicting];
}

- (CPArray)_getPossibleConflictingSolverConstraintsForConstraint:(CPLayoutConstraint)aConstraint
{
    if ([aConstraint priority] !== CPLayoutPriorityRequired)
    {
        return @[];
    }

    let anchors = [CPMutableArray arrayWithArray:[[aConstraint firstAnchor] _constituentAnchors]];
    let secondAnchor = [aConstraint secondAnchor];

    if (secondAnchor !== NULL)
    {
        [anchors addObjectsFromArray:[secondAnchor _constituentAnchors]];
    }

    let variables_array = [anchors arrayByApplyingBlock:function(anAnchor, idx) {
        return [anAnchor variableInEngine:self];
    }];

    if ([variables_array count] === 0)
    {
        return @[];
    }

    let variables = new Set(variables_array);

    let constraintHasVariableInSet = (cst, variables_set) => {
        return cst.expression().terms().array.some(pair => variables_set.has(pair.first));
    };

    let conflicting = _simplexSolver.getConstraints().filter(cst => cst.strength() === kiwi.Strength.required && constraintHasVariableInSet(cst, variables));

    return [CPArray arrayWithArray:conflicting];
}

@end

const CPLayoutPriorityLevels = new Uint16Array([
    CPLayoutPriorityRequired,
    CPLayoutPriorityDefaultHigh,
    CPLayoutPriorityDragThatCanResizeWindow,
    CPLayoutPriorityWindowSizeStayPut,
    CPLayoutPriorityDragThatCannotResizeWindow,
    CPLayoutPriorityDefaultLow,
    CPLayoutPriorityFittingSizeCompression,
    1
]);

var StrengthForPriority = function(p)
{
    if (p === CPLayoutPriorityRequired)
    {
        return kiwi.Strength.required;
    }

    // The level is computed from the exact priority so that a fractional priority just below
    // a level (e.g. 249.99998) is strictly weaker than that level (250).
    // kiwi weights must be unsigned integers: round the weight inside the level.
    let level = CPLayoutPriorityLevels.findIndex(l => l <= p);

    if (level === -1)
    {
        level = CPLayoutPriorityLevels.length - 1;
    }

    let weight = MAX(1, ROUND(p - CPLayoutPriorityLevels[level] + 1));

    return kiwi.SymbolicWeight.create(level, weight);
};

const isSolverConstraintIncompatible = function(constraint, new_variable, new_operator, new_constant) {
    if (constraint.strength() !== kiwi.Strength.required)
    {
        return NO;
    }

    let terms = constraint.expression().terms();

    if (terms.size() !== 1 || terms.itemAt(0).first !== new_variable)
    {
        return NO;
    }

    // check simple cases first.
    const Eq = kiwi.Operator.Eq, Le = kiwi.Operator.Le, Ge = kiwi.Operator.Ge;
    const old_operator = constraint.op();
    const old_constant = constraint.expression().constant();

    if (old_operator === Eq && new_operator === Eq && old_constant !== new_constant)
    {
        return YES;
    }

    if (old_operator === Ge && new_operator === Eq && old_constant < new_constant)
    {
        return YES;
    }

    if (old_operator === Le && new_operator === Eq && old_constant > new_constant)
    {
        return YES;
    }

    if (old_operator === Eq && new_operator === Ge && old_constant > new_constant)
    {
        return YES;
    }

    if (old_operator === Eq && new_operator === Le && old_constant < new_constant)
    {
        return YES;
    }

    if (old_operator === Le && new_operator === Ge && old_constant > new_constant)
    {
        return YES;
    }

    if (old_operator === Ge && new_operator === Le && old_constant < new_constant)
    {
        return YES;
    }

    return NO;
};

const GetConflictingSolverConstraintsForConstraint = function (oldSolverConstraints, variable, operator, constant) {
    return oldSolverConstraints.filter((cst, n) => isSolverConstraintIncompatible(cst, variable, operator, constant));
};

const GetConflictingConstraintWarning = function (original, conflicting, calculated) {
    if (original !== NULL)
    {
        return `The following constraint:\n\n\t${[original description]}\n\n${calculated ? "does" : "may"} conflict with the following solver constraints:\n\n\t${conflicting.map(cst => cst.toString()).join("\n\t")}\n\n`;
    }

    return "";
};
