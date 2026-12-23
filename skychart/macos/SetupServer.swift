// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// View > TCP/IP Server on macOS: whether the server other programs control
/// Celeste through is listening, and the programs connected to it, each of
/// which can be disconnected. The hidden form (cu_server_window) holds the
/// state and is read twice a second.
struct ServerSetup: View {
    @ObservedObject var model: SetupModel

    private let grid = "Clients"

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Circle()
                    .fill(model.checked("Running").wrappedValue ? Color.green : Color.secondary)
                    .overlay(Circle().stroke(Color.black.opacity(0.2)))
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)
                Text(model.label("Status"))
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("setup.Status")
            }
            Text(model.label("Note"))
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            clients
            HStack {
                Spacer()
                SetupButton(model: model, name: "HelpButton")
            }
        }
        .padding(20)
        .frame(width: 560, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The connected programs, or a line saying there are none.
    @ViewBuilder private var clients: some View {
        let rows = model.rows(grid)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                header(1).frame(width: 170, alignment: .leading)
                header(2).frame(width: 100, alignment: .leading)
                header(3).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            Divider()
            if rows <= 1 {
                Text(model.label("Empty"))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .accessibilityIdentifier("setup.Empty")
            } else {
                ForEach(1..<rows, id: \.self) { row in
                    HStack(spacing: 12) {
                        Text(model.cell(grid, 1, row))
                            .frame(width: 170, alignment: .leading)
                        Text(model.cell(grid, 2, row))
                            .frame(width: 100, alignment: .leading)
                        Text(model.cell(grid, 3, row))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        SetupNSButton(
                            title: model.label("Disconnect"),
                            identifier: "setup.Disconnect.\(row)", checkbox: false,
                            isOn: false, enabled: true
                        ) { _ in model.pressCell(grid, 0, row) }
                        .fixedSize()
                    }
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(row % 2 == 0 ? Color.primary.opacity(0.04) : Color.clear)
                }
            }
        }
        .background(Color(NSColor.textBackgroundColor))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.secondary.opacity(0.3)))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func header(_ column: Int) -> some View {
        Text(model.cell(grid, column, 0))
            .font(.caption)
            .foregroundColor(.secondary)
    }
}
