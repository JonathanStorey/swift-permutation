import Foundation
import Testing
@testable import Permutation

@Suite struct DeferredReorderTests {
    @Test(arguments: 0...9)
    func replayMatchesEagerPermutations(count: Int) throws {
        let input: [Int] = Array(0..<count)
        try check(input, eager: Permutation(reversing: count)) { $0.reverse() }
        for pivot in 0...count {
            try check(input, eager: Permutation(rotating: count, by: pivot)) {
                $0.rotate(toStartAt: pivot)
            }
        }
        for source in input {
            for destination in input {
                try check(input, eager: Permutation(moving: source, to: destination, count: count)) {
                    $0.move(from: source, to: destination)
                }
            }
        }
    }

    @Test func concreteCallsInferPermutation() {
        var arrangement = Arrangement([1, 2, 3])
        var set = PermutableSet([1, 2, 3])
        var dictionary = PermutableDictionary(uniqueKeys: [1, 2, 3], values: [10, 20, 30])
        struct Item: Identifiable { let id: Int }
        var identified = IdentifiedSet([Item(id: 1), Item(id: 2), Item(id: 3)])
        let move = arrangement.move(from: 0, to: 2)
        let reverse = set.reverse()
        let rotate = dictionary.rotate(toStartAt: 1)
        let identifiedMove = identified.move(from: 0, to: 2)
        #expect(move.minimumCount == 3)
        #expect(reverse.minimumCount == 3)
        #expect(rotate.minimumCount == 3)
        #expect(identifiedMove == move)
    }

    private func check(
        _ input: [Int],
        eager: Permutation,
        reorder: (inout Arrangement<Int>) -> Permutation
    ) throws {
        var collection = Arrangement(input)
        let change = reorder(&collection)
        #expect(change == eager)
        #expect(change.minimumCount == eager.minimumCount)
        #expect(change.inverted == eager.inverted)
        #expect(Set([change, eager]).count == 1)
        #expect(try JSONEncoder().encode(change) == JSONEncoder().encode(eager))

        var replay = Arrangement(input)
        replay.apply(eager)
        #expect(Array(replay) == Array(collection))
        collection.apply(change.inverted)
        #expect(Array(collection) == input)

        var longer = Arrangement(input + [-1, -2])
        var eagerLonger = longer
        longer.apply(change)
        eagerLonger.apply(eager)
        #expect(Array(longer) == Array(eagerLonger))
    }
}
