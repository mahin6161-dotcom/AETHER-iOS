// Home Feature View (port from Android)
// Halftone statue, recommendations, glass tab bar integration

import SwiftUI

// MARK: - HomeView (port from Android HomeFeature)
// Main home screen with halftone statue and recommendations

@MainActor
public struct HomeView: View {
    // ViewModel for home screen state
    @StateObject private var viewModel: HomeViewModel

    // Selection for tab bar
    @Binding var selection: Int

    // MARK: - Initialization

    public init(selection: Binding<Int>) {
        self._selection = selection
        self._viewModel = StateObject(wrappedValue: HomeViewModel())
    }

    // MARK: - Body

    public var body: some View {
        ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {

                    // Halftone Statue (top of home screen)
                    HalftoneStatue()
                        .frame(height: 200)
                        .padding(.top, 20)

                    PlayerView()
                        .padding(.horizontal)

                    OnlineSearchView()

                    // Recommendations section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Recommendations")
                            .aetherName()

                        // Placeholder recommendation cards
                        ForEach(0..<3, id: \.self) { _ in
                            RecommendationCard()
                                .transition(.move(edge: .leading).combined(with: .opacity))
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 32)
            }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AetherTabBar(selection: $selection, tabs: AetherTabBar.default)
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .background(Color.aetherBlack.opacity(0.96))
        }
        .background(Color.aetherBlack.ignoresSafeArea())
        .onAppear {
            // Initialize on appear
            viewModel.onAppear()
        }
    }
}

// MARK: - Recommendation Card (subview)
// A single recommendation card with album art, title, and play button

struct RecommendationCard: View {
    // Mock recommendation data
    let title = "Album Title"
    let artist = "Artist Name"
    let albumArt = "placeholder_album"

    var body: some View {
        HStack(spacing: 16) {
            // Album art
            ZStack(alignment: .bottomTrailing) {
                Image(albumArt)
                    .resizable()
                    .frame(width: 80, height: 80)
                    .cornerRadius(8)

                // Play button
                Button(action: { /* Play this recommendation */ }) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.aetherBlack)
                        .frame(width: 28, height: 28)
                        .background(.white)
                        .clipShape(Circle())
                }
            }

            // Text info
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.custom("Montserrat", size: 14))
                    .foregroundColor(.aetherWhite)
                Text(artist)
                    .font(.custom("Montserrat", size: 11))
                    .foregroundColor(.aetherSilver)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: 80)
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - HomeViewModel (port from Android)
// ViewModel for home screen state management

@MainActor
class HomeViewModel: ObservableObject {
    // Published state
    @Published var isLoading: Bool = false
    @Published var recommendations: [Recommendation] = []

    // Init
    init() {
        // Load recommendations in background
        Task { await loadRecommendations() }
    }

    func onAppear() {
        // State is loaded by the initializer; retained for the view lifecycle hook.
    }

    // Load recommendations
    private func loadRecommendations() async {
        // In full implementation, would fetch from music sources
        // For now, use mock data
        isLoading = false
        recommendations = [
            Recommendation(id: "1", title: "Album 1", artist: "Artist 1", artwork: "art1"),
            Recommendation(id: "2", title: "Album 2", artist: "Artist 2", artwork: "art2"),
            Recommendation(id: "3", title: "Album 3", artist: "Artist 3", artwork: "art3")
        ]
    }
}

// MARK: - Recommendation Model

struct Recommendation: Identifiable {
    let id: String
    let title: String
    let artist: String
    let artwork: String
}

// MARK: - Home Nav View for TabView

struct HomeNavView: View {
    @Binding var selection: Int

    var body: some View {
        HomeView(selection: $selection)
            .tag(0)  // Tag for TabView selection
    }
}
