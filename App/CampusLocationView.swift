import MapKit
import SwiftUI

/// The building of a typed room, marked on the map. Rooms without a rule stay unregistered; nothing is guessed.
struct CampusLocationView: View {
    let room: String

    var body: some View {
        let building = Campus.bundled.building(forRoom: room)
        VStack(alignment: .leading, spacing: MyTactTheme.Space.medium) {
            HStack(spacing: MyTactTheme.Space.medium) {
                VStack(alignment: .leading, spacing: MyTactTheme.Space.xs) {
                    Text("教室 \(room)")
                        .font(.subheadline)
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    Text(building?.name ?? "位置情報が未登録です")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(MyTactTheme.ColorToken.text)
                    if let grid = building?.grid {
                        Text("キャンパスマップ \(grid)")
                            .font(.subheadline)
                            .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                if let building { DirectionsButton(building: building) }
            }

            if let building, let coordinate = building.coordinate {
                // Pinch or double-tap to zoom; drag to pan.
                Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, latitudinalMeters: 450,
                                                                longitudinalMeters: 450))) {
                    Marker(building.name, systemImage: "building.2", coordinate: coordinate)
                        .tint(MyTactTheme.ColorToken.action)
                }
                .clipShape(RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
                .accessibilityLabel("\(building.name)の位置を示す地図")
            } else {
                Text(building == nil ? "この教室の建物は登録されていません。" : "この建物の地図上の位置は登録されていません。")
                    .font(.subheadline)
                    .foregroundStyle(MyTactTheme.ColorToken.secondary)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MyTactTheme.Space.page)
        .padding(.vertical, MyTactTheme.Space.medium)
        .background(MyTactTheme.ColorToken.canvas)
        .navigationTitle("教室の場所")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Opens Apple Maps with walking directions from the current location; hidden when the building has no position.
struct DirectionsButton: View {
    let building: Campus.Building

    var body: some View {
        if let coordinate = building.coordinate {
            Button {
                let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
                item.name = building.name
                item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
            } label: {
                Label("経路を表示", systemImage: "figure.walk")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(MyTactTheme.ColorToken.onAction)
                    .padding(.horizontal, MyTactTheme.Space.medium)
                    .frame(minHeight: 44)
                    .background(MyTactTheme.ColorToken.action,
                                in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.control))
                    .fixedSize()
            }
            .buttonStyle(.plain)
            .accessibilityHint("Appleマップで現在地からの徒歩経路を開きます")
        }
    }
}

extension Campus.Building {
    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
