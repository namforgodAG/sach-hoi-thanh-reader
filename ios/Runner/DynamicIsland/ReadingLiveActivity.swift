#if canImport(ActivityKit) && canImport(WidgetKit)
import ActivityKit
import SwiftUI
import WidgetKit

/// Mẫu SwiftUI Live Activity cho Dynamic Island (iPhone 14 Pro / 15 / 16 / 17)
/// và màn hình khóa iOS 16.1+ hiển thị tên sách, chương, giọng miền Nam và thanh tiến độ đọc.
@available(iOS 16.1, *)
public struct ReadingActivityAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    public var chapterTitle: String
    public var voiceName: String
    public var isPlaying: Bool
    public var progress: Double

    public init(chapterTitle: String, voiceName: String, isPlaying: Bool, progress: Double) {
      self.chapterTitle = chapterTitle
      self.voiceName = voiceName
      self.isPlaying = isPlaying
      self.progress = progress
    }
  }

  public var bookTitle: String

  public init(bookTitle: String) {
    self.bookTitle = bookTitle
  }
}

@available(iOS 16.1, *)
public struct ReadingLiveActivityWidget: Widget {
  public init() {}

  public var body: some WidgetConfiguration {
    ActivityConfiguration(for: ReadingActivityAttributes.self) { context in
      // Giao diện trên Màn hình khóa (Lock Screen Banner)
      HStack(spacing: 12) {
        Image(systemName: context.state.isPlaying ? "headphones.circle.fill" : "book.circle.fill")
          .font(.system(size: 32))
          .foregroundStyle(Color(red: 0.55, green: 0.33, blue: 0.10))
        VStack(alignment: .leading, spacing: 3) {
          Text(context.attributes.bookTitle)
            .font(.subheadline.bold())
            .lineLimit(1)
          Text("\(context.state.chapterTitle) • \(context.state.voiceName)")
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
          ProgressView(value: context.state.progress)
            .tint(Color(red: 0.55, green: 0.33, blue: 0.10))
        }
      }
      .padding(14)
    } dynamicIsland: { context in
      // Giao diện trong Dynamic Island khi chạy song song với ứng dụng khác
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: "book.closed.fill")
            .foregroundStyle(Color(red: 0.88, green: 0.69, blue: 0.47))
            .padding(.leading, 4)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Image(systemName: context.state.isPlaying ? "waveform" : "pause.fill")
            .foregroundStyle(Color(red: 0.88, green: 0.69, blue: 0.47))
            .padding(.trailing, 4)
        }
        DynamicIslandExpandedRegion(.center) {
          VStack(alignment: .leading, spacing: 2) {
            Text(context.attributes.bookTitle)
              .font(.caption.bold())
              .lineLimit(1)
            Text(context.state.chapterTitle)
              .font(.caption2)
              .foregroundStyle(.secondary)
              .lineLimit(1)
          }
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(spacing: 4) {
            ProgressView(value: context.state.progress)
              .tint(Color(red: 0.88, green: 0.69, blue: 0.47))
            HStack {
              Text(context.state.voiceName)
                .font(.caption2)
                .foregroundStyle(.secondary)
              Spacer()
              Text("\(Int(context.state.progress * 100))%")
                .font(.caption2.bold())
            }
          }
          .padding(.horizontal, 8)
        }
      } compactLeading: {
        Image(systemName: "headphones")
          .foregroundStyle(Color(red: 0.88, green: 0.69, blue: 0.47))
      } compactTrailing: {
        Image(systemName: context.state.isPlaying ? "waveform" : "pause.fill")
          .foregroundStyle(Color(red: 0.88, green: 0.69, blue: 0.47))
      } minimal: {
        Image(systemName: "waveform")
          .foregroundStyle(Color(red: 0.88, green: 0.69, blue: 0.47))
      }
    }
  }
}
#endif
