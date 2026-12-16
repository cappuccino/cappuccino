
@implementation LayoutPoint : CPObject
{
    CPLayoutPoint       _point @accessors(getter=layoutPoint);
    CPLayoutConstraint  xConstraint;
    CPLayoutConstraint  yConstraint;
    CPInteger           initialPriority @accessors;
}

- (id)initAtLocation:(CGPoint)aLocation name:(CPString)aName priority:(CPInteger)aPriority owner:(id)owner
{
    var anchorX = [CPLayoutXAxisAnchor anchorNamed:(aName + "-x") inItem:owner];
    var anchorY = [CPLayoutYAxisAnchor anchorNamed:(aName + "-y") inItem:owner];

    _point = [CPLayoutPoint layoutPointWithXAxisAnchor:anchorX yAxisAnchor:anchorY];

    xConstraint = [anchorX constraintEqualToConstant:aLocation.x];
    yConstraint = [anchorY constraintEqualToConstant:aLocation.y];
    [xConstraint setPriority:aPriority];
    [yConstraint setPriority:aPriority];

    initialPriority = aPriority;

    return self;
}

- (void)setInitialPriority:(CPInteger)p
{
    if (initialPriority !== p)
    {
        initialPriority = p;
        [self setPriority:p];
    }
}

- (CGPoint)locationInEngine:(CPLayoutConstraintEngine)anEngine
{
    return [_point valueInEngine:anEngine];
}

- (CPArray)constraints
{
    return @[xConstraint, yConstraint];
}

- (void)updateStayConstraintsInEngine:(CPLayoutConstraintEngine)anEngine
{
    var location = [self locationInEngine:anEngine];
    [xConstraint setConstant:location.x];
    [yConstraint setConstant:location.y];
}

- (void)moveByOffset:(CGPoint)anOffset inEngine:(CPLayoutConstraintEngine)anEngine
{
    var location = [self locationInEngine:anEngine];
    [xConstraint setConstant:(location.x + anOffset.x)];
    [yConstraint setConstant:(location.y + anOffset.y)];
}

- (void)resetPriority
{
    [xConstraint setPriority:initialPriority];
    [yConstraint setPriority:initialPriority];
}

- (void)setPriority:(CPInteger)aPriority
{
    [xConstraint setPriority:aPriority];
    [yConstraint setPriority:aPriority];
}

- (CPArray)constraintsBetweenPoint:(LayoutPoint)p1 andPoint:(LayoutPoint)p2
{
    var midAnchorX = [[[p1 layoutPoint] xAxisAnchor] anchorAtMidpointToAnchor:[[p2 layoutPoint] xAxisAnchor]];
    var midAnchorY = [[[p1 layoutPoint] yAxisAnchor] anchorAtMidpointToAnchor:[[p2 layoutPoint] yAxisAnchor]];

    var cstX = [[_point xAxisAnchor] constraintEqualToAnchor:midAnchorX];
    var cstY = [[_point yAxisAnchor] constraintEqualToAnchor:midAnchorY];

    return @[cstX, cstY];
}

- (CPArray)constraintsInsideView:(CPView)aView
{
    var cst1 = [[_point xAxisAnchor] constraintGreaterThanOrEqualToConstant:25];
    var cst2 = [[_point yAxisAnchor] constraintGreaterThanOrEqualToConstant:25];
    var maxXAnchor = [[aView widthAnchor] anchorByAddingConstant:-25];
    var cst3 = [[_point xAxisAnchor] constraintLessThanOrEqualToAnchor:maxXAnchor];
    var maxYAnchor = [[aView heightAnchor] anchorByAddingConstant:-25];
    var cst4 = [[_point yAxisAnchor] constraintLessThanOrEqualToAnchor:maxYAnchor];

    return @[cst1, cst2, cst3, cst4];
}

@end
