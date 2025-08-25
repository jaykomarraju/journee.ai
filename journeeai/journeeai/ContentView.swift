//
//  ContentView.swift
//  journeeai
//
//  Created by Jayanth Komarraju on 8/25/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var trips: [VacationTrip]
    @State private var showingCreateTrip = false
    
    var body: some View {
        NavigationView {
            VStack {
                if trips.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text("No Vacation Summaries Yet")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("Upload photos to create your first vacation summary")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button("Create First Summary") {
                            showingCreateTrip = true
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(trips) { trip in
                            NavigationLink(destination: TripDetailView(trip: trip)) {
                                TripRowView(trip: trip)
                            }
                        }
                        .onDelete(perform: deleteTrips)
                    }
                }
            }
            .navigationTitle("Vacation Summaries")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Trip") {
                        showingCreateTrip = true
                    }
                }
                
                if !trips.isEmpty {
                    ToolbarItem(placement: .navigationBarLeading) {
                        EditButton()
                    }
                }
            }
            .sheet(isPresented: $showingCreateTrip) {
                CreateTripView()
            }
        }
    }
    
    private func deleteTrips(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(trips[index])
            }
        }
    }
}
