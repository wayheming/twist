import Testing
@testable import TwistCore

@Test func detectsDominantAxisPose() {
    #expect(Pose.detect(SIMD3(0, 0, 1)) == .faceUp)
    #expect(Pose.detect(SIMD3(0.1, 0, -0.98)) == .faceDown)
    #expect(Pose.detect(SIMD3(-0.9, 0.2, 0.1)) == .left)
    #expect(Pose.detect(SIMD3(0.95, 0, 0)) == .right)
    #expect(Pose.detect(SIMD3(0, 0.8, 0.3)) == .forward)
    #expect(Pose.detect(SIMD3(0, -1, 0)) == .back)
}

@Test func ambiguousTiltHasNoPose() {
    #expect(Pose.detect(SIMD3(0.6, 0, 0.6)) == nil)   // 45° — жодна вісь не домінує
    #expect(Pose.detect(SIMD3(0, 0, 0)) == nil)
}
