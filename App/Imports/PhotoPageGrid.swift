import SwiftUI

/// The photographed pages in reading order; each can be moved one place or removed.
struct PhotoPageGrid: View {
    let model: PhotoImportModel

    private static let columns = [GridItem(.adaptive(minimum: 140), spacing: 12)]

    var body: some View {
        LazyVGrid(columns: Self.columns, spacing: 12) {
            ForEach(Array(model.pages.enumerated()), id: \.element.id) { index, page in
                VStack(spacing: 6) {
                    Image(uiImage: page.image)
                        .resizable()
                        .scaledToFill()
                        .frame(minWidth: 0, maxWidth: .infinity)
                        .aspectRatio(3 / 4, contentMode: .fit)
                        .clipShape(.rect(cornerRadius: 8))
                        .accessibilityLabel("Page \(index + 1)")
                    controls(for: page, at: index)
                }
                .padding(6)
                .background(.sunken, in: .field)
            }
        }
    }

    private func controls(for page: PhotoImportModel.Page, at index: Int) -> some View {
        HStack(spacing: 0) {
            Button("Move forward", systemImage: "chevron.left") {
                model.move(page, by: -1)
            }
            .disabled(index == 0)
            .frame(maxWidth: .infinity)
            Text(verbatim: (index + 1).formatted())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.inkMuted)
                .frame(maxWidth: .infinity)
            Button("Move back", systemImage: "chevron.right") {
                model.move(page, by: 1)
            }
            .disabled(index == model.pages.count - 1)
            .frame(maxWidth: .infinity)
            Button("Remove photo", systemImage: "xmark", role: .destructive) {
                model.remove(page)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(minHeight: 32)
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .font(.footnote.weight(.semibold))
        .animation(.default, value: model.pages.map(\.id))
    }
}
