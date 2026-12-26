# Changelog

Author: Sidharth Mohan Nair

## Unreleased

- 2026-12-25: GitHub Actions test that builds everything from zero and flies the takeoff and the square.
  It runs when the code on `main` changes, not for documentation changes. README badge added.
- 2026-12-27: Docker added to the README heading.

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
