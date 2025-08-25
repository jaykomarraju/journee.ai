//
//  ClaudeAPIService.swift
//  journeeai
//
//  Created by Jayanth Komarraju on 8/25/25.
//
import Foundation
import UIKit

class ClaudeAPIService {
    private let apiKey: String
    private let baseURL = "https://api.anthropic.com/v1/messages"
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    func generateVacationSummary(from images: [UIImage]) async throws -> String {
        let base64Images = images.compactMap { image in
            image.jpegData(compressionQuality: 0.7)?.base64EncodedString()
        }
        
        guard !base64Images.isEmpty else {
            throw APIError.noValidImages
        }
        
        let content = buildMessageContent(with: base64Images)
        let requestBody = ClaudeRequest(
            model: "claude-3-5-sonnet-20241022",
            maxTokens: 1000,
            messages: [
                ClaudeMessage(role: "user", content: content)
            ]
        )
        
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkError("Invalid response type")
        }
        
        // Enhanced error handling with response details
        if !(200...299 ~= httpResponse.statusCode) {
            let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
            print("API Error - Status Code: \(httpResponse.statusCode)")
            print("API Error - Response: \(errorMessage)")
            throw APIError.networkError("API returned status \(httpResponse.statusCode): \(errorMessage)")
        }
        
        do {
            let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)
            
            guard let textContent = claudeResponse.content.first?.text else {
                throw APIError.noContent
            }
            
            return textContent
        } catch let decodingError as DecodingError {
            let responseString = String(data: data, encoding: .utf8) ?? "Unable to decode response"
            print("Decoding Error: \(decodingError)")
            print("Response Data: \(responseString)")
            throw APIError.networkError("Failed to decode response: \(decodingError.localizedDescription)")
        }
    }
    
    private func buildMessageContent(with base64Images: [String]) -> [ContentBlock] {
        var content: [ContentBlock] = []
        
        // Add text prompt
        content.append(ContentBlock(
            type: "text",
            text: """
            Please analyze these vacation photos and create a comprehensive summary of this trip. Include:
            
            1. What locations or destinations appear to be visited
            2. What activities or experiences are shown
            3. The overall mood and atmosphere of the trip
            4. Any notable highlights or special moments captured
            5. A creative title for this vacation
            
            Write this as an engaging travel summary that captures the essence of the journey.
            """,
            source: nil
        ))
        
        // Add images
        for base64Image in base64Images {
            content.append(ContentBlock(
                type: "image",
                text: nil,
                source: ImageSource(
                    type: "base64",
                    mediaType: "image/jpeg",
                    data: base64Image
                )
            ))
        }
        
        return content
    }
}

// MARK: - Data Models

struct ClaudeRequest: Codable {
    let model: String
    let maxTokens: Int
    let messages: [ClaudeMessage]
    
    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case messages
    }
}

struct ClaudeMessage: Codable {
    let role: String
    let content: [ContentBlock]
}

struct ContentBlock: Codable {
    let type: String
    let text: String?
    let source: ImageSource?
}

struct ImageSource: Codable {
    let type: String
    let mediaType: String
    let data: String
    
    enum CodingKeys: String, CodingKey {
        case type
        case mediaType = "media_type"
        case data
    }
}

struct ClaudeResponse: Codable {
    let content: [ResponseContent]
}

struct ResponseContent: Codable {
    let text: String
}

enum APIError: Error, LocalizedError {
    case invalidResponse
    case noValidImages
    case noContent
    case networkError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid response from server"
        case .noValidImages:
            return "No valid images found"
        case .noContent:
            return "No content in response"
        case .networkError(let message):
            return "Network error: \(message)"
        }
    }
}
