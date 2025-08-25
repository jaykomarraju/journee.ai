//
//  CreateTripView.swift
//  journeeai
//
//  Created by Jayanth Komarraju on 8/25/25.
//
import SwiftUI
import PhotosUI
import SwiftData

struct CreateTripView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedImages: [PhotosPickerItem] = []
    @State private var loadedImages: [UIImage] = []
    @State private var apiKey: String = ""
    @State private var isGenerating = false
    @State private var generatedSummary = ""
    @State private var tripTitle = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // API Key Section
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Claude API Key")
                            .font(.headline)
                        
                        SecureField("Enter your Claude API key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.default)
                            .autocorrectionDisabled()
                        
                        Text("Get your API key from console.anthropic.com")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    // Image Selection Section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Select Photos")
                            .font(.headline)
                        
                        PhotosPicker(
                            selection: $selectedImages,
                            maxSelectionCount: 10,
                            matching: .images
                        ) {
                            HStack {
                                Image(systemName: "photo.on.rectangle.angled")
                                Text("Choose Photos")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        
                        if !loadedImages.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(Array(loadedImages.enumerated()), id: \.offset) { index, image in
                                        Image(uiImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 80, height: 80)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .onTapGesture {
                                                removeImage(at: index)
                                            }
                                            .overlay(
                                                Button(action: { removeImage(at: index) }) {
                                                    Image(systemName: "xmark.circle.fill")
                                                        .foregroundColor(.white)
                                                        .background(Color.black.opacity(0.6))
                                                        .clipShape(Circle())
                                                }
                                                .padding(4),
                                                alignment: .topTrailing
                                            )
                                    }
                                }
                                .padding(.horizontal)
                            }
                            
                            Text("\(loadedImages.count) photo(s) selected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // Generate Summary Button
                    Button(action: generateSummary) {
                        HStack {
                            if isGenerating {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text(isGenerating ? "Generating..." : "Generate Summary")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(canGenerate ? Color.green : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                    .disabled(!canGenerate || isGenerating)
                    
                    // Summary Section
                    if !generatedSummary.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Trip Title")
                                .font(.headline)
                            
                            TextField("Enter trip title", text: $tripTitle)
                                .textFieldStyle(.roundedBorder)
                                .autocorrectionDisabled()
                            
                            Text("Generated Summary")
                                .font(.headline)
                            
                            ScrollView {
                                Text(generatedSummary)
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .frame(maxHeight: 200)
                            
                            Button("Save Trip") {
                                saveTripSummary()
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(tripTitle.isEmpty ? Color.gray : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                            .disabled(tripTitle.isEmpty)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("New Vacation Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedImages) { _, newItems in
                loadImages(from: newItems)
            }
            .alert("Error", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private var canGenerate: Bool {
        !apiKey.isEmpty && !loadedImages.isEmpty
    }
    
    private func loadImages(from items: [PhotosPickerItem]) {
        Task {
            var images: [UIImage] = []
            
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    images.append(image)
                }
            }
            
            await MainActor.run {
                self.loadedImages = images
            }
        }
    }
    
    private func removeImage(at index: Int) {
        loadedImages.remove(at: index)
        selectedImages.remove(at: index)
    }
    
    private func generateSummary() {
        isGenerating = true
        
        Task {
            do {
                let service = ClaudeAPIService(apiKey: apiKey)
                let summary = try await service.generateVacationSummary(from: loadedImages)
                
                await MainActor.run {
                    self.generatedSummary = summary
                    self.isGenerating = false
                    
                    // Auto-generate a title from the first line of summary
                    let lines = summary.components(separatedBy: .newlines)
                    if let firstLine = lines.first, !firstLine.isEmpty {
                        self.tripTitle = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
                        if self.tripTitle.count > 50 {
                            self.tripTitle = String(self.tripTitle.prefix(50)) + "..."
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    self.isGenerating = false
                    self.alertMessage = error.localizedDescription
                    self.showingAlert = true
                }
            }
        }
    }
    
    private func saveTripSummary() {
        let imageDataArray = loadedImages.compactMap { $0.jpegData(compressionQuality: 0.8) }
        
        let newTrip = VacationTrip(
            title: tripTitle,
            summary: generatedSummary,
            imageData: imageDataArray
        )
        
        modelContext.insert(newTrip)
        dismiss()
    }
}
