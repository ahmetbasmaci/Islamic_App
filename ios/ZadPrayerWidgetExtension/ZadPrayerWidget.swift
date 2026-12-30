import SwiftUI
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

// Ready-to-attach WidgetKit + Lock Screen + Dynamic Island Live Activity template
// for Zad Al-Mumin (com.ahmet.zadalmumin).
// Reads JSON written by Flutter's `IosWidgetBridge` into App Group
// `group.com.ahmet.zadalmumin` under key `zad_prayer_snapshot_json`.

struct ZadPrayerSnapshot: Codable {
  let fajr: String
  let sunrise: String
  let duhr: String
  let asr: String
  let maghrib: String
  let isha: String
  let hijri: String
  let locale: String
  let nextPrayer: String?
  let cityLabel: String?
  let khatmahPercent: Int?
  let khatmahNextPage: Int?

  static let placeholder = ZadPrayerSnapshot(
    fajr: "05:00",
    sunrise: "06:25",
    duhr: "12:15",
    asr: "15:35",
    maghrib: "18:05",
    isha: "19:30",
    hijri: "1 رجب 1448 هـ",
    locale: "ar",
    nextPrayer: "الفجر",
    cityLabel: nil,
    khatmahPercent: nil,
    khatmahNextPage: nil
  )
}

struct ZadPrayerEntry: TimelineEntry {
  let date: Date
  let snapshot: ZadPrayerSnapshot
}

struct ZadPrayerProvider: TimelineProvider {
  private let appGroup = "group.com.ahmet.zadalmumin"
  private let key = "zad_prayer_snapshot_json"

  func placeholder(in context: Context) -> ZadPrayerEntry {
    ZadPrayerEntry(date: Date(), snapshot: .placeholder)
  }

  func getSnapshot(in context: Context, completion: @escaping (ZadPrayerEntry) -> Void) {
    completion(ZadPrayerEntry(date: Date(), snapshot: loadSnapshot()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ZadPrayerEntry>) -> Void) {
    let entry = ZadPrayerEntry(date: Date(), snapshot: loadSnapshot())
    let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
    completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
  }

  private func loadSnapshot() -> ZadPrayerSnapshot {
    let defaults = UserDefaults(suiteName: appGroup) ?? UserDefaults.standard
    guard let json = defaults.string(forKey: key),
          let data = json.data(using: .utf8),
          let decoded = try? JSONDecoder().decode(ZadPrayerSnapshot.self, from: data) else {
      return .placeholder
    }
    return decoded
  }
}

struct ZadPrayerWidgetView: View {
  @Environment(\.widgetFamily) var family
  let entry: ZadPrayerEntry

  private var emerald: Color { Color(red: 0.08, green: 0.33, blue: 0.24) }
  private var gold: Color { Color(red: 0.85, green: 0.72, blue: 0.42) }

  private var labels: [String] {
    switch entry.snapshot.locale {
    case "en": return ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
    case "tr": return ["İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"]
    default: return ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
    }
  }

  private var times: [String] {
    let s = entry.snapshot
    return [s.fajr, s.sunrise, s.duhr, s.asr, s.maghrib, s.isha]
  }

