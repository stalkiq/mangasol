import SwiftUI
import PencilKit
import UIKit
import PhotosUI

// MARK: - Design System

enum DS {
    enum Colors {
        static var ink: Color { UserDefaults.standard.bool(forKey: "useDarkTheme") ? .white : .black }
        static var paper: Color { UserDefaults.standard.bool(forKey: "useDarkTheme") ? .black : .white }
    }

    struct PrimaryButtonStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.headline)
                .foregroundStyle(Colors.paper)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(Colors.ink)
                .overlay(
                    Group {
                        if configuration.isPressed {
                            Rectangle().fill(Colors.paper.opacity(0.12))
                        }
                    }
                )
                .opacity(configuration.isPressed ? 0.95 : 1.0)
        }
    }

    struct OutlineButtonStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.headline)
                .foregroundStyle(Colors.ink)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(Colors.paper)
                .overlay(
                    Group {
                        if configuration.isPressed {
                            Rectangle().fill(Colors.ink.opacity(0.12))
                        }
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 0)
                        .stroke(Colors.ink, lineWidth: 1)
                )
                .opacity(1.0)
        }
    }

    // Icon-only square buttons for toolbars
    struct IconButtonStyle: ButtonStyle {
        var side: CGFloat = 52
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .foregroundStyle(Colors.ink)
                .frame(width: side, height: side)
                .background(Colors.paper)
                .overlay(
                    Group {
                        if configuration.isPressed {
                            Rectangle().fill(Colors.ink.opacity(0.12))
                        }
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 0)
                        .stroke(Colors.ink, lineWidth: 1)
                )
        }
    }

    struct FilledIconButtonStyle: ButtonStyle {
        var side: CGFloat = 52
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .foregroundStyle(Colors.paper)
                .frame(width: side, height: side)
                .background(Colors.ink)
                .overlay(
                    Group {
                        if configuration.isPressed {
                            Rectangle().fill(Colors.paper.opacity(0.12))
                        }
                    }
                )
        }
    }
}

// MARK: - Models (minimal)

struct User: Identifiable, Equatable {
    let id: String
    var handle: String
    var displayName: String? = nil
    var avatarUrl: String? = nil
    var bio: String
    var linkUrl: String? = nil
    var isVerified: Bool = false
    var followersCount: Int = 0
    var followingCount: Int = 0
    var postsCount: Int = 0
}

struct Episode: Identifiable, Equatable, Hashable {
    let id: String
    var title: String
    var authorHandle: String
    var panelCount: Int
    var likeCount: Int
}

struct Project: Identifiable, Equatable, Hashable {
    let id: String
    var title: String
    var summary: String
    var updatedAt: Date

    static var mocks: [Project] {
        [
            Project(id: "p1", title: "Rooftop Duel", summary: "Episode 3 draft", updatedAt: .now),
            Project(id: "p2", title: "Cherry Rain", summary: "Storyboard", updatedAt: .now.addingTimeInterval(-86400)),
            Project(id: "p3", title: "Quiet Library", summary: "Thumbnails", updatedAt: .now.addingTimeInterval(-172800))
        ]
    }
}

struct UserPost: Identifiable, Equatable, Hashable {
    let id: String
    let title: String
    let imageURLs: [URL]
    var likesCount: Int = 0
    var commentsCount: Int = 0
}
 
// MARK: - Notifications & Messaging Models

struct ActivityEvent: Identifiable, Codable, Equatable {
    enum Kind: String, Codable { case like, comment, save, follow, unfollow, mention, system }
    let id: String
    let kind: Kind
    let actorId: String
    let targetEpisodeId: String?
    let targetUserId: String?
    let commentText: String?
    let createdAt: Date
    var isRead: Bool
}

struct Relationship: Identifiable, Codable, Equatable {
    let id: String // {userId}_{peerId}
    let userId: String
    let peerId: String
    let type: String // "following" | "follower"
    let createdAt: Date
    var active: Bool
}

struct DMThread: Identifiable, Codable, Equatable {
    let id: String
    let memberIds: [String]
    var lastMessagePreview: String?
    var lastMessageAt: Date?
    var unreadCount: Int
}

struct DMMessage: Identifiable, Codable, Equatable {
    let id: String
    let threadId: String
    let senderId: String
    let text: String
    let createdAt: Date
    var editedAt: Date?
    var deleted: Bool
}

// MARK: - Services (lightweight mocks)

protocol AuthServiceProtocol {
    var currentUser: User? { get }
    func signInAnonymously() async throws -> User
    func signOut() throws
}

final class MockAuthService: AuthServiceProtocol, ObservableObject {
    @Published private(set) var user: User? = nil
    var currentUser: User? { user }

    func setHandle(_ handle: String) {
        guard var u = user else { return }
        u.handle = handle
        user = u
    }

    func signInAnonymously() async throws -> User {
        let newUser = User(
            id: UUID().uuidString,
            handle: "inkling",
            displayName: "Inkling",
            avatarUrl: nil,
            bio: "Aspiring mangaka",
            linkUrl: "https://mangasol.app",
            isVerified: false,
            followersCount: 128,
            followingCount: 76,
            postsCount: 3
        )
        await MainActor.run { self.user = newUser }
        return newUser
    }

    func signOut() throws {
        user = nil
    }
}

protocol FeedServiceProtocol {
    func fetchHomeFeed() async throws -> [Episode]
}

struct MockFeedService: FeedServiceProtocol {
    func fetchHomeFeed() async throws -> [Episode] {
        return [
            Episode(id: "e1", title: "Rooftop Duel", authorHandle: "@sumiko", panelCount: 8, likeCount: 128),
            Episode(id: "e2", title: "Cherry Rain", authorHandle: "@hikari", panelCount: 6, likeCount: 96),
            Episode(id: "e3", title: "Quiet Library", authorHandle: "@yuto", panelCount: 10, likeCount: 203)
        ]
    }
}

// MARK: - Notifications & Messaging Services (protocols + mocks)

protocol ActivityService {
    func streamActivity(for userId: String) -> AsyncStream<[ActivityEvent]>
    func markRead(_ ids: [String]) async throws
}

protocol PeopleService {
    func followers(of userId: String, cursor: String?) async throws -> ([User], String?)
    func following(of userId: String, cursor: String?) async throws -> ([User], String?)
    func recentUnfollows(of userId: String, cursor: String?) async throws -> ([User], String?)
    func follow(_ userId: String, me: String) async throws
    func unfollow(_ userId: String, me: String) async throws
    func searchUsers(query: String, limit: Int) async throws -> [User]
}

protocol MessagingService {
    func inbox(for userId: String) async throws -> [DMThread]
    func messages(threadId: String, cursor: String?) async throws -> ([DMMessage], String?)
    func send(threadId: String, from userId: String, text: String) async throws
    func startThread(with peerId: String, me: String, firstMessage: String?) async throws -> DMThread
    func markThreadRead(_ threadId: String, me: String) async throws
}

final class MockActivityService: ActivityService {
    private var store: [String: [ActivityEvent]] = [:] // userId -> events
    func seed(userId: String) {
        let now = Date()
        var events: [ActivityEvent] = []
        let kinds: [ActivityEvent.Kind] = [.like, .comment, .save, .follow, .mention]
        for i in 0..<10 {
            let actor = String(format: "u_user%02d", i+1)
            let kind = kinds[i % kinds.count]
            let e = ActivityEvent(
                id: UUID().uuidString,
                kind: kind,
                actorId: actor,
                targetEpisodeId: (kind == .like || kind == .comment || kind == .save) ? "post\(Int.random(in: 1...5))" : nil,
                targetUserId: (kind == .follow) ? userId : nil,
                commentText: kind == .comment ? ["Great!","Nice linework","So clean!","Love this"].randomElement() : nil,
                createdAt: now.addingTimeInterval(-Double(i) * 120),
                isRead: false
            )
            events.append(e)
        }
        store[userId] = events
    }
    func streamActivity(for userId: String) -> AsyncStream<[ActivityEvent]> {
        if store[userId] == nil { seed(userId: userId) }
        return AsyncStream { continuation in
            continuation.yield(store[userId]!.sorted { $0.createdAt > $1.createdAt })
            // Simulate incoming events every ~10s
            let timer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { _ in
                let new = ActivityEvent(
                    id: UUID().uuidString,
                    kind: [.like, .comment, .save, .mention].randomElement()!,
                    actorId: ["u_akira","u_mina","u_kou"].randomElement()!,
                    targetEpisodeId: Bool.random() ? "post1" : nil,
                    targetUserId: nil,
                    commentText: Bool.random() ? "Nice!" : nil,
                    createdAt: Date(),
                    isRead: false
                )
                self.store[userId, default: []].insert(new, at: 0)
                continuation.yield(self.store[userId]!.sorted { $0.createdAt > $1.createdAt })
            }
            continuation.onTermination = { _ in timer.invalidate() }
        }
    }
    func markRead(_ ids: [String]) async throws {
        for (uid, events) in store {
            store[uid] = events.map { e in
                var m = e
                if ids.contains(e.id) { m.isRead = true }
                return m
            }
        }
    }
}

final class MockPeopleService: PeopleService {
    private func genUsers(prefix: String, count: Int) -> [User] {
        (1...count).map { i in
            let handle = String(format: "@%@%02d", prefix, i)
            let bios = ["Manga artist","Storyteller","Inker","Panel wizard","Storyboarder","Tone master","Action lines pro","Slice-of-life fan","Fantasy builder","Sci‑Fi sketcher"]
            return User(id: "u_\(prefix)_\(i)", handle: handle, displayName: prefix.capitalized + " \(i)", avatarUrl: nil, bio: bios[(i-1)%bios.count], followersCount: Int.random(in: 10...999), followingCount: Int.random(in: 10...999), postsCount: Int.random(in: 1...30))
        }
    }
    func followers(of userId: String, cursor: String?) async throws -> ([User], String?) {
        return (genUsers(prefix: "follower", count: 10), nil)
    }
    func following(of userId: String, cursor: String?) async throws -> ([User], String?) {
        return (genUsers(prefix: "following", count: 10), nil)
    }
    func recentUnfollows(of userId: String, cursor: String?) async throws -> ([User], String?) {
        return (genUsers(prefix: "unfollow", count: 10), nil)
    }
    func follow(_ userId: String, me: String) async throws {}
    func unfollow(_ userId: String, me: String) async throws {}
    func searchUsers(query: String, limit: Int) async throws -> [User] {
        if query.isEmpty { return [] }
        let pool = genUsers(prefix: "search", count: 50)
        return pool.filter { $0.handle.contains(query.lowercased()) || ($0.displayName?.lowercased().contains(query.lowercased()) ?? false) }
    }
}

