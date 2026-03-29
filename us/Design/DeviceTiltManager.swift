//
//  DeviceTiltManager.swift
//  us
//
//  Created by Grant Rosario on 3/13/26.
//

import SwiftUI
import CoreMotion
import Combine

@MainActor
final class DeviceTiltManager: ObservableObject {
    static let shared = DeviceTiltManager()

    @Published private(set) var roll: Double = 0
    @Published private(set) var pitch: Double = 0

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    private var displayLink: CADisplayLink?

    private var targetRoll: Double = 0
    private var targetPitch: Double = 0

    private var rollVelocity: Double = 0
    private var pitchVelocity: Double = 0

    private init() {}

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        guard !motionManager.isDeviceMotionActive else { return }

        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0

        motionManager.startDeviceMotionUpdates(to: queue) { [weak self] motion, _ in
            guard let self, let motion else { return }

            let rawRoll = motion.attitude.roll
            let rawPitch = motion.attitude.pitch

            let clampedRoll = min(max(rawRoll, -0.6), 0.6)
            let clampedPitch = min(max(rawPitch, -0.6), 0.6)

            Task { @MainActor in
                self.targetRoll = clampedRoll
                self.targetPitch = clampedPitch
            }
        }

        startDisplayLink()
    }

    func stop() {
        if motionManager.isDeviceMotionActive {
            motionManager.stopDeviceMotionUpdates()
        }

        displayLink?.invalidate()
        displayLink = nil
    }

    private func startDisplayLink() {
        guard displayLink == nil else { return }

        let link = CADisplayLink(target: self, selector: #selector(step))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc
    private func step() {
        let stiffness = 0.10
        let damping = 0.82

        rollVelocity += (targetRoll - roll) * stiffness
        rollVelocity *= damping
        roll += rollVelocity

        pitchVelocity += (targetPitch - pitch) * stiffness
        pitchVelocity *= damping
        pitch += pitchVelocity
    }
}
