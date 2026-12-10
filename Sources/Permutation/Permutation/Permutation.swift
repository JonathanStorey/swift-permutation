// repository: https://github.com/JonathanStorey/swift-permutation
// path: Permutation/Permutation.swift
// dependencies: []

/// A reordering represented by cycles in Foata's single-line notation, leaving offsets outside the cycles in place so it applies to any collection long enough.
public struct Permutation: Hashable, Sendable {

    @usableFromInline enum Storage: Sendable {
        case line([Int])
        case reorder(UInt64)
    }

    @usableFromInline enum Reorder: UInt64 {
        case move, reverse, rotate
    }

    @usableFromInline let storage: Storage

    /// Concrete collections store offsets and counts below Int32.max. Pack
    /// two 31-bit operands and a two-bit operation into one word.
    @inlinable init(deferred operation: Reorder, _ first: Int, _ second: Int = 0) {
        assert((0..<Int(Int32.max)).contains(first) && (0..<Int(Int32.max)).contains(second))
        storage = .reorder(
            (operation.rawValue << 62)
                | (UInt64(truncatingIfNeeded: first) << 31)
                | UInt64(truncatingIfNeeded: second)
        )
    }

    @inlinable var deferredReorder: (operation: Reorder, first: Int, second: Int)? {
        guard case let .reorder(word) = storage else { return nil }
        let mask: UInt64 = 0x7FFF_FFFF
        return (
            Reorder(rawValue: word >> 62)!,
            Int(truncatingIfNeeded: (word >> 31) & mask),
            Int(truncatingIfNeeded: word & mask)
        )
    }

    /// The cycles in canonical Foata order.
    @inlinable var cycle: [Int] {
        if case let .line(line) = storage { return line }
        let (operation, first, second) = deferredReorder!
        switch operation {
        case .move:
            return Permutation(moving: first, to: second, count: Swift.max(first, second) + 1).cycle
        case .reverse:
            return Permutation(reversing: first).cycle
        case .rotate:
            return Permutation(rotating: first, by: second).cycle
        }
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(cycle)
    }

    /// Two permutations are equal when they move every offset to the same place, which in Foata form means the same line. Written out so that `Strideable`'s default, which goes through `distance(to:)`, never stands in.
    @inlinable public static func == (lhs: Permutation, rhs: Permutation) -> Bool {
        if case let .reorder(first) = lhs.storage,
           case let .reorder(second) = rhs.storage,
           first == second { return true }
        return lhs.cycle == rhs.cycle
    }

    /// Creates the identity, which leaves every offset in place. It is the starting point for folding reorders together with `followed(by:)`.
    @inlinable public init() {
        storage = .line([])
    }

    /// Creates a permutation from a line already in Foata's single-line notation.
    @inlinable init(cycle: [Int]) {
        storage = .line(cycle)
    }

    /// Creates a permutation from cycles in any order and any rotation, where the element at each offset moves to the next offset in its cycle and the last moves to the first. Cycles of one offset are fixed points and are dropped.
    ///
    /// The cycles must not share an offset, and each offset must be in `0..<Int.max`.
    public init(cycles: [[Int]]) {
        var seen: Set<Int> = []
        for cycle in cycles {
            for offset in cycle {
                precondition((0..<Int.max).contains(offset), "An offset must be nonnegative and less than Int.max.")
                precondition(seen.insert(offset).inserted, "Cycles must not share an offset.")
            }
        }
        var rooted: [[Int]] = []
        for cycle in cycles where cycle.count > 1 {
            let root: Int = cycle.indices.max { cycle[$0] < cycle[$1] }!
            rooted.append(Array(cycle[root...] + cycle[..<root]))
        }
        rooted.sort { $0[0] < $1[0] }
        self.init(cycle: rooted.flatMap { $0 })
    }

    /// The permutation that undoes this one, made by reversing each cycle after its largest offset.
    public var inverted: Permutation {
        if let (operation, first, second) = deferredReorder {
            switch operation {
            case .move: return Permutation(deferred: .move, second, first)
            case .reverse: return self
            case .rotate: return Permutation(deferred: .rotate, first, first - second)
            }
        }
        var line: [Int] = cycle
        var blockStart: Int = 0
        var largest: Int = -1
        for position in line.indices where line[position] > largest {
            largest = line[position]
            if position > blockStart + 1 { line[(blockStart + 1)..<position].reverse() }
            blockStart = position
        }
        if line.count > blockStart + 1 { line[(blockStart + 1)...].reverse() }
        return Permutation(cycle: line)
    }

    /// The smallest collection count this permutation can be applied to, one more than its largest offset.
    public var minimumCount: Int {
        if let (operation, first, second) = deferredReorder {
            switch operation {
            case .move: return Swift.max(first, second) + 1
            case .reverse, .rotate: return first
            }
        }
        return (cycle.max() ?? -1) + 1
    }

    /// The cycles split out of the line as arrays, each starting with its largest offset.
    var cycleArrays: [[Int]] {
        var cycles: [[Int]] = []
        for offset in cycle {
            if let start: Int = cycles.last?.first, offset < start {
                cycles[cycles.count - 1].append(offset)
            } else {
                cycles.append([offset])
            }
        }
        return cycles
    }
}