  var body: some View {
    switch family {
    case .accessoryRectangular:
      VStack(alignment: .leading, spacing: 2) {
        Text(entry.snapshot.hijri).font(.caption2).bold()
        Text("\(labels[0]) \(times[0]) • \(labels[4]) \(times[4])").font(.caption2)
        if let pct = entry.snapshot.khatmahPercent {
          Text("Khatmah \(pct)%").font(.caption2).foregroundStyle(.secondary)
        }
      }
    default:
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Text(entry.snapshot.locale == "ar" ? "زاد المؤمن" : "Zad Al-Mumin")
            .font(.caption.bold())
            .foregroundColor(gold)
          Spacer()
          Text(entry.snapshot.hijri)
            .font(.caption2)
            .foregroundColor(.white.opacity(0.88))
        }
        if family == .systemMedium {
          HStack(spacing: 6) {
            ForEach(0..<6, id: \.self) { idx in
              VStack(spacing: 2) {
                Text(labels[idx]).font(.system(size: 9)).foregroundColor(.white.opacity(0.75))
                Text(times[idx]).font(.system(size: 11, weight: .bold)).foregroundColor(.white)
              }
              .frame(maxWidth: .infinity)
              .padding(.vertical, 5)
              .background(Color.white.opacity(0.12))
              .cornerRadius(8)
            }
          }
        } else {
          Text(entry.snapshot.nextPrayer ?? labels[0])
            .font(.title3.bold())
            .foregroundColor(.white)
          Text("\(labels[0]) \(times[0])")
            .font(.caption)
            .foregroundColor(.white.opacity(0.85))
        }
      }
      .padding(12)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(LinearGradient(colors: [emerald, emerald.opacity(0.82)], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
  }
}

@main
struct ZadPrayerWidgetBundle: WidgetBundle {
  var body: some Widget {
    ZadPrayerWidget()
    #if canImport(ActivityKit)
    if #available(iOS 16.2, *) {
      ZadPrayerLiveActivity()
    }
    #endif
  }
}

#if canImport(ActivityKit)
@available(iOS 16.2, *)
struct ZadPrayerActivityAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    var nextPrayerName: String
    var nextPrayerTime: String
    var hijriDate: String
    var khatmahPercent: Int?
  }

  var localeCode: String
}

@available(iOS 16.2, *)
struct ZadPrayerLiveActivity: Widget {
  private var emerald: Color { Color(red: 0.08, green: 0.33, blue: 0.24) }
  private var gold: Color { Color(red: 0.85, green: 0.72, blue: 0.42) }

  var body: some WidgetConfiguration {
    ActivityConfiguration(for: ZadPrayerActivityAttributes.self) { context in
      // Lock Screen / Banner presentation
      HStack(spacing: 12) {
        VStack(alignment: .leading, spacing: 4) {
          Text(context.attributes.localeCode == "ar" ? "زاد المؤمن" : "Zad Al-Mumin")
            .font(.caption.bold())
            .foregroundColor(gold)
          Text(context.state.nextPrayerName)
            .font(.headline.bold())
            .foregroundColor(.white)
          Text(context.state.hijriDate)
            .font(.caption2)
            .foregroundColor(.white.opacity(0.82))
        }
        Spacer()
        VStack(alignment: .trailing, spacing: 4) {
          Text(context.state.nextPrayerTime)
            .font(.title2.monospacedDigit().bold())
            .foregroundColor(.white)
          if let pct = context.state.khatmahPercent {
            Text("\(pct)%")
              .font(.caption2.bold())
              .foregroundColor(gold)
          }
        }
      }
      .padding(14)
      .activityBackgroundTint(emerald)
      .activitySystemActionForegroundColor(gold)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text(context.state.nextPrayerName)
            .font(.headline.bold())
            .foregroundColor(gold)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(context.state.nextPrayerTime)
            .font(.headline.monospacedDigit().bold())
            .foregroundColor(.white)
        }
        DynamicIslandExpandedRegion(.bottom) {
          HStack {
            Text(context.state.hijriDate)
              .font(.caption2)
              .foregroundColor(.white.opacity(0.85))
            Spacer()
            if let pct = context.state.khatmahPercent {
              Text("Khatmah \(pct)%")
                .font(.caption2.bold())
                .foregroundColor(gold)
            }
          }
        }
      } compactLeading: {
        Text(context.state.nextPrayerName)
          .font(.caption2.bold())
          .foregroundColor(gold)
      } compactTrailing: {
        Text(context.state.nextPrayerTime)
          .font(.caption2.monospacedDigit().bold())
          .foregroundColor(.white)
      } minimal: {
        Image(systemName: "moon.stars.fill")
          .foregroundColor(gold)
      }
    }
  }
}
#endif

struct ZadPrayerWidget: Widget {
  let kind: String = "ZadPrayerWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ZadPrayerProvider()) { entry in
      ZadPrayerWidgetView(entry: entry)
    }
    .configurationDisplayName("Zad Al-Mumin")
    .description("Prayer times, Hijri date & Khatmah progress.")
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
  }
}
