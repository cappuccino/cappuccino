/*
 * CPLayoutConstraint.j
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
@import <Foundation/CPArray.j>
@import <Foundation/CPString.j>

@global kiwi
@global CPDOMAvailable
@global AutolayoutColor

@class CPLayoutConstraintEngine
@class CPLayoutAnchor
@class CPView

@typedef CPLayoutRelation
CPLayoutRelationLessThanOrEqual = -1;
CPLayoutRelationEqual = 0;
CPLayoutRelationGreaterThanOrEqual = 1;

@typedef CPLayoutConstraintOrientation
CPLayoutConstraintOrientationHorizontal = 0;
CPLayoutConstraintOrientationVertical = 1;

@typedef CPLayoutAttribute
CPLayoutAttributeNotAnAttribute       = 0;
CPLayoutAttributeLeft                 = 1;
CPLayoutAttributeRight                = 2;
CPLayoutAttributeTop                  = 3;
CPLayoutAttributeBottom               = 4;
CPLayoutAttributeLeading              = 5;
CPLayoutAttributeTrailing             = 6;
CPLayoutAttributeWidth                = 7;
CPLayoutAttributeHeight               = 8;
CPLayoutAttributeCenterX              = 9;
CPLayoutAttributeCenterY              = 10;
CPLayoutAttributeLastBaseline         = 11;
CPLayoutAttributeBaseline             = CPLayoutAttributeLastBaseline;
CPLayoutAttributeFirstBaseline        = 12;
CPLayoutAttributeLeftMargin           = 13;
CPLayoutAttributeRightMargin          = 14;
CPLayoutAttributeTopMargin            = 15;
CPLayoutAttributeBottomMargin         = 16;
CPLayoutAttributeLeadingMargin        = 17;
CPLayoutAttributeTrailingMargin       = 18;
CPLayoutAttributeCenterXWithinMargins = 19;
CPLayoutAttributeCenterYWithinMargins = 20;

/* Where AppKit's use of priority levels interacts with the user's use, we must define the priority levels involved.  Note that most of the time there is no interaction.  The use of priority levels is likely to be local to one sub-area of the window that is under the control of one author.
*/

@typedef CPLayoutPriority
CPLayoutPriorityRequired = 1000; // a required constraint.  Do not exceed this.
CPLayoutPriorityDefaultHigh = 750; // this is the priority level with which a button resists compressing its content.  Note that it is higher than NSLayoutPriorityWindowSizeStayPut.  Thus dragging to resize a window will not make buttons clip.  Rather the window frame is constrained.
CPLayoutPriorityDragThatCanResizeWindow = 510; // This is the appropriate priority level for a drag that may end up resizing the window.  This needn't be a drag whose explicit purpose is to resize the window. The user might be dragging around window contents, and it might be desirable that the window get bigger to accommodate.
CPLayoutPriorityWindowSizeStayPut = 500; // This is the priority level at which the window prefers to stay the same size.  It's generally not appropriate to make a constraint at exactly this priority. You want to be higher or lower.
CPLayoutPriorityDragThatCannotResizeWindow = 490; // This is the priority level at which a split view divider, say, is dragged.  It won't resize the window.
CPLayoutPriorityDefaultLow = 250; // this is the priority level at which a button hugs its contents horizontally.
CPLayoutPriorityFittingSizeCompression = 50; // When you issue -[NSView fittingSize], the smallest size that is large enough for the view's contents is computed.  This is the priority level with which the view wants to be as small as possible in that computation.  It's quite low.  It is generally not appropriate to make a constraint at exactly this priority.  You want to be higher or lower.

CPLayoutConstraintFirstItemNull = 1 << 1;
CPLayoutConstraintSecondItemNull = 1 << 2;
CPLayoutConstraintFirstItemContainer = 1 << 3;
CPLayoutConstraintSecondItemContainer = 1 << 4;
CPLayoutConstraintFirstItemSubItem = 1 << 5;
CPLayoutConstraintSecondItemSubItem = 1 << 6;

CPLayoutConstraintPendingAdd = 1 << 7;
CPLayoutConstraintPendingRemove = 1 << 8;
CPLayoutConstraintPendingUpdateConstant = 1 << 9;
CPLayoutConstraintPendingUpdatePriority = 1 << 10;

