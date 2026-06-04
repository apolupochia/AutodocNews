//
//  AppNavigationController.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import UIKit

final class AppNavigationController: UINavigationController {
    
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return topViewController?.supportedInterfaceOrientations ?? .all
    }
    
    override var shouldAutorotate: Bool {
        return topViewController?.shouldAutorotate ?? true
    }
}
