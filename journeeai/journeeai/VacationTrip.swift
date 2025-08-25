//
//  VacationTrip.swift
//  journeeai
//
//  Created by Jayanth Komarraju on 8/25/25.
//

import Foundation
import SwiftData

@Model
final class VacationTrip {
    var id: UUID
    var title: String
    var summary: String
    var createdDate: Date
    @Attribute(.externalStorage) var imageData: [Data]
    
    init(title: String, summary: String, imageData: [Data]) {
        self.id = UUID()
        self.title = title
        self.summary = summary
        self.createdDate = Date()
        self.imageData = imageData
    }
}
