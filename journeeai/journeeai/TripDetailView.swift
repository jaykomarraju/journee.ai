//
//  TripDetailView.swift
//  journeeai
//
//  Created by Jayanth Komarraju on 8/25/25.
//
import SwiftUI

struct TripDetailView: View {
    let trip: VacationTrip
    @State private var selectedImageIndex: Int?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Trip Info Header
                VStack(alignment: .leading, spacing: 8) {
                    Text(trip.title)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    HStack {
                        Label(trip.createdDate.formatted(date: .abbreviated, time: .omitted),
                              systemImage: "calendar")
                        
                        Spacer()
                        
                        Label("\(trip.imageData.count) photos",
                              systemImage: "photo")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
                
                // Photo Grid
                if !trip.imageData.isEmpty {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 8) {
                        ForEach(Array(trip.imageData.enumerated()), id: \.offset) { index, imageData in
                            if let image = UIImage(data: imageData) {
                                Button(action: { selectedImageIndex = index }) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 110, height: 110)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Color(.systemGray4), lineWidth: 0.5)
                                        )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                }
                
                // Summary Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Trip Summary")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text(trip.summary)
                        .font(.body)
                        .lineSpacing(4)
                }
                .padding(.top, 8)
                
                Spacer()
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: Binding(
            get: { selectedImageIndex.map { ImageViewerItem(index: $0) } },
            set: { _ in selectedImageIndex = nil }
        )) { item in
            ImageViewer(
                images: trip.imageData.compactMap { UIImage(data: $0) },
                initialIndex: item.index,
                onDismiss: { selectedImageIndex = nil }
            )
        }
    }
}

struct ImageViewerItem: Identifiable {
    let id = UUID()
    let index: Int
}

struct ImageViewer: View {
    let images: [UIImage]
    let initialIndex: Int
    let onDismiss: () -> Void
    
    @State private var currentIndex: Int
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    
    init(images: [UIImage], initialIndex: Int, onDismiss: @escaping () -> Void) {
        self.images = images
        self.initialIndex = initialIndex
        self.onDismiss = onDismiss
        self._currentIndex = State(initialValue: initialIndex)
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            TabView(selection: $currentIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, image in
                    GeometryReader { geometry in
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .scaleEffect(scale)
                            .offset(offset)
                            .gesture(
                                SimultaneousGesture(
                                    MagnificationGesture()
                                        .onChanged { value in
                                            scale = max(1.0, min(value, 4.0))
                                        },
                                    DragGesture()
                                        .onChanged { value in
                                            if scale > 1.0 {
                                                offset = value.translation
                                            }
                                        }
                                        .onEnded { _ in
                                            if scale <= 1.0 {
                                                offset = .zero
                                            }
                                        }
                                )
                            )
                            .onTapGesture(count: 2) {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    if scale > 1.0 {
                                        scale = 1.0
                                        offset = .zero
                                    } else {
                                        scale = 2.0
                                    }
                                }
                            }
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            
            VStack {
                HStack {
                    Button("Done") {
                        onDismiss()
                    }
                    .foregroundColor(.white)
                    .padding()
                    
                    Spacer()
                    
                    Text("\(currentIndex + 1) of \(images.count)")
                        .foregroundColor(.white)
                        .padding()
                }
                
                Spacer()
            }
        }
        .onChange(of: currentIndex) { _, _ in
            scale = 1.0
            offset = .zero
        }
    }
}