@implementation CPLayoutConstraint : CPObject
{
    id                  _container        @accessors(getter=container);
    CPLayoutAnchor      _firstAnchor      @accessors(getter=firstAnchor, setter=_setFirstAnchor:);
    CPLayoutAnchor      _secondAnchor     @accessors(getter=secondAnchor, setter=_setSecondAnchor:);
    CPLayoutRelation    _relation         @accessors(getter=relation, setter=_setRelation:);
    CPInteger           _constant         @accessors(getter=constant);
    float               _coefficient      @accessors(getter=multiplier, setter=_setMultiplier:);
    CPLayoutPriority    _priority         @accessors(getter=priority);

    CPString            _identifier       @accessors(property=identifier);

    BOOL                _shouldBeArchived @accessors(property=shouldBeArchived);

// Private ivars
    CPInteger           _constraintFlags  @accessors(property=constraintFlags);
    CPString            _symbolicConstant;
    // Added: multiplies the value of the symbolic constant (Apple: -symbolicConstantMultiplier, 1 by default).
    float               _symbolicConstantMultiplier;
    // The _solverCache serves two purposes:
    // 1. Modify the solver constraints. Used in -setConstant and -setProperty.
    // 2. Check if the solver constraints generated from the CPLayoutConstraint are actually in the solver.
    Map                 _solverCache;
    // The frame based constant of the solver constraints (see -_updateConstantInEngine:).
    float               _solverConstant;
}

+ (CPSet)keyPathsForValuesAffectingValueForKey:(CPString)aKey
{
    if (aKey == @"description")
    {
        return [CPSet setWithObjects:@"constant", @"priority"];
    }

    return [CPSet set];
}

+ (CPLayoutConstraint)constraintWithAnchor:(CPLayoutAnchor)firstAnchor relatedBy:(CPLayoutRelation)relation toAnchor:(CPLayoutAnchor)secondAnchor multiplier:(float)multiplier constant:(float)constant
{
    var constraint = [[self alloc] init];

    if (firstAnchor == nil)
    {
        [CPException raise:CPInvalidArgumentException format:@"+%@: firstAnchor cannot be nil.", _cmd];
    }

    [constraint _setFirstAnchor:firstAnchor];
    [constraint _setRelation:relation];
    [constraint _setSecondAnchor:secondAnchor];
    [constraint _setMultiplier:multiplier];
    [constraint _setConstant:constant];

    return constraint;
}

+ (CPLayoutConstraint)constraintWithItem:(id)item1 attribute:(CPLayoutAttribute)att1 relatedBy:(CPLayoutRelation)relation toItem:(id)item2 attribute:(CPLayoutAttribute)att2 multiplier:(double)multiplier constant:(CPInteger)constant
{
    var firstAnchor = [item1 layoutAnchorForAttribute:att1],
        secondAnchor = (multiplier !== 0  && item2 !== nil) ? [item2 layoutAnchorForAttribute:att2] : nil;

    return [self constraintWithAnchor:firstAnchor relatedBy:relation toAnchor:secondAnchor multiplier:multiplier constant:constant];
}

+ (void)activateConstraints:(CPArray)constraints
{
    [self _activateConstraints:constraints withStatus:YES];
}

+ (void)deactivateConstraints:(CPArray)constraints
{
    [self _activateConstraints:constraints withStatus:NO];
}

+ (void)_activateConstraints:(CPArray)constraints withStatus:(BOOL)activate
{
    [constraints enumerateObjectsUsingBlock:function(cst, idx, stop)
    {
        [cst setActive:activate];
    }];
}

- (CPString)_constraintType
{
    return @"Constraint";
}

- (id)init
{
    self = [super init];

    _priority = CPLayoutPriorityRequired;
    _identifier = nil;
    _shouldBeArchived = NO;
    _constant = 0;
    _symbolicConstant = nil;
    _symbolicConstantMultiplier = 1;

    [self _init];

    return self;
}

// Common init for -init and -initWithCoder
- (void)_init
{
    _container = nil;
    _solverCache = new Map();
    _solverConstant = 0;
    _constraintFlags = 0;
    _relation = CPLayoutRelationEqual;

    [self resolveConstant];
}

- (id)copy
{
    var copy = [CPLayoutConstraint constraintWithAnchor:_firstAnchor relatedBy:_relation toAnchor:_secondAnchor multiplier:_coefficient constant:_constant];

    [copy setPriority:_priority];
    [copy _setContainer:_container];

    return copy;
}