struct RealPeopleService: PeopleService {
    let api: APIClient
    private struct APIUser: Decodable {
        let id: String, handle: String
        let displayName: String?
        let avatarUrl: String?
        let bio: String?
        let linkUrl: String?
        let isVerified: Bool?
        let followersCount: Int?
        let followingCount: Int?
        let postsCount: Int?
    }
    private struct Page<T: Decodable>: Decodable { let items: [T]; let next: String? }
    private func mapUser(_ a: APIUser) -> User {
        User(id: a.id, handle: a.handle, displayName: a.displayName, avatarUrl: a.avatarUrl, bio: a.bio ?? "", linkUrl: a.linkUrl, isVerified: a.isVerified ?? false, followersCount: a.followersCount ?? 0, followingCount: a.followingCount ?? 0, postsCount: a.postsCount ?? 0)
    }
    func followers(of userId: String, cursor: String?) async throws -> ([User], String?) {
        let page: Page<APIUser> = try await api.getJSON("/people/\(userId)/followers", query: cursor.map { [URLQueryItem(name: "cursor", value: $0)] } ?? [])
        return (page.items.map(mapUser), page.next)
    }
    func following(of userId: String, cursor: String?) async throws -> ([User], String?) {
        let page: Page<APIUser> = try await api.getJSON("/people/\(userId)/following", query: cursor.map { [URLQueryItem(name: "cursor", value: $0)] } ?? [])
        return (page.items.map(mapUser), page.next)
    }
    func recentUnfollows(of userId: String, cursor: String?) async throws -> ([User], String?) {
        let page: Page<APIUser> = try await api.getJSON("/people/\(userId)/unfollows", query: cursor.map { [URLQueryItem(name: "cursor", value: $0)] } ?? [])
        return (page.items.map(mapUser), page.next)
    }
    func follow(_ userId: String, me: String) async throws {
        struct Body: Encodable { let targetId: String }
        struct R: Decodable { let ok: Bool }
        _ = try await api.postJSON("/people/\(me)/follow", body: Body(targetId: userId)) as R
    }
    func unfollow(_ userId: String, me: String) async throws {
        struct Body: Encodable { let targetId: String }
        struct R: Decodable { let ok: Bool }
        _ = try await api.postJSON("/people/\(me)/unfollow", body: Body(targetId: userId)) as R
    }
    func searchUsers(query: String, limit: Int) async throws -> [User] {
        struct R<T: Decodable>: Decodable { let items: [T] }
        let r: R<APIUser> = try await api.getJSON("/search/users", query: [URLQueryItem(name: "q", value: query), URLQueryItem(name: "limit", value: String(limit))])
        return r.items.map(mapUser)
    }
}

final class MockMessagingService: MessagingService {
    private var threads: [String: [DMThread]] = [:] // userId -> threads
    private var messagesStore: [String: [DMMessage]] = [:] // threadId -> messages

    func inbox(for userId: String) async throws -> [DMThread] {
        if threads[userId] == nil {
            var list: [DMThread] = []
            for i in 0..<10 {
                let peer = String(format: "u_dm%02d", i+1)
                var th = DMThread(id: UUID().uuidString, memberIds: [userId, peer], lastMessagePreview: ["Yo","Check this","🔥","LOL","Nice"].randomElement(), lastMessageAt: Date().addingTimeInterval(-Double(i) * 600), unreadCount: Int.random(in: 0...3))
                list.append(th)
                messagesStore[th.id] = [
                    DMMessage(id: UUID().uuidString, threadId: th.id, senderId: peer, text: "Hi", createdAt: Date().addingTimeInterval(-Double(i) * 600 - 300), editedAt: nil, deleted: false),
                    DMMessage(id: UUID().uuidString, threadId: th.id, senderId: userId, text: "Hey", createdAt: Date().addingTimeInterval(-Double(i) * 600 - 200), editedAt: nil, deleted: false)
                ]
            }
            threads[userId] = list
        }
        return threads[userId] ?? []
    }

    func messages(threadId: String, cursor: String?) async throws -> ([DMMessage], String?) {
        let arr = (messagesStore[threadId] ?? []).sorted { $0.createdAt < $1.createdAt }
        return (arr, nil)
    }

    func send(threadId: String, from userId: String, text: String) async throws {
        let msg = DMMessage(id: UUID().uuidString, threadId: threadId, senderId: userId, text: text, createdAt: Date(), editedAt: nil, deleted: false)
        messagesStore[threadId, default: []].append(msg)
        // update last message and unread for other user
        for (uid, list) in threads {
            if let idx = list.firstIndex(where: { $0.id == threadId }) {
                var t = list[idx]
                t.lastMessagePreview = text
                t.lastMessageAt = Date()
                if !t.memberIds.contains(uid) { /* ignore */ }
                threads[uid]![idx] = t
            }
        }
    }

    func startThread(with peerId: String, me: String, firstMessage: String?) async throws -> DMThread {
        let thread = DMThread(id: UUID().uuidString, memberIds: [me, peerId], lastMessagePreview: firstMessage, lastMessageAt: Date(), unreadCount: 0)
        threads[me, default: []].insert(thread, at: 0)
        threads[peerId, default: []].insert(thread, at: 0)
        if let first = firstMessage {
            try await send(threadId: thread.id, from: me, text: first)
        }
        return thread
    }

    func markThreadRead(_ threadId: String, me: String) async throws {
        if let idx = threads[me]?.firstIndex(where: { $0.id == threadId }) {
            threads[me]![idx].unreadCount = 0
        }
    }
}

// MARK: - App State / Container

@MainActor
final class AppState: ObservableObject {
    @AppStorage("isAuthenticated") private var isAuthenticatedStored: Bool = false
    @AppStorage("didOnboard") private var didOnboardStored: Bool = true
    @AppStorage("didSetupAccount") private var didSetupAccountStored: Bool = false

    @Published var isAuthenticated: Bool = false
    @Published var didOnboard: Bool = true
    @Published var didSetupAccount: Bool = false
    @Published var selectedTab: Int = 0
    @Published var userPosts: [UserPost] = []
    @Published var userLikes: Set<String> = [] // postId set
    @Published var postComments: [String: [Comment]] = [:] // postId -> comments
    @Published var profileCovers: [UIImage] = []
    // Settings
    @AppStorage("useDarkTheme") var useDarkTheme: Bool = false
	// Notifications / messaging badges
	@Published var unreadActivityCount: Int = 0
	@Published var unreadDMCount: Int = 0

    let authService: MockAuthService
    let feedService: FeedServiceProtocol
    let activityService: ActivityService
    let peopleService: PeopleService
	let messagingService: MessagingService

	init(
		authService: MockAuthService = MockAuthService(),
		feedService: FeedServiceProtocol = MockFeedService(),
        activityService: ActivityService = MockActivityService(),
        peopleService: PeopleService? = nil,
		messagingService: MessagingService = MockMessagingService()
	) {
        self.authService = authService
        self.feedService = feedService
		self.activityService = activityService
        if let svc = peopleService {
            self.peopleService = svc
        } else {
            // Switch to real service if base URL is configured
            if Env.apiBaseURL.host != "api.example.com" {
                self.peopleService = RealPeopleService(api: APIClient(baseURL: Env.apiBaseURL))
            } else {
                self.peopleService = MockPeopleService()
            }
        }
		self.messagingService = messagingService
        self.isAuthenticated = isAuthenticatedStored
        self.didOnboard = didOnboardStored
        self.didSetupAccount = didSetupAccountStored
    }

    func handleSignedIn() {
        isAuthenticated = true
        isAuthenticatedStored = true
    }

    func handleCompletedOnboarding() {
        didOnboard = true
        didOnboardStored = true
    }

    func signOut() {
        try? authService.signOut()
        isAuthenticated = false
        isAuthenticatedStored = false
        didOnboard = false
        didOnboardStored = false
        didSetupAccount = false
        didSetupAccountStored = false
    }

    func handleCompletedAccountSetup() {
        didSetupAccount = true
        didSetupAccountStored = true
    }
}

// MARK: - Root

struct AppRootView: View {
    @StateObject private var appState = AppState()
    @AppStorage("useDarkTheme") private var useDarkTheme: Bool = false

    var body: some View {
        Group {
            if !appState.isAuthenticated {
                LoginView()
                    .environmentObject(appState)
            } else if !appState.didSetupAccount {
                AccountSetupView()
                    .environmentObject(appState)
            } else {
                TabsView()
                    .environmentObject(appState)
            }
        }
        .preferredColorScheme(useDarkTheme ? .dark : .light)
        .tint(DS.Colors.ink)
        .background(DS.Colors.paper)
    }
}

// MARK: - Auth / Onboarding

struct LoginView: View {
    @EnvironmentObject var appState: AppState
    @State private var isSigningIn = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 8) {
                Text("マンガソル")
                    .font(.system(size: 36, weight: .black))
                    .tracking(2)
                Text("MangaSol")
                    .font(.caption)
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)
            }

            Text("Studio for manga makers.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                Button {
                    Task {
                        isSigningIn = true
                        _ = try? await appState.authService.signInAnonymously()
                        appState.handleSignedIn()
                        appState.didSetupAccount = false
                        isSigningIn = false
                    }
                } label: {
                    HStack {
                        Image(systemName: "applelogo")
                        Text("Sign in with Apple")
                    }
                }
                .buttonStyle(DS.OutlineButtonStyle())
                .accessibilityLabel("Sign in with Apple. iOS only")
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 24)
        }
        .padding(.vertical, 24)
        .background(DS.Colors.paper)
    }
}

// MARK: - Account Setup

struct AccountSetupView: View {
    @EnvironmentObject var appState: AppState
    @AppStorage("useDarkTheme") private var useDarkTheme: Bool = false
    @State private var photoPickerDelegate: UIPhotosPickerDelegateBridge? = nil
    @State private var handle: String = ""
    @State private var handleError: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Account Setup").font(.headline).textCase(.uppercase)

