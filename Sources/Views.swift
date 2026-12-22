import SwiftUI

struct PanelView: View {
    @Bindable var model: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            strength
            automatic
            Divider()
            footer
        }
        .padding(18)
        .frame(width: 320)
        .tint(.red)
        .animation(.smooth(duration: 0.25), value: model.mode)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: model.isOn ? "sun.horizon.fill" : "sun.horizon")
                .font(.title2)
                .foregroundStyle(model.isOn ? AnyShapeStyle(.red.gradient) : AnyShapeStyle(.secondary))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Afterglow").font(.headline)
                Text(model.status).font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
            }
            Spacer()
            Toggle("Red filter", isOn: Binding(get: { model.isOn }, set: { _ in model.toggle() }))
                .toggleStyle(.switch).labelsHidden().controlSize(.large)
        }
    }

    private var strength: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Strength").font(.subheadline.weight(.medium))
                Spacer()
                Text(model.strength, format: .percent.precision(.fractionLength(0)))
                    .font(.title3.weight(.semibold)).monospacedDigit()
            }
            WarmthSlider(value: $model.strength, dragging: $model.previewing)
            HStack(spacing: 8) {
                preset("Warm", 0.35)
                preset("Evening", 0.65)
                preset("Red Only", 1)
            }
            Text(model.filterFailed
                 ? "macOS rejected the filter for at least one display."
                 : "Dims the blue channel by \(ChannelGains(strength: model.strength).blueReduction.formatted(.percent.precision(.fractionLength(0))))")
                .font(.caption).foregroundStyle(.secondary).monospacedDigit()
        }
    }

    private func preset(_ title: String, _ value: Double) -> some View {
        let selected = abs(model.strength - value) < 0.005
        return Button { model.strength = value } label: {
            Text(title)
                .fontWeight(selected ? .semibold : .regular)
                .foregroundStyle(selected ? Color.red : Color.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(selected ? Color.red.opacity(0.16) : Color.primary.opacity(0.08), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var automatic: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Automatic").font(.subheadline.weight(.medium))
            Picker("Automatic", selection: $model.mode) {
                ForEach(AutoMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden().fullWidthSegments()

            switch model.mode {
            case .off:
                Text("You turn the filter on and off yourself.").font(.caption).foregroundStyle(.secondary)
            case .sun:
                if let place = model.place, let night = model.night {
                    HStack {
                        Label(night.start.formatted(date: .omitted, time: .shortened), systemImage: "sunset")
                        Spacer()
                        Label(night.end.formatted(date: .omitted, time: .shortened), systemImage: "sunrise")
                    }
                    .monospacedDigit()
                    Text("Sun times for \(place.name), based on your time zone.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            case .times:
                HStack {
                    DatePicker("From", selection: minutes($model.startMinute), displayedComponents: .hourAndMinute)
                    Spacer()
                    DatePicker("To", selection: minutes($model.endMinute), displayedComponents: .hourAndMinute)
                }
                .datePickerStyle(.field)
            }
            if model.mode != .off {
                settingRow("Fade over 30 minutes", $model.softFade)
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            settingRow("Launch at login",
                       Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
            if let error = model.loginError {
                Text(error).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            Button("Quit Afterglow") { NSApp.terminate(nil) }
                .buttonStyle(.plain).foregroundStyle(.secondary).keyboardShortcut("q")
        }
    }

    private func settingRow(_ title: String, _ value: Binding<Bool>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Toggle(title, isOn: value).toggleStyle(.switch).labelsHidden().controlSize(.mini)
        }
    }

    private func minutes(_ value: Binding<Int>) -> Binding<Date> {
        let calendar = Calendar.current
        return Binding {
            calendar.date(bySettingHour: value.wrappedValue / 60, minute: value.wrappedValue % 60, second: 0, of: .now) ?? .now
        } set: {
            let c = calendar.dateComponents([.hour, .minute], from: $0)
            value.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }
    }
}

/// Slider whose track shows what white looks like at each strength.
struct WarmthSlider: View {
    @Binding var value: Double
    @Binding var dragging: Bool
    private let height = 28.0

    private static let colors: [Color] = stride(from: 0.0, through: 1.0, by: 0.1).map {
        let g = ChannelGains(strength: $0)
        return Color(red: 1, green: g.green, blue: g.blue)
    }

    var body: some View {
        GeometryReader { geo in
            let travel = geo.size.width - height
            ZStack(alignment: .leading) {
                Capsule().fill(LinearGradient(colors: Self.colors, startPoint: .leading, endPoint: .trailing))
                    .overlay(Capsule().strokeBorder(.black.opacity(0.12)))
                Circle().fill(.white)
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                    .padding(3)
                    .frame(width: height, height: height)
                    .scaleEffect(dragging ? 1.12 : 1)
                    .offset(x: travel * value)
            }
            .contentShape(Capsule())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged {
                    dragging = true
                    value = (min(max(($0.location.x - height / 2) / travel, 0), 1) * 100).rounded() / 100
                }
                .onEnded { _ in dragging = false })
            .animation(.snappy(duration: 0.15), value: dragging)
        }
        .frame(height: height)
        .accessibilityRepresentation { Slider(value: $value, in: 0...1, step: 0.05) { Text("Strength") } }
    }
}

private extension View {
    /// Before macOS 26 the picker stays as wide as its content.
    @ViewBuilder func fullWidthSegments() -> some View {
        if #available(macOS 26, *) { buttonSizing(.flexible) } else { self }
    }
}
