import DinnertimeKit
import SwiftUI

/// Asks about stock that is counted in another measure than the meals need, such as 700 g at home where a
/// recipe asks for four pieces. The household says whether it is enough: then nothing is bought for the need
/// and the stock is set aside. An answer can be taken back as long as it holds.
struct ShoppingStockQuestions: View {
    let rows: [StockQuestionRow]
    let onAnswer: (StockQuestionRow, StockQuestion.Answer?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Check the stock")
                .sectionHeadingStyle()
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: row.name)
                        .font(.headline)
                    text(of: row)
                        .font(.subheadline)
                        .foregroundStyle(.inkMuted)
                    buttons(for: row)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.surface, in: .rect(cornerRadius: 16))
            }
        }
    }

    private func text(of row: StockQuestionRow) -> Text {
        switch (row.answer, row.need) {
        case (.covered, _): Text("The stock of \(row.stock) covers it and is set aside.")
        case (.buy, _): Text("Will be bought. The stock of \(row.stock) stays for other meals.")
        case let (nil, need?): Text("Needed: \(need). At home: \(row.stock). Is that enough?")
        case (nil, nil): Text("At home: \(row.stock). Is that enough for what is needed?")
        }
    }

    @ViewBuilder
    private func buttons(for row: StockQuestionRow) -> some View {
        HStack(spacing: 8) {
            if row.answer == nil {
                Button("Buy") {
                    onAnswer(row, .buy)
                }
                .buttonStyle(.bordered)
                Button("Enough") {
                    onAnswer(row, .covered)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button("Change") {
                    onAnswer(row, nil)
                }
                .buttonStyle(.bordered)
            }
        }
        .controlSize(.regular)
    }
}
