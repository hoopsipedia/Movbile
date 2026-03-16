import Foundation
import Combine

/// Dependency Injection container that wires all services and view models.
@MainActor
final class AppDependencies: ObservableObject {
    // MARK: - Services
    let networkService: NetworkServiceProtocol
    let authService: AuthServiceProtocol
    let audioService: AudioServiceProtocol
    let transcriptionService: TranscriptionServiceProtocol
    let auditorService: AuditorServiceProtocol
    let storageService: StorageServiceProtocol
    let offlineCacheService: OfflineCacheServiceProtocol

    // MARK: - View Models
    let authViewModel: AuthViewModel
    let projectViewModel: ProjectViewModel
    let listenerViewModel: ListenerViewModel
    let auditorViewModel: AuditorViewModel
    let closerViewModel: CloserViewModel

    init() {
        let config = AppConfig.load()

        // Services
        self.networkService = NetworkService(config: config)
        self.authService = AuthService(config: config, networkService: networkService)
        self.audioService = AudioService()
        self.transcriptionService = TranscriptionService(
            config: config,
            networkService: networkService
        )
        self.auditorService = AuditorService(
            config: config,
            networkService: networkService
        )
        self.storageService = StorageService(config: config, networkService: networkService)
        self.offlineCacheService = OfflineCacheService()

        // View Models
        self.authViewModel = AuthViewModel(authService: authService)
        self.projectViewModel = ProjectViewModel(
            networkService: networkService,
            storageService: storageService
        )
        self.listenerViewModel = ListenerViewModel(
            audioService: audioService,
            transcriptionService: transcriptionService,
            offlineCacheService: offlineCacheService
        )
        self.auditorViewModel = AuditorViewModel(auditorService: auditorService)
        self.closerViewModel = CloserViewModel(
            networkService: networkService,
            auditorService: auditorService
        )
    }
}
