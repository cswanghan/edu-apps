import SwiftUI

@main
struct ElementaApp: App {
    var body: some Scene {
        WindowGroup {
            WorkbenchShell()
        }
    }
}

private struct WorkbenchShell: View {
    private enum Section: Hashable {
        case equation
        case periodicTable
    }

    @State private var section: Section = .equation
    @State private var notebook = false
    @State private var workbench = EquationWorkbenchState()

    var body: some View {
        let palette = BlueprintPalette(notebook: notebook)
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("app.name")
                            .font(.largeTitle.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button {
                            notebook.toggle()
                        } label: {
                            Image(systemName: notebook ? "moon" : "sun.max")
                                .font(.body.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel(notebook ? Text("theme.blueprint") : Text("theme.notebook"))
                    }

                    Picker("section.label", selection: $section) {
                        Text("section.equation").tag(Section.equation)
                        Text("section.periodicTable").tag(Section.periodicTable)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 400)

                    if section == .equation {
                        EquationWorkbenchView(model: workbench, palette: palette, wide: geometry.size.width >= 760)
                    } else {
                        PeriodicTableView(palette: palette)
                    }
                }
                .frame(maxWidth: 1080)
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background { BlueprintGridBackground(palette: palette).ignoresSafeArea() }
        .foregroundStyle(palette.ink)
        .tint(palette.accent)
        .preferredColorScheme(notebook ? .light : .dark)
    }
}
