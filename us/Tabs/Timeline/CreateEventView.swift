//
//  CreateEventView.swift
//  us
//
//  Created by Grant Rosario on 2/7/26.
//

import SwiftUI
import PhotosUI
import Photos
import MapKit
import CoreLocation
import UIKit
import UniformTypeIdentifiers
import ImageIO
import FirebaseFirestore

/// Full-screen (push) event creation view.
///
/// This is intentionally kept simple for now so you can iterate on the design
/// (glass cards, pinned primary button, photos, location, etc.).
struct CreateEventView: View {
    
    struct Draft {
        var title: String = ""
        var body: String = ""
        var date: Date = .now
        var type: Event.EventType = .moment
        var icon: Event.EventIcon = Draft.defaultIcon(for: .moment)
        var selectedPhotoItems: [PhotosPickerItem] = []
        var photoDatas: [Data] = []
        var coverPhotoLocalIndex: Int? = nil
        var coverImageData: Data? = nil
        var coverImageRef: String? = nil
        var location: Event.EventLocation? = nil
        
        var didManuallyEditDate: Bool = false
        var didManuallyEditLocation: Bool = false
        
        // So we only auto-apply once per “first photo” (prevents churn if selection changes)
        var didAutoApplyFirstPhotoMetadata: Bool = false
        
        @Environment(\.themeDeviceTier) private var tier

