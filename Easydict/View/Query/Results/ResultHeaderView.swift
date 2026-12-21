//
//  ResultHeaderView.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import SFSafeSymbols
import SwiftUI

struct ResultHeaderView: View {
    // MARK: Internal

    static let height: CGFloat = 38

    let card: ResultCardModel

    var body: some View {
        HStack(spacing: 7) {
            let row = card.row
            let service = row.service
            Button { row.toggle() } label: {
                HStack(spacing: 7) {
                    Image(service.iconName()).resizable().frame(width: 17, height: 17)
                    Text(verbatim: service.name()).font(.system(size: 13, weight: .semibold))
                }
            }
            .help(service.name())
            if let stream = service as? StreamService {
                modelMenu(stream)
            }
            if card.busy {
                ProgressView().controlSize(.small)
            } else if card.warning {
                Image(systemSymbol: .exclamationmarkCircle).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if card.canStop {
                Button { row.stop() } label: { Image(systemSymbol: .stopCircle) }
                    .help(Text("stop"))
                    .accessibilityLabel(Text("stop"))
            } else if card.canRetry {
                Button { row.onRetry?() } label: { Image(systemSymbol: .arrowClockwiseCircle) }
                    .help(Text("retry"))
                    .accessibilityLabel(Text("retry"))
            }
            Button { row.toggle() } label: {
                Image(systemSymbol: card.presentation == nil ? .chevronRight : .chevronDown)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 28)
            }
            .accessibilityLabel(Text(card.presentation == nil ? "show" : "hide"))
        }
        .lineLimit(1)
        .buttonStyle(.plain)
        .padding(.leading, 12)
        .padding(.trailing, 8)
        .frame(height: Self.height)
        .background(Color.clear.contentShape(Rectangle()).onTapGesture { card.row.toggle() })
        .overlay(alignment: .bottom) {
            if card.presentation != nil { Divider().padding(.horizontal, 12) }
        }
    }

    // MARK: Private

    @State private var modelRevision = 0

    private func modelMenu(_ service: StreamService) -> some View {
        Menu {
            ForEach(service.selectableModels, id: \.self) { id in
                Button {
                    service.selectModel(id)
                    modelRevision += 1
                } label: {
                    let title = service.modelSelectionTitle(for: id)
                    if id == service.model {
                        Label { Text(verbatim: title) } icon: { Image(systemSymbol: .checkmark) }
                    } else {
                        Text(verbatim: title)
                    }
                }
            }
            if let hint = service.modelSelectionHint, !hint.isEmpty {
                Divider()
                Text(verbatim: hint)
            }
        } label: {
            Text(verbatim: service.modelDisplayName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .id(modelRevision)
        .menuStyle(.borderlessButton)
        .frame(maxWidth: 136)
        .help(service.modelSelectionTitle(for: service.model))
        .onReceive(NotificationCenter.default.publisher(for: .cliModelsDidChange)) { note in
            guard service is CLIService else { return }
            let type = note.userInfo?[UserInfoKey.serviceType] as? String
            if type == nil || type == service.serviceType().rawValue { modelRevision += 1 }
        }
    }
}
