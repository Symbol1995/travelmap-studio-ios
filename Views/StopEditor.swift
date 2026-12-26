import SwiftUI

@MainActor
struct StopEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var stop: Stop
    let onSave: (Stop) -> Void
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var query = ""

    var body: some View {
        Form {
            Section {
                TextField("Place name", text: $stop.name)
                TextField("Latitude (−90 to 90)", text: $latitude).keyboardType(.numbersAndPunctuation)
                TextField("Longitude (−180 to 180)", text: $longitude).keyboardType(.numbersAndPunctuation)
                if !latitude.isEmpty || !longitude.isEmpty {
                    if parsed == nil { Label("Enter valid coordinates.", systemImage: "exclamationmark.triangle").foregroundStyle(.orange) }
                }
                if let coordinate = parsed, let country = OfflineWorld.country(at: coordinate) {
                    Text(OfflineWorld.flag(for: country.code) + " " + country.name)
                        .foregroundStyle(.secondary).font(.footnote)
                }
                Text("Paste decimal coordinates or choose a city below. No live location is requested.")
                    .font(.footnote).foregroundStyle(.secondary)
            } header: { Text("Location") }
            Section {
                TextField("Search included cities", text: $query)
                ForEach(filtered) { city in
                    Button {
                        stop.name = city.name
                        latitude = String(city.point.latitude); longitude = String(city.point.longitude)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(city.name).foregroundStyle(.primary)
                                Text(city.country).foregroundStyle(.secondary).font(.caption)
                            }
                            Spacer()
                            Image(systemName: "mappin").foregroundStyle(.teal)
                        }
                    }
                }
            } header: { Text("Offline city shortcuts") }
            Section {
                if let date = stop.date {
                    DatePicker("Photo date", selection: Binding(
                        get: { stop.date ?? date }, set: { stop.date = $0 }
                    ), displayedComponents: [.date, .hourAndMinute])
                } else {
                    Button("Add date") { stop.date = Date() }
                }
            }
        }
        .navigationTitle("Edit stop")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    stop.name = String(stop.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(70))
                    stop.point = parsed
                    onSave(stop)
                    dismiss()
                }
                .disabled(stop.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || parsed == nil)
            }
        }
        .onAppear {
            if let p = stop.point { latitude = String(p.latitude); longitude = String(p.longitude) }
        }
    }
    private var parsed: GeoPoint? {
        // Accept common decimal separators without treating grouping characters as numbers.
        guard let a = Double(latitude.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")),
              let b = Double(longitude.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")) else { return nil }
        let p = GeoPoint(latitude: a, longitude: b)
        return p.isValid ? p : nil
    }
    private var filtered: [City] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty ? City.examples : City.examples.filter {
            $0.name.localizedCaseInsensitiveContains(q) || $0.country.localizedCaseInsensitiveContains(q)
        }
    }
}
