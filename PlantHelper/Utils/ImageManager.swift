//
//  ImageManager.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import Foundation
import UIKit
import SwiftUI
import Combine

class ImageManager: ObservableObject {
    static let shared = ImageManager()
    
    private let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    
    private init() {}
    
    func saveImage(_ image: UIImage, for plantId: UUID) -> String? {
        let imageName = "\(plantId.uuidString).jpg"
        let imageURL = documentsDirectory.appendingPathComponent(imageName)
        
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            return nil
        }
        
        do {
            try imageData.write(to: imageURL)
            return imageName
        } catch {
            print("Error saving image: \(error)")
            return nil
        }
    }
    
    func loadImage(named imageName: String) -> UIImage? {
        let imageURL = documentsDirectory.appendingPathComponent(imageName)
        
        guard FileManager.default.fileExists(atPath: imageURL.path) else {
            return nil
        }
        
        return UIImage(contentsOfFile: imageURL.path)
    }
    
    func deleteImage(named imageName: String) {
        let imageURL = documentsDirectory.appendingPathComponent(imageName)
        
        do {
            try FileManager.default.removeItem(at: imageURL)
        } catch {
            print("Error deleting image: \(error)")
        }
    }
}

struct PlantImageView: View {
    let plant: Plant
    @State private var image: UIImage?
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 40))
                    .foregroundColor(plant.isHealthy ? .green : .red)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background((plant.isHealthy ? Color.green : Color.red).opacity(0.1))
            }
        }
        .onAppear {
            loadImage()
        }
    }
    
    private func loadImage() {
        guard let imageName = plant.imageName else { return }
        image = ImageManager.shared.loadImage(named: imageName)
    }
}
