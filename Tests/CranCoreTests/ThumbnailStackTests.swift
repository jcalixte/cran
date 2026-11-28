import Testing

@testable import CranCore

struct ThumbnailStackTests {
    @Test("newest first, and a fourth pushes the oldest out")
    func push() {
        var stack = ThumbnailStack<Int>()
        #expect(stack.push(1) == [])
        #expect(stack.push(2) == [])
        #expect(stack.push(3) == [])
        #expect(stack.newestFirst == [3, 2, 1])
        #expect(stack.push(4) == [1])
        #expect(stack.newestFirst == [4, 3, 2])
    }

    @Test("a dismissed Thumbnail leaves the others in order")
    func remove() {
        var stack = ThumbnailStack<Int>()
        _ = stack.push(1)
        _ = stack.push(2)
        _ = stack.push(3)
        stack.remove(2)
        #expect(stack.newestFirst == [3, 1])
    }
}
