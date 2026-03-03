//
//  AutoCoverCrop.swift
//  us
//
//  Created by Grant Rosario on 2/10/26.
//

//import UIKit
//
//enum AutoCoverCrop {
//    /// Returns a normalized rect (0...1) that center-crops the image
//    /// to match the given aspect (width/height), without any user edits.
//    static func centerCrop(for data: Data, aspect: CGFloat) -> Event.CoverCrop? {
//        guard let img = UIImage(data: data) else { return nil }
//        return centerCrop(imageSize: img.size, aspect: aspect)
//    }
//
//    static func centerCrop(imageSize: CGSize, aspect: CGFloat) -> Event.CoverCrop {
//        let w = imageSize.width
//        let h = imageSize.height
//        guard w > 0, h > 0, aspect > 0 else {
//            return Event.CoverCrop(x: 0, y: 0, width: 1, height: 1)
//        }
//
//        // Desired crop ratio is aspect = cropW / cropH
//        // Compute the largest centered crop that fits inside the image.
//        let imageAspect = w / h
//
//        var cropW: CGFloat
//        var cropH: CGFloat
//
//        if imageAspect > aspect {
//            // Image is wider than desired -> clamp width
//            cropH = h
//            cropW = h * aspect
//        } else {
//            // Image is taller than desired -> clamp height
//            cropW = w
//            cropH = w / aspect
//        }
//
//        let x = (w - cropW) / 2
//        let y = (h - cropH) / 2
//
//        // Normalize to 0...1
//        return Event.CoverCrop(
//            x: Double(x / w),
//            y: Double(y / h),
//            width: Double(cropW / w),
//            height: Double(cropH / h)
//        )
//    }
//}

