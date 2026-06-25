import Foundation

struct Genre: Sendable, Identifiable, Hashable {
    let id: Int
    let name: String
}

enum YearFilter: Hashable, CaseIterable, Identifiable {
    case y2026, y2025, y2024, y2023
    case decade2010s, decade2000s, decade90s, decade80s

    var id: Self { self }

    var label: String {
        switch self {
        case .y2026: return "2026"
        case .y2025: return "2025"
        case .y2024: return "2024"
        case .y2023: return "2023"
        case .decade2010s: return "2010s"
        case .decade2000s: return "2000s"
        case .decade90s: return "90s"
        case .decade80s: return "80s"
        }
    }

    var movieQueryItems: [URLQueryItem] {
        switch self {
        case .y2026: return [URLQueryItem(name: "primary_release_year", value: "2026")]
        case .y2025: return [URLQueryItem(name: "primary_release_year", value: "2025")]
        case .y2024: return [URLQueryItem(name: "primary_release_year", value: "2024")]
        case .y2023: return [URLQueryItem(name: "primary_release_year", value: "2023")]
        case .decade2010s: return dateRange(field: "primary_release_date", from: "2010-01-01", to: "2019-12-31")
        case .decade2000s: return dateRange(field: "primary_release_date", from: "2000-01-01", to: "2009-12-31")
        case .decade90s: return dateRange(field: "primary_release_date", from: "1990-01-01", to: "1999-12-31")
        case .decade80s: return dateRange(field: "primary_release_date", from: "1980-01-01", to: "1989-12-31")
        }
    }

    var seriesQueryItems: [URLQueryItem] {
        switch self {
        case .y2026: return [URLQueryItem(name: "first_air_date_year", value: "2026")]
        case .y2025: return [URLQueryItem(name: "first_air_date_year", value: "2025")]
        case .y2024: return [URLQueryItem(name: "first_air_date_year", value: "2024")]
        case .y2023: return [URLQueryItem(name: "first_air_date_year", value: "2023")]
        case .decade2010s: return dateRange(field: "first_air_date", from: "2010-01-01", to: "2019-12-31")
        case .decade2000s: return dateRange(field: "first_air_date", from: "2000-01-01", to: "2009-12-31")
        case .decade90s: return dateRange(field: "first_air_date", from: "1990-01-01", to: "1999-12-31")
        case .decade80s: return dateRange(field: "first_air_date", from: "1980-01-01", to: "1989-12-31")
        }
    }

    private func dateRange(field: String, from: String, to: String) -> [URLQueryItem] {
        [
            URLQueryItem(name: "\(field).gte", value: from),
            URLQueryItem(name: "\(field).lte", value: to),
        ]
    }
}
