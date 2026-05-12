import Foundation

struct StrokePoint {
    var x: Double
    var y: Double
}

struct StrokeTemplate: Identifiable, Codable {
    var id = UUID()
    var name: String
    var points: [PointData]
    
    struct PointData: Codable {
        var x: Double
        var y: Double
    }
    
    var strokePoints: [StrokePoint] {
        points.map { StrokePoint(x: $0.x, y: $0.y) }
    }
    
    init(name: String, points: [StrokePoint]) {
        self.name = name
        self.points = points.map { PointData(x: $0.x, y: $0.y) }
    }
}

class UnistrokeRecognizer {
    static let numPoints = 64
    static let squareSize = 250.0
    static let angleRange = 45.0 * .pi / 180.0
    static let angleStep = 2.0 * .pi / 180.0
    
    static func recognize(points rawPoints: [StrokePoint], templates: [StrokeTemplate]) -> (StrokeTemplate, Double)? {
        guard rawPoints.count > 10, !templates.isEmpty else { return nil }
        
        let points = normalize(points: rawPoints)
        
        var bestDistance = Double.infinity
        var bestTemplate: StrokeTemplate?
        
        for template in templates {
            let templatePoints = normalize(points: template.strokePoints)
            let distance = distanceAtBestAngle(points: points, template: templatePoints, a: -angleRange, b: angleRange, threshold: angleStep)
            
            if distance < bestDistance {
                bestDistance = distance
                bestTemplate = template
            }
        }
        
        guard let best = bestTemplate else { return nil }
        
        let halfDiagonal = 0.5 * sqrt(squareSize * squareSize + squareSize * squareSize)
        let score = 1.0 - (bestDistance / halfDiagonal)
        
        return (best, score)
    }
    
    static func normalize(points: [StrokePoint]) -> [StrokePoint] {
        let resampled = resample(points: points, n: numPoints)
        let radians = indicativeAngle(points: resampled)
        let rotated = rotateBy(points: resampled, radians: -radians)
        let scaled = scaleTo(points: rotated, size: squareSize)
        let translated = translateTo(points: scaled, point: StrokePoint(x: 0, y: 0))
        return translated
    }
    
    static func resample(points: [StrokePoint], n: Int) -> [StrokePoint] {
        let interval = pathLength(points: points) / Double(n - 1)
        var D: Double = 0.0
        var newPoints = [points[0]]
        var i = 1
        var currentPoints = points
        
        while i < currentPoints.count {
            let d = distance(p1: currentPoints[i-1], p2: currentPoints[i])
            if (D + d) >= interval {
                let qx = currentPoints[i-1].x + ((interval - D) / d) * (currentPoints[i].x - currentPoints[i-1].x)
                let qy = currentPoints[i-1].y + ((interval - D) / d) * (currentPoints[i].y - currentPoints[i-1].y)
                let q = StrokePoint(x: qx, y: qy)
                newPoints.append(q)
                currentPoints.insert(q, at: i)
                D = 0.0
            } else {
                D += d
            }
            i += 1
        }
        
        if newPoints.count == n - 1 {
            newPoints.append(points.last!)
        }
        return newPoints
    }
    
    static func indicativeAngle(points: [StrokePoint]) -> Double {
        let c = centroid(points: points)
        return atan2(c.y - points[0].y, c.x - points[0].x)
    }
    
    static func rotateBy(points: [StrokePoint], radians: Double) -> [StrokePoint] {
        let c = centroid(points: points)
        let cosR = cos(radians)
        let sinR = sin(radians)
        
        return points.map { p in
            let qx = (p.x - c.x) * cosR - (p.y - c.y) * sinR + c.x
            let qy = (p.x - c.x) * sinR + (p.y - c.y) * cosR + c.y
            return StrokePoint(x: qx, y: qy)
        }
    }
    
    static func scaleTo(points: [StrokePoint], size: Double) -> [StrokePoint] {
        let box = boundingBox(points: points)
        return points.map { p in
            let qx = p.x * (size / box.width)
            let qy = p.y * (size / box.height)
            return StrokePoint(x: qx, y: qy)
        }
    }
    
    static func translateTo(points: [StrokePoint], point: StrokePoint) -> [StrokePoint] {
        let c = centroid(points: points)
        return points.map { p in
            let qx = p.x + point.x - c.x
            let qy = p.y + point.y - c.y
            return StrokePoint(x: qx, y: qy)
        }
    }
    
    static func distanceAtBestAngle(points: [StrokePoint], template: [StrokePoint], a: Double, b: Double, threshold: Double) -> Double {
        let phi = 0.5 * (-1.0 + sqrt(5.0))
        var x1 = phi * a + (1.0 - phi) * b
        var f1 = distanceAtAngle(points: points, template: template, radians: x1)
        var x2 = (1.0 - phi) * a + phi * b
        var f2 = distanceAtAngle(points: points, template: template, radians: x2)
        
        var currentA = a
        var currentB = b
        
        while abs(currentB - currentA) > threshold {
            if f1 < f2 {
                currentB = x2
                x2 = x1
                f2 = f1
                x1 = phi * currentA + (1.0 - phi) * currentB
                f1 = distanceAtAngle(points: points, template: template, radians: x1)
            } else {
                currentA = x1
                x1 = x2
                f1 = f2
                x2 = (1.0 - phi) * currentA + phi * currentB
                f2 = distanceAtAngle(points: points, template: template, radians: x2)
            }
        }
        return min(f1, f2)
    }
    
    static func distanceAtAngle(points: [StrokePoint], template: [StrokePoint], radians: Double) -> Double {
        let newPoints = rotateBy(points: points, radians: radians)
        return pathDistance(pts1: newPoints, pts2: template)
    }
    
    static func pathDistance(pts1: [StrokePoint], pts2: [StrokePoint]) -> Double {
        var d = 0.0
        let count = min(pts1.count, pts2.count)
        for i in 0..<count {
            d += distance(p1: pts1[i], p2: pts2[i])
        }
        return d / Double(count)
    }
    
    static func pathLength(points: [StrokePoint]) -> Double {
        var d = 0.0
        for i in 1..<points.count {
            d += distance(p1: points[i-1], p2: points[i])
        }
        return d
    }
    
    static func distance(p1: StrokePoint, p2: StrokePoint) -> Double {
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        return sqrt(dx * dx + dy * dy)
    }
    
    static func centroid(points: [StrokePoint]) -> StrokePoint {
        var x = 0.0
        var y = 0.0
        for p in points {
            x += p.x
            y += p.y
        }
        return StrokePoint(x: x / Double(points.count), y: y / Double(points.count))
    }
    
    static func boundingBox(points: [StrokePoint]) -> (width: Double, height: Double) {
        var minX = Double.infinity
        var maxX = -Double.infinity
        var minY = Double.infinity
        var maxY = -Double.infinity
        
        for p in points {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        return (max(maxX - minX, 0.01), max(maxY - minY, 0.01)) // avoid div by 0
    }
}
