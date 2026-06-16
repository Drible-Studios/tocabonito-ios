import SwiftUI
import MobileVLCKit

struct VLCVideoView: UIViewRepresentable {
    let player: VLCMediaPlayer

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        view.isUserInteractionEnabled = false
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        DispatchQueue.main.async {
            self.player.drawable = view
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if player.drawable as? UIView !== uiView {
            DispatchQueue.main.async {
                self.player.drawable = uiView
            }
        }
    }
}
