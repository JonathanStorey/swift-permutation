// repository: https://github.com/JonathanStorey/swift-permutation
// path: Permutation/Permutation+CodableTests.swift
// dependencies: [Permutation/Permutation+Codable.swift, Permutation/Permutation+Shuffle.swift, Permutation/Permutation.swift, Support/SeededGenerator.swift]

import Foundation
import Testing
@testable import Permutation

@Suite struct PermutationCodableTests {

    @Test func encodesTheFoataLine() throws {
        let data: Data = try JSONEncoder().encode(Permutation(cycle: [2, 0, 5, 3, 4]))
        #expect(String(decoding: data, as: UTF8.self) == "[2,0,5,3,4]")
        #expect(String(decoding: try JSONEncoder().encode(Permutation()), as: UTF8.self) == "[]")
    }

    @Test func roundTripsAnyPermutation() throws {
        var generator: SeededGenerator = SeededGenerator(state: 3)
        for count in [0, 1, 2, 7, 300] {
            let permutation: Permutation = Permutation(shuffles: count, using: &generator)
            let data: Data = try JSONEncoder().encode(permutation)
            #expect(try JSONDecoder().decode(Permutation.self, from: data) == permutation)
        }
    }

    @Test(arguments: ["[1]", "[0,1]", "[2,0,3]", "[1,0,1]", "[-1,0]", "[1,-2]"]) func rejectsAnInvalidLine(json: String) {
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(Permutation.self, from: Data(json.utf8)) }
    }

    @Test func rejectsAnOffsetWithNoRepresentableCollectionCount() throws {
        let data: Data = Data("[\(Int.max),0]".utf8)
        do {
            _ = try JSONDecoder().decode(Permutation.self, from: data)
            Issue.record("Decoding must reject Int.max as an offset.")
        } catch DecodingError.dataCorrupted {
            // The data is well-formed JSON but does not describe a valid permutation.
        }
    }

    @Test func acceptsTheLargestRepresentableOffset() throws {
        let offset: Int = Int.max - 1
        let data: Data = Data("[\(offset),0]".utf8)
        let decoded: Permutation = try JSONDecoder().decode(Permutation.self, from: data)
        let constructed: Permutation = Permutation(cycles: [[offset, 0]])
        #expect(decoded == constructed)
        #expect(decoded.minimumCount == Int.max)
    }
}
