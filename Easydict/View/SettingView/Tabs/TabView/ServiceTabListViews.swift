//
//  ServiceTabListViews.swift
//  Easydict
//
//  Created by MoonMao on 2026/5/27.
//  Copyright © 2026 izual. All rights reserved.
//

import SwiftUI

// MARK: - ServiceItems

struct ServiceItems: View {
    // MARK: Internal

    var body: some View {
        ForEach(viewModel.serviceItems) { item in
            HStack {
                ServiceLabel(item: item)
                Spacer()
                Toggle(item.name, isOn: Binding(
                    get: { item.enabled },
                    set: { viewModel.setServiceEnabled($0, for: item) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
            }
            .tag(item.id)
        }
        .onMove(perform: viewModel.moveServices)
    }

    // MARK: Private

    @EnvironmentObject private var viewModel: ServiceTabViewModel
}

// MARK: - ServiceLabel

private struct ServiceLabel: View {
    let item: ServiceListItem

    var body: some View {
        Label {
            Text(verbatim: item.name)
        } icon: {
            Image(item.type.rawValue)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
        }
        .help(Text(item.requirement.titleKey))
    }
}

// MARK: - AddServiceSheet

struct AddServiceSheet: View {
    // MARK: Internal

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.availableServiceItems.isEmpty {
                    ContentUnavailableView {
                        Label("setting.service.add.empty", systemSymbol: .briefcase)
                    }
                } else {
                    Form {
                        ForEach(ServiceAPIKeyRequirement.addSheetOrder, id: \.self) { requirement in
                            let items = viewModel.availableServiceItems.filter { $0.requirement == requirement }
                            if !items.isEmpty {
                                Section(requirement.titleKey) {
                                    ForEach(items) { item in
                                        Toggle(isOn: selection(for: item.id)) {
                                            ServiceLabel(item: item)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .formStyle(.grouped)
                    .toggleStyle(.checkbox)
                    .disabled(additionTask != nil)
                }
            }
            .navigationTitle("setting.service.add")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel", role: .cancel) {
                        additionTask?.cancel()
                        dismiss()
                    }
                    .keyboardShortcut(.cancelAction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("setting.service.add", action: addSelectedServices)
                        .keyboardShortcut(.defaultAction)
                        .disabled(selectedServiceItems.isEmpty || additionTask != nil)
                }
                if additionTask != nil {
                    ToolbarItem { ProgressView() }
                }
            }
        }
        .presentationSizing(.form)
        .onDisappear { additionTask?.cancel() }
    }

    // MARK: Private

    @State private var selectedTypeIds: Set<String> = []
    @State private var additionTask: Task<(), Never>?
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var viewModel: ServiceTabViewModel

    private var selectedServiceItems: [ServiceListItem] {
        viewModel.availableServiceItems.filter { selectedTypeIds.contains($0.id) }
    }

    private func selection(for id: String) -> Binding<Bool> {
        Binding {
            selectedTypeIds.contains(id)
        } set: { selected in
            if selected {
                selectedTypeIds.insert(id)
            } else {
                selectedTypeIds.remove(id)
            }
        }
    }

    private func addSelectedServices() {
        guard additionTask == nil else { return }
        let items = selectedServiceItems
        additionTask = Task { @MainActor in
            await viewModel.addServices(items)
            guard !Task.isCancelled else { return }
            additionTask = nil
            dismiss()
        }
    }
}

extension ServiceAPIKeyRequirement {
    fileprivate static let addSheetOrder: [Self] = [.builtIn, .none, .agentCLI, .userProvided]

    fileprivate var titleKey: LocalizedStringKey {
        switch self {
        case .builtIn: "setting.service.access.built_in"
        case .none: "setting.service.access.no_key"
        case .agentCLI: "setting.service.access.cli"
        case .userProvided: "setting.service.access.api_key"
        }
    }
}
