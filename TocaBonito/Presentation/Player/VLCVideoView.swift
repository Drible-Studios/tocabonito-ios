import SwiftUI
import MobileVLCKit

struct VLCVideoView: UIViewRepresentable {
    let player: VLCMediaPlayer
    var onDrawableReady: (() -> Void)?

    func makeUIView(context: Context) -> UIView {
        let view = VLCContainerView()
        view.backgroundColor = .black
        view.isUserInteractionEnabled = false
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.onMovedToWindow = { [player, onDrawableReady] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                player.drawable = view
                onDrawableReady?()
            }
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

private class VLCContainerView: UIView {
    var onMovedToWindow: (() -> Void)?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            onMovedToWindow?()
            onMovedToWindow = nil
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        for subview in subviews {
            subview.frame = bounds
        }
    }
}