            // Username
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Username").font(.subheadline.weight(.semibold))
                    TextField("@handle", text: $handle)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(DS.Colors.paper)
                        .overlay(RoundedRectangle(cornerRadius: 0).stroke(DS.Colors.ink, lineWidth: 1))
                    if let err = handleError { Text(err).font(.caption).foregroundStyle(.red) }
                }
            }

            // Theme choice
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Theme").font(.subheadline.weight(.semibold))
                    HStack(spacing: 12) {
                        Button(action: { useDarkTheme = false }) {
                            Text("Light").frame(maxWidth: .infinity)
                        }.buttonStyle(useDarkTheme ? DS.OutlineButtonStyle() : DS.OutlineButtonStyle())
                        .background(useDarkTheme ? DS.Colors.paper : DS.Colors.ink.opacity(0.0))
                        Button(action: { useDarkTheme = true }) {
                            Text("Dark").frame(maxWidth: .infinity)
                        }.buttonStyle(useDarkTheme ? DS.OutlineButtonStyle() : DS.OutlineButtonStyle())
                    }
                }
            }

            // Optional profile covers
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Profile Cover (optional)").font(.subheadline.weight(.semibold))
                    if appState.profileCovers.isEmpty {
                        Button {
                            presentPhotoPicker()
                        } label: {
                            HStack { Image(systemName: "photo"); Text("Add Photos") }
                        }
                        .buttonStyle(DS.OutlineButtonStyle())
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(appState.profileCovers.enumerated()), id: \.offset) { _, img in
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 80, height: 80)
                                        .clipped()
                                        .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                                }
                                Button { presentPhotoPicker() } label: { Image(systemName: "plus") }
                                    .buttonStyle(DS.IconButtonStyle(side: 40))
                            }
                        }
                    }
                }
            }

            Spacer()

            Button {
                if validateHandle() {
                    appState.authService.setHandle(handle.hasPrefix("@") ? handle : "@" + handle)
                    appState.handleCompletedAccountSetup()
                }
            } label: { Text("Finish Setup") }
            .buttonStyle(DS.PrimaryButtonStyle())
        }
        .padding(16)
        .background(DS.Colors.paper)
        .navigationTitle("Setup")
    }

    private func validateHandle() -> Bool {
        let trimmed = handle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { handleError = "Please choose a username"; return false }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_"))
        if trimmed.replacingOccurrences(of: "@", with: "").rangeOfCharacter(from: allowed.inverted) != nil {
            handleError = "Only letters, numbers, and _"
            return false
        }
        handleError = nil
        handle = trimmed.lowercased()
        return true
    }

    private func presentPhotoPicker() {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 0
        let picker = PHPickerViewController(configuration: config)
        let delegate = UIPhotosPickerDelegateBridge { image in
            guard let uiImage = image else { return }
            appState.profileCovers.append(uiImage)
        }
        self.photoPickerDelegate = delegate
        picker.delegate = delegate
        UIApplication.shared.topMostViewController()?.present(picker, animated: true)
    }
}

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTopics: Set<String> = []
    private let topics = ["Action", "Slice of Life", "Comedy", "Fantasy", "Sci‑Fi", "Romance"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pick topics")
                .font(.headline)
                .textCase(.uppercase)

            TopicChips(topics: topics, selected: $selectedTopics)

            Spacer()

            Button {
                appState.handleCompletedOnboarding()
            } label: {
                Text("Continue")
            }
            .buttonStyle(DS.PrimaryButtonStyle())
        }
        .padding(24)
        .background(DS.Colors.paper)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @AppStorage("useDarkTheme") private var useDarkTheme: Bool = false

    var body: some View {
        List {
            Section(header: Text("Appearance").textCase(.uppercase)) {
                Toggle(isOn: $useDarkTheme) {
                    VStack(alignment: .leading) {
                        Text("Dark Theme")
                        Text("Black background, white lines").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }

            Section(header: Text("Studio").textCase(.uppercase)) {
                Toggle("Show Panel Guides in Create", isOn: .constant(true))
                Toggle("Snap Stickers to Center", isOn: .constant(false))
                Toggle("Haptics", isOn: .constant(true))
            }

            Section(header: Text("Account").textCase(.uppercase)) {
                Button("Log Out") { appState.signOut() }
                    .foregroundStyle(.red)
            }

            Section(header: Text("About").textCase(.uppercase)) {
                HStack { Text("Version"); Spacer(); Text("0.1").foregroundStyle(.secondary) }
                Link("Privacy Policy", destination: URL(string: "https://example.com/privacy")!)
                Link("Terms of Use", destination: URL(string: "https://example.com/terms")!)
            }
        }
        .scrollContentBackground(.hidden)
        .background(DS.Colors.paper)
        .navigationTitle("Settings")
    }
}

// MARK: - Tabs

struct TabsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView {
            NavigationStack { FeedView() }
                .tabItem { Label("Feed", systemImage: "house") }

            NavigationStack { CreateView() }
                .tabItem { Label("Create", systemImage: "pencil.and.outline") }

            NavigationStack { ProfileView() }
                .tabItem { Label("Profile", systemImage: "person") }

            NavigationStack { NotificationsRootView() }
                .tabItem {
                    Label("Notifications", systemImage: "bell")
                }
                .badge(appState.unreadActivityCount + appState.unreadDMCount)
        }
        .accentColor(DS.Colors.ink)
        .background(DS.Colors.paper)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarBackground(DS.Colors.paper, for: .tabBar)
    }
}

// MARK: - Notifications Hub Root

struct NotificationsRootView: View {
    enum HubTab: String, CaseIterable { case activity = "Activity", people = "People", messages = "Messages" }
    @EnvironmentObject var appState: AppState
    @State private var selected: HubTab = .activity

    var body: some View {
        VStack(spacing: 12) {
            Picker("", selection: $selected) {
                ForEach(HubTab.allCases, id: \.self) { t in Text(t.rawValue).tag(t) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 8)

            Group {
                switch selected {
                case .activity: ActivityView(appState: appState)
                case .people:   PeopleView()
                case .messages: MessagesInboxView(appState: appState)
                }
            }
        }
        .padding(.top, 8)
        .background(DS.Colors.paper)
        .navigationTitle("Notifications")
    }
}

// MARK: - Activity

final class ActivityViewModel: ObservableObject {
    @Published var items: [ActivityEvent] = []
    private let appState: AppState
    private var streamTask: Task<Void, Never>? = nil

    init(appState: AppState) { self.appState = appState }

    @MainActor func start() {
        streamTask?.cancel()
        guard let uid = appState.authService.currentUser?.id else { return }
        streamTask = Task { [weak self] in
            guard let self else { return }
            for await snapshot in appState.activityService.streamActivity(for: uid) {
                await MainActor.run {
                    self.items = snapshot
                    self.appState.unreadActivityCount = snapshot.filter { !$0.isRead }.count
                }
            }
        }
    }

    @MainActor func refresh() async {
        start()
    }

    func markVisibleRead(limit: Int = 30) async {
        let ids = Array(items.prefix(limit)).map { $0.id }
        try? await appState.activityService.markRead(ids)
        await MainActor.run {
            for i in items.indices { if ids.contains(items[i].id) { items[i].isRead = true } }
            appState.unreadActivityCount = items.filter { !$0.isRead }.count
        }
    }
}

struct ActivityView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm: ActivityViewModel

    init(appState: AppState) { _vm = StateObject(wrappedValue: ActivityViewModel(appState: appState)) }

    var body: some View {
        List {
            ForEach(vm.items) { e in
                ActivityRow(event: e) { /* deep link later */ }
                    .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .onAppear { vm.start() }
        .task { await vm.refresh(); await vm.markVisibleRead() }
        .refreshable { await vm.refresh() }
        .background(DS.Colors.paper)
    }
}

private struct ActivityRow: View {
    let event: ActivityEvent
    let onTap: () -> Void
    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon)
                    .frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 4) {
                    Text(text)
                    Text(event.createdAt, style: .time).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if !event.isRead { Circle().fill(DS.Colors.ink).frame(width: 8, height: 8) }
            }
            .foregroundStyle(DS.Colors.ink)
            .padding(.vertical, 8)
        }
        .overlay(Rectangle().stroke(DS.Colors.ink.opacity(0.12), lineWidth: 1))
    }
    private var icon: String {
        switch event.kind {
        case .like: return "heart.fill"
        case .comment: return "text.bubble.fill"
        case .save: return "bookmark.fill"
        case .follow: return "person.fill.badge.plus"
        case .unfollow: return "person.fill.xmark"
        case .mention: return "at"
        case .system: return "bell"
        }
    }
    private var text: String {
        switch event.kind {
        case .like: return "@\(event.actorId) liked your post"
        case .comment: return "@\(event.actorId) commented: \"\(event.commentText ?? "")\""
        case .save: return "@\(event.actorId) saved your post"
        case .follow: return "@\(event.actorId) started following you"
        case .unfollow: return "@\(event.actorId) unfollowed you"
        case .mention: return "You were mentioned by @\(event.actorId)"
        case .system: return "System notice"
        }
    }
}

// MARK: - People

struct PeopleView: View {
    @EnvironmentObject var appState: AppState
    @State private var tab: Int = 0
    @State private var followers: [User] = []
    @State private var following: [User] = []
    @State private var unfollows: [User] = []
    @State private var query: String = ""
    @State private var results: [User] = []

    var body: some View {
        VStack(spacing: 8) {
            Picker("", selection: $tab) {
                Text("Followers").tag(0)
                Text("Following").tag(1)
                Text("Search").tag(2)
                Text("Unfollows").tag(3)
            }
            .pickerStyle(.segmented)

            Group {
                if tab == 0 { list(users: followers) }
                if tab == 1 { list(users: following) }
                if tab == 2 { search }
                if tab == 3 { list(users: unfollows) }
            }
        }
        .padding(.horizontal, 8)
        .task { await load() }
        .background(DS.Colors.paper)
    }

