"""Fly one simple flight: GUIDED, arm, take off, hover, land.

For simulation only. This node arms the motors without asking.

Author: Sidharth Mohan Nair
v0.1.0 (2026-12-24): first version
v0.2.0 (2026-12-24): flight task in its own method, so square_node can reuse the rest
"""

import sys
import time

import rclpy
from ardupilot_msgs.msg import Status
from ardupilot_msgs.srv import ArmMotors, ModeSwitch, Takeoff
from geometry_msgs.msg import PoseStamped
from rclpy.node import Node
from rclpy.qos import qos_profile_sensor_data
from rclpy.signals import SignalHandlerOptions
from std_srvs.srv import Trigger

# Copter flight mode numbers, from ArduCopter/mode.h
GUIDED = 4
LAND = 9


class FlightError(Exception):
    """A flight step failed or took too long."""


class TakenOver(FlightError):
    """Someone else changed the flight mode, so this node must not interfere."""


class TakeoffNode(Node):
    def __init__(self, name='simtofly_takeoff'):
        super().__init__(name)
        self.altitude = float(self.declare_parameter('altitude', 10.0).value)
        self.hover_time = float(self.declare_parameter('hover_time', 5.0).value)
        self.status = None
        self.height = None
        self.create_subscription(
            Status, '/ap/status', self.on_status, qos_profile_sensor_data)
        self.create_subscription(
            PoseStamped, '/ap/pose/filtered', self.on_pose, qos_profile_sensor_data)
        self.prearm = self.create_client(Trigger, '/ap/prearm_check')
        self.mode = self.create_client(ModeSwitch, '/ap/mode_switch')
        self.arm = self.create_client(ArmMotors, '/ap/arm_motors')
        self.takeoff = self.create_client(Takeoff, '/ap/experimental/takeoff')

    def on_status(self, msg):
        self.status = msg

    def on_pose(self, msg):
        self.height = msg.pose.position.z

    def call(self, client, request, timeout=5.0):
        """Call a service. Return the response, or None if there was no answer."""
        future = client.call_async(request)
        rclpy.spin_until_future_complete(self, future, timeout_sec=timeout)
        if not future.done():
            client.remove_pending_request(future)
            return None
        return future.result()

    def wait_for(self, condition, timeout, what):
        """Process messages until condition() is true."""
        deadline = time.monotonic() + timeout
        while not condition():
            if time.monotonic() > deadline:
                raise FlightError(f'Timed out after {timeout:.0f} s: {what}')
            rclpy.spin_once(self, timeout_sec=0.1)

    def pause(self, seconds):
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline:
            rclpy.spin_once(self, timeout_sec=0.1)

    def set_mode(self, mode, name, timeout=10.0):
        """Ask for a mode until /ap/status confirms it."""
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            self.call(self.mode, ModeSwitch.Request(mode=mode), timeout=2.0)
            self.pause(0.7)
            if self.status and self.status.mode == mode:
                self.get_logger().info(f'Mode is {name}')
                return
        raise FlightError(f'Could not switch to {name}')

    def check_settings(self):
        """Refuse bad values before anything is sent to the vehicle."""
        if not 1.0 <= self.altitude <= 50.0:
            raise FlightError('altitude must be between 1 and 50 m')

    def fly(self):
        log = self.get_logger()
        self.check_settings()

        log.info('Waiting for ArduPilot')
        for client in (self.prearm, self.mode, self.arm, self.takeoff):
            if not client.wait_for_service(timeout_sec=20.0):
                raise FlightError(
                    f'Service {client.srv_name} not found. Are SITL and the agent running?')
        self.wait_for(lambda: self.status is not None and self.height is not None,
                      20.0, 'no data on /ap/status or /ap/pose/filtered')
        if self.status.armed:
            raise FlightError('The vehicle is already armed. Not taking control.')

        # Switch first: the pre-arm check depends on the current mode, and GUIDED
        # also needs a position estimate.
        self.set_mode(GUIDED, 'GUIDED')

        log.info('Waiting for the pre-arm checks (GPS and EKF need some time)')
        deadline = time.monotonic() + 120.0
        while True:
            result = self.call(self.prearm, Trigger.Request())
            if result and result.success:
                break
            if time.monotonic() > deadline:
                raise FlightError('Pre-arm checks did not pass within 120 s')
            self.pause(1.0)
        log.info('Pre-arm checks passed')

        try:
            result = self.call(self.arm, ArmMotors.Request(arm=True))
            if result is not None and not result.result:
                raise FlightError('ArduPilot refused to arm')
            self.wait_for(lambda: self.status.armed, 5.0, 'motors did not arm')
            log.info('Armed')

            result = self.call(self.takeoff, Takeoff.Request(alt=self.altitude))
            if result is None or not result.status:
                raise FlightError('ArduPilot refused the takeoff')
            log.info(f'Taking off to {self.altitude:.1f} m')
            self.wait_for(lambda: self.height >= 0.95 * self.altitude,
                          30.0 + 2.0 * self.altitude, 'target height not reached')
            self.task()
        except TakenOver:
            raise
        except (FlightError, KeyboardInterrupt):
            log.error('Flight stopped early')
            self.land()
            raise
        self.land()

    def task(self):
        """What to do after reaching the target height. Other nodes can replace this."""
        log = self.get_logger()
        log.info(f'Reached {self.height:.1f} m, hovering for {self.hover_time:.0f} s')
        self.pause(self.hover_time)
        log.info(f'Height after hover: {self.height:.1f} m')

    def land(self):
        """Land and wait until ArduPilot disarms."""
        self.pause(0.6)
        if not self.status.armed:
            return
        self.set_mode(LAND, 'LAND')
        self.wait_for(lambda: not self.status.armed,
                      60.0 + 3.0 * self.altitude, 'vehicle did not land and disarm')
        self.get_logger().info(f'Landed and disarmed, height {self.height:.1f} m')


def run(node_class):
    # Keep ROS running after Ctrl+C, so the node can still land the vehicle.
    rclpy.init(signal_handler_options=SignalHandlerOptions.NO)
    node = node_class()
    code = 1
    try:
        node.fly()
        node.get_logger().info('Flight complete')
        code = 0
    except FlightError as error:
        node.get_logger().error(str(error))
    except KeyboardInterrupt:
        node.get_logger().error('Stopped by user')
        code = 130
    finally:
        node.destroy_node()
        rclpy.shutdown()
    sys.exit(code)


def main():
    run(TakeoffNode)


if __name__ == '__main__':
    main()
