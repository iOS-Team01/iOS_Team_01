//
//  VideoSheetPlayer.swift
//  Natyarambha
//
//  The demonstration video in a bottom sheet (the prototype's `.vid`): a
//  16:9 poster with a play button that swaps in the YouTube player, playing
//  inline, followed by a caption with an "Open in YouTube" link.
//

import SwiftUI
import WebKit
import AVKit

/// Video used by every demonstration until per-item videos exist.
nonisolated enum DemoVideo {
    static let youTubeID = "hrXxqPRtPYk"
    static let watchURL = URL(string: "https://youtu.be/hrXxqPRtPYk")!
}

struct VideoSheetPlayer: View {
    @Environment(\.palette) private var palette
    /// A bundled clip. When set it plays in place of YouTube.
    var localVideo: URL?
    var videoID: String = DemoVideo.youTubeID
    /// Caption before the link, e.g. "A full demonstration with counts and rhythm."
    let caption: String
    var accessibilityTitle = "Video"

    @State private var isPlaying = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                LinearGradient(colors: [.black, palette.c2], startPoint: .topLeading, endPoint: .bottomTrailing)

                if isPlaying {
                    if let localVideo {
                        LocalVideoView(url: localVideo, title: accessibilityTitle)
                            .transition(.opacity)
                    } else {
                        YouTubeEmbedView(videoID: videoID, title: accessibilityTitle)
                            .transition(.opacity)
                    }
                } else {
                    VideoPoster(localVideo: localVideo, videoID: videoID)

                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { isPlaying = true }
                    } label: {
                        Circle()
                            .fill(Color.black.opacity(0.4))
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))
                            .frame(width: 60, height: 60)
                            .overlay(AppIcon(kind: .playTriangle, size: 28, color: .white))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel("Play video")
                }
            }
            .aspectRatio(16 / 9, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Group {
                if localVideo == nil {
                    Text("\(caption) [Open in YouTube](\(DemoVideo.watchURL.absoluteString))")
                } else {
                    Text(caption)
                }
            }
                .font(.system(size: 17))
                .foregroundStyle(palette.tx2)
                .tint(palette.acc)
                .cssLineHeight(1.35, fontSize: 17)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Still frame shown before playback: a frame from the bundled clip, or the
/// YouTube thumbnail. Dimmed slightly so the play button stands out.
struct VideoPoster: View {
    var localVideo: URL?
    var videoID: String

    @State private var frame: UIImage?

    var body: some View {
        ZStack {
            if let localVideo {
                if let frame {
                    Image(uiImage: frame).resizable().scaledToFill()
                }
                Color.clear.task(id: localVideo) { frame = await Self.poster(for: localVideo) }
            } else {
                AsyncImage(url: URL(string: "https://img.youtube.com/vi/\(videoID)/hqdefault.jpg")) { phase in
                    if let image = phase.image { image.resizable().scaledToFill() }
                }
            }
            Color.black.opacity(0.25)
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// A frame one second in (past any fade from black).
    private static func poster(for url: URL) async -> UIImage? {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 1280, height: 720)
        guard let image = try? await generator.image(at: CMTime(seconds: 1, preferredTimescale: 600)).image else { return nil }
        return UIImage(cgImage: image)
    }
}

/// A bundled clip with the system playback controls, starting at once.
struct LocalVideoView: View {
    let url: URL
    var title = "Video"

    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .accessibilityLabel(title)
            .onAppear {
                // Play with sound even when the ring/silent switch is on silent.
                AudioSessionActivator.activate(.playback, mode: .moviePlayback)
                let p = AVPlayer(url: url)
                player = p
                p.play()
            }
            .onDisappear {
                player?.pause()
                player = nil
            }
    }
}

/// YouTube's iframe player in a web view, autoplaying inline.
struct YouTubeEmbedView: UIViewRepresentable {
    let videoID: String
    var title = "Video"

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.accessibilityLabel = title
        load(in: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: ()) {
        // Stop playback when the sheet closes.
        webView.loadHTMLString("", baseURL: nil)
    }

    private func load(in webView: WKWebView) {
        // YouTube needs a real origin/referrer for embeds, so the page is served
        // with an https base URL and passes the same origin to the player.
        let origin = "https://www.natyam.app"
        let src = "https://www.youtube.com/embed/\(videoID)?autoplay=1&rel=0&playsinline=1&origin=\(origin)"
        let html = """
        <!doctype html><html><head>
        <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
        <style>html,body{margin:0;height:100%;background:#000;overflow:hidden}
        iframe{position:absolute;inset:0;width:100%;height:100%;border:0}</style>
        </head><body>
        <iframe src="\(src)" title="\(title)" referrerpolicy="strict-origin-when-cross-origin"
          allow="autoplay; encrypted-media; picture-in-picture" allowfullscreen></iframe>
        </body></html>
        """
        webView.loadHTMLString(html, baseURL: URL(string: origin))
    }
}

#Preview {
    VideoSheetPlayer(caption: "A full demonstration with counts and rhythm.")
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(hex: 0x262223))
        .preferredColorScheme(.dark)
}