    private func list(users: [User]) -> some View {
        List(users) { u in
            HStack(spacing: 12) {
                Image(systemName: "person.circle").frame(width: 32, height: 32)
                VStack(alignment: .leading) {
                    Text(u.handle)
                    if let name = u.displayName { Text(name).font(.caption).foregroundStyle(.secondary) }
                }
                Spacer()
                Button(action: { /* open DM later */ }) { Image(systemName: "envelope") }
                    .buttonStyle(DS.IconButtonStyle(side: 36))
            }
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
    }

    private var search: some View {
        VStack(spacing: 8) {
            TextField("Search users", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .padding(10)
                .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                .onChange(of: query) { _, new in
                    Task { results = (try? await appState.peopleService.searchUsers(query: new, limit: 20)) ?? [] }
                }
            list(users: results)
        }
    }

    private func load() async {
        guard let me = appState.authService.currentUser?.id else { return }
        followers = (try? await appState.peopleService.followers(of: me, cursor: nil).0) ?? []
        following = (try? await appState.peopleService.following(of: me, cursor: nil).0) ?? []
        unfollows = (try? await appState.peopleService.recentUnfollows(of: me, cursor: nil).0) ?? []
    }
}

// MARK: - Messages

final class InboxViewModel: ObservableObject {
    @Published var threads: [DMThread] = []
    private let appState: AppState
    init(appState: AppState) { self.appState = appState }
    @MainActor func load() async {
        guard let me = appState.authService.currentUser?.id else { return }
        let list = (try? await appState.messagingService.inbox(for: me)) ?? []
        self.threads = list.sorted { ($0.lastMessageAt ?? .distantPast) > ($1.lastMessageAt ?? .distantPast) }
        appState.unreadDMCount = threads.reduce(0) { $0 + $1.unreadCount }
    }
}

struct MessagesInboxView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm: InboxViewModel
    @State private var showCompose = false

    init(appState: AppState) { _vm = StateObject(wrappedValue: InboxViewModel(appState: appState)) }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Spacer()
                Button(action: { showCompose = true }) { Image(systemName: "square.and.pencil") }
                    .buttonStyle(DS.IconButtonStyle(side: 36))
            }
            List(vm.threads) { t in
                NavigationLink(destination: DMThreadView(thread: t, appState: appState)) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(t.memberIds.filter { $0 != appState.authService.currentUser?.id }.first ?? "@user")
                            Text(t.lastMessagePreview ?? "").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if t.unreadCount > 0 { Text("\(t.unreadCount)").padding(6).overlay(Circle().stroke(DS.Colors.ink, lineWidth: 1)) }
                    }
                }
            }
            .listStyle(.plain)
        }
        .padding(.horizontal, 8)
        .sheet(isPresented: $showCompose) { ComposeDMView { peerId, first in Task { _ = try? await appState.messagingService.startThread(with: peerId, me: appState.authService.currentUser?.id ?? "me", firstMessage: first) ; await vm.load() } } }
        .task { await vm.load() }
        .background(DS.Colors.paper)
    }
}

private struct ComposeDMView: View {
    let onStart: (String, String?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var peerHandle: String = "@hikari"
    @State private var firstMessage: String = "Hello!"
    var body: some View {
        NavigationStack {
            Form {
                TextField("Peer handle or ID", text: $peerHandle)
                TextField("First message (optional)", text: $firstMessage)
            }
            .navigationTitle("New Message")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Start") { onStart(peerHandle, firstMessage.isEmpty ? nil : firstMessage); dismiss() } }
            }
        }
    }
}

// MARK: - DM Thread

final class DMThreadViewModel: ObservableObject {
    @Published var messages: [DMMessage] = []
    private let appState: AppState
    init(appState: AppState) { self.appState = appState }
    @MainActor func load(threadId: String) async {
        let (msgs, _) = (try? await appState.messagingService.messages(threadId: threadId, cursor: nil)) ?? ([], nil)
        self.messages = msgs
    }
    func isMine(_ m: DMMessage) -> Bool { m.senderId == appState.authService.currentUser?.id }
    @MainActor func send(threadId: String, text: String) async {
        guard let me = appState.authService.currentUser?.id else { return }
        try? await appState.messagingService.send(threadId: threadId, from: me, text: text)
        await load(threadId: threadId)
    }
}

struct DMThreadView: View {
    let thread: DMThread
    @EnvironmentObject var appState: AppState
    @StateObject private var vm: DMThreadViewModel
    @State private var text: String = ""

    init(thread: DMThread, appState: AppState) {
        self.thread = thread
        _vm = StateObject(wrappedValue: DMThreadViewModel(appState: appState))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(vm.messages) { m in
                        HStack {
                            if vm.isMine(m) { Spacer() }
                            Text(m.text)
                                .padding(10)
                                .background(DS.Colors.paper)
                                .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                            if !vm.isMine(m) { Spacer() }
                        }
                        .padding(.horizontal, 8)
                    }
                }
            }
            HStack(spacing: 8) {
                TextField("Message", text: $text)
                    .padding(10)
                    .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                Button(action: { Task { let msg = text.trimmingCharacters(in: .whitespacesAndNewlines); guard !msg.isEmpty else { return }; text = ""; await vm.send(threadId: thread.id, text: msg) } }) { Image(systemName: "paperplane") }
                    .buttonStyle(DS.IconButtonStyle(side: 36))
            }
            .padding(8)
            .background(DS.Colors.paper)
        }
        .task {
            await vm.load(threadId: thread.id)
            try? await appState.messagingService.markThreadRead(thread.id, me: appState.authService.currentUser?.id ?? "me")
        }
        .navigationTitle(thread.memberIds.filter { $0 != appState.authService.currentUser?.id }.first ?? "Chat")
        .background(DS.Colors.paper)
    }
}

// MARK: - Feed

struct FeedView: View {
    @EnvironmentObject var appState: AppState
    @State private var showCommentsFor: UserPost? = nil

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 24) {
            if !appState.userPosts.isEmpty {
                ForEach(appState.userPosts) { post in
                    FeedPostCard(
                        post: post,
                        isLiked: appState.userLikes.contains(post.id),
                        onToggleLike: { toggleLike(postId: post.id) },
                        onOpenComments: { showCommentsFor = post }
                    )
                }
            }
        }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("フィード")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationDestination(for: UserPost.self) { post in
            PostDetailView(post: post)
        }
        .sheet(item: $showCommentsFor) { post in
            CommentsSheet(postId: post.id)
                .presentationDetents([.medium, .large])
        }
    }

    private func toggleLike(postId: String) {
        if appState.userLikes.contains(postId) {
            appState.userLikes.remove(postId)
            if let idx = appState.userPosts.firstIndex(where: { $0.id == postId }) {
                appState.userPosts[idx].likesCount = max(0, appState.userPosts[idx].likesCount - 1)
            }
        } else {
            appState.userLikes.insert(postId)
            if let idx = appState.userPosts.firstIndex(where: { $0.id == postId }) {
                appState.userPosts[idx].likesCount += 1
            }
        }
    }
}

// Instagram-like post card for user posts
struct FeedPostCard: View {
    let post: UserPost
    var isLiked: Bool
    var onToggleLike: () -> Void
    var onOpenComments: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Media
            if post.imageURLs.count == 1, let url = post.imageURLs.first, let image = UIImage(contentsOfFile: url.path) {
                GeometryReader { geo in
                    let horizontalMargin: CGFloat = 12
                    let width = max(120, geo.size.width - horizontalMargin * 2)
                    let height = width * (4.0/3.0)
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: width, height: height)
                        .clipped()
                        .padding(.horizontal, horizontalMargin)
                }
                .frame(height: (UIScreen.main.bounds.width - 24) * (4.0/3.0))
            } else {
                NavigationLink(value: post) {
                    HStack(spacing: 12) {
                        if let url = post.imageURLs.first, let image = UIImage(contentsOfFile: url.path) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 64, height: 64)
                                .clipped()
                                .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(post.title).font(.headline).textCase(.uppercase)
                            Text("\(post.imageURLs.count) pages").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 80)
                }
            }

            // Actions
            HStack(spacing: 16) {
                Button(action: onToggleLike) {
                    Image(systemName: isLiked ? "heart.fill" : "heart").foregroundStyle(DS.Colors.ink)
                }
                .buttonStyle(DS.IconButtonStyle(side: 40))
                Button(action: onOpenComments) { Image(systemName: "text.bubble") }
                    .buttonStyle(DS.IconButtonStyle(side: 40))
                Spacer()
            }
            .padding(.horizontal, 12)

            // Caption/title
            Text(post.title)
                .font(.headline)
                .textCase(.uppercase)
                .padding(.horizontal, 12)
            HStack(spacing: 12) {
                Text("\(post.likesCount) likes").font(.caption)
                Text("\(post.commentsCount) comments").font(.caption)
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
        }
        .padding(.vertical, 12)
        .background(DS.Colors.paper)
        .overlay(Rectangle().stroke(DS.Colors.ink.opacity(0.12), lineWidth: 1))
        .padding(.horizontal, 12)
    }
}

// Compact row for mock episodes to keep list readable
struct FeedEpisodeRow: View {
    let ep: Episode
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ep.title).font(.headline).textCase(.uppercase)
            HStack {
                Text(ep.authorHandle)
                Spacer()
                Label("\(ep.likeCount)", systemImage: "heart").font(.caption)
            }
            .foregroundStyle(.secondary)
        }
        .padding(12)
        .overlay(Rectangle().stroke(DS.Colors.ink.opacity(0.12), lineWidth: 1))
    }
}

// MARK: - Reader

struct ReaderView: View {
    let episode: Episode

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(0..<episode.panelCount, id: \.self) { idx in
                    ZStack {
                        Rectangle().stroke(DS.Colors.ink, lineWidth: 2).frame(height: 220)
                        Text("Panel #\(idx + 1)")
                    }
                }
            }
            .padding(16)
        }
        .background(DS.Colors.paper)
        .navigationTitle(episode.title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { /* like */ } label: { Image(systemName: "heart") }
            }
        }
    }
}

// MARK: - Post Detail (shows multiple pages)

struct PostDetailView: View {
    let post: UserPost

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(post.imageURLs, id: \.self) { url in
                    if let image = UIImage(contentsOfFile: url.path) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                    }
                }
            }
            .padding(16)
        }
        .background(DS.Colors.paper)
        .navigationTitle(post.title)
    }
}

// Small horizontal strip of up to 3 page thumbnails
struct ThumbnailStripView: View {
    let urls: [URL]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(urls.prefix(3)), id: \.self) { url in
                if let image = UIImage(contentsOfFile: url.path) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipped()
                        .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                }
            }
        }
    }
}

// MARK: - Create (PencilKit + Emoji Stickers)

