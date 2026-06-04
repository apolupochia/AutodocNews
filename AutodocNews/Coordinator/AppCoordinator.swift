//
//  AppCoordinator.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import UIKit


protocol Coordinator {
    func start()
}

final class AppCoordinator: Coordinator {
    private let window: UIWindow
    private let navigationController: AppNavigationController

    init(window: UIWindow) {
        self.window = window
        self.navigationController = AppNavigationController()
    }

    func start() {
        let networkService = NetworkService()
        let feedViewModel = NewsFeedViewModel(networkService: networkService)
        let feedVC = NewsFeedViewController(viewModel: feedViewModel)
        
        feedVC.coordinator = self
        
        navigationController.viewControllers = [feedVC]
        navigationController.navigationBar.prefersLargeTitles = true
        navigationController.navigationBar.tintColor = .label
        
        window.rootViewController = navigationController
        window.makeKeyAndVisible()
    }
}

// MARK: - NewsFeedCoordinatorDelegate
extension AppCoordinator: NewsFeedCoordinatorDelegate {
    
    func showGallery(imageUrls: [String], startIndex: Int, onDismiss: @escaping (Int) -> Void) {
        let fullScreenVC = FullScreenGalleryViewController(imageUrls: imageUrls, startIndex: startIndex)
        fullScreenVC.modalPresentationStyle = .fullScreen
        fullScreenVC.modalTransitionStyle = .crossDissolve
        
        fullScreenVC.onDismiss = onDismiss
        
        navigationController.present(fullScreenVC, animated: true)
    }
    
    func showShareSheet(url: URL, sourceView: UIView) {
        let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = sourceView
            popover.sourceRect = CGRect(x: sourceView.bounds.midX, y: sourceView.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        
        navigationController.present(activityVC, animated: true)
    }
}
