import SwiftUI

public struct HeatmapGrid: View {
    public var cells: [HeatmapCell]
    private let cellLookup: [Int: HeatmapCell]

    @State private var hoveredCell: HeatmapCell? = nil

    public var tintColor: Color

    public init(cells: [HeatmapCell], tintColor: Color = .accentColor) {
        self.cells = cells
        self.tintColor = tintColor
        var lookup: [Int: HeatmapCell] = [:]
        for cell in cells {
            lookup[cell.dayIndex * 24 + cell.hour] = cell
        }
        self.cellLookup = lookup
    }

    private let dayLabels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Hour markers header - precisely positioned without vertical text wrapping
            HStack(spacing: 0) {
                Text("")
                    .frame(width: 41) // 38pt label + 3pt column spacing

                GeometryReader { geo in
                    let colWidth = geo.size.width / 24.0
                    let markers: [Int] = geo.size.width < 500 ? [0, 6, 12, 18, 23] : [0, 4, 8, 12, 16, 20, 23]
                    ZStack(alignment: .leading) {
                        ForEach(markers, id: \.self) { hour in
                            Text("\(hour)h")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .offset(x: min(max(0, geo.size.width - 20), CGFloat(hour) * colWidth))
                        }
                    }
                }
                .frame(height: 14)
            }

            // Grid rows (7 days)
            ForEach(0..<7, id: \.self) { dayIndex in
                HStack(spacing: 2) {
                    Text(dayLabels[dayIndex])
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 38, alignment: .leading)
                        .lineLimit(1)

                    ForEach(0..<24, id: \.self) { hour in
                        let cell = cellLookup[dayIndex * 24 + hour]
                        cellView(cell: cell, day: dayIndex, hour: hour)
                    }
                }
            }

            // Hover tooltip readout & Legend
            HStack {
                if let cell = hoveredCell {
                    Text("\(cell.dayName) at \(cell.hour):00 – \(Int(cell.activeMinutes)) active minutes")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                } else {
                    Text("Hover over any block to view exact minutes")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 12)

                // Heatmap intensity legend
                HStack(spacing: 4) {
                    Text("Less")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                    Rectangle().fill(Color.primary.opacity(0.08)).frame(width: 9, height: 9).cornerRadius(2)
                    Rectangle().fill(tintColor.opacity(0.25)).frame(width: 9, height: 9).cornerRadius(2)
                    Rectangle().fill(tintColor.opacity(0.55)).frame(width: 9, height: 9).cornerRadius(2)
                    Rectangle().fill(tintColor).frame(width: 9, height: 9).cornerRadius(2)
                    Text("More")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 6)
        }
    }

    @ViewBuilder
    private func cellView(cell: HeatmapCell?, day: Int, hour: Int) -> some View {
        let mins = cell?.activeMinutes ?? 0
        let intensity = cell?.intensity ?? 0
        let targetId = "\(day)-\(hour)"
        let isHovered = hoveredCell?.id == targetId

        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(cellColor(intensity: intensity))
            .frame(height: 12)
            .overlay(
                RoundedRectangle(cornerRadius: 2)
                    .strokeBorder(isHovered ? Color.primary : Color.clear, lineWidth: 1.5)
            )
            .onHover { hovering in
                if hovering {
                    if hoveredCell?.id != targetId {
                        hoveredCell = cell ?? HeatmapCell(
                            dayIndex: day,
                            dayName: dayLabels[day],
                            hour: hour,
                            activeMinutes: mins
                        )
                    }
                } else if hoveredCell?.id == targetId {
                    hoveredCell = nil
                }
            }
    }

    private func cellColor(intensity: Double) -> Color {
        if intensity <= 0 {
            return Color.primary.opacity(0.07)
        } else if intensity < 0.25 {
            return tintColor.opacity(0.25)
        } else if intensity < 0.5 {
            return tintColor.opacity(0.55)
        } else if intensity < 0.75 {
            return tintColor.opacity(0.8)
        } else {
            return tintColor
        }
    }
}