- (CPString)hash
{
    return [CPString stringWithFormat:@"%d-%d-%d-%d-%d-%d-%d-%d", [_firstAnchor UID], [_secondAnchor UID], _relation, _constant, _coefficient, _priority];
}

- (BOOL)isEqual:(id)anObject
{
    if (anObject === self)
    {
        return YES;
    }

    if (!anObject || [anObject class] !== [self class] || ![[anObject firstAnchor] isEqual:_firstAnchor] || ![[anObject secondAnchor] isEqual:_secondAnchor] || [anObject relation] !== _relation || [anObject multiplier] !== _coefficient || [anObject constant] !== _constant || [anObject priority] !== _priority)
    {
        return NO;
    }

    return YES;
}

- (CPArray)_solverConstraintsInEngine:(CPLayoutConstraintEngine)anEngine
{
    return [self _solverConstraintsInEngine:anEngine createIfNeeded:YES];
}

// ‼️ HOT PATH
- (CPArray)_solverConstraintsInEngine:(CPLayoutConstraintEngine)anEngine createIfNeeded:(BOOL)shouldCreate
{
    let solver_constraints = _solverCache.get(anEngine) || NULL;

    if (solver_constraints === NULL && shouldCreate)
    {
        solver_constraints = [self _createSolverConstraintsInEngine:anEngine];
    }

    return solver_constraints;
}

- (CPArray)_createSolverConstraintsInEngine:(CPLayoutConstraintEngine)anEngine
{
    var firstAnchor       = [self firstAnchor],
        secondAnchor      = [self secondAnchor],
        multiplier        = [self multiplier],
        constant          = [self _frameBasedConstant],
        strength          = [CPLayoutConstraintEngine _strengthForPriority:[self priority]],
        operator          = OperatorForRelation([self relation]);

    _solverConstant = constant;

    var container = [self _loweringContainer],
        lhs_term = [firstAnchor expressionInContext:container inEngine:anEngine],
        secondExp = (secondAnchor == nil) ? [CPLayoutConstraintEngine expressionFromConstant:0] : [secondAnchor expressionInContext:container inEngine:anEngine];
    var rhs_term = secondExp.multiply(multiplier).plus(constant);

    if (lhs_term == NULL || rhs_term == NULL)
    {
        [CPException raise:CPInvalidArgumentException format:"The lhs %@ or rhs %@ of an Equation cannot be nil", lhs_term, rhs_term];
    }

    var engine_constraint = new kiwi.Constraint(lhs_term, operator, rhs_term, strength);

    return [engine_constraint];
}

/*
    The item in the coordinate space of which the anchors of the constraint are expressed in the engine.
    nil: the anchors are not converted, the position of an item is its variable (in the coordinate space of its superview).
*/
- (id)_loweringContainer
{
    // Cappuccino addition: the position of one item (view.left == 10, held by the view) is expressed in the
    // coordinate space of the superitem of the item, otherwise it would always be 0. Apple has no such constraint:
    // -constraintEqualToConstant: is only defined for NSLayoutDimension.
    // The superitem is nil for a detached view in its local engine: the variable is used.
    if (_secondAnchor == nil && _container != nil && [_firstAnchor _nearestAncestorLayoutItem] === _container)
    {
        return [_container _superitem];
    }

    return _container;
}

- (void)_resetEngineConstraints
{
    // This does not feel right, the constraints may still exist in the solver.
    _solverCache.clear();
}

- (CPLayoutConstraintEngine)_layoutEngine
{
    var referenceView = _container || [_firstAnchor _referenceItem] || [_secondAnchor _referenceItem];

    if (referenceView == nil)
    {
        ENGINE_ERROR("Could not find the layout engine for constraint " + [self description]);
    }

    return [referenceView _layoutEngine];
}

- (BOOL)_isSubtreeRelationship
{
    return ((_constraintFlags & CPLayoutConstraintFirstItemSubItem) !== 0 || (_constraintFlags & CPLayoutConstraintSecondItemSubItem) !== 0);
}

- (BOOL)_hasRequiredPriority
{
    return _priority === CPLayoutPriorityRequired;
}

- (void)_cacheSolverConstraints:(JSObject)solverConstraints forEngine:(CPLayoutConstraintEngine)anEngine
{
    [self willChangeValueForKey:"active"];

    if (solverConstraints !== NULL)
    {
        _solverCache.set(anEngine, solverConstraints);
    }
    else
    {
        _solverCache.delete(anEngine);
    }

    [self didChangeValueForKey:"active"];
}

