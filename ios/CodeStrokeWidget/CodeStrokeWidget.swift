import SwiftUI
import WidgetKit

private let codeStrokeDeepLinkURL = URL(string: "stwoke://new-code-stroke")!

struct CodeStrokeEntry: TimelineEntry {
  let date: Date
}

struct CodeStrokeProvider: TimelineProvider {
  func placeholder(in context: Context) -> CodeStrokeEntry {
    CodeStrokeEntry(date: Date())
  }

  func getSnapshot(
    in context: Context,
    completion: @escaping (CodeStrokeEntry) -> Void
  ) {
    completion(CodeStrokeEntry(date: Date()))
  }

  func getTimeline(
    in context: Context,
    completion: @escaping (Timeline<CodeStrokeEntry>) -> Void
  ) {
    let entry = CodeStrokeEntry(date: Date())
    completion(Timeline(entries: [entry], policy: .never))
  }
}

struct CodeStrokeWidgetEntryView: View {
  @Environment(\.widgetFamily) private var family
  let entry: CodeStrokeEntry

  var body: some View {
    Group {
      switch family {
      case .accessoryCircular:
        accessoryCircularView
      case .accessoryRectangular:
        accessoryRectangularView
      default:
        homeSmallView
      }
    }
    .widgetURL(codeStrokeDeepLinkURL)
  }

  private var homeSmallView: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 6) {
        ZStack {
          Circle()
            .fill(Color.white.opacity(0.22))
            .frame(width: 34, height: 34)
          Image(systemName: "brain.head.profile")
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white)
        }
        Spacer()
        Image(systemName: "bolt.fill")
          .font(.system(size: 14, weight: .black))
          .foregroundColor(Color(red: 1.0, green: 0.92, blue: 0.72))
      }

      Spacer(minLength: 2)

      Text("CODE\nSTROKE")
        .font(.system(size: 20, weight: .black, design: .rounded))
        .foregroundColor(.white)
        .lineSpacing(0)
        .minimumScaleFactor(0.8)

      Text("1-TAP · STAMP PAGED")
        .font(.system(size: 9.5, weight: .heavy, design: .rounded))
        .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.90))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .codeStrokeHomeBackground()
  }

  private var accessoryCircularView: some View {
    ZStack {
      AccessoryWidgetBackground()
      VStack(spacing: 2) {
        Image(systemName: "brain.head.profile")
          .font(.system(size: 20, weight: .bold))
        Text("STROKE")
          .font(.system(size: 8.5, weight: .black, design: .rounded))
          .lineLimit(1)
          .minimumScaleFactor(0.7)
      }
      .padding(4)
    }
    .codeStrokeAccessoryBackground()
  }

  private var accessoryRectangularView: some View {
    HStack(spacing: 8) {
      Image(systemName: "brain.head.profile")
        .font(.system(size: 22, weight: .bold))
      VStack(alignment: .leading, spacing: 1) {
        Text("CODE STROKE")
          .font(.system(size: 13.5, weight: .black, design: .rounded))
          .lineLimit(1)
          .minimumScaleFactor(0.8)
        Text("1-Tap · Stamp Paged")
          .font(.system(size: 10.5, weight: .semibold))
          .opacity(0.85)
          .lineLimit(1)
          .minimumScaleFactor(0.8)
      }
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .codeStrokeAccessoryBackground()
  }
}

private extension View {
  @ViewBuilder
  func codeStrokeHomeBackground() -> some View {
    let gradient = LinearGradient(
      colors: [
        Color(red: 0.60, green: 0.11, blue: 0.11),
        Color(red: 0.78, green: 0.13, blue: 0.13),
        Color(red: 0.88, green: 0.16, blue: 0.16),
      ],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
    if #available(iOS 17.0, *) {
      self.containerBackground(for: .widget) {
        gradient
      }
    } else {
      self
        .padding(14)
        .background(gradient)
    }
  }

  @ViewBuilder
  func codeStrokeAccessoryBackground() -> some View {
    if #available(iOS 17.0, *) {
      self.containerBackground(.clear, for: .widget)
    } else {
      self
    }
  }
}

@main
struct CodeStrokeWidget: Widget {
  let kind: String = "CodeStrokeWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: CodeStrokeProvider()) { entry in
      CodeStrokeWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("CODE STROKE")
    .description("1-tap launch that stamps exact Paged time and opens a new stroke case on the Clock tab.")
    .supportedFamilies([
      .systemSmall,
      .accessoryCircular,
      .accessoryRectangular,
    ])
  }
}
