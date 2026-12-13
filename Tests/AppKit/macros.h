#define OJTAssertEqual(a, b) [self assert:b equals:a]
#define OJTAssertTrue(a) [self assertTrue:a]
#define OJTAssertFalse(a) [self assertFalse:a]

#define OJTAssertApprox(a, b, c) [self assertTrue:(ABS(a - b) <= c??0) message:"Expected " + b + " but was " + a]
#define OJTAssertApproxPoint(actual, expected, tolerance) var ok = ABS(actual.x - expected.x) <= tolerance &&\
ABS(actual.y - expected.y) <= tolerance;\
[self assertTrue:ok message:"expected " + CPStringFromPoint(expected) + " but was " + CPStringFromPoint(actual)]

#define OJTAssertApproxSize(actual, expected, tolerance) var ok = ABS(actual.width - expected.width) <= tolerance &&\
ABS(actual.height - expected.height) <= tolerance;\
[self assertTrue:ok message:"expected " + CPStringFromSize(expected) + " but was " + CPStringFromSize(actual)]

#define OJTAssertApproxRectWithMessage(actual, expected, tolerance, aMessage) var ok = ABS(actual.origin.x - expected.origin.x) <= tolerance &&\
ABS(actual.origin.y - expected.origin.y) <= tolerance &&\
ABS(actual.size.width - expected.size.width) <= tolerance &&\
ABS(actual.size.height - expected.size.height) <= tolerance;\
[self assertTrue:ok message:aMessage + "expected " + CPStringFromRect(expected) + " but was " + CPStringFromRect(actual)]

#define OJTAssertApproxRect(actual, expected, tolerance) OJTAssertApproxRectWithMessage(actual, expected, tolerance, "")

#define OJTAssertEqualPoint(a, b) OJTAssertApproxPoint(a, b, 0)
#define OJTAssertEqualSize(a, b) OJTAssertApproxSize(a, b, 0)
#define OJTAssertEqualRect(a, b) OJTAssertApproxRect(a, b, 0)
