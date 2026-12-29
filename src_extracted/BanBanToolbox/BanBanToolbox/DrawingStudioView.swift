import SwiftUI
import PencilKit

struct DrawingStudioView: View {
    @State private var canvas = PKCanvasView()
    @State private var selectedColor = Color.black
    @State private var lineWidth: Double = 6
    @State private var showShare = false
    @State private var exportImage = UIImage()
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    Button { canvas.undoManager?.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                    Button { canvas.undoManager?.redo() } label: { Image(systemName: "arrow.uturn.forward") }
                    Divider().frame(height: 22)
                    ColorPicker("颜色", selection: $selectedColor).labelsHidden().onChange(of: selectedColor) { _ in updateTool() }
                    Slider(value: $lineWidth, in: 1...28).frame(maxWidth: 130).onChange(of: lineWidth) { _ in updateTool() }
                    Button(role: .destructive) { canvas.drawing = PKDrawing() } label: { Image(systemName: "trash") }
                }.font(.title3).padding(.horizontal)
                PencilCanvas(canvas: $canvas).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).stroke(.quaternary, lineWidth: 1)).padding(.horizontal, 12)
                HStack {
                    Label("Apple Pencil / 手指", systemImage: "pencil.tip.crop.circle").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button { exportImage = canvas.drawing.image(from: canvas.bounds, scale: UIScreen.main.scale); showShare = true } label: { Label("导出作品", systemImage: "square.and.arrow.up") }.buttonStyle(.borderedProminent)
                }.padding(.horizontal, 16).padding(.bottom, 8)
            }.background(Color(uiColor: .systemGroupedBackground)).navigationTitle("绘图工作室")
                .sheet(isPresented: $showShare) { ShareSheet(items: [exportImage]) }
                .onAppear { updateTool() }
        }
    }
    private func updateTool() { canvas.tool = PKInkingTool(.pen, color: UIColor(selectedColor), width: lineWidth) }
}

private struct PencilCanvas: UIViewRepresentable {
    @Binding var canvas: PKCanvasView
    func makeUIView(context: Context) -> PKCanvasView {
        canvas.backgroundColor = .white; canvas.isOpaque = true; canvas.drawingPolicy = .anyInput; canvas.tool = PKInkingTool(.pen, color: .black, width: 6)
        return canvas
    }
    func updateUIView(_ uiView: PKCanvasView, context: Context) { }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) { }
}