- (void)_removeFromCacheEngine:(CPLayoutConstraintEngine)anEngine
{
    _solverCache.delete(anEngine);
}

- (void)_setContainer:(id)aContainer
{
    _container = aContainer;

    if (_container == NULL)
    {
        _constraintFlags = 0;
        return;
    }

    _constraintFlags = (CPLayoutConstraintFlags(_container, [self firstItem])) |
                      (CPLayoutConstraintFlags(_container, [self secondItem]) << 1);
}

- (id)firstItem
{
    return [_firstAnchor _referenceItem];
}

- (id)secondItem
{
    return [_secondAnchor _referenceItem];
}

- (CPInteger)firstAttribute
{
    if (_firstAnchor == nil)
    {
        return CPLayoutAttributeNotAnAttribute;
    }

    return [_firstAnchor attribute];
}

- (CPInteger)secondAttribute
{
    if (_secondAnchor == nil)
    {
        return CPLayoutAttributeNotAnAttribute;
    }

    return [_secondAnchor attribute];
}

- (void)_setFirstItem:(id)anItem
{
    if (anItem == nil)
    {
        [CPException raise:CPInvalidArgumentException format:@"%@ firstItem should not be nil", [self class]];
    }

    [_firstAnchor setItem:[self _validateItem:anItem]];
}

- (void)_setSecondItem:(id)anItem
{
    if (anItem == nil)
    {
        _secondAnchor = nil;
    }
    else
    {
        [_secondAnchor setItem:[self _validateItem:anItem]];
    }
}

- (id)_validateItem:(id)anItem
{
    if ([anItem isEqual:[CPNull null]])
    {
        return nil;
    }

    return anItem;
}

- (BOOL)isActive
{
    return _container != nil && (_constraintFlags & CPLayoutConstraintPendingRemove) === 0;
}

/*!
    YES when the solver constraints generated from the constraint are in at least one engine.
*/
- (BOOL)isInEngine
{
    return _solverCache.size > 0;
}

/*!
    YES when the solver constraints generated from the constraint are in anEngine.
*/
- (BOOL)isInEngine:(CPLayoutConstraintEngine)anEngine
{
    return _solverCache.has(anEngine);
}

- (void)setActive:(BOOL)shouldActivate
{
    if (shouldActivate == [self isActive])
    {
        return;
    }

    if (shouldActivate)
    {
        var firstAncestor = [_firstAnchor _nearestAncestorLayoutItem],
            container = _container || firstAncestor;

        if (container != nil && _container == nil && _secondAnchor != nil)
        {
            var secondAncestor = [_secondAnchor _nearestAncestorLayoutItem];
            container = secondAncestor ? [CPView _findCommonAncestorOfItem:firstAncestor andItem:secondAncestor] : nil;
        }

        if (container == nil)
        {
            [CPException raise:CPGenericException format:@"Unable to activate constraint with anchors %@ and %@ because they have no common ancestor. Does the constraint or its anchors reference items in different view hierarchies? That's illegal.", _firstAnchor, _secondAnchor];
        }
        else
        {
            [container addConstraint:self];
        }
    }
    else
    {
        [_container removeConstraint:self];
    }
}

// ‼️ HOT PATH
- (void)setConstant:(CPInteger)aConstant
{
    let roundedConstant = ROUND(aConstant);

    if (roundedConstant !== _constant)
    {
        _constant = roundedConstant;

        // A constraint not yet in the engine reads its constant when it is added.
        if ([self isInEngine])
        {
            _constraintFlags |= CPLayoutConstraintPendingUpdateConstant;
            [_container setNeedsUpdateConstraints:YES];
        }
    }
}

/*
    Updates the constant of the constraint in the engine at the next update of the constraints, without changing
    the constant: used when the frame based constant changes (see -[CPView _updateLayoutEngineAlignmentMetrics]).
*/
- (void)_setNeedsUpdateConstant
{
    if ([self isInEngine])
    {
        _constraintFlags |= CPLayoutConstraintPendingUpdateConstant;
        [_container setNeedsUpdateConstraints:YES];
    }
}

- (void)_setConstant:(CPInteger)aConstant
{
    if (aConstant !== _constant) {
        _constant = aConstant;
    }
}

