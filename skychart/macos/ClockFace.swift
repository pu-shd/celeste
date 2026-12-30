// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
import AppKit
import SwiftUI

/// View > Clock (pu_clock.pas): legal, universal, mean local, true solar and
/// sidereal time and the Julian date, in the system's colours. The digits are
/// monospaced so the times don't shift as the seconds change.
struct ClockFace: View {
    @ObservedObject var model: SetupModel

    private static let rows: [(label: String, value: String)] = [
        ("Label1", "clock1"), ("Label2", "clock2"), ("Label3", "clock3"),
        ("Label4", "clock4"), ("Label5", "clock5"), ("Label6", "clock6"),
    ]
    private static let rowHeight: CGFloat = 28
    private static let digits = Font(
        NSFont.monospacedDigitSystemFont(ofSize: 20, weight: .regular) as CTFont)

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .trailing, spacing: 0) {
                ForEach(Self.rows, id: \.label) { row in
                    Text(SetupModel.plain(model.text(row.label)))
                        .foregroundColor(.secondary)
                        .frame(height: Self.rowHeight, alignment: .trailing)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Self.rows, id: \.value) { row in
                    Text(model.text(row.value))
                        .font(Self.digits)
                        .lineLimit(1)
                        .frame(height: Self.rowHeight, alignment: .leading)
                }
            }
            .frame(minWidth: 190, alignment: .leading)
        }
        .padding(20)
        .fixedSize()
    }
}