        static func defaultIcon(for type: Event.EventType) -> Event.EventIcon {
            switch type {
            case .moment:
                return .init(kind: .emoji, emoji: "✨", photoRef: nil)
            case .anniversary:
                return .init(kind: .emoji, emoji: "💝", photoRef: nil)
            case .milestone:
                return .init(kind: .emoji, emoji: "🏁", photoRef: nil)
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var eventStore: EventStore
    @EnvironmentObject private var photoStore: PhotoStore
    @Environment(\.themeDeviceTier) private var tier

    @State private var draft: Draft
    @State private var isSaving = false
    @State private var isShowingDateSheet = false
    @State private var isShowingEmojiSheet = false
    @State private var isShowingIconDrawer = false
    @State private var isPresentingAddLocation = false
    private var iconSize: CGFloat {Theme.Event.createEventIconSize(for: tier)}
    private var drawerIconSize: CGFloat {Theme.Event.createEventDrawerIconSize(for: tier)}

    init(initialDraft: Draft = Draft()) {
        _draft = State(initialValue: initialDraft)
    }

    private var isSaveDisabled: Bool {
        isSaving || draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var formattedDate: String {
        draft.date.formatted(date: .abbreviated, time: .omitted)
        // e.g. "Feb 8, 2026"
    }

    var body: some View {
        Backgrounds.PrimaryBackgroundContainer {
            VStack(spacing: 14) {
                
                // Event type selector (now sits right under the nav bar)
                HStack(spacing: Theme.Event.createEventTypeTileSpacing(for: tier)) {
                    EventTypeTile(
                        title: "Moment",
                        assetName: "event-moment",
                        type: .moment,
                        onSelect: { setType(.moment) },
                        selectedType: $draft.type
                    )
                    
                    EventTypeTile(
                        title: "Anniversary",
                        assetName: "event-anniversary",
                        type: .anniversary,
                        onSelect: { setType(.anniversary) },
                        selectedType: $draft.type
                    )
                    
                    EventTypeTile(
                        title: "Milestone",
                        assetName: "event-milestone",
                        type: .milestone,
                        onSelect: { setType(.milestone) },
                        selectedType: $draft.type
                    )
                }
                .frame(maxWidth: .infinity)
                //.padding(.top, 4)
                
                // “Form row card”
                VStack(alignment: .leading, spacing: 8) {
                    
                    HStack(alignment: .bottom) {
                        EventIconPicker(icon: $draft.icon)
                             .frame(width: iconSize, height: iconSize)
                            //.fixedSize()
                        
                        VStack(alignment: .leading, spacing: 4) {
                            TextField("Title of Memory", text: $draft.title)
                                .modifier(Theme.Typography.EventTitleStyle())
                                .foregroundStyle(Theme.Colors.dark)
                            
                            HStack(spacing: 8) {
                                
                                Button {
                                    draft.didManuallyEditDate = true
                                    isShowingDateSheet = true
                                } label: {
                                    Text(formattedDate)
                                        .modifier(Theme.Typography.CaptionStyle())
                                        .foregroundStyle(Theme.Colors.dark.opacity(0.7))
                                }
                                .buttonStyle(.plain)
                                
                                // Location (only if present)
                                if let locationName = draft.location?.name, !locationName.isEmpty {
                                    
                                    // Separator dot
                                    Circle()
                                        .foregroundStyle(Theme.Colors.dark.opacity(0.7))
                                        .frame(width: 4, height: 4)
                                        .modifier(Theme.Typography.CaptionStyle())
                                    
                                    Text(locationName)
                                        .foregroundStyle(Theme.Colors.dark.opacity(0.7))
                                        .modifier(Theme.Typography.CaptionStyle())
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                }
                                
                                //Spacer()
                            }
                        }
                    }
                    
                    Divider().opacity(0.5)
                    
                    TextField("Jot a few words to add to the memory", text: $draft.body, axis: .vertical)
                        .modifier(Theme.Typography.EventBodyStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .lineLimit(3...10)
                        .padding(.horizontal, 25)
                    
                    Spacer()
                    
                    EventPhotoContainer(
                        photoDatas: $draft.photoDatas,
                        coverIndex: $draft.coverPhotoLocalIndex,
                        coverImageData: $draft.coverImageData,
                        selectedPhotoItems: $draft.selectedPhotoItems,
                    )
                }
                .padding(14)
                
                Spacer(minLength: 0)
            }
            //            .onAppear {
            //                isShowingIconDrawer = true
            //            }
            .overlay(alignment: .trailing) {
                if isShowingIconDrawer {
                    IconDrawer {
                        VStack(spacing: 20) {
                            EventPhotoPicker(selectedItems: $draft.selectedPhotoItems, pickerSize: drawerIconSize) { datas in
                                draft.photoDatas = datas
                                syncCoverAfterPhotoMutation()
                            }
                            
                            Button {
                                isShowingDateSheet = true
                            } label: {
                                Image(systemName: "calendar")
                                    .font(.system(size: drawerIconSize, weight: .semibold))
                                    .foregroundStyle(Theme.Colors.primary)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Select date")
                            
                            Button {
                                isPresentingAddLocation = true
                            } label: {
                                Image(systemName : "location.circle")
                                    .font(.system(size: drawerIconSize, weight: .semibold))
                                    .foregroundStyle(Theme.Colors.primary)
                                    .contentShape(Rectangle())
                            }
                        }
                    }
                    .padding(.top, 50)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .onAppear {
                Task {
                    try? await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
                    
                    await MainActor.run {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                            isShowingIconDrawer = true
                        }
                    }
                }
            }
            .onChange(of: draft.photoDatas) { _, _ in
                syncCoverAfterPhotoMutation()
            }
            .onChange(of: draft.selectedPhotoItems) { _, newItems in
                Task { await autoApplyMetadataFromFirstPhotoIfNeeded(items: newItems) }
            }
            .padding(.horizontal, Theme.Layout.horizontalPadding)
            //.padding(.top, 8)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isSaving ? "Saving..." : "Save") {
                        Task {
                            isSaving = true
                            defer { isSaving = false }
                            
                            // 1) Create event FIRST so we have eventId for event-scoped photo paths
                            guard let eventId = await eventStore.create(
                                title: draft.title,
                                body: draft.body,
                                eventDate: draft.date,
                                type: draft.type,
                                photoRefs: nil, // we’ll update after uploads
                                coverImageData: draft.coverImageData,
                                icon: draft.icon,
                                location: draft.location
                            ) else {
                                return
                            }
                            
                            // 2) Snapshot the photos (up to 10) and dismiss immediately
                            let photoDatas = Array(draft.photoDatas.prefix(10))
                            dismiss()
                            
                            // 3) Upload photos in the background (bounded parallelism), then update event refs
                            guard !photoDatas.isEmpty else { return }
                            
                            Task {
                                let photoIds = await photoStore.uploadPhotos(
                                    eventId: eventId,
                                    photoDatas: photoDatas,
                                    maxConcurrentUploads: 3
                                )
                                
                                if !photoIds.isEmpty {
                                    await eventStore.update(eventId: eventId, photoRefs: photoIds)
                                }
                            }
                        }
                    }
                    .disabled(isSaveDisabled)
                }
            }
            .sheet(isPresented: $isShowingDateSheet) {
                VStack(spacing: 16) {
                    DatePicker("Date", selection: $draft.date, displayedComponents: [.date])
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .accentColor(Theme.Colors.secondary)
                }
                .padding()
                .navigationTitle("Select Date")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { isShowingDateSheet = false }
                    }
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .navigationDestination(isPresented: $isPresentingAddLocation) {
                AddLocationView(
                    initialCoordinate: {
                        if let gp = draft.location?.coordinate {
                            return CLLocationCoordinate2D(latitude: gp.latitude, longitude: gp.longitude)
                        }
                        return nil
                    }()
                ) { coord in
                    Task {
                        let cl = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
                        let name = await reverseGeocodeName(for: cl)
                        
                        await MainActor.run {
                            draft.location = Event.EventLocation(
                                name: name,
                                coordinate: GeoPoint(latitude: coord.latitude, longitude: coord.longitude),
                                source: .manual,
                                updatedAt: .now
                            )
                            
                            draft.didManuallyEditLocation = true
                        }
                    }
                }
            }
        }
    }

    
    private func setType(_ newType: Event.EventType) {
        draft.type = newType

        // Only auto-change icon if user is still using the default emoji icon
        // (so we don't overwrite a custom one they picked).
        if draft.icon.kind == .emoji {
            draft.icon = Draft.defaultIcon(for: newType)
        }
    }
    
    private func normalizedHEIC(_ data: Data) -> Data {
        guard let image = UIImage(data: data),
              let heic = image.heicData(compressionQuality: 0.82) else {
            return data
        }
        return heic
    }
    
    private func syncCoverAfterPhotoMutation() {
        // No photos => no cover
        guard !draft.photoDatas.isEmpty else {
            draft.coverPhotoLocalIndex = nil
            draft.coverImageData = nil
            draft.coverImageRef = nil
            return
        }

        // If no cover set, default to first
        if draft.coverPhotoLocalIndex == nil {
            draft.coverPhotoLocalIndex = 0
        }

        // Clamp if needed
        if let idx = draft.coverPhotoLocalIndex, idx >= draft.photoDatas.count {
            draft.coverPhotoLocalIndex = 0
        }
        
        // Ensure we always have a default cover image data
        if draft.coverImageData == nil, let idx = draft.coverPhotoLocalIndex {
            draft.coverImageData = Self.defaultCoverData(from: draft.photoDatas[idx])
        }
    }
    
    private static let coverAspect: CGFloat = 16.0 / 9.0 // width / height
    private static let coverMaxDimension: CGFloat = 800

    private static func defaultCoverData(from data: Data) -> Data? {
        guard let image = UIImage(data: data),
              let cropped = image.centerCropped(toAspect: coverAspect),
              let resized = cropped.resized(maxDimension: coverMaxDimension),
              let heic = resized.heicData(compressionQuality: 0.65) else {
            return nil
        }
        return heic
    }
    
    private func autoApplyMetadataFromFirstPhotoIfNeeded(items: [PhotosPickerItem]) async {
        print("🚀 autoApply called. items=\(items.count), didAuto=\(draft.didAutoApplyFirstPhotoMetadata)")
        guard !items.isEmpty else { return }
        guard !draft.didAutoApplyFirstPhotoMetadata else { return }

        let first = items[0]

        // Load the actual bytes and extract EXIF/GPS metadata
        do {
            guard let data = try await first.loadTransferable(type: Data.self) else {
                print("⚠️ Could not load Data from first PhotosPickerItem.")
                await MainActor.run { draft.didAutoApplyFirstPhotoMetadata = true }
                return
            }

            let meta = extractMetadata(from: data)

            if !draft.didManuallyEditDate, let date = meta.date {
                print("📅 EXIF date:", date)
                await MainActor.run { draft.date = date }
            } else {
                print("📅 No EXIF date (or user manually edited date).")
            }

            if !draft.didManuallyEditLocation, let loc = meta.location {
                print("📍 EXIF GPS:", loc.coordinate.latitude, loc.coordinate.longitude)

                let name = await reverseGeocodeName(for: loc)

                await MainActor.run {
                    draft.location = Event.EventLocation(
                        name: name,
                        coordinate: GeoPoint(
                            latitude: loc.coordinate.latitude,
                            longitude: loc.coordinate.longitude
                        ),
                        source: .photo,
                        updatedAt: .now
                    )
                }
            } else {
                print("📍 No EXIF GPS (or user manually edited location).")
            }

            await MainActor.run { draft.didAutoApplyFirstPhotoMetadata = true }

        } catch {
            print("❌ Failed loading transferable Data:", error)
            await MainActor.run { draft.didAutoApplyFirstPhotoMetadata = true }
        }
    }
    
    private struct PhotoMetadata {
        var date: Date?
        var location: CLLocation?
    }

    private func extractMetadata(from imageData: Data) -> PhotoMetadata {
        guard
            let source = CGImageSourceCreateWithData(imageData as CFData, nil),
            let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        else {
            return PhotoMetadata(date: nil, location: nil)
        }

        // --- Date ---
        // Common sources:
        // EXIF: DateTimeOriginal / DateTimeDigitized
        // TIFF: DateTime
        var dateString: String? = nil

        if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            dateString =
                (exif[kCGImagePropertyExifDateTimeOriginal] as? String) ??
                (exif[kCGImagePropertyExifDateTimeDigitized] as? String)
        }

        if dateString == nil, let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            dateString = tiff[kCGImagePropertyTIFFDateTime] as? String
        }

        let date: Date? = {
            guard let dateString else { return nil }

            // EXIF typical: "yyyy:MM:dd HH:mm:ss"
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "yyyy:MM:dd HH:mm:ss"

            // EXIF often lacks timezone; treat as local device time to avoid surprising shifts
            f.timeZone = TimeZone.current
            return f.date(from: dateString)
        }()

        // --- GPS ---
        var location: CLLocation? = nil
        if let gps = props[kCGImagePropertyGPSDictionary] as? [CFString: Any],
           let lat = gps[kCGImagePropertyGPSLatitude] as? Double,
           let latRef = gps[kCGImagePropertyGPSLatitudeRef] as? String,
           let lon = gps[kCGImagePropertyGPSLongitude] as? Double,
           let lonRef = gps[kCGImagePropertyGPSLongitudeRef] as? String {

            let signedLat = (latRef.uppercased() == "S") ? -lat : lat
            let signedLon = (lonRef.uppercased() == "W") ? -lon : lon
            location = CLLocation(latitude: signedLat, longitude: signedLon)
        }

        return PhotoMetadata(date: date, location: location)
    }



    private func reverseGeocodeName(for location: CLLocation) async -> String? {
        // iOS 26+: MapKit reverse geocoding
        if #available(iOS 26.0, *) {
            guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
            do {
                let items = try await request.mapItems
                guard let item = items.first else { return nil }

                // Best-effort “nice” label:
                // - item.name is often a POI name (great when available)
                // - otherwise use the short formatted address
//                if let name = item.name, !name.isEmpty {
//                    return name
//                }

                // MapKit provides formatted address strings via MKAddress (iOS 26+)
//                if let short = item.address?.shortAddress, !short.isEmpty {
//                    return short
//                }
                if let full = item.address?.fullAddress, !full.isEmpty {
                    print(full)
                    return full
                }

                return nil
            } catch {
                return nil
            }
        }
    }
}

// MARK: - HEIC Encoding
extension UIImage {
    /// Encode as HEIC/HEIF using ImageIO.
    /// - Parameter compressionQuality: 0.0 (max compression) ... 1.0 (best quality)
    func heicData(compressionQuality: CGFloat) -> Data? {
        let mutableData = NSMutableData()

        guard let destination = CGImageDestinationCreateWithData(
            mutableData,
            UTType.heic.identifier as CFString,
            1,
            nil
        ) else { return nil }

        let options = [kCGImageDestinationLossyCompressionQuality: compressionQuality] as CFDictionary

        if let cgImage = self.cgImage {
            CGImageDestinationAddImage(destination, cgImage, options)
        } else {
            // Fallback for CI-backed images (or other cases where cgImage is nil)
            let renderer = UIGraphicsImageRenderer(size: size)
            let rendered = renderer.image { _ in
                self.draw(in: CGRect(origin: .zero, size: size))
            }
            guard let cg = rendered.cgImage else { return nil }
            CGImageDestinationAddImage(destination, cg, options)
        }

        guard CGImageDestinationFinalize(destination) else { return nil }
        return mutableData as Data
    }
    
