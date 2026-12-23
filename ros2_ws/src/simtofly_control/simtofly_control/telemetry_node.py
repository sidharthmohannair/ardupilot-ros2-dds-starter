"""Print one line of ArduPilot telemetry per second.

Author: Sidharth Mohan Nair
v0.1.0 (2026-12-24): first version
"""

import math

import rclpy
from ardupilot_msgs.msg import Status
from geometry_msgs.msg import PoseStamped, TwistStamped
from rclpy.executors import ExternalShutdownException
from rclpy.node import Node
from rclpy.qos import qos_profile_sensor_data
from sensor_msgs.msg import BatteryState, NavSatFix

MODE_NAMES = {0: 'STABILIZE', 3: 'AUTO', 4: 'GUIDED', 5: 'LOITER', 6: 'RTL', 9: 'LAND'}
STALE_AFTER_S = 3.0


class TelemetryNode(Node):
    def __init__(self):
        super().__init__('simtofly_telemetry')
        self.latest = {}
        topics = {
            'status': (Status, '/ap/status'),
            'pose': (PoseStamped, '/ap/pose/filtered'),
            'twist': (TwistStamped, '/ap/twist/filtered'),
            'battery': (BatteryState, '/ap/battery'),
            'navsat': (NavSatFix, '/ap/navsat'),
        }
        # ArduPilot publishes most topics as best effort. A default (reliable)
        # subscription would receive nothing from them.
        for key, (msg_type, topic) in topics.items():
            self.create_subscription(
                msg_type, topic, lambda msg, k=key: self.store(k, msg),
                qos_profile_sensor_data)
        self.create_timer(1.0, self.report)

    def store(self, key, msg):
        self.latest[key] = (self.get_clock().now(), msg)

    def fresh(self, key):
        """Return the last message, or None if it is missing or too old."""
        if key not in self.latest:
            return None
        received, msg = self.latest[key]
        age = (self.get_clock().now() - received).nanoseconds / 1e9
        return msg if age < STALE_AFTER_S else None

    def report(self):
        status, pose, twist, battery, navsat = (
            self.fresh(k) for k in ('status', 'pose', 'twist', 'battery', 'navsat'))
        if not any((status, pose, twist, battery, navsat)):
            self.get_logger().warning('No data from ArduPilot. Is SITL running?')
            return

        parts = []
        if status:
            parts.append(f"mode {MODE_NAMES.get(status.mode, status.mode)}")
            parts.append('ARMED' if status.armed else 'disarmed')
        else:
            parts.append('status --')
        parts.append(f"alt {pose.pose.position.z:.1f} m" if pose else 'alt --')
        if twist:
            v = twist.twist.linear
            parts.append(f"speed {math.sqrt(v.x**2 + v.y**2 + v.z**2):.1f} m/s")
        else:
            parts.append('speed --')
        parts.append(f"battery {battery.voltage:.1f} V" if battery else 'battery --')
        if navsat and navsat.status.status >= 0:
            parts.append(f"gps {navsat.latitude:.6f}, {navsat.longitude:.6f}")
        else:
            parts.append('gps --')
        self.get_logger().info(' | '.join(parts))


def main():
    rclpy.init()
    node = TelemetryNode()
    try:
        rclpy.spin(node)
    except (KeyboardInterrupt, ExternalShutdownException):
        pass
    finally:
        node.destroy_node()
        rclpy.try_shutdown()


if __name__ == '__main__':
    main()
