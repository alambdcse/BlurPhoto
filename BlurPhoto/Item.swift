//
//  Item.swift
//  BlurPhoto
//
//  Created by Md Khorshed Alam on 4/16/26.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