- (void)setPriority:(CPLayoutPriority)aPriority
{
    // Fractional priorities are kept (e.g. NSStackView uses 249.99998): see StrengthForPriority().
    var priority = MAX(MIN(aPriority, CPLayoutPriorityRequired), 1);

    if (priority !== _priority)
    {
        if ([self isActive] && (_priority === CPLayoutPriorityRequired || priority === CPLayoutPriorityRequired))
        {
            [CPException raise:CPInvalidArgumentException format:@"Priority cannot switch between required and not required (%d to %d)", _priority, priority];
        }

        if ([self isInEngine])
        {
            _constraintFlags |= CPLayoutConstraintPendingUpdatePriority;
            [_container setNeedsUpdateConstraints:YES];
        }

        _priority = priority;
    }
}

- (void)_setPriority:(CPLayoutPriority)aPriority
{
    if (aPriority !== _priority) {
        _priority = aPriority;
    }
}

- (void)_updateConstantInEngine:(CPLayoutConstraintEngine)anEngine
{
    let engine_constraints = [self _solverConstraintsInEngine:anEngine createIfNeeded:NO];

    CPAssert(engine_constraints !== NULL, _cmd + " Engine solver constraints cache should not be NULL for constraint %@", [self description]);

    let constant = [self _frameBasedConstant],
        delta = constant - _solverConstant;

    if (delta === 0)
        return;

    for (let i = 0; i < engine_constraints.length; i++) {
        [anEngine _updateSolverConstraint:engine_constraints[i] byAddingToConstant:delta];
    }

    _solverConstant = constant;
}

- (void)_updatePriorityInEngine:(CPLayoutConstraintEngine)anEngine
{
    let engine_constraints = [self _solverConstraintsInEngine:anEngine createIfNeeded:NO];

    CPAssert(engine_constraints !== NULL, _cmd + " Engine solver constraints cache should not be NULL for constraint %@", [self description]);

    for (let i = 0; i < engine_constraints.length; i++) {
        [anEngine _updateSolverConstraint:engine_constraints[i] toPriority:_priority];
    }
}

- (CPString)description
{
    var lhs = [_firstAnchor descriptionEquation],
        rhs = (_secondAnchor !== NULL && _coefficient !== 0) ? [CPString stringWithFormat:@"%@ x%@", [_secondAnchor descriptionEquation], _coefficient] : @"",
        identifier = _identifier ? [CPString stringWithFormat:@" [%@]", _identifier] : @"",
        plusMinus = (_constant < 0) ? "-" : ((_secondAnchor === NULL) ? "" : "+"),
        active = [self isActive] ? "":" [inactive]";

    return [CPString stringWithFormat:@"%@ %@ %@ %@%@ (%@)%@%@", lhs, CPStringFromRelation(_relation), rhs, plusMinus, ABS(_constant), _priority, identifier, active];
}

- (void)_replaceItem:(id)anItem withItem:(id)aNewItem
{
    if (aNewItem === nil)
    {
        ENGINE_WARN(_cmd + " destination item should not be nil.");
    }

    [_firstAnchor _replaceItem:anItem withItem:aNewItem];
    [_secondAnchor _replaceItem:anItem withItem:aNewItem];
}

- (void)resolveConstant
{
    var constant = _constant;

    if ([self resolvedConstant:@ref(constant) forSymbolicConstant:_symbolicConstant error:nil]) {
        _constant = constant;
    }
}

- (CPString)symbolicConstant
{
    return _symbolicConstant;
}

/*!
    The multiplier of the symbolic constant (1 by default). Like Apple, it can only be set when the constant is
    symbolic (an exception is raised otherwise). The constant is resolved again if the constraint is held by a view.
*/
- (float)symbolicConstantMultiplier
{
    return _symbolicConstantMultiplier;
}

- (void)setSymbolicConstantMultiplier:(float)aMultiplier
{
    if (_symbolicConstant == nil)
        [CPException raise:CPInvalidArgumentException format:@"Cannot set symbolic constant multiplier when the constant is not symbolic"];

    if (aMultiplier === _symbolicConstantMultiplier)
        return;

    _symbolicConstantMultiplier = aMultiplier;

    if (_container == nil)
        return;

    var constant = _constant;

    if ([self resolvedConstant:@ref(constant) forSymbolicConstant:_symbolicConstant error:nil])
        [self setConstant:constant];
}

