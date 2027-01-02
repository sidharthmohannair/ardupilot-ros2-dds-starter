# Changelog

Author: Sidharth Mohan Nair

## 0.4.0 - 2027-01-02

Added
- Optional Gazebo Harmonic: `build-gazebo`, `up-gazebo` with a window and `up-gazebo-headless`
  without one. The existing takeoff and square programs fly in it over DDS.
- Only the window container can use the screen and the graphics card. Its copy of the screen key
  is deleted when the window stops.
- The GitHub test also flies both programs in Gazebo without a window.

Not changed
- `build`, `up` and the flight programs. No new build is needed if you do not use Gazebo.

## 0.3.0 - 2026-12-27

Added
- ROS 2 Jazzy as an option: `SIMTOFLY_ROS=jazzy`. Humble stays the default.
- The GitHub test builds and flies both versions.

Changed
- The ROS 2 image name now ends with the ROS 2 version. After updating from 0.2.0, run
  `./run.sh build-ros` once.

Also since 0.2.0
- 2026-12-25: GitHub Actions test that builds everything from zero and flies the takeoff and the square.
  It runs when the code on `main` changes, not for documentation changes. README badge added.
- 2026-12-27: Docker added to the README heading.
- 2026-12-29: ROS 2 Jazzy video added. Telemetry, map view and Ctrl+C tested with Jazzy on 2026-12-28.
- 2026-12-29: Architecture picture shows Humble or Jazzy.

## 0.2.0 - 2026-12-25

Added
- `square_node` and `./run.sh square`: takeoff, 20 m square with velocity commands, landing.
- `./run.sh map`: address for a map program such as QGroundControl (TCP port 27561).
- Screenshot of the square flight in QGroundControl.
- `./run.sh build-ros`: build only the ROS 2 image.
- README banner, architecture diagram, flight height chart, video link and planned work.

Changed
- The simulator has a fixed address, `172.30.57.20`. ArduPilot and its image did not change.

## 0.1.0 - 2026-12-24

Added
- Docker setup: ArduPilot Copter 4.7.3 SITL with DDS, micro-ROS agent, ROS 2 Humble.
- `run.sh` to build, start, use and remove the setup.
- `telemetry_node` and `takeoff_node` in the `simtofly_control` package.
- Setup guide with screenshots, and MIT license file.

Changed
- README rewritten. It now lists only files that exist and results that were tested.

Removed
- README sections about native install scripts, Gazebo, RViz, velocity control and
  extra guides. These files never existed in the repository.

## 2026-01-01

- Initial commit with a README only.
