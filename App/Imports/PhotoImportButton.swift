import SwiftUI

/// The card on the import screen that leads to importing from photos.
struct PhotoImportButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "camera")
                    .font(.title3)
                    .foregroundStyle(.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("From photos")
                        .font(.headline)
                        .foregroundStyle(.ink)
                    Text("Cookbook pages or handwritten recipes")
                        .font(.footnote)
                        .foregroundStyle(.inkMuted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.inkMuted)
            }
            .importCard()
        }
        .buttonStyle(.plain)
    }
}
