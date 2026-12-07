import SwiftUI

@main
struct NeoKeyApp: App {
    var body: some Scene {
        WindowGroup { ContentView().preferredColorScheme(.dark) }
    }
}

private struct ContentView: View {
    @State private var sample = ""
    var body: some View {
        ZStack {
            Color(red: 0.055, green: 0.065, blue: 0.08).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 20) {
                Text("neo.").font(.system(size: 43, weight: .semibold, design: .rounded))
                Text("KEYS").font(.caption.monospaced()).tracking(4).foregroundStyle(.white.opacity(0.5))
                Spacer()
                Text("静かなデザインで、いつもの入力を。")
                    .font(.system(size: 24, weight: .medium))
                Text("設定 → 一般 → キーボード → キーボード → 新しいキーボードを追加 → NeoKey。その後、地球儀キーから切り替えます。")
                    .foregroundStyle(.white.opacity(0.65))
                TextField("ここで試す", text: $sample, axis: .vertical)
                    .padding(17).background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 17))
                    .textInputAutocapitalization(.never)
                Spacer()
                Text("入力は端末内で処理します。フルアクセスは要求しません。")
                    .font(.footnote).foregroundStyle(.white.opacity(0.45))
            }
            .padding(26)
        }
    }
}
