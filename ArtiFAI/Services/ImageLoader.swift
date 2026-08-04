//
//  ImageLoader.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import UIKit

enum ImageLoader {
    // cache: filename -> URL (root)
    private static var rootIndex: [String: URL]?
    private static let rootIndexLock = NSLock()
    private static let imageCache = NSCache<NSString, UIImage>()

    static func configureCacheLimits(countLimit: Int = 200) {
        imageCache.countLimit = max(1, countLimit)
    }

    static func loadBundleImage(relativePath: String) -> UIImage? {
        let rel = relativePath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rel.isEmpty, let baseURL = Bundle.main.resourceURL else { return nil }
        let relKey = normalize(rel) as NSString

        if let cached = imageCache.object(forKey: relKey) {
            return cached
        }

        // 1) prova path “come da TSV” (subdir + filename)
        let directURL = baseURL.appendingPathComponent(rel)
        if FileManager.default.fileExists(atPath: directURL.path) {
            if let img = UIImage(contentsOfFile: directURL.path) {
                imageCache.setObject(img, forKey: relKey)
                return img
            }
        }

        // 2) fallback: prova a cercare lo stesso filename nella ROOT del bundle
        let filename = (rel as NSString).lastPathComponent
        let filenameKey = normalize(filename) as NSString
        if let cached = imageCache.object(forKey: filenameKey) {
            imageCache.setObject(cached, forKey: relKey)
            return cached
        }

        if let url = rootURL(forNormalizedFilename: normalize(filename)) {
            if let img = UIImage(contentsOfFile: url.path) {
                imageCache.setObject(img, forKey: filenameKey)
                imageCache.setObject(img, forKey: relKey)
                return img
            }
        }

        return nil
    }

    static func prefetchBundleImage(relativePath: String) {
        _ = loadBundleImage(relativePath: relativePath)
    }

    private static func rootURL(forNormalizedFilename filename: String) -> URL? {
        rootIndexLock.lock()
        defer { rootIndexLock.unlock() }
        if rootIndex == nil {
            rootIndex = buildRootIndex()
        }
        return rootIndex?[filename]
    }

    private static func buildRootIndex() -> [String: URL] {
        var map: [String: URL] = [:]
        let exts = ["jpg","jpeg","png","JPG","JPEG","PNG"]
        for ext in exts {
            let urls = Bundle.main.urls(forResourcesWithExtension: ext, subdirectory: nil) ?? []
            for u in urls {
                map[normalize(u.lastPathComponent)] = u
            }
        }
        return map
    }

    private static func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
         .precomposedStringWithCanonicalMapping
         .lowercased()
    }
}
