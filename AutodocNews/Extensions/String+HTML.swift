//
//  Untitled.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import UIKit

// MARK: - HTML Converter
extension String {
    func htmlToAttributedString(font: UIFont, color: UIColor) -> NSAttributedString? {
        guard let data = self.data(using: .utf8) else { return nil }
        
        let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
            .documentType: NSAttributedString.DocumentType.html,
            .characterEncoding: String.Encoding.utf8.rawValue
        ]
        
        guard let attrStr = try? NSMutableAttributedString(data: data, options: options, documentAttributes: nil) else {
            return nil
        }
        
        let range = NSRange(location: 0, length: attrStr.length)
        attrStr.addAttribute(.font, value: font, range: range)
        attrStr.addAttribute(.foregroundColor, value: color, range: range)
        
        return attrStr
    }
}