struct CreateView: View {
    @State private var tool: DrawingTool = .pen
    @State private var pages: [[EmojiSticker]] = [[]] // stickers per page
    @State private var currentPageIndex: Int = 0
    @State private var exportedURL: URL? = nil
    @State private var canvasBackground: Color = .white
    @EnvironmentObject private var appState: AppState
    @State private var caption: String = ""
    @State private var showEmojiPicker: Bool = false
    @State private var canvasSize: CGSize = .zero
    @State private var projectTitle: String = ""
    @State private var showPhotoPicker: Bool = false
    @State private var backgroundImages: [UUID: BackgroundImage] = [:] // keyed by page UUID
    @State private var pageIds: [UUID] = [UUID()] // parallel to pages
    @State private var photoPickerDelegate: UIPhotosPickerDelegateBridge? = nil
    @AppStorage("currentTemplateId") private var currentTemplateIdRaw: String = PageTemplate.single.rawValue
    @State private var showTemplatePicker: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            drawingToolbar
            Divider()
            titleSection
            MangaPageView {
                ZStack {
                    GeometryReader { panelGeo in
                        // Background image (single per page) below drawing
                        if let bg = backgroundImages[pageIds[currentPageIndex]] {
                            BackgroundImageView(bg: bg)
                                .position(bg.position)
                                .contentShape(Rectangle())
                                .onTapGesture { toggleBackgroundSelection() }
                                .gesture(bg.isSelected ? backgroundDragGesture(in: panelGeo.size) : nil)
                                .gesture(bg.isSelected ? backgroundMagnificationGesture() : nil)
                                .gesture(bg.isSelected ? backgroundRotationGesture() : nil)
                        }
                        // Drawing surface clipped to panel area (above background)
                        PencilCanvasView(tool: tool)
                            .frame(width: panelGeo.size.width, height: panelGeo.size.height)
                        Color.clear
                            .allowsHitTesting(false)
                            .onAppear { canvasSize = panelGeo.size }
                            .onChange(of: panelGeo.size) { _, newValue in
                                canvasSize = newValue
                            }

                        // Emoji stickers overlayed above background
                        ForEach(pages[currentPageIndex]) { sticker in
                            EmojiStickerView(sticker: sticker)
                                .position(sticker.position)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    toggleSelection(for: sticker.id)
                                }
                                .gesture(sticker.isSelected ? dragGesture(for: sticker, in: panelGeo.size) : nil)
                                .gesture(sticker.isSelected ? magnificationGesture(for: sticker) : nil)
                                .gesture(sticker.isSelected ? rotationGesture(for: sticker) : nil)
                        }

                        // Panel guides overlay (non-destructive)
                        TemplateGuidesOverlay(template: PageTemplate(rawValue: currentTemplateIdRaw) ?? .single)
                            .allowsHitTesting(false)
                    }
                }
            } caption: { EmptyView() }
            .padding(.horizontal, 8)

            if let url = exportedURL {
                ShareLink(item: url) {
                    Text("Share Export")
                }
                .buttonStyle(DS.OutlineButtonStyle())
                .padding(12)
            }

            pageControls
        }
        .navigationTitle("Create")
        .navigationBarTitleDisplayMode(.inline)
        .background(DS.Colors.paper)
        .sheet(isPresented: $showEmojiPicker) {
            EmojiPickerView(
                onSelectText: { emoji in
                    addEmoji(emoji)
                    showEmojiPicker = false
                },
                onSelectImage: { image in
                    addEmojiImage(image)
                    showEmojiPicker = false
                }
            )
        }
        .sheet(isPresented: $showTemplatePicker) {
            TemplatePickerView(selected: PageTemplate(rawValue: currentTemplateIdRaw) ?? .single) { newTemplate in
                currentTemplateIdRaw = newTemplate.rawValue
                showTemplatePicker = false
            }
        }
        // Using UIKit PHPicker, no SwiftUI modifier needed
    }

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Project Name")
                .font(.caption)
                .textCase(.uppercase)
            TextField("Enter title", text: $projectTitle)
                .textInputAutocapitalization(.words)
                .disableAutocorrection(true)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(DS.Colors.paper)
                .overlay(
                    RoundedRectangle(cornerRadius: 0)
                        .stroke(DS.Colors.ink, lineWidth: 1)
                )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DS.Colors.paper)
    }

    private var drawingToolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // Removed pen/eraser buttons per request
                Button { showEmojiPicker = true } label: { Image(systemName: "face.smiling") }
                    .buttonStyle(DS.IconButtonStyle())
                Button { showTemplatePicker = true } label: { Image(systemName: "square.grid.3x3") }
                    .buttonStyle(DS.IconButtonStyle())
                Button { showPhotoPickerSheet() } label: { Image(systemName: "photo.on.rectangle") }
                    .buttonStyle(DS.IconButtonStyle())
                Button { addPage() } label: { Image(systemName: "plus.rectangle.on.rectangle") }
                    .buttonStyle(DS.IconButtonStyle())
                Button { removePage() } label: { Image(systemName: "minus.rectangle") }
                    .buttonStyle(DS.IconButtonStyle())
                Button { postToFeed() } label: { Image(systemName: "paperplane") }
                    .buttonStyle(DS.FilledIconButtonStyle())
                Button { exportCurrent() } label: { Image(systemName: "square.and.arrow.up") }
                    .buttonStyle(DS.FilledIconButtonStyle())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(DS.Colors.paper)
    }

    private func dragGesture(for sticker: EmojiSticker, in size: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { value in
                updateSticker(sticker.id) { $0.position = value.location }
            }
    }

    private func magnificationGesture(for sticker: EmojiSticker) -> some Gesture {
        MagnificationGesture()
            .onChanged { scale in
                updateSticker(sticker.id) { $0.scale = max(0.4, min(3.0, scale)) }
            }
    }

    private func rotationGesture(for sticker: EmojiSticker) -> some Gesture {
        RotationGesture()
            .onChanged { angle in
                updateSticker(sticker.id) { $0.rotation = angle }
            }
    }

    // MARK: - Background gestures
    private func backgroundDragGesture(in size: CGSize) -> some Gesture {
        DragGesture().onChanged { value in
            guard var bg = backgroundImages[pageIds[currentPageIndex]] else { return }
            bg.position = value.location
            backgroundImages[pageIds[currentPageIndex]] = bg
        }
    }

    private func backgroundMagnificationGesture() -> some Gesture {
        MagnificationGesture().onChanged { scale in
            guard var bg = backgroundImages[pageIds[currentPageIndex]] else { return }
            bg.scale = max(0.2, min(3.0, scale))
            backgroundImages[pageIds[currentPageIndex]] = bg
        }
    }

    private func backgroundRotationGesture() -> some Gesture {
        RotationGesture().onChanged { angle in
            guard var bg = backgroundImages[pageIds[currentPageIndex]] else { return }
            bg.rotation = angle
            backgroundImages[pageIds[currentPageIndex]] = bg
        }
    }

    private func updateSticker(_ id: UUID, mutate: (inout EmojiSticker) -> Void) {
        var page = pages[currentPageIndex]
        if let idx = page.firstIndex(where: { $0.id == id }) {
            var s = page[idx]
            mutate(&s)
            page[idx] = s
            pages[currentPageIndex] = page
        }
    }

    private func exportCurrent() {
        if let url = renderCurrentAsPNG() {
            exportedURL = url
        }
    }

    private func postToFeed() {
        // Export each page
        let urls = (0..<pages.count).compactMap { renderPageAsPNG(index: $0) }
        guard !urls.isEmpty else { return }
        let titleTrimmed = projectTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = titleTrimmed.isEmpty ? "Untitled" : titleTrimmed
        let post = UserPost(id: UUID().uuidString, title: title, imageURLs: urls, likesCount: 0, commentsCount: 0)
        appState.userPosts.insert(post, at: 0)
        // Optionally switch to Feed tab after posting in future when we add tab selection
    }

    private func showPhotoPickerSheet() {
        // Use PHPicker via PhotosPickerItem (SwiftUI) – simpler wrapper
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        let delegate = UIPhotosPickerDelegateBridge { image in
            guard let uiImage = image else { return }
            let pageId = pageIds[currentPageIndex]
            let defaultSize = CGSize(width: canvasSize.width * 0.7, height: canvasSize.height * 0.7)
            let bg = BackgroundImage(
                id: UUID(),
                image: uiImage,
                position: CGPoint(x: canvasSize.width/2, y: canvasSize.height/2),
                scale: 1.0,
                rotation: .degrees(0),
                size: defaultSize,
                isSelected: true
            )
            backgroundImages[pageId] = bg
        }
        self.photoPickerDelegate = delegate
        picker.delegate = delegate
        UIApplication.shared.topMostViewController()?.present(picker, animated: true)
    }

    private func toggleBackgroundSelection() {
        let id = pageIds[currentPageIndex]
        guard var bg = backgroundImages[id] else { return }
        bg.isSelected.toggle()
        backgroundImages[id] = bg
    }

    private func renderCurrentAsPNG() -> URL? {
        // Render only the art (background + stickers), no guide lines
        let content = ZStack {
            canvasBackground
            GeometryReader { _ in
                if let bg = backgroundImages[pageIds[currentPageIndex]] {
                    Image(uiImage: bg.image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: bg.size.width, height: bg.size.height)
                        .rotationEffect(bg.rotation)
                        .scaleEffect(bg.scale)
                        .position(bg.position)
                }
                ForEach(pages[currentPageIndex]) { sticker in
                    Group {
                        if let img = sticker.image {
                            Image(uiImage: img)
                                .resizable()
                                .frame(width: 64, height: 64)
                        } else {
                            Text(sticker.emoji ?? "★")
                                .font(.system(size: 64))
                        }
                    }
                    .rotationEffect(sticker.rotation)
                    .scaleEffect(sticker.scale)
                    .position(sticker.position)
                }
            }
        }

        let targetSize = CGSize(width: max(1, canvasSize.width), height: max(1, canvasSize.height))
        let renderer = ImageRenderer(content: content.frame(width: targetSize.width, height: targetSize.height))
        renderer.scale = UIScreen.main.scale
        guard let uiImage = renderer.uiImage, let data = uiImage.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mangasol_post_\(UUID().uuidString).png")
        try? data.write(to: url)
        return url
    }

    private func renderPageAsPNG(index: Int) -> URL? {
        let content = ZStack {
            canvasBackground
            GeometryReader { _ in
                if let bg = backgroundImages[pageIds[index]] {
                    Image(uiImage: bg.image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: bg.size.width, height: bg.size.height)
                        .rotationEffect(bg.rotation)
                        .scaleEffect(bg.scale)
                        .position(bg.position)
                }
                ForEach(pages[index]) { sticker in
                    Group {
                        if let img = sticker.image {
                            Image(uiImage: img)
                                .resizable()
                                .frame(width: 64, height: 64)
                        } else {
                            Text(sticker.emoji ?? "★")
                                .font(.system(size: 64))
                        }
                    }
                    .rotationEffect(sticker.rotation)
                    .scaleEffect(sticker.scale)
                    .position(sticker.position)
                }
            }
        }
        let targetSize = CGSize(width: max(1, canvasSize.width), height: max(1, canvasSize.height))
        let renderer = ImageRenderer(content: content.frame(width: targetSize.width, height: targetSize.height))
        renderer.scale = UIScreen.main.scale
        guard let uiImage = renderer.uiImage, let data = uiImage.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mangasol_page_\(index)_\(UUID().uuidString).png")
        try? data.write(to: url)
        return url
    }

    private func addEmoji(_ emoji: String) {
        // Deselect any currently selected stickers
        for i in pages[currentPageIndex].indices {
            pages[currentPageIndex][i].isSelected = false
        }
        var page = pages[currentPageIndex]
        let defaultPosition = CGPoint(x: max(60, canvasSize.width / 2), y: max(60, canvasSize.height / 2))
        let sticker = EmojiSticker(id: UUID(), emoji: emoji, image: nil, position: defaultPosition, scale: 1.0, rotation: .degrees(0), isSelected: true)
        page.append(sticker)
        pages[currentPageIndex] = page
    }

    private func addEmojiImage(_ image: UIImage) {
        for i in pages[currentPageIndex].indices {
            pages[currentPageIndex][i].isSelected = false
        }
        var page = pages[currentPageIndex]
        let defaultPosition = CGPoint(x: max(60, canvasSize.width / 2), y: max(60, canvasSize.height / 2))
        let sticker = EmojiSticker(id: UUID(), emoji: nil, image: image, position: defaultPosition, scale: 1.0, rotation: .degrees(0), isSelected: true)
        page.append(sticker)
        pages[currentPageIndex] = page
    }

    private func toggleSelection(for id: UUID) {
        var page = pages[currentPageIndex]
        for i in page.indices {
            if page[i].id == id {
                page[i].isSelected.toggle()
            } else {
                page[i].isSelected = false
            }
        }
        pages[currentPageIndex] = page
    }

    private var pageControls: some View {
        HStack(spacing: 8) {
            Button {
                if currentPageIndex > 0 { currentPageIndex -= 1 }
            } label: { Image(systemName: "chevron.left") }
                .buttonStyle(DS.IconButtonStyle(side: 40))

            Text("Page \(currentPageIndex + 1)/\(pages.count)")
                .font(.caption)
                .frame(minWidth: 80)

            Button {
                if currentPageIndex < pages.count - 1 { currentPageIndex += 1 }
            } label: { Image(systemName: "chevron.right") }
                .buttonStyle(DS.IconButtonStyle(side: 40))
        }
    }

    private func addPage() {
        pages.append([])
        pageIds.append(UUID())
        currentPageIndex = pages.count - 1
    }

    private func removePage() {
        guard pages.count > 1 else { return }
        let removedId = pageIds.remove(at: currentPageIndex)
        backgroundImages.removeValue(forKey: removedId)
        pages.remove(at: currentPageIndex)
        currentPageIndex = max(0, currentPageIndex - 1)
    }
}

