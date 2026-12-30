// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// The window an Update menu data download shows (cu_update_progress.pas):
/// the step, a progress bar, what the download has done, and Stop.
struct UpdateProgress: View {
    @ObservedObject var model: SetupModel

    /// The share done, from 0 to 1, or nil while it is unknown.
    private var fraction: Double? {
        guard let percent = Double(model.text("Percent")), percent >= 0 else { return nil }
        return min(percent, 100) / 100
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(SetupModel.plain(model.text("Step")))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 12) {
                if let fraction = fraction {
                    ProgressView(value: fraction)
                } else {
                    ProgressView()
                        .progressViewStyle(LinearProgressViewStyle())
                }
                SetupNSButton(
                    title: "Stop", identifier: "update.stop", checkbox: false, isOn: false,
                    enabled: true
                ) { _ in model.press("Stop") }
                .fixedSize()
            }
            Text(SetupModel.plain(model.text("Detail")))
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(20)
        .frame(width: 440)
    }
}
