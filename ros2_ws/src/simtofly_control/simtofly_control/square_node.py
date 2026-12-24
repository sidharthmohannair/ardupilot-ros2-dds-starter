"""Take off, fly a square with velocity commands, land.

For simulation only. This node arms the motors without asking.

Author: Sidharth Mohan Nair
v0.2.0 (2026-12-24): first version
"""

import math

from geometry_msgs.msg import TwistStamped
from simtofly_control.takeoff_node import FlightError, TakenOver, TakeoffNode, run

REACHED_M = 0.5


class SquareNode(TakeoffNode):
    def __init__(self):
        super().__init__('simtofly_square')
        self.side = float(self.declare_parameter('side', 20.0).value)
        self.speed = float(self.declare_parameter('speed', 3.0).value)
        self.position = None
        self.velocity = self.create_publisher(TwistStamped, '/ap/cmd_vel', 10)

    def check_settings(self):
        super().check_settings()
        if not 5.0 <= self.side <= 100.0 or not 0.5 <= self.speed <= 5.0:
            raise FlightError('side must be 5 to 100 m and speed 0.5 to 5 m/s')

    def on_pose(self, msg):
        super().on_pose(msg)
        self.position = (msg.pose.position.x, msg.pose.position.y)

    def send_velocity(self, east, north, up):
        msg = TwistStamped()
        msg.header.stamp = self.get_clock().now().to_msg()
        # In the "map" frame, x is east, y is north and z is up.
        msg.header.frame_id = 'map'
        msg.twist.linear.x = east
        msg.twist.linear.y = north
        msg.twist.linear.z = up
        self.velocity.publish(msg)

    def go_to(self, east, north, timeout):
        """Steer towards a point. Full speed far away, slower when close."""
        def reached():
            dx, dy = east - self.position[0], north - self.position[1]
            distance = math.hypot(dx, dy)
            if distance < REACHED_M:
                return True
            speed = min(self.speed, distance)
            climb = max(-1.0, min(1.0, self.altitude - self.height))
            self.send_velocity(speed * dx / distance, speed * dy / distance, climb)
            self.pause(0.1)
            if self.status.mode != self.flight_mode:
                raise TakenOver('The flight mode was changed by someone else. Leaving control to them.')
            return False
        self.wait_for(reached, timeout, 'corner not reached')

    def task(self):
        log = self.get_logger()
        self.flight_mode = self.status.mode
        log.info(f'Flying a {self.side:.0f} m square at up to {self.speed:.1f} m/s')
        x, y, s = *self.position, self.side
        corners = [(x, y + s), (x + s, y + s), (x + s, y), (x, y)]
        for number, (east, north) in enumerate(corners, 1):
            self.go_to(east, north, 20.0 + 3.0 * s / self.speed)
            log.info(f'Corner {number} of 4, height {self.height:.1f} m')
        self.send_velocity(0.0, 0.0, 0.0)
        self.pause(2.0)


def main():
    run(SquareNode)


if __name__ == '__main__':
    main()
