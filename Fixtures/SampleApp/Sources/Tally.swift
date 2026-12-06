struct Tally: Equatable {
    private(set) var total = 0

    mutating func add(_ amount: Int) {
        total += amount
    }
}