// MARK: - Emoji Picker

struct EmojiPickerView: View {
    let onSelectText: (String) -> Void
    let onSelectImage: (UIImage) -> Void
    // 100+ ASCII/Unicode safe, manga-style glyphs
    private let palette: [String] = [
        "◎","◇","◆","□","■","△","▲","▽","▼","○","●","☆","★","✦","✧","✪","✫","✬","✭","✮",
        "※","✕","✖︎","✓","✔︎","＋","−","＝","≠","∞","≈","≡","∴","∵","→","←","↑","↓","↗︎","↘︎",
        "!?","!!","?!","…","—","~","//","≡≡","zz","ZZ","!?!!","!?☆","☆!!","◎!?","!?◎",
        "ゴゴゴ","ドン","ドキ","パッ","ザン","シュッ","ギュッ","バン","ピカ","キラ","ボン","ズドン","メラ","ヒュッ","ドサ",
        "ハッ","ニヤ","フフ","ムム","オオ","ビシ","ガーン","キュン","ドヤ","ウワッ","エッ","アレ","オッ","ヨシ","グッ",
        "汗","涙","怒","衝","瞬","影","閃","輝","閃光","集中","静","速","斬","必","秘",
        "猫","狐","花","桜","梅","竹","松","月","星","雪","雷","風","波","山","雲"
    ]

