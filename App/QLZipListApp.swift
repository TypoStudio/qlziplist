import SwiftUI

@main
struct QLZipListApp: App {
    var body: some Scene {
        Window("QLZipList", id: "main") {
            InstallView()
        }
        .windowResizability(.contentSize)
    }
}

private struct InstallView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "shippingbox")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.tint)
            Text("QLZipList")
                .font(.title2.weight(.semibold))
            Text("압축 파일을 Finder에서 선택하고 스페이스바를 누르세요.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("zip · tar · gz · bz2 · xz · zstd · lz4 · 7z · rar · cab · cpio · xar")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
            Button("확장 프로그램 설정 열기") {
                NSWorkspace.shared.open(
                    URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences")!)
            }
            Text(Self.version)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(28)
        .frame(width: 400)
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "버전 \(short) (\(build))"
    }
}
