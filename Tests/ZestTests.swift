import AppKit
import Testing
@testable import ZestApp

final class ZestTests {
    init() {
        ContactsService.isDisabled = true
    }

    deinit {
        ContactsService.isDisabled = false
    }

    @Test func test_calculator_recognizes_simple_addition() {
        let calculator = Calculator.shared

        let result = calculator.evaluate("2+2")

        #expect(result == "4", "2+2 should equal 4")
    }

    @Test func test_calculator_recognizes_multiplication() {
        let calculator = Calculator.shared

        let result = calculator.evaluate("3*3")

        #expect(result == "9", "3*3 should equal 9")
    }

    @Test(arguments: [
        ("3+3", "6"), ("3+3.", "6"), ("3+3.5", "6.5"),
        ("3.+3", "6"), ("(3+3.)*2", "12"), ("3+.5", "3.5")
    ])
    func test_calculator_keeps_answering_while_a_decimal_is_typed(input: String, expected: String) {
        #expect(Calculator.shared.evaluate(input) == expected)
    }

    @Test(arguments: [
        "3+.", "3..5+1", "3+3.5.2", "3 4+1", "1,000+1", "3+3?", "3+3=", "*3", "()+1", "(3+)", "5%3", "sin(1)", "a-pple"
    ])
    func test_calculator_gives_no_result_for_text_it_cannot_compute(input: String) {
        #expect(Calculator.shared.evaluate(input) == nil)
    }

    @Test func test_search_returns_empty_for_empty_query() {
        let engine = SearchEngine.shared

        let results = engine.search(query: "")

        #expect(results.isEmpty, "Empty query should return empty results")
    }
}
