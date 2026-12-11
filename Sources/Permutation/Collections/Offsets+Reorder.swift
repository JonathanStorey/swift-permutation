// repository: https://github.com/JonathanStorey/swift-permutation
// path: Collections/Offsets+Reorder.swift
// dependencies: [Collections/Offsets.swift]

// Reorders that rewrite the table of storage offsets directly, for the calls that discard the permutation.
//
// - A collection's `move`, `reverse`, `rotate`, `shuffle`, `sort` and `stablePartition` return the `Permutation` they applied, which costs building it.
// - When the caller ignores that result, the collection calls these instead: each rewrites the 4-byte offsets in place and builds no permutation.

extension Offsets {

    /// Moves the offset at `source` so it ends up at `destination`, shifting the offsets between them with one block copy.
    @inlinable mutating func moveOffset(from source: Int, to destination: Int) {
        precondition((0..<count).contains(source) && (0..<count).contains(destination), "Both offsets must be within the collection.")
        guard source != destination else { return }
        materialize()
        storedSources.withUnsafeMutableBufferPointer { buffer in
            let base: UnsafeMutablePointer<Int32> = buffer.baseAddress!
            let moved: Int32 = base[source]
            if source < destination {
                (base + source).update(from: base + source + 1, count: destination - source)
            } else {
                (base + destination + 1).update(from: base + destination, count: source - destination)
            }
            base[destination] = moved
        }
    }

    /// Reverses the order of the offsets.
    @inlinable mutating func reverseOffsets() {
        guard count > 1 else { return }
        materialize()
        storedSources.reverse()
    }

    /// Rotates the offsets so the one at `newStart` comes first, writing a new table with two block copies. Offsets still in storage order are written straight into rotated order in one pass.
    @inlinable mutating func rotateOffsets(toStartAt newStart: Int) {
        precondition((0...count).contains(newStart), "The new start must be within the collection.")
        guard newStart != 0 && newStart != count else { return }
        let total: Int = count
        let tail: Int = total - newStart
        if isInStorageOrder {
            storedSources = [Int32](unsafeUninitializedCapacity: total) { buffer, initialized in
                for position in 0..<tail { buffer[position] = Int32(truncatingIfNeeded: newStart + position) }
                for position in 0..<newStart { buffer[tail + position] = Int32(truncatingIfNeeded: position) }
                initialized = total
            }
            identityCount = 0
            isInStorageOrder = false
            return
        }
        let current: [Int32] = storedSources
        storedSources = [Int32](unsafeUninitializedCapacity: total) { buffer, initialized in
            current.withUnsafeBufferPointer { old in
                let source: UnsafePointer<Int32> = old.baseAddress!
                let destination: UnsafeMutablePointer<Int32> = buffer.baseAddress!
                destination.initialize(from: source + newStart, count: tail)
                (destination + tail).initialize(from: source, count: newStart)
            }
            initialized = total
        }
    }

    /// Shuffles the offsets, drawing from the generator exactly as `Array.shuffle(using:)` does, so the order matches an array shuffled with the same generator.
    @inlinable mutating func shuffleOffsets<R: RandomNumberGenerator>(using generator: inout R) {
        guard count > 1 else { return }
        materialize()
        storedSources.shuffle(using: &generator)
    }

    /// Sorts the offsets by comparing the storage offsets they show, keeping the current order of equal elements. It sorts a copy and adopts it only once sorting finishes, so a comparison that throws leaves the order as it was.
    @inlinable mutating func sortOffsets(by areInIncreasingOrder: (Int, Int) throws -> Bool) rethrows {
        guard count > 1 else { return }
        materialize()
        var sorted: [Int32] = storedSources
        try sorted.sort { try areInIncreasingOrder(Int($0), Int($1)) }
        storedSources = sorted
    }

    /// Rewrites the offsets so the one at each position comes from the given source position.
    @inlinable mutating func reorderOffsets(bySources sources: [Int]) {
        precondition(sources.count == count, "There must be one source for each offset.")
        guard count > 1 else { return }
        materialize()
        let current: [Int32] = storedSources
        for (position, source) in sources.enumerated() {
            storedSources[position] = current[source]
        }
    }

    /// Moves the offsets at the given positions to just before `destination`, keeping their relative order, by rewriting only the window between the first moved position or the destination and the last moved position or the destination.
    @inlinable mutating func moveOffsets(from source: some Sequence<Int>, to destination: Int) {
        precondition((0...count).contains(destination), "Every offset must be within the collection.")
        var isMoved: [Bool] = [Bool](repeating: false, count: count)
        var lower: Int = destination
        var upper: Int = destination
        for position in source {
            precondition(isMoved.indices.contains(position), "Every offset must be within the collection.")
            isMoved[position] = true
            lower = Swift.min(lower, position)
            upper = Swift.max(upper, position + 1)
        }
        guard upper - lower > 1 else { return }
        materialize()
        let window: [Int32] = Array(storedSources[lower..<upper])
        var next: Int = lower
        for position in lower..<destination where !isMoved[position] {
            storedSources[next] = window[position - lower]
            next += 1
        }
        for position in lower..<upper where isMoved[position] {
            storedSources[next] = window[position - lower]
            next += 1
        }
        for position in destination..<upper where !isMoved[position] {
            storedSources[next] = window[position - lower]
            next += 1
        }
    }

    /// Moves the offsets whose storage offsets satisfy the predicate after those that do not, keeping the relative order within each group, and returns the position of the first moved offset.
    @inlinable mutating func partitionOffsets(by belongsInSecondPartition: (Int) throws -> Bool) rethrows -> Int {
        let total: Int = count
        var partitioned: [Int32] = [Int32](repeating: 0, count: total)
        var kept: Int = 0
        var secondStart: Int = total
        for position in 0..<total {
            let source: Int = self[position]
            if try belongsInSecondPartition(source) {
                secondStart -= 1
                partitioned[secondStart] = Int32(source)
            } else {
                partitioned[kept] = Int32(source)
                kept += 1
            }
        }
        partitioned[secondStart...].reverse()
        adopt(sources: partitioned)
        return kept
    }
}
