#define XCTAssertEqual(a, b) [self assert:b equals:a]
#define XCTAssertTrue(a) [self assertTrue:a]
#define XCTAssertFalse(a) [self assertFalse:a]

#define XCTAssertApprox(a, b, c) [self assertTrue:(ABS(a - b) <= c??0) message:"Expected " + b + " but was " + a]
#define XCTAssertApproxPoint(actual, expected, tolerance) var ok = ABS(actual.x - expected.x) <= tolerance &&\
ABS(actual.y - expected.y) <= tolerance;\
[self assertTrue:ok message:"expected " + CPStringFromPoint(expected) + " but was " + CPStringFromPoint(actual)]

#define XCTAssertApproxSize(actual, expected, tolerance) var ok = ABS(actual.width - expected.width) <= tolerance &&\
ABS(actual.height - expected.height) <= tolerance;\
[self assertTrue:ok message:"expected " + CPStringFromSize(expected) + " but was " + CPStringFromSize(actual)]

#define XCTAssertApproxRectWithMessage(actual, expected, tolerance, aMessage) var ok = ABS(actual.origin.x - expected.origin.x) <= tolerance &&\
ABS(actual.origin.y - expected.origin.y) <= tolerance &&\
ABS(actual.size.width - expected.size.width) <= tolerance &&\
ABS(actual.size.height - expected.size.height) <= tolerance;\
[self assertTrue:ok message:aMessage + "expected " + CPStringFromRect(expected) + " but was " + CPStringFromRect(actual)]

#define XCTAssertApproxRect(actual, expected, tolerance) XCTAssertApproxRectWithMessage(actual, expected, tolerance, "")

#define XCTAssertEqualPoint(a, b) XCTAssertApproxPoint(a, b, 0)
#define XCTAssertEqualSize(a, b) XCTAssertApproxSize(a, b, 0)
#define XCTAssertEqualRect(a, b) XCTAssertApproxRect(a, b, 0)