    // Subset of Fluent Emoji (MIT) names mapped to CDN PNGs
    private let fluent: [(name: String, url: String)] = [
        ("grinning face", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Grinning%20face/3D/grinning_face_3d.png"),
        ("beaming face", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Beaming%20face%20with%20smiling%20eyes/3D/beaming_face_with_smiling_eyes_3d.png"),
        ("face with tears", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Face%20with%20tears%20of%20joy/3D/face_with_tears_of_joy_3d.png"),
        ("sparkles", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Sparkles/3D/sparkles_3d.png"),
        ("fire", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Fire/3D/fire_3d.png"),
        ("star", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Star/3D/star_3d.png"),
        ("red heart", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Red%20heart/3D/red_heart_3d.png"),
        ("fox", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Fox/3D/fox_3d.png"),
        ("cat", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Cat/3D/cat_3d.png"),
        ("dog", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Dog/3D/dog_3d.png")
    ]

    private let fluentFlat: [(name: String, url: String)] = [
        ("grinning face", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Grinning%20face/Color/grinning_face_color.png"),
        ("beaming face", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Beaming%20face%20with%20smiling%20eyes/Color/beaming_face_with_smiling_eyes_color.png"),
        ("face with tears", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Face%20with%20tears%20of%20joy/Color/face_with_tears_of_joy_color.png"),
        ("sparkles", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Sparkles/Color/sparkles_color.png"),
        ("fire", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Fire/Color/fire_color.png"),
        ("star", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Star/Color/star_color.png"),
        ("red heart", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Red%20heart/Color/red_heart_color.png"),
        ("fox", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Fox/Color/fox_color.png"),
        ("cat", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Cat/Color/cat_color.png"),
        ("dog", "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Dog/Color/dog_color.png")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                let columns = [GridItem(.adaptive(minimum: 64), spacing: 12)]
                LazyVGrid(columns: columns, spacing: 12) {
                    // Fluent 3D colorful
                    ForEach(Array(fluent.enumerated()), id: \.offset) { _, item in
                        RemoteEmojiButton(urlString: item.url) { img in onSelectImage(img) }
                    }
                    // Fluent flat color (2D)
                    ForEach(Array(fluentFlat.enumerated()), id: \.offset) { _, item in
                        RemoteEmojiButton(urlString: item.url) { img in onSelectImage(img) }
                    }
                    // Text glyphs afterwards
                    ForEach(palette, id: \.self) { emoji in
                        Button { onSelectText(emoji) } label: {
                            Text(emoji).font(.system(size: 36))
                                .frame(width: 64, height: 64)
                                .background(DS.Colors.paper)
                                .overlay(RoundedRectangle(cornerRadius: 0).stroke(DS.Colors.ink, lineWidth: 1))
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Choose Emoji")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { } } }
        }
    }
}

// Simple remote image loader button for Fluent Emoji (MIT)
private struct RemoteEmojiButton: View {
    let urlString: String
    let onImage: (UIImage) -> Void
    @State private var image: UIImage? = nil

    var body: some View {
        Button(action: { if let img = image { onImage(img) } }) {
            Group {
                if let img = image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                } else {
                    ProgressView()
                }
            }
            .frame(width: 64, height: 64)
            .background(DS.Colors.paper)
            .overlay(RoundedRectangle(cornerRadius: 0).stroke(DS.Colors.ink, lineWidth: 1))
        }
        .task {
            guard let url = URL(string: urlString) else { return }
            if let data = try? Data(contentsOf: url), let img = UIImage(data: data) {
                image = img
            }
        }
    }
}

// MARK: - Comments Sheet (mock, in-memory)

struct Comment: Identifiable, Equatable {
    let id: String
    let userId: String
    let episodeId: String
    var text: String
    var createdAt: Date
}

struct CommentsSheet: View {
    @EnvironmentObject var appState: AppState
    let postId: String
    @State private var input: String = ""

    var body: some View {
        VStack(spacing: 0) {
            List {
                ForEach(appState.postComments[postId] ?? []) { c in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("@you").font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Text(c.createdAt, style: .time).font(.caption2).foregroundStyle(.secondary)
                        }
                        Text(c.text)
                    }
                }
            }
            HStack(spacing: 8) {
                TextField("Add a comment…", text: $input)
                    .textFieldStyle(.roundedBorder)
                Button("Send") { send() }
                    .buttonStyle(DS.OutlineButtonStyle())
            }
            .padding(12)
            .background(DS.Colors.paper)
        }
        .presentationBackground(DS.Colors.paper)
    }

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        var arr = appState.postComments[postId] ?? []
        arr.append(Comment(id: UUID().uuidString, userId: "me", episodeId: postId, text: text, createdAt: .now))
        appState.postComments[postId] = arr
        if let idx = appState.userPosts.firstIndex(where: { $0.id == postId }) {
            appState.userPosts[idx].commentsCount += 1
        }
        input = ""
    }
}

// MARK: - Template Picker

struct TemplatePickerView: View {
    let selected: PageTemplate
    let onSelect: (PageTemplate) -> Void

    private let options: [PageTemplate] = [.single, .grid2x2, .grid2x3, .grid3x3]

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Templates").textCase(.uppercase)) {
                    ForEach(options) { option in
                        Button {
                            onSelect(option)
                        } label: {
                            HStack(spacing: 16) {
                                TemplateCardPreview(template: option)
                                    .frame(width: 88, height: 88)
                                Text(option.title)
                                    .foregroundStyle(DS.Colors.ink)
                                Spacer()
                                if option == selected { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Templates")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { onSelect(selected) } } }
        }
    }
}

struct TemplateCardPreview: View {
    let template: PageTemplate
    var body: some View {
        ZStack {
            DS.Colors.paper
                .overlay(RoundedRectangle(cornerRadius: 0).stroke(DS.Colors.ink, lineWidth: 1))
            TemplateGuidesOverlay(template: template)
                .padding(6)
        }
    }
}

enum DrawingTool { case pen }

// MARK: - Page Templates

enum PageTemplate: String, CaseIterable, Identifiable {
    case none
    case single // 1 panel (no guides)
    case grid2x2 // 4 panels
    case grid2x3 // 6 panels
    case grid3x3 // 9 panels

    var id: String { rawValue }
    var title: String {
        switch self {
        case .none: return "None"
        case .single: return "Single"
        case .grid2x2: return "Grid 2×2"
        case .grid2x3: return "Grid 2×3"
        case .grid3x3: return "Grid 3×3"
        }
    }
}

struct PencilCanvasView: UIViewRepresentable {
    var tool: DrawingTool

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.backgroundColor = .clear
        canvas.drawingPolicy = .anyInput
        updateTool(for: canvas)
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        updateTool(for: uiView)
    }

    private func updateTool(for canvas: PKCanvasView) {
        // Only pen remains; default to inking tool
        canvas.tool = PKInkingTool(.pen, color: .black, width: 5)
    }
}

// MARK: - Template Guides Overlay

struct TemplateGuidesOverlay: View {
    let template: PageTemplate

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            Path { path in
                switch template {
                case .none:
                    break
                case .single:
                    // no internal guides
                    break
                case .grid2x2:
                    // 2 columns, 2 rows
                    let col = w / 2
                    let row = h / 2
                    path.move(to: CGPoint(x: col, y: 0))
                    path.addLine(to: CGPoint(x: col, y: h))
                    path.move(to: CGPoint(x: 0, y: row))
                    path.addLine(to: CGPoint(x: w, y: row))
                case .grid2x3:
                    // 2 columns, 3 rows
                    let col = w / 2
                    let row = h / 3
                    path.move(to: CGPoint(x: col, y: 0))
                    path.addLine(to: CGPoint(x: col, y: h))
                    for i in 1..<3 {
                        let y = CGFloat(i) * row
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: w, y: y))
                    }
                case .grid3x3:
                    // 3 columns, 3 rows
                    let col = w / 3
                    let row = h / 3
                    for i in 1..<3 {
                        let x = CGFloat(i) * col
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: h))
                        let y = CGFloat(i) * row
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: w, y: y))
                    }
                }
            }
            .stroke(DS.Colors.ink, lineWidth: max(1, min(2, w * 0.004)))
        }
    }
}

// Bridge for PHPicker to SwiftUI action
final class UIPhotosPickerDelegateBridge: NSObject, PHPickerViewControllerDelegate {
    private let onImage: (UIImage?) -> Void
    init(onImage: @escaping (UIImage?) -> Void) { self.onImage = onImage }
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard !results.isEmpty else { onImage(nil); return }
        for r in results {
            if r.itemProvider.canLoadObject(ofClass: UIImage.self) {
                r.itemProvider.loadObject(ofClass: UIImage.self) { object, _ in
                    DispatchQueue.main.async { self.onImage(object as? UIImage) }
                }
            }
        }
    }
}

extension UIApplication {
    func topMostViewController(base: UIViewController? = UIApplication.shared.connectedScenes
        .compactMap { ($0 as? UIWindowScene)?.keyWindow }
        .first?.rootViewController) -> UIViewController? {
        if let nav = base as? UINavigationController { return topMostViewController(base: nav.visibleViewController) }
        if let tab = base as? UITabBarController, let selected = tab.selectedViewController { return topMostViewController(base: selected) }
        if let presented = base?.presentedViewController { return topMostViewController(base: presented) }
        return base
    }
}

struct EmojiSticker: Identifiable, Equatable {
    let id: UUID
    var emoji: String?
    var image: UIImage? = nil
    var position: CGPoint
    var scale: CGFloat
    var rotation: Angle
    var isSelected: Bool = false

    static func newRandom() -> EmojiSticker {
        let pool = ["◎", "◇", "★", "!!", "!?", "ハ", "ゴゴゴ"]
        return EmojiSticker(
            id: UUID(),
            emoji: pool.randomElement() ?? "★",
            position: CGPoint(x: 120, y: 120),
            scale: 1.0,
            rotation: .degrees(0),
            isSelected: true
        )
    }
}

struct BackgroundImage: Identifiable, Equatable {
    let id: UUID
    var image: UIImage
    var position: CGPoint
    var scale: CGFloat
    var rotation: Angle
    var size: CGSize
    var isSelected: Bool = false
}

struct BackgroundImageView: View {
    let bg: BackgroundImage
    var body: some View {
        Image(uiImage: bg.image)
            .resizable()
            .scaledToFit()
            .frame(width: bg.size.width, height: bg.size.height)
            .rotationEffect(bg.rotation)
            .scaleEffect(bg.scale)
            .padding(6)
            .overlay(
                Group { if bg.isSelected { RoundedRectangle(cornerRadius: 6).stroke(Color.red, lineWidth: 2) } }
            )
    }
}

struct EmojiStickerView: View {
    let sticker: EmojiSticker

    var body: some View {
        Group {
            if let img = sticker.image {
                Image(uiImage: img)
                    .resizable()
                    .frame(width: 64, height: 64)
            } else {
                Text(sticker.emoji ?? "★")
                    .font(.system(size: 64))
            }
        }
            .rotationEffect(sticker.rotation)
            .scaleEffect(sticker.scale)
            .padding(6)
            .overlay(
                Group {
                    if sticker.isSelected {
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.red, lineWidth: 2)
                    }
                }
            )
    }
}

// MARK: - Profile (Instagram-style)

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var user: User?
    @Published var posts: [UserPost] = []
    @Published var isFollowing: Bool = false
    @Published var isOwner: Bool = false

    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    func load(handle: String) async {
        let current = appState.authService.currentUser
        self.user = current
        self.isOwner = (current?.handle == handle) || handle == current?.handle || handle == "inkling"
        // Use in-memory posts authored by current user for demo
        self.posts = appState.userPosts
    }

    func toggleFollow() {
        isFollowing.toggle()
        if isFollowing { user?.followersCount += 1 } else { user?.followersCount = max(0, (user?.followersCount ?? 0) - 1) }
    }
}

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm: ProfileViewModel
    @State private var photoPickerDelegate: UIPhotosPickerDelegateBridge? = nil
    @State private var currentCoverIndex: Int = 0

    init() {
        _vm = StateObject(wrappedValue: ProfileViewModel(appState: AppState()))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text((appState.authService.currentUser?.handle ?? "@you").uppercased())
                    .font(.system(.title2, design: .rounded).weight(.black))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)

                ProfileCoverFrame(images: appState.profileCovers, onUpload: { presentPhotoPicker() })
                    .padding(.horizontal, 12)
            }
        }
        .background(DS.Colors.paper)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(destination: SettingsView().environmentObject(appState)) {
                    Image(systemName: "gearshape")
                }
            }
        }
        .task { await vm.load(handle: appState.authService.currentUser?.handle ?? "inkling") }
        .onAppear {
            if vm.user == nil {
                Task { await vm.load(handle: appState.authService.currentUser?.handle ?? "inkling") }
            }
        }
        .environmentObject(appState)
    }

    private func presentPhotoPicker() {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 0 // 0 = unlimited
        let picker = PHPickerViewController(configuration: config)
        let delegate = UIPhotosPickerDelegateBridge { image in
            guard let uiImage = image else { return }
            appState.profileCovers.append(uiImage)
        }
        self.photoPickerDelegate = delegate
        picker.delegate = delegate
        UIApplication.shared.topMostViewController()?.present(picker, animated: true)
    }
}

private struct ProfileHeader: View {
    let user: User?
    let isOwner: Bool
    let isFollowing: Bool
    let onFollow: () -> Void
    let onMessage: () -> Void
    let onEmail: () -> Void
    let onMore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 16) {
                ZStack {
                    Circle().stroke(DS.Colors.ink, lineWidth: 1)
                        .frame(width: 88, height: 88)
                    Image(systemName: "person.circle")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 72, height: 72)
                        .foregroundStyle(DS.Colors.ink)
                }

                Spacer()
                CountBlock(label: "Posts", value: user?.postsCount ?? 0)
                CountBlock(label: "Followers", value: user?.followersCount ?? 0)
                CountBlock(label: "Following", value: user?.followingCount ?? 0)
            }

            HStack(spacing: 6) {
                Text((user?.handle ?? "@you").uppercased())
                    .font(.system(.headline, design: .rounded).weight(.black))
                if user?.isVerified == true {
                    Image(systemName: "checkmark.seal.fill")
                        .imageScale(.small)
                }
            }

            if let name = user?.displayName { Text(name) }
            if let bio = user?.bio { Text(bio).foregroundStyle(.secondary) }
            if let link = user?.linkUrl, let url = URL(string: link) {
                Link(link, destination: url)
            }

            HStack(spacing: 8) {
                Button(isFollowing ? "Following" : "Follow", action: onFollow)
                    .buttonStyle(DS.PrimaryButtonStyle())
                Button("Message", action: onMessage).buttonStyle(DS.OutlineButtonStyle())
                Button("Email", action: onEmail).buttonStyle(DS.OutlineButtonStyle())
                Button(action: onMore) { Image(systemName: "ellipsis").rotationEffect(.degrees(90)) }
                    .buttonStyle(DS.IconButtonStyle(side: 40))
            }
        }
        .padding(.vertical, 12)
        .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 2))
    }
}

private struct CountBlock: View {
    let label: String
    let value: Int
    var body: some View {
        VStack { Text(short(value)).font(.headline.weight(.bold)); Text(label).font(.caption) }
            .frame(minWidth: 64)
            .accessibilityLabel("\(value) \(label)")
    }
}

private func short(_ n: Int) -> String {
    let num = Double(n)
    if n >= 1_000_000 { return String(format: "%.1fM", num/1_000_000) }
    if n >= 1_000 { return String(format: "%.1fk", num/1_000) }
    return String(n)
}

// removed HighlightsRow and tabs for a cleaner manga aesthetic