    func centerCropped(toAspect aspect: CGFloat) -> UIImage? {
        // Normalize orientation first
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = self.scale
        let normalized = UIGraphicsImageRenderer(size: self.size, format: format).image { _ in
            self.draw(in: CGRect(origin: .zero, size: self.size))
        }

        guard let cg = normalized.cgImage else { return nil }

        let w = CGFloat(cg.width)
        let h = CGFloat(cg.height)
        let current = w / h

        let cropRect: CGRect
        if current > aspect {
            let newW = h * aspect
            let x = (w - newW) / 2.0
            cropRect = CGRect(x: x, y: 0, width: newW, height: h)
        } else {
            let newH = w / aspect
            let y = (h - newH) / 2.0
            cropRect = CGRect(x: 0, y: y, width: w, height: newH)
        }

        guard let croppedCG = cg.cropping(to: cropRect.integral) else { return nil }
        return UIImage(cgImage: croppedCG, scale: normalized.scale, orientation: .up)
    }
    
    func resized(maxDimension: CGFloat) -> UIImage? {
        let width = size.width
        let height = size.height
        let maxCurrent = max(width, height)

        // If already smaller than max, do nothing
        guard maxCurrent > maxDimension else { return self }

        let scale = maxDimension / maxCurrent
        let newSize = CGSize(
            width: width * scale,
            height: height * scale
        )

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1 // Important: avoid retina upscaling
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)

        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }


}


