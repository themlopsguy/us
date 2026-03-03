//
//  AddLocationView.swift
//  us
//
//  Created by Grant Rosario on 2/12/26.
//

import SwiftUI
import MapKit
import CoreLocation
import Combine

struct AddLocationView: View {
    let initialCoordinate: CLLocationCoordinate2D?
    let onConfirm: (CLLocationCoordinate2D) -> Void

    @Environment(\.themeDeviceTier) private var tier
    @Environment(\.dismiss) private var dismiss

    @State private var cameraPosition: MapCameraPosition
    @State private var shouldRecenterOnUserLocation = false
    @StateObject private var locationManager = UserLocationManager()
    @StateObject private var search = LocationSearchController()
    
    @State private var searchText: String = ""
    @State private var debounceTask: Task<Void, Never>? = nil
    @FocusState private var isSearchFocused: Bool

    init(
        initialCoordinate: CLLocationCoordinate2D? = nil,
        onConfirm: @escaping (CLLocationCoordinate2D) -> Void
    ) {
        self.initialCoordinate = initialCoordinate
        self.onConfirm = onConfirm

        let hasInitial = (initialCoordinate != nil)

        // Center: provided location, otherwise center of US
        let center = initialCoordinate ?? CLLocationCoordinate2D(latitude: 39.8283, longitude: -98.5795)

        // Zoom: wide if no initial location, tight if we have one
        let span = MKCoordinateSpan(
            latitudeDelta: hasInitial ? 0.001 : 60.0,
            longitudeDelta: hasInitial ? 0.001 : 60.0
        )

        _cameraPosition = State(initialValue: .region(
            MKCoordinateRegion(center: center, span: span)
        ))
    }