private struct ProfileGrid: View {
    let posts: [UserPost]
    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
    var body: some View {
        LazyVGrid(columns: columns, spacing: 2) {
            ForEach(posts) { post in
                if let url = post.imageURLs.first, let data = try? Data(contentsOf: url), let img = UIImage(data: data) {
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .aspectRatio(1, contentMode: .fill)
                            .clipped()
                            .background(DS.Colors.paper)
                            .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                        if post.imageURLs.count > 1 {
                            Image(systemName: "square.grid.2x2")
                                .padding(6)
                                .background(DS.Colors.paper.opacity(0.9))
                        }
                    }
                } else {
                    Rectangle().fill(DS.Colors.paper)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(Rectangle().stroke(DS.Colors.ink, lineWidth: 1))
                }
            }
        }
    }
}

private struct EmptyStateView: View {
    let text: String
    var body: some View { Text(text).foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 160) }
}

private struct ProfileCoverFrame: View {
    let images: [UIImage]
    let onUpload: () -> Void
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let aspect: CGFloat = 4/3
            let h = w * aspect
            ZStack {
                Rectangle().stroke(DS.Colors.ink, lineWidth: 2)
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 12) {
                        if images.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "photo")
                                Text("Upload Cover").font(.subheadline)
                            }
                            .frame(maxWidth: .infinity, minHeight: h - 28)
                        } else {
                            ForEach(Array(images.enumerated()), id: \.offset) { _, img in
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFit()
                                    .padding(.top, 4)
                                    .padding(.leading, 4)
                                    .padding(.trailing, 24)
                                    .padding(.bottom, 22)
                            }
                        }
                    }
                }

                Rectangle()
                    .stroke(DS.Colors.ink, lineWidth: 1)
                    .frame(width: 24, height: 24)
                    .position(x: w - 16, y: h - 16)
                VStack {
                    HStack {
                        Spacer()
                        Button(action: onUpload) { Image(systemName: "square.and.arrow.up") }
                            .buttonStyle(DS.IconButtonStyle(side: 40))
                    }
                    Spacer()
                }
                .padding(8)
            }
            .frame(height: h)
        }
        .frame(height: 240)
    }
}

// MARK: - Project Card

struct ProjectCardView: View {
    let project: Project

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PreviewFrame()
                .frame(maxWidth: .infinity)
                .aspectRatio(3/4, contentMode: .fit)

            VStack(alignment: .leading, spacing: 8) {
                Text(project.title)
                    .font(.headline)
                    .textCase(.uppercase)
                // Three guideline lines under the preview
                VStack(spacing: 10) {
                    line
                    line
                    line
                }
            }
        }
    }

    private var line: some View {
        Rectangle()
            .fill(DS.Colors.ink)
            .frame(height: 1)
            .opacity(0.8)
    }
}

struct PreviewFrame: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let tick: CGFloat = max(1, min(3, w * 0.01))
            let tickLen: CGFloat = max(6, w * 0.03)
            let cornerBox: CGFloat = max(10, min(28, w * 0.08))

            ZStack {
                // Outer frame
                Rectangle()
                    .stroke(DS.Colors.ink, lineWidth: 1)

                // Corner box (bottom-right, slightly inset)
                Rectangle()
                    .stroke(DS.Colors.ink, lineWidth: 1)
                    .frame(width: cornerBox, height: cornerBox)
                    .position(x: w - cornerBox/2 - 2, y: h - cornerBox/2 - 2)

                // Tick marks
                Canvas { ctx, size in
                    var path = Path()
                    let positions: [CGFloat] = [0.18, 0.38, 0.58, 0.78]
                    for p in positions {
                        let x = size.width * p
                        // top
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: tickLen))
                        // bottom
                        path.move(to: CGPoint(x: x, y: size.height))
                        path.addLine(to: CGPoint(x: x, y: size.height - tickLen))
                        let y = size.height * p
                        // left
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: tickLen, y: y))
                        // right
                        path.move(to: CGPoint(x: size.width, y: y))
                        path.addLine(to: CGPoint(x: size.width - tickLen, y: y))
                    }
                    ctx.stroke(path, with: .color(DS.Colors.ink), lineWidth: tick)
                }
            }
        }
    }
}

// Panel-style frame for feed single-image post to match Create box
struct FeedPanelCardView: View {
    let image: UIImage
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let tick: CGFloat = max(1, min(3, w * 0.004))
            let tickLen: CGFloat = max(8, w * 0.03)
            let cornerBox: CGFloat = max(12, min(28, w * 0.06))

            ZStack {
                Rectangle().stroke(DS.Colors.ink, lineWidth: 2)
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(.top, 4)
                    .padding(.leading, 4)
                    .padding(.trailing, cornerBox + 6)
                    .padding(.bottom, 26)
                    .clipped()

                Rectangle()
                    .stroke(DS.Colors.ink, lineWidth: 1)
                    .frame(width: cornerBox, height: cornerBox)
                    .position(x: w - cornerBox/2 - 6, y: geo.size.height - cornerBox/2 - 6)

                Canvas { ctx, size in
                    var path = Path()
                    let positions: [CGFloat] = [0.25, 0.5, 0.75]
                    for p in positions {
                        let x = size.width * p
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: tickLen))
                        path.move(to: CGPoint(x: x, y: size.height - cornerBox - 6))
                        path.addLine(to: CGPoint(x: x, y: size.height - cornerBox - 6 - tickLen))
                        let y = size.height * p
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: tickLen, y: y))
                        path.move(to: CGPoint(x: size.width, y: y))
                        path.addLine(to: CGPoint(x: size.width - tickLen, y: y))
                    }
                    ctx.stroke(path, with: .color(DS.Colors.ink), lineWidth: tick)
                }
            }
        }
    }
}

// MARK: - Manga Page Layout (panel above, ruled caption below)

struct MangaPageView<Panel: View, Caption: View>: View {
    @ViewBuilder var panel: Panel
    @ViewBuilder var caption: Caption

    var body: some View {
        GeometryReader { outer in
            let horizontalMargin: CGFloat = 12
            let widthMax = max(120, outer.size.width - horizontalMargin * 2)
            let heightMax = outer.size.height * 0.85 // fill more of the available space
            let aspect: CGFloat = 4.0/3.0 // height = width * aspect
            let widthFromHeight = heightMax / aspect
            let panelWidth = min(widthMax, widthFromHeight)
            let panelHeight = panelWidth * aspect

            VStack(spacing: 12) {
                PanelFrame { panel }
                    .frame(width: panelWidth, height: panelHeight)
                caption
            }
            .frame(width: outer.size.width, height: outer.size.height, alignment: .top)
        }
    }
}

struct PanelFrame<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let tick: CGFloat = max(1, min(3, w * 0.004))
            let tickLen: CGFloat = max(8, w * 0.03)
            let cornerBox: CGFloat = max(12, min(28, w * 0.06))

            ZStack {
                // Outer frame
                Rectangle().stroke(DS.Colors.ink, lineWidth: 2)

                // Slightly inset panel rectangle with subtle skew feel by padding at top-left
                content
                    .padding(.top, 4)
                    .padding(.leading, 4)
                    .padding(.trailing, cornerBox + 6)
                    .padding(.bottom, 26)
                    .clipped()

                // Corner registration box
                Rectangle()
                    .stroke(DS.Colors.ink, lineWidth: 1)
                    .frame(width: cornerBox, height: cornerBox)
                    .position(x: w - cornerBox/2 - 6, y: h - cornerBox/2 - 6)

                // Registration ticks around edges
                Canvas { ctx, size in
                    var path = Path()
                    let positions: [CGFloat] = [0.25, 0.5, 0.75]
                    for p in positions {
                        let x = size.width * p
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: tickLen))
                        path.move(to: CGPoint(x: x, y: size.height - cornerBox - 6))
                        path.addLine(to: CGPoint(x: x, y: size.height - cornerBox - 6 - tickLen))
                        let y = size.height * p
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: tickLen, y: y))
                        path.move(to: CGPoint(x: size.width, y: y))
                        path.addLine(to: CGPoint(x: size.width - tickLen, y: y))
                    }
                    ctx.stroke(path, with: .color(DS.Colors.ink), lineWidth: tick)
                }
            }
        }
    }
}

// MARK: - Ruled text area

struct RuledTextArea: View {
    @Binding var text: String
    var lines: Int = 3

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 12) {
                ForEach(0..<lines, id: \.self) { _ in
                    Rectangle()
                        .fill(DS.Colors.ink)
                        .frame(height: 1)
                        .opacity(0.5)
                }
            }
            .padding(.top, 18)

            TextEditor(text: $text)
                .font(.body)
                .foregroundStyle(DS.Colors.ink)
                .frame(minHeight: CGFloat(lines) * 24)
                .opacity(0.9)
                .scrollContentBackground(.hidden)
                .background(DS.Colors.paper)
        }
    }
}

// Caption overlay lines + editor anchored inside canvas bottom area
struct CaptionOverlay: View {
    @Binding var text: String
    var lines: Int = 3
    var body: some View {
        VStack {
            Spacer()
            ZStack(alignment: .topLeading) {
                VStack(spacing: 12) {
                    ForEach(0..<lines, id: \.self) { _ in
                        Rectangle()
                            .fill(DS.Colors.ink)
                            .frame(height: 1)
                            .opacity(0.5)
                    }
                }
                .padding(.top, 18)

                TextEditor(text: $text)
                    .font(.body)
                    .foregroundStyle(DS.Colors.ink)
                    .frame(minHeight: CGFloat(lines) * 24)
                    .opacity(0.9)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - Topic Chips

struct TopicChips: View {
    let topics: [String]
    @Binding var selected: Set<String>

    var body: some View {
        let columns = [GridItem(.adaptive(minimum: 100), spacing: 8)]
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(topics, id: \.self) { topic in
                let isSelected = selected.contains(topic)
                Text(topic)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isSelected ? DS.Colors.ink : DS.Colors.paper)
                    .foregroundStyle(isSelected ? DS.Colors.paper : DS.Colors.ink)
                    .overlay(RoundedRectangle(cornerRadius: 0).stroke(DS.Colors.ink, lineWidth: 1))
                    .onTapGesture {
                        if isSelected { selected.remove(topic) } else { selected.insert(topic) }
                    }
            }
        }
    }
}

#Preview {
    AppRootView()
}



