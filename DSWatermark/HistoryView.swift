import SwiftUI
import UIKit

struct HistorySheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var toast: ToastCenter

    @State private var items: [HistoryItem] = HistoryStore.load()

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                if items.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(AppFont.s(size: 34, weight: .light))
                            .foregroundStyle(Color.primary.opacity(0.25))
                        Text(L("还没有解析记录"))
                            .font(AppFont.s(size: 14, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.45))
                        Text(L("回主页解析一条视频就会出现在这里"))
                            .font(AppFont.s(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.3))
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 8) {
                            ForEach(items) { item in
                                row(item)
                            }
                        }
                        .padding(18)
                        .padding(.bottom, 20)
                    }
                }
            }
            .appNavigationTitle(L("解析记录"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !items.isEmpty {
                        Button(L("清空")) {
                            HistoryStore.clear()
                            items = []
                            toast.show(L("解析记录已清空"))
                        }
                        .font(AppFont.s(size: 15, weight: .medium))
                        .foregroundStyle(Color.red)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("完成")) { dismiss() }
                        .font(AppFont.s(size: 15, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
        .toastHost()
    }

    private func row(_ item: HistoryItem) -> some View {
        HStack(spacing: 12) {
            CoverImage(urlString: item.cover, aspect: 1)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(AppFont.s(size: 13.5, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.9))
                    .lineLimit(2)
                HStack(spacing: 6) {
                    Text(item.date.formatted(date: .numeric, time: .shortened))
                        .font(AppFont.s(size: 10.5))
                        .foregroundStyle(Color.primary.opacity(0.35))
                    Text(shortLink(item.link))
                        .font(AppFont.s(size: 10.5, design: .monospaced))
                        .foregroundStyle(DSTheme.systemBlue.opacity(0.9))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            Button {
                UIPasteboard.general.string = item.link
                toast.show(L("链接已复制"))
            } label: {
                Image(systemName: "doc.on.doc.fill")
                    .font(AppFont.s(size: 14, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(width: 34, height: 34)
                    .background(DSTheme.systemBlue.opacity(0.14), in: Circle())
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    items = HistoryStore.remove(at: item.link)
                }
                toast.show(L("已删除这条记录"))
            } label: {
                Image(systemName: "trash.fill")
                    .font(AppFont.s(size: 13, weight: .semibold))
                    .foregroundStyle(Color.red)
                    .frame(width: 34, height: 34)
                    .background(Color.red.opacity(0.14), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
        }
    }

    private func shortLink(_ link: String) -> String {
        link.replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
    }
}
