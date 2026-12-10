// repository: https://github.com/JonathanStorey/swift-permutation
// path: main.swift
// dependencies: [ArrangementBenchmarks.swift, IdentifiedArrayBenchmarks.swift, IdentifiedSetBenchmarks.swift, PermutableDictionaryBenchmarks.swift, PermutableSetBenchmarks.swift, MoveAndPartitionBenchmarks.swift, PermutationBenchmarks.swift, Record.swift]

import CollectionsBenchmark

var benchmark: Benchmark = Benchmark(title: "Permutation")
benchmark.registerInputGenerator(for: [Record].self) { size in
    var generator = SeededGenerator(state: 42)
    return (0..<size).map(Record.init(rank:)).shuffled(using: &generator)
}
benchmark.registerInputGenerator(for: [Int].self) { size in
    var generator = SeededGenerator(state: 42)
    return Array(0..<size).shuffled(using: &generator)
}
benchmark.addIdentifiedSetBenchmarks()
benchmark.addPermutationBenchmarks()
benchmark.addPermutableSetBenchmarks()
benchmark.addIdentifiedArrayBenchmarks()
benchmark.addPermutableDictionaryBenchmarks()
benchmark.addArrangementBenchmarks()
benchmark.addMoveAndPartitionBenchmarks()
benchmark.main()
