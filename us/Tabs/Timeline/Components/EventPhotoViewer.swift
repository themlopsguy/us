//
//  EventPhotoViewer.swift
//  us
//
//  Created by Grant Rosario on 2/10/26.
//

//import SwiftUI
//import UIKit
//
//struct EventPhotoViewer: View {
//    let photoDatas: [Data]
//    let startIndex: Int
//
//    @Binding var coverIndex: Int?
//    @Binding var coverCrop: Event.CoverCrop?
//
//    @Environment(\.dismiss) private var dismiss
//    @State private var selection: Int
//
//    // Cover crop edit mode state
//    @State private var isEditingCover: Bool = false
//    @State private var cropScale: CGFloat = 1
//    @State private var cropLastScale: CGFloat = 1
//    @State private var cropOffset: CGSize = .zero
//    @State private var cropLastOffset: CGSize = .zero
//
//    private let coverAspect: CGFloat = 4.0 / 3.0 // width / height
//
//    init(
//        photoDatas: [Data],
//        startIndex: Int,
//        coverIndex: Binding<Int?>,
//        coverCrop: Binding<Event.CoverCrop?>
//    ) {
//        self.photoDatas = photoDatas
//        self.startIndex = startIndex
//        self._coverIndex = coverIndex
//        self._coverCrop = coverCrop
//        _selection = State(initialValue: startIndex)
//    }
//
//    private var isCurrentCover: Bool { coverIndex == selection }
//
//    private var topRightTitle: String {
//        if isEditingCover { return "Save" }
//        if isCurrentCover { return "Edit Cover Photo" }
//        return "Make Cover Photo"
//    }
//
//    var body: some View {
//        NavigationStack {
//            ZStack {
//                Color.black.ignoresSafeArea()
//
//                TabView(selection: $selection) {
//                    ForEach(photoDatas.indices, id: \.self) { i in
//                        viewerPage(for: photoDatas[i], index: i)
//                            .tag(i)
//                    }
//                }
//                .tabViewStyle(.page(indexDisplayMode: .automatic))
//                .ignoresSafeArea()
//
//                if isCurrentCover, !isEditingCover {
//                    VStack {
//                        Text("Cover Photo")
//                            .font(.callout.weight(.semibold))
//                            .foregroundStyle(.white)
//                            .padding(.vertical, 8)
//                            .padding(.horizontal, 12)
//                            .background(.black.opacity(0.55))
//                            .clipShape(Capsule())
//                            .padding(.top, 12)
//
//                        Spacer()
//                    }
//                    .transition(.opacity)
//                }
//            }
//            .toolbar {
//                ToolbarItem(placement: .topBarLeading) {
//                    Button("Done") { dismiss() }
//                        .foregroundStyle(.white)
//                }
//
//                ToolbarItem(placement: .principal) {
//                    Text("\(selection + 1) of \(photoDatas.count)")
//                        .foregroundStyle(.white.opacity(0.9))
//                        .font(.callout.weight(.semibold))
//                }
//
//                ToolbarItem(placement: .topBarTrailing) {
//                    Button(topRightTitle) {
//                        handleTopRightTapped()
//                    }
//                    .foregroundStyle(.white)
//                    .font(.callout.weight(.semibold))
//                }
//            }
//            .onChange(of: selection) { _, _ in
//                // If you swipe photos mid-edit, exit edit mode
//                if isEditingCover {
//                    withAnimation(.easeOut(duration: 0.15)) { isEditingCover = false }
//                }
//            }
//        }
//    }
//
//    @ViewBuilder
//    private func viewerPage(for data: Data, index: Int) -> some View {
//        if let image = UIImage(data: data) {
//            if isEditingCover, selection == index {
//                CoverCropEditor(
//                    uiImage: image,
//                    aspect: coverAspect,
//                    scale: $cropScale,
//                    lastScale: $cropLastScale,
//                    offset: $cropOffset,
//                    lastOffset: $cropLastOffset
//                )
//            } else {
//                ZoomableImage(uiImage: image)
//            }
//        } else {
//            Color.black
//        }
//    }
//
//    private func handleTopRightTapped() {
//        if isEditingCover {
//            // Save crop
//            guard let data = photoDatas[safe: selection], let image = UIImage(data: data) else {
//                isEditingCover = false
//                return
//            }
//
//            let crop = CoverCropMath.computeNormalizedCrop(
//                imageSize: image.size,
//                aspect: coverAspect,
//                scale: cropScale,
//                offset: cropOffset
//            )
//
//            coverIndex = selection
//            coverCrop = crop
//
//            withAnimation(.easeOut(duration: 0.15)) {
//                isEditingCover = false
//            }
//            return
//        }
//
//        // Not editing:
//        // - If current is cover => edit crop
//        // - Else => make this the cover and enter crop
//        coverIndex = selection
//        withAnimation(.easeOut(duration: 0.15)) {
//            isEditingCover = true
//            // reset editor
//            cropScale = 1
//            cropLastScale = 1
//            cropOffset = .zero
//            cropLastOffset = .zero
//        }
//    }
//}
//
//// MARK: - Cover Crop Editor
//
//private struct CoverCropEditor: View {
//    let uiImage: UIImage
//    let aspect: CGFloat
//
//    @Binding var scale: CGFloat
//    @Binding var lastScale: CGFloat
//    @Binding var offset: CGSize
//    @Binding var lastOffset: CGSize
//
//    var body: some View {
//        GeometryReader { geo in
//            let availableW = geo.size.width
//            let availableH = geo.size.height
//
//            // Crop box is centered and fits comfortably
//            let maxW = availableW * 0.90
//            let maxH = availableH * 0.72
//            let cropW = min(maxW, maxH * aspect)
//            let cropH = cropW / aspect
//
//            let imageSize = uiImage.size
//            let baseScale = max(cropW / imageSize.width, cropH / imageSize.height)
//            let totalScale = baseScale * scale
//            let scaledW = imageSize.width * totalScale
//            let scaledH = imageSize.height * totalScale
//            let maxOffsetX = max(0, (scaledW - cropW) / 2)
//            let maxOffsetY = max(0, (scaledH - cropH) / 2)
//
//            ZStack {
//                // image under crop
//                Image(uiImage: uiImage)
//                    .resizable()
//                    .interpolation(.high)
//                    .scaleEffect(totalScale)
//                    .offset(offset)
//                    .frame(width: cropW, height: cropH)
//                    .clipped()
//
//                // grid overlay
//                CropGrid()
//                    .stroke(.white.opacity(0.55), lineWidth: 1)
//                    .frame(width: cropW, height: cropH)
//
//                // frame outline
//                RoundedRectangle(cornerRadius: 12, style: .continuous)
//                    .stroke(.white.opacity(0.85), lineWidth: 1.5)
//                    .frame(width: cropW, height: cropH)
//
//                VStack(spacing: 6) {
//                    Text("Adjust the crop")
//                        .font(.callout.weight(.semibold))
//                        .foregroundStyle(.white)
//
//                    Text("Pinch to zoom • Drag to reposition")
//                        .font(.caption)
//                        .foregroundStyle(.white.opacity(0.8))
//                }
//                .padding(.top, 10)
//                .frame(maxHeight: .infinity, alignment: .top)
//            }
//            .frame(maxWidth: .infinity, maxHeight: .infinity)
//            .contentShape(Rectangle())
//            .gesture(
//                MagnificationGesture()
//                    .onChanged { value in
//                        scale = max(1, min(lastScale * value, 4))
//                        // clamp offset as scale changes
//                        offset = CGSize(
//                            width: min(max(offset.width, -maxOffsetX), maxOffsetX),
//                            height: min(max(offset.height, -maxOffsetY), maxOffsetY)
//                        )
//                    }
//                    .onEnded { _ in
//                        lastScale = scale
//                        offset = CGSize(
//                            width: min(max(offset.width, -maxOffsetX), maxOffsetX),
//                            height: min(max(offset.height, -maxOffsetY), maxOffsetY)
//                        )
//                        lastOffset = offset
//                    }
//            )
//            .simultaneousGesture(
//                DragGesture()
//                    .onChanged { value in
//                        let proposed = CGSize(
//                            width: lastOffset.width + value.translation.width,
//                            height: lastOffset.height + value.translation.height
//                        )
//                        offset = CGSize(
//                            width: min(max(proposed.width, -maxOffsetX), maxOffsetX),
//                            height: min(max(proposed.height, -maxOffsetY), maxOffsetY)
//                        )
//                    }
//                    .onEnded { _ in
//                        lastOffset = offset
//                    }
//            )
//        }
//    }
//}
//
//private struct CropGrid: Shape {
//    func path(in rect: CGRect) -> Path {
//        var p = Path()
//        // 3x3 grid (rule-of-thirds)
//        let x1 = rect.minX + rect.width / 3
//        let x2 = rect.minX + rect.width * 2 / 3
//        let y1 = rect.minY + rect.height / 3
//        let y2 = rect.minY + rect.height * 2 / 3
//
//        p.move(to: CGPoint(x: x1, y: rect.minY))
//        p.addLine(to: CGPoint(x: x1, y: rect.maxY))
//        p.move(to: CGPoint(x: x2, y: rect.minY))
//        p.addLine(to: CGPoint(x: x2, y: rect.maxY))
//
//        p.move(to: CGPoint(x: rect.minX, y: y1))
//        p.addLine(to: CGPoint(x: rect.maxX, y: y1))
//        p.move(to: CGPoint(x: rect.minX, y: y2))
//        p.addLine(to: CGPoint(x: rect.maxX, y: y2))
//
//        return p
//    }
//}
//
//// MARK: - Crop math (normalized rect)
//
//private enum CoverCropMath {
//    static func computeNormalizedCrop(
//        imageSize: CGSize,
//        aspect: CGFloat,
//        scale: CGFloat,
//        offset: CGSize
//    ) -> Event.CoverCrop {
//        let cropW: CGFloat = 1000
//        let cropH: CGFloat = cropW / aspect
//
//        let baseScale = max(cropW / imageSize.width, cropH / imageSize.height)
//        let totalScale = baseScale * scale
//
//        let leftInView: CGFloat = -cropW / 2
//        let topInView: CGFloat = -cropH / 2
//
//        let leftInImage = (leftInView - offset.width) / totalScale + imageSize.width / 2
//        let topInImage  = (topInView  - offset.height) / totalScale + imageSize.height / 2
//
//        let cropWidthInImage  = cropW / totalScale
//        let cropHeightInImage = cropH / totalScale
//
//        let nx = Double(max(0, min(1, leftInImage / imageSize.width)))
//        let ny = Double(max(0, min(1, topInImage / imageSize.height)))
//        let nw = Double(max(0, min(1, cropWidthInImage / imageSize.width)))
//        let nh = Double(max(0, min(1, cropHeightInImage / imageSize.height)))
//
//        return Event.CoverCrop(x: nx, y: ny, width: nw, height: nh)
//    }
//}
//
//// MARK: - Safe index helper
//
//private extension Array {
//    subscript(safe index: Int) -> Element? {
//        guard index >= 0, index < count else { return nil }
//        return self[index]
//    }
//}
//
//// MARK: - Zoomable Image
//
//private struct ZoomableImage: View {
//    let uiImage: UIImage
//
//    @State private var scale: CGFloat = 1
//    @State private var lastScale: CGFloat = 1
//    @State private var offset: CGSize = .zero
//    @State private var lastOffset: CGSize = .zero
//
//    var body: some View {
//        Image(uiImage: uiImage)
//            .resizable()
//            .scaledToFit()
//            .frame(maxWidth: .infinity, maxHeight: .infinity)
//            .scaleEffect(scale)
//            .offset(offset)
//            .gesture(magnification)
//            .simultaneousGesture(pan)
//            .onTapGesture(count: 2) {
//                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
//                    if scale > 1 {
//                        scale = 1
//                        offset = .zero
//                        lastOffset = .zero
//                        lastScale = 1
//                    } else {
//                        scale = 2
//                        lastScale = 2
//                    }
//                }
//            }
//    }
//
//    private var magnification: some Gesture {
//        MagnificationGesture()
//            .onChanged { value in
//                scale = max(1, min(lastScale * value, 4))
//            }
//            .onEnded { _ in
//                lastScale = scale
//                if scale == 1 {
//                    withAnimation(.spring()) {
//                        offset = .zero
//                        lastOffset = .zero
//                    }
//                }
//            }
//    }
//
//    private var pan: some Gesture {
//        DragGesture()
//            .onChanged { value in
//                guard scale > 1 else { return }
//                offset = CGSize(
//                    width: lastOffset.width + value.translation.width,
//                    height: lastOffset.height + value.translation.height
//                )
//            }
//            .onEnded { _ in
//                guard scale > 1 else { return }
//                lastOffset = offset
//            }
//    }
//}
//
//#if DEBUG
//private enum PreviewImages {
//    static func makeData(size: CGSize, label: String) -> Data {
//        let format = UIGraphicsImageRendererFormat()
//        format.opaque = true
//
//        let renderer = UIGraphicsImageRenderer(size: size, format: format)
//        let image = renderer.image { ctx in
//            UIColor.purple.setFill()
//            ctx.fill(CGRect(origin: .zero, size: size))
//
//            // label
//            let paragraph = NSMutableParagraphStyle()
//            paragraph.alignment = .center
//
//            let attrs: [NSAttributedString.Key: Any] = [
//                .font: UIFont.systemFont(ofSize: 64, weight: .bold),
//                .foregroundColor: UIColor.white,
//                .paragraphStyle: paragraph
//            ]
//
//            let rect = CGRect(x: 0, y: (size.height - 80) / 2, width: size.width, height: 80)
//            (label as NSString).draw(in: rect, withAttributes: attrs)
//        }
//
//        return image.jpegData(compressionQuality: 0.9) ?? Data()
//    }
//}
//
//struct EventPhotoViewer_Previews: PreviewProvider {
//    struct Harness: View {
//        @State private var coverIndex: Int? = 0
//        @State private var coverCrop: Event.CoverCrop? = nil
//
//        private let datas: [Data] = [
//            PreviewImages.makeData(size: CGSize(width: 1400, height: 2000), label: "1"),
//            PreviewImages.makeData(size: CGSize(width: 2000, height: 1400), label: "2"),
//            PreviewImages.makeData(size: CGSize(width: 1600, height: 1600), label: "3")
//        ]
//
//        var body: some View {
//            EventPhotoViewer(
//                photoDatas: datas,
//                startIndex: 0,
//                coverIndex: $coverIndex,
//                coverCrop: $coverCrop
//            )
//        }
//    }
//
//    static var previews: some View {
//        Harness()
//            .preferredColorScheme(.dark)
//    }
//}
//#endif
//
