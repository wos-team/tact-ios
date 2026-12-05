import MapKit
import SwiftUI

/// 東山キャンパスの地図: search finds a building or facility by name, other name or room code and marks it.
struct CampusMapView: View {
    /// Width-bound on a phone: about 900 m across covers the main campus from 南部食堂 to ダイニングフォレスト.
    private static let campus = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 35.1548, longitude: 136.9662),
                                                   latitudinalMeters: 900, longitudinalMeters: 900)

    @State private var camera = MapCameraPosition.region(Self.campus)
    @State private var query = ""
    @State private var searching = false
    @State private var selectedID: String?
    @State private var found: Campus.Building?

    /// Tapping the map deselects the marker and hides its card; tapping the marker shows it again.
    private var selected: Campus.Building? { found?.id == selectedID ? found : nil }

    var body: some View {
        Map(position: $camera, selection: $selectedID) {
            if let found, let coordinate = found.coordinate {
                Marker(found.name, systemImage: "building.2", coordinate: coordinate)
                    .tint(MyTactTheme.ColorToken.action)
                    .tag(found.id)
            }
        }
        .overlay {
            if !query.isEmpty { results }
        }
        .safeAreaInset(edge: .bottom) {
            if let selected, query.isEmpty { placeCard(selected) }
        }
        .searchable(text: $query, isPresented: $searching, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "建物名・教室名で検索")
        .navigationTitle("キャンパスマップ")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var results: some View {
        let places = Campus.bundled.places(matching: query)
        return List(places) { place in
            Button { select(place) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(place.name)
                        .font(.subheadline)
                        .foregroundStyle(MyTactTheme.ColorToken.text)
                    if let grid = place.grid {
                        Text("キャンパスマップ \(grid)")
                            .font(.caption)
                            .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    }
                }
                .frame(minHeight: 44, alignment: .leading)
            }
            .myTactRows()
        }
        .myTactScreen()
        .overlay {
            if places.isEmpty {
                Text("「\(query)」に一致する建物はありません")
                    .font(.subheadline)
                    .foregroundStyle(MyTactTheme.ColorToken.secondary)
            }
        }
    }

    private func placeCard(_ place: Campus.Building) -> some View {
        HStack(spacing: MyTactTheme.Space.medium) {
            VStack(alignment: .leading, spacing: MyTactTheme.Space.xs) {
                Text(place.name)
                    .font(.headline)
                    .foregroundStyle(MyTactTheme.ColorToken.text)
                if let grid = place.grid {
                    Text("キャンパスマップ \(grid)")
                        .font(.subheadline)
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            DirectionsButton(building: place)
        }
        .padding(MyTactTheme.Space.card)
        .background(MyTactTheme.ColorToken.surface, in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
        .padding(.horizontal, MyTactTheme.Space.page)
        .padding(.bottom, MyTactTheme.Space.small)
    }

    private func select(_ place: Campus.Building) {
        guard let coordinate = place.coordinate else { return }
        found = place
        selectedID = place.id
        camera = .region(MKCoordinateRegion(center: coordinate, latitudinalMeters: 350, longitudinalMeters: 350))
        query = ""
        searching = false
    }
}
