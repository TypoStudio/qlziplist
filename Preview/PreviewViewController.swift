import Cocoa
import QuickLookUI
import SwiftUI

final class PreviewViewController: NSViewController, QLPreviewingController {
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 480))
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let contents = try await Task.detached(priority: .userInitiated) {
            try ArchiveReader.list(at: url)
        }.value

        let nodes = ArchiveTree.build(from: contents.entries)
        let root = ArchiveTreeView(title: url.lastPathComponent, contents: contents, nodes: nodes)
        embed(NSHostingView(rootView: root))
    }

    private func embed(_ hosting: NSView) {
        view.subviews.forEach { $0.removeFromSuperview() }
        hosting.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }
}
