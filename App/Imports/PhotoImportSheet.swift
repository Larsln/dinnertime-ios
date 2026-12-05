import DinnertimeKit
import PhotosUI
import SwiftUI

/// Collects photos of cookbook pages or handwritten recipes and imports them together.
///
/// A page can hold several recipes and a recipe can run over several pages, so the photos are kept in reading order.
struct PhotoImportSheet: View {
    /// Called with the import the server queued.
    let onCreated: (RecipeImport) -> Void

    @State private var model: PhotoImportModel
    @State private var picked: [PhotosPickerItem] = []
    @State private var isScanning = false
    @Environment(\.dismiss) private var dismiss

    init(session: AppSession, onCreated: @escaping (RecipeImport) -> Void) {
        self.onCreated = onCreated
        _model = State(initialValue: PhotoImportModel(session: session))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Cookbook pages or handwritten recipes. Several recipes on one page are told apart, a recipe over several pages is joined. Put the photos in reading order.")
                        .font(.subheadline)
                        .foregroundStyle(.inkMuted)
                    if !model.pages.isEmpty {
                        PhotoPageGrid(model: model)
                    }
                    sources
                    DishCountPicker(selection: $model.dishCount, title: String(localized: "Recipes on the photos"))
                    if model.isOffline {
                        Label("Photos can only be read while the server is in reach.", systemImage: "wifi.slash")
                            .font(.footnote)
                            .foregroundStyle(.inkMuted)
                    }
                }
                .padding(16)
            }
            .background(.paper)
            .navigationTitle("Recipes from photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if model.isSubmitting {
                        ProgressView()
                    } else {
                        Button("Import", action: submit)
                            .disabled(!model.canSubmit)
                    }
                }
            }
            .fullScreenCover(isPresented: $isScanning) {
                DocumentScanner { pages in
                    model.add(pages)
                    isScanning = false
                }
                .ignoresSafeArea()
            }
            .onChange(of: picked) { _, items in
                guard !items.isEmpty else {
                    return
                }
                picked = []
                Task {
                    await model.add(items)
                }
            }
            .interactiveDismissDisabled(model.isSubmitting)
            .errorAlert($model.errorMessage)
        }
    }

    private var sources: some View {
        VStack(spacing: 10) {
            if DocumentScanner.isAvailable {
                Button {
                    isScanning = true
                } label: {
                    Label("Scan pages", systemImage: "doc.viewfinder")
                        .frame(maxWidth: .infinity)
                }
            }
            PhotosPicker(selection: $picked, maxSelectionCount: max(model.freePages, 1), selectionBehavior: .ordered, matching: .images) {
                Label("Choose from library", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .disabled(model.freePages == 0)
    }

    private func submit() {
        Task {
            if let created = await model.submit() {
                onCreated(created)
                dismiss()
            }
        }
    }
}