    var body: some View {
        MapReader { proxy in
            ZStack {
                Map(position: $cameraPosition, interactionModes: .all)
                    //.ignoresSafeArea()
                    .mapControls {
                        // Intentionally empty to remove default controls
                    }
                    .ignoresSafeArea(.keyboard)
                
                // Center pin (static)
                Image("waypoint")
                    .font(.system(size: Theme.Metrics.mapCenterPinSize(for: tier), weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.primary)
                    .shadow(radius: 10)
                
                VStack() {

                    // Top row: Back + Search
                    HStack() {

                        // ✅ Glass back button
                        GlassBackButton()

                        // Search bar
                        HStack() {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(.secondary)

                            TextField("Search a place", text: $search.query)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()
                                .focused($isSearchFocused)
                                .submitLabel(.search)

                            if !search.query.isEmpty {
                                Button {
                                    search.query = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, Theme.Metrics.searchBarVerticalPadding(for: tier))
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: Theme.Layout.searchBarCornerRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Layout.searchBarCornerRadius, style: .continuous)
                                .stroke(.white.opacity(0.14), lineWidth: 1)
                        )
                    }

                    // Suggestion (aligned under the search bar, not under back button)
                    if let suggestion = search.topSuggestion,
                       !search.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {

                        Button {
                            Task {
                                isSearchFocused = false

                                if let coord = await search.resolve(suggestion) {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        cameraPosition = .region(
                                            MKCoordinateRegion(
                                                center: coord,
                                                span: MKCoordinateSpan(latitudeDelta: 0.001, longitudeDelta: 0.001)
                                            )
                                        )
                                    }

                                    search.setRegion(
                                        MKCoordinateRegion(
                                            center: coord,
                                            span: MKCoordinateSpan(latitudeDelta: 0.25, longitudeDelta: 0.25)
                                        )
                                    )
                                }
                            }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(suggestion.title)
                                    .modifier(Theme.Typography.CaptionStyle())
                                    .foregroundStyle(.primary)

                                if !suggestion.subtitle.isEmpty {
                                    Text(suggestion.subtitle)
                                        .modifier(Theme.Typography.SmallCaptionStyle())
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: Theme.Layout.searchBarCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: Theme.Layout.searchBarCornerRadius, style: .continuous)
                                    .stroke(.white.opacity(0.14), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.leading, 46) // 👈 pushes under search (36 button + 10 spacing)
                    }

                    Spacer()
                }
                .padding(.horizontal, Theme.Layout.horizontalPadding)
                .safeAreaPadding(.top)     // ✅ stays out of the notch


                
                // Bottom controls
                GeometryReader { geo in
                    VStack(spacing: 12) {
                        Spacer()
                        
                        HStack {
                            Spacer()
                            
                            Button {
                                shouldRecenterOnUserLocation = true
                                locationManager.requestAuthorizationAndLocation()
                            } label: {
                                Image(systemName: "location.fill")
                                    .modifier(Theme.Typography.LargeHeadlineStyle())
                                    .frame(width: Theme.Metrics.iconButtonSize(for: tier), height: Theme.Metrics.iconButtonSize(for: tier))
                                    .glassEffect()
                            }
                            .padding(.trailing)
                        }
                        
                        Button {
                            let centerPoint = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                            if let coord = proxy.convert(centerPoint, from: .local) {
                                onConfirm(coord)
                            }
                            dismiss()
                        } label: {
                            Text("Confirm")
                                .modifier(Theme.Typography.CaptionStyle())
//                                .frame(maxWidth: .infinity)
//                                .padding(.vertical)
//                                .foregroundStyle(.white)
//                                .background(
//                                    RoundedRectangle(cornerRadius: Theme.Layout.buttonCornerRadius, style: .continuous)
//                                        .fill(
//                                            LinearGradient(
//                                                colors: [
//                                                    Theme.Colors.primary, // top (lighter)
//                                                    Theme.Colors.primaryDark   // bottom (darker)
//                                                ],
//                                                startPoint: .top,
//                                                endPoint: .bottom
//                                            )
//                                        )
//                                )
//                                .shadow(radius: Theme.Layout.shadowRadius)
//                                .padding(.horizontal)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        
                        Spacer().frame(height: 24)
                    }
                }
                //.ignoresSafeArea(edges: .bottom)
            }
            .navigationBarBackButtonHidden(true)
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                // If you want, request once on enter (doesn't move map unless user taps button)
                locationManager.requestAuthorizationIfNeeded()
            }
            .onChange(of: locationManager.lastLocation) { _, location in
                guard shouldRecenterOnUserLocation, let location else { return }
                shouldRecenterOnUserLocation = false

                let coord = location.coordinate
                let meters = max(100, min(500, location.horizontalAccuracy * 3))
                let region = MKCoordinateRegion(center: coord,
                                                latitudinalMeters: meters,
                                                longitudinalMeters: meters)

                withAnimation(.easeInOut(duration: 0.05)) {
                    cameraPosition = .region(region)
                }
            }
        }
    }
}

/// Helper view to let the Confirm button run a closure without fighting Button tap layers.
/// (We attach this behind the button and the button label still provides visuals.)
private struct ConfirmTapCatcher: View {
    let onConfirmTap: () -> Void
    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .allowsHitTesting(false) // we’ll trigger via explicit call site
            .onAppear { }
    }
}

/// Minimal location manager for “my location” button.
final class UserLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    @Published var lastLocation: CLLocation?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestAuthorizationIfNeeded() {
        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    func requestAuthorizationAndLocation() {
        requestAuthorizationIfNeeded()
        manager.requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // You can log if you want
    }
}

@MainActor
final class LocationSearchController: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var query: String = ""
    @Published var topSuggestion: MKLocalSearchCompletion? = nil

    private let completer = MKLocalSearchCompleter()
    private var cancellables = Set<AnyCancellable>()

    override init() {
        super.init()

        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]

        // Debounce typing by 1 second, update completer repeatedly as user types
        $query
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .removeDuplicates()
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] q in
                guard let self else { return }
                if q.isEmpty {
                    self.topSuggestion = nil
                    self.completer.queryFragment = ""
                } else {
                    self.completer.queryFragment = q
                }
            }
            .store(in: &cancellables)
    }

    func setRegion(_ region: MKCoordinateRegion) {
        completer.region = region
    }

    // MARK: - MKLocalSearchCompleterDelegate
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        topSuggestion = completer.results.first
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        topSuggestion = nil
    }

    func resolve(_ completion: MKLocalSearchCompletion) async -> CLLocationCoordinate2D? {
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)

        do {
            let response = try await search.start()
            return response.mapItems.first?.location.coordinate
        } catch {
            return nil
        }
    }
}

#Preview("AddLocationView • Default (center US)") {
    NavigationStack {
        AddLocationView(initialCoordinate: nil) { coord in
            print("✅ Confirmed coord:", coord.latitude, coord.longitude)
        }
    }
    .installThemeDeviceTier()
}