// MARK: - Event Type Tile

private struct EventTypeTile: View {
    let title: String
    let assetName: String
    let type: Event.EventType
    let onSelect: () -> Void
    
    @Environment(\.themeDeviceTier) private var tier
    
    @Binding var selectedType: Event.EventType
    private var isSelected: Bool { selectedType == type }
    
    // Tweak these once and the whole control rebalances nicely
    private var tileSize: CGFloat {Theme.Event.createEventTypeTileSize(for: tier)}
    
    // Selection feel
    private let selectedScale: CGFloat = 1.22
    private let underlineHeight: CGFloat = 3
    private let underlineWidth: CGFloat = 44
    private let underlineOffset: CGFloat = 3
    
    private let unselectedOpacity: CGFloat = 0.5

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                selectedType = type
            }
            onSelect()
        } label: {
            VStack(spacing: underlineOffset) {
                VStack(spacing: 8) {
                    Image(assetName)
                        .resizable()
                        .scaledToFit()
                        .frame(height: Theme.Event.createEventTypeTileFrame(for: tier))

                    Text(title)
                        .modifier(Theme.Typography.TinyHeadlineStyle())
                        .fontDesign(.rounded)
                        .foregroundStyle(Theme.Colors.dark)
                    
                    // Underline (animates from center outward)
                    Capsule(style: .continuous)
                        .fill(Theme.Colors.secondary)
                        .frame(width: underlineWidth, height: underlineHeight)
                        .scaleEffect(x: isSelected ? 1 : 0.001, y: 1, anchor: .center)
                        .opacity(isSelected ? 1 : 0)
                        .animation(.easeOut(duration: 0.38), value: isSelected)
                }
                .frame(width: tileSize, height: tileSize)
                .padding(.horizontal, 8)
            }
            // Scale the whole tile + underline together
            .scaleEffect(isSelected ? selectedScale : 1.0)
            .opacity(isSelected ? 1.0 : unselectedOpacity)
            .animation(.spring(response: 0.28, dampingFraction: 0.78), value: isSelected)
            // Keeps the tappable area consistent even when scaled down
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) event type")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

#Preview("Empty") {
    NavigationStack {
        CreateEventView().installThemeDeviceTier()
    }
}

#Preview("Filled") {
    NavigationStack {
        CreateEventView(
            initialDraft: .init(
                title: "Dinner at Nobu",
                body: "First time trying the omakase 🍣",
                date: .now,
                type: .moment
            )
        ).installThemeDeviceTier()
    }
}
