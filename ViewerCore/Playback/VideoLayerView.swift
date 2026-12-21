#if canImport(UIKit)
import SwiftUI
import UIKit

/// Hosts the renderer's display layer in SwiftUI.
struct VideoLayerView: UIViewRepresentable {
    let renderer: VideoRenderer

    func makeUIView(context: Context) -> LayerHostView {
        let view = LayerHostView()
        view.backgroundColor = .black
        view.hostedLayer = renderer.displayLayer
        return view
    }

    func updateUIView(_ uiView: LayerHostView, context: Context) {
        // A new source brings a new renderer.
        if uiView.hostedLayer !== renderer.displayLayer {
            uiView.hostedLayer = renderer.displayLayer
        }
    }

    final class LayerHostView: UIView {
        var hostedLayer: CALayer? {
            didSet {
                oldValue?.removeFromSuperlayer()
                if let hostedLayer { layer.addSublayer(hostedLayer) }
            }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            hostedLayer?.frame = bounds
            CATransaction.commit()
        }
    }
}
#endif
