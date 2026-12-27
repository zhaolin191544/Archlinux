// Critically damped spring: settles in about 250 ms without overshoot and
// stops ticking once it arrives. QtQuick's SpringAnimation advances in fixed
// 16 ms steps, which is visible on a 180 Hz screen.
import QtQuick

FrameAnimation {
    property real target: 0
    property real value: 0
    property real velocity: 0
    readonly property real omega: 22

    onTargetChanged: running = true

    onTriggered: {
        const dt = Math.min(frameTime, 0.05);
        const offset = value - target;
        const slope = velocity + omega * offset;
        const decay = Math.exp(-omega * dt);
        const next = (offset + slope * dt) * decay;
        velocity = slope * decay - omega * next;
        if (Math.abs(next) < 0.002 && Math.abs(velocity) < 0.05) {
            value = target;
            velocity = 0;
            running = false;
        } else {
            value = target + next;
        }
    }
}