- (BOOL)resolvedConstant:(@ref)refConstant forSymbolicConstant:(CPString)symbol error:(@ref)refError
{
    var error = nil,
        constant = @deref(refConstant),
        result = NO;

    if (symbol !== nil)
    {
        if (_container == nil)
        {
            error = @"Cannot resolve symbolic constant because the constraint is not installed.";
            result = NO;
        }
        else if (symbol == @"NSSpace" && [self firstAttribute] <= 6 && [self secondAttribute] <= 6)
        {
            var firstItem = [self firstItem],
                secondItem = [self secondItem];

            if (firstItem == _container || secondItem == _container)
            {
                constant = 20.0 * _symbolicConstantMultiplier;
            }
            else if (firstItem !== nil && secondItem !== nil)
                constant = 8.0 * _symbolicConstantMultiplier;

            result = YES;
        }
    }

    if (refError)
    {
        refError(error);
    }

    refConstant(constant);

    return result;
}

- (float)_frameBasedConstant
{
    var firstOffset  = _firstAnchor ? [_firstAnchor alignmentRectOffset] : 0,
        secondOffset = _secondAnchor ? [_secondAnchor alignmentRectOffset] : 0;

    return _constant + firstOffset - secondOffset * _coefficient;
}

- (BOOL)_isContainerItem:(id)anItem
{
    return (anItem !== nil && anItem == _container);
}

- (void)removePendingFlags
{
    _constraintFlags &= ~(0x780);
}

- (void)setPendingFlags:(CPInteger)flags
{
    _constraintFlags = (_constraintFlags &~(0x780)) | flags;
}

- (void)addFlag:(CPInteger)aFlag
{
    _constraintFlags |= aFlag;
}

- (void)removeFlag:(CPInteger)aFlag
{
    _constraintFlags &= ~(aFlag);
}

@end

var CPFirstAnchorKey       = @"CPFirstAnchorKey",
    CPSecondAnchorKey      = @"CPSecondAnchorKey",
    CPFirstItemKey         = @"CPFirstItemKey",
    CPSecondItemKey        = @"CPSecondItemKey",
    CPFirstAttributeKey    = @"CPFirstAttributeKey",
    CPSecondAttributeKey   = @"CPSecondAttributeKey",
    CPRelationKey          = @"CPRelationKey",
    CPMultiplierKey        = @"CPMultiplierKey",
    CPSymbolicConstantKey  = @"CPSymbolicConstantKey",
    CPSymbolicConstantMultiplierKey = @"CPSymbolicConstantMultiplierKey",
    CPConstantKey          = @"CPConstantKey",
    CPShouldBeArchivedKey  = @"CPShouldBeArchivedKey",
    CPPriorityKey          = @"CPPriorityKey",
    CPLayoutIdentifierKey  = @"CPLayoutIdentifierKey";

@implementation CPLayoutConstraint (CPCoding)

- (void)encodeWithCoder:(CPCoder)aCoder
{
    var firstItem = [_firstAnchor _referenceItem],
        firstAttribute = [_firstAnchor attribute];

    if (firstItem && firstAttribute !== CPLayoutAttributeNotAnAttribute)
    {
        [aCoder encodeObject:firstItem forKey:CPFirstItemKey];
        [aCoder encodeInt:firstAttribute forKey:CPFirstAttributeKey];
    }
    else
    {
        [aCoder encodeObject:_firstAnchor forKey:CPFirstAnchorKey];
    }

    if (_relation !== CPLayoutRelationEqual)
        [aCoder encodeInt:_relation forKey:CPRelationKey];

    if (_coefficient !== 1)
        [aCoder encodeDouble:_coefficient forKey:CPMultiplierKey];

    if (_secondAnchor)
    {
        var secondItem = [_secondAnchor _referenceItem],
            secondAttribute = [_secondAnchor attribute];

        if (secondItem && secondAttribute !== CPLayoutAttributeNotAnAttribute)
        {
            [aCoder encodeObject:secondItem forKey:CPSecondItemKey];
            [aCoder encodeInt:secondAttribute forKey:CPSecondAttributeKey];
        }
        else
        {
            [aCoder encodeObject:_secondAnchor forKey:CPSecondAnchorKey];
        }
    }

    if (_constant !== 0)
        [aCoder encodeDouble:_constant forKey:CPConstantKey];

    if (_symbolicConstant)
    {
        [aCoder encodeObject:_symbolicConstant forKey:CPSymbolicConstantKey];

        // Like Apple, archived with the symbolic constant, when it is not 1.
        if (_symbolicConstantMultiplier !== 1)
            [aCoder encodeDouble:_symbolicConstantMultiplier forKey:CPSymbolicConstantMultiplierKey];
    }

    [aCoder encodeBool:_shouldBeArchived forKey:CPShouldBeArchivedKey];

    if (_priority !== CPLayoutPriorityRequired)
        [aCoder encodeInt:_priority forKey:CPPriorityKey];

    if (_identifier)
        [aCoder encodeObject:_identifier forKey:CPLayoutIdentifierKey];
}

