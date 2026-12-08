import Foundation

/// How a surface changes a tire against plain dirt.
struct SurfaceGrip: Equatable {
    /// Multiplies the tire's friction.
    var grip: Double
    /// Multiplies rolling resistance.
    var rolling: Double
    /// Drag on the vehicle per grounded wheel, per second, in proportion to speed:
    /// a wheel carrying load `N` feels `drag · N / g · v` backwards.
    var drag: Double

    static let dirt = SurfaceGrip(grip: 1, rolling: 1, drag: 0)

    init(
        grip: Double,
        rolling: Double,
        drag: Double
    ) {
        self.grip = grip
        self.rolling = rolling
        self.drag = drag
    }
}
