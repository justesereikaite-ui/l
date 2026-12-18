import SwiftUI

struct ContentView: View {
    @EnvironmentObject var model: WarningModel

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "phone.badge.checkmark").font(.system(size: 56))
            Text("Call Warning").font(.title.bold())
            Text(model.status).multilineTextAlignment(.center).foregroundStyle(.secondary)

            if model.notificationsDenied {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }.buttonStyle(.borderedProminent)
            }

            if let w = model.active, w.level < 3 {
                VStack(spacing: 12) {
                    Text(w.message).font(.title3).multilineTextAlignment(.center)
                    Button("OK") { model.acknowledge() }
                        .buttonStyle(.borderedProminent)
                }
                .padding().background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
            if let token = model.deviceToken {
                VStack(spacing: 8) {
                    Text("Your device code").font(.footnote).foregroundStyle(.secondary)
                    Text(token).font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                    ShareLink(item: token) { Label("Send code", systemImage: "square.and.arrow.up") }
                }
            }
            Spacer()
            Text("Delete this app any time to stop receiving warnings.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding()
        .task { await model.refresh() }
        .fullScreenCover(isPresented: .constant((model.active?.level ?? 0) == 3)) {
            if let w = model.active { ExtremeWarningView(warning: w) }
        }
    }
}

struct ExtremeWarningView: View {
    let warning: ActiveWarning
    @EnvironmentObject var model: WarningModel
    @State private var input = ""
    @State private var wrong = false

    var body: some View {
        ZStack {
            Color.red.ignoresSafeArea()
            VStack(spacing: 18) {
                Text("FINAL WARNING").font(.largeTitle.bold())
                Text(warning.message).font(.title2).multilineTextAlignment(.center)
                Text("Type: \"\(warning.phrase)\"").font(.callout)
                TextField("Type here", text: $input)
                    .textFieldStyle(.roundedBorder).autocorrectionDisabled().textInputAutocapitalization(.never)
                if wrong { Text("Not correct, try again").font(.footnote) }
                Button("Confirm") {
                    if WarningModel.unlockMethod(input: input, phrase: warning.phrase) != nil {
                        model.acknowledge()
                    } else { wrong = true }
                }
                .buttonStyle(.borderedProminent).tint(.black)
            }
            .foregroundStyle(.white).padding()
        }
        .interactiveDismissDisabled()
    }
}