- (id)initWithCoder:(CPCoder)aCoder
{
    self = [super init];

    if (!self)
        return nil;

    _symbolicConstant = nil;
    _symbolicConstantMultiplier = 1;
    [self _init];

    if ([aCoder containsValueForKey:CPFirstAnchorKey])
    {
        _firstAnchor = [aCoder decodeObjectForKey:CPFirstAnchorKey];
    }
    else
    {
        var item1 = [aCoder decodeObjectForKey:CPFirstItemKey];

        if (item1)
            _firstAnchor = [item1 layoutAnchorForAttribute:[aCoder decodeIntForKey:CPFirstAttributeKey]];
    }

    if (_firstAnchor == nil)
    {
        [CPException raise:CPInvalidArgumentException format:@"CPLayoutConstraint decoding: firstAnchor should not be nil"];
    }

    _relation = [aCoder containsValueForKey:CPRelationKey] ? [aCoder decodeIntForKey:CPRelationKey] : CPLayoutRelationEqual;
    _coefficient = [aCoder containsValueForKey:CPMultiplierKey] ? [aCoder decodeDoubleForKey:CPMultiplierKey] : 1;

    _secondAnchor = nil;

    if ([aCoder containsValueForKey:CPSecondAnchorKey])
    {
        _secondAnchor = [aCoder decodeObjectForKey:CPSecondAnchorKey];
    }
    else if (_coefficient !== 0)
    {
        var item2 = [aCoder decodeObjectForKey:CPSecondItemKey];

        if (item2)
            _secondAnchor = [item2 layoutAnchorForAttribute:[aCoder decodeIntForKey:CPSecondAttributeKey]];
    }

    _constant = [aCoder decodeDoubleForKey:CPConstantKey] || 0;
    _symbolicConstant = [aCoder decodeObjectForKey:CPSymbolicConstantKey];
    _symbolicConstantMultiplier = [aCoder containsValueForKey:CPSymbolicConstantMultiplierKey] ? [aCoder decodeDoubleForKey:CPSymbolicConstantMultiplierKey] : 1;
    _shouldBeArchived = [aCoder decodeBoolForKey:CPShouldBeArchivedKey];
    _identifier = [aCoder decodeObjectForKey:CPLayoutIdentifierKey];
    _priority = [aCoder containsValueForKey:CPPriorityKey] ? [aCoder decodeIntForKey:CPPriorityKey] : CPLayoutPriorityRequired;

    [self resolveConstant];

    return self;
}

@end

@implementation CPLayoutConstraint (AutolayoutDebug)

- (CPString)_debugDescription
{
    let flags_str = CPStringFromLayoutConstraintFlags(_constraintFlags);

    if (flags_str.length == 0)
    {
        return [self description];
    }

    return [CPString stringWithFormat:@"[%@] %@", flags_str, [self description]];
}

@end

var CPStringFromLayoutConstraintFlags = function(flags) {
    let result = [];
    if (flags & CPLayoutConstraintPendingAdd) result.push("ADD");
    if (flags & CPLayoutConstraintPendingRemove) result.push("REMOVE");
    if (flags & CPLayoutConstraintPendingUpdateConstant) result.push("UPDATE_CONSTANT");
    if (flags & CPLayoutConstraintPendingUpdatePriority) result.push("UPDATE_PRIORITY");

    return result.join(" ");
};

var CPStringFromRelation = function(relation)
{
    switch (relation)
    {
        case -1 : return "<=";
        case 0  : return "==";
        case 1  : return ">=";
    }
};

var CPLayoutConstraintFlags = function(aContainer, anItem)
{
    if (anItem == nil)
    {
        return CPLayoutConstraintFirstItemNull;
    }
    else if (anItem == aContainer)
    {
        return CPLayoutConstraintFirstItemContainer;
    }
    else
    {
        return CPLayoutConstraintFirstItemSubItem;
    }
};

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
