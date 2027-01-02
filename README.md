# ArduPilot ROS 2 DDS Starter with Docker

[![Build test](https://github.com/sidharthmohannair/ardupilot-ros2-dds-starter/actions/workflows/build-test.yml/badge.svg?branch=main)](https://github.com/sidharthmohannair/ardupilot-ros2-dds-starter/actions/workflows/build-test.yml)

![ArduPilot and ROS 2 over native DDS](docs/images/banner.png)

**Works with ROS 2 Humble and ROS 2 Jazzy.**

Fly a simulated ArduPilot drone from ROS 2, without MAVROS. Everything runs in Docker.

Version 0.4.0 (2027-01-02). Part of the SimToFly series.

![ArduPilot SITL, micro-ROS agent and ROS 2 nodes](docs/images/architecture.png)

ArduPilot has a DDS client built in. The micro-ROS agent connects it to ROS 2, so the
drone appears as normal ROS 2 topics and services under `/ap`.

## Videos

| ROS 2 Jazzy: 3 mistakes to avoid (3 min 20 s) | ROS 2 Humble: first takeoff (2 min 18 s) |
|---|---|
| [![Watch the video: ArduPilot and ROS 2 Jazzy, 3 mistakes to avoid](docs/images/video_thumbnail_jazzy.jpg)](https://youtu.be/l3JTQhmJG9Y) | [![Watch the video: drone takeoff with DDS in Docker](docs/images/video_thumbnail.png)](https://youtu.be/EuRZ5zRtqCY) |
| Setup, flying with plain `ros2` commands, QoS, pre-arm check, `frame_id`, and a square flight on the map | Setup, telemetry and takeoff. Recorded with version 0.1.0, the commands are the same |

![Telemetry and takeoff node with the drone hovering at 10 m](docs/images/3_flight_hover_10m.png)

Telemetry (top) and the takeoff node (bottom), with the simulated drone hovering at 10 m.

## Quick start

You need Linux and Docker. ROS 2 and ArduPilot are not installed on your computer, so you
can use either version without changing your Ubuntu. Choose one:

| | ROS 2 Humble | ROS 2 Jazzy |
|---|---|---|
| Supported until | May 2027 | May 2029 |
| Choose it if | Your project uses Humble | You start a new project |

### ROS 2 Jazzy

```bash
git clone https://github.com/sidharthmohannair/ardupilot-ros2-dds-starter.git
cd ardupilot-ros2-dds-starter
export SIMTOFLY_ROS=jazzy
./run.sh build
./run.sh up
./run.sh takeoff
./run.sh down
```

The `export` line applies to the current terminal only. In a new terminal, run it again
before `build`, `build-ros` or `up`.

### ROS 2 Humble (default)

```bash
git clone https://github.com/sidharthmohannair/ardupilot-ros2-dds-starter.git
cd ardupilot-ros2-dds-starter
./run.sh build
./run.sh up
./run.sh takeoff
./run.sh down
```

The first build compiles ArduPilot. It took 5 to 6 minutes on a GitHub test computer and can take
much longer on a slower computer or connection. For each step explained, see the
[setup guide](docs/setup_guide.md).

## Optional: fly in Gazebo

The same programs can fly the drone in Gazebo Harmonic, a 3D simulator. Nothing above changes
if you do not use it. Run `./run.sh build` first, then:

```bash
./run.sh build-gazebo
./run.sh up-gazebo
./run.sh takeoff
./run.sh square
./run.sh down
```

`up-gazebo` opens a window and the camera follows the drone. Without a screen, or if you do not
want to give access to it, use `./run.sh up-gazebo-headless` instead.

![The simulated Iris drone flying over the runway in Gazebo](docs/images/6_gazebo_flight.jpg)

### Access to your screen

A window can only open if its container may use your screen. This is how it is kept small:

| | `up` and `up-gazebo-headless` | `up-gazebo` |
|---|---|---|
| Screen and graphics card | No access | Only the container `simtofly-dds-gazebo-window` |
| Simulation, ArduPilot, agent, ROS 2 | No access | No access |
| `xhost +` | Never used | Never used |

- The window container gets a copy of your screen key that only your user can read.
- When you close the window or run `./run.sh down`, the container and the key copy are deleted.
- While the window is open, a program inside that container could in theory see your other
  windows and key presses. This is how X11 works for every program. Use the headless start if
  you do not want this.

### This or the official ardupilot_gz?

[ardupilot_gz](https://github.com/ArduPilot/ardupilot_gz) is the official project for ArduPilot,
ROS 2 and Gazebo. Use it for lidar, mazes, rovers, several vehicles or RViz. This repository is
smaller: no ROS 2 or Gazebo install on your computer, fixed versions, and two ready programs for
a first flight. The Gazebo image uses the official
[ArduPilot plugin and Iris model](https://github.com/ArduPilot/ardupilot_gazebo).

## What is included

| Part | Purpose |
|------|---------|
| `run.sh` | Build, start, use and remove the setup |
| `docker/` | Dockerfiles and the ArduPilot DDS parameters |
| `docker/gazebo.Dockerfile`, `docker/gazebo/` | Optional Gazebo image with the official ArduPilot plugin |
| `telemetry_node` | Prints mode, armed state, height, speed, battery and GPS once per second |
| `takeoff_node` | GUIDED, pre-arm check, arm, take off to 10 m, hover, land |
| `square_node` | Take off, fly a 20 m square with velocity commands, land |
| Map view (optional) | Watch the drone in a program such as QGroundControl, see the [guide](docs/setup_guide.md#8-watch-on-a-map-optional) |
| `.github/workflows/build-test.yml` | Builds everything from zero on GitHub and flies the takeoff and the square, with Humble and with Jazzy |
| `docs/setup_guide.md` | Setup, first flight, settings and troubleshooting |

## Tested

| | ROS 2 Humble | ROS 2 Jazzy |
|---|---|---|
| Full build from zero | Passed | Passed |
| 18 topics and 6 services | Passed | Passed |
| Takeoff to 10 m and landing | Passed | Passed |
| 20 m square | Passed | Passed |

These tests ran on GitHub Actions computers (Ubuntu 24.04, x86-64) on 2026-12-26.

| Component | Version |
|-----------|---------|
| ArduPilot | Copter 4.7.3 |
| Micro-XRCE-DDS-Gen | 4.7.1 |
| ROS 2 | Humble or Jazzy |
| micro-ROS agent | Humble or Jazzy image, fixed by digest in `run.sh` |

More tests with ROS 2 Humble, on one laptop (Ubuntu 22.04, x86-64, Docker 29.1.3) on
2026-12-24 and 2026-12-25:

| Test | Result |
|------|--------|
| Topics and services visible in ROS 2 | 18 topics, 6 services |
| Takeoff to 10 m and landing, each from a fresh start | 3 of 3 flights |
| 20 m square at 10 m height | Passed, landed 0.5 m from the start |
| Second flight without a restart | Passed |
| Ctrl+C during the climb, and during the square | The drone landed and disarmed |
| Map view in QGroundControl 5.0.8, same computer | Connected on TCP port 27561 and showed the whole square |
| Flight mode changed by someone else during the square | The node stops and does not interfere |
| Agent not running | The node stops with a clear error after 20 s |

More tests with ROS 2 Jazzy, on the same laptop on 2026-12-28:

| Test | Result |
|------|--------|
| Telemetry node | Passed |
| Takeoff, velocity command and landing with plain `ros2` commands | Passed |
| Map view in QGroundControl 5.0.8, same computer | Showed the whole 20 m square |
| Ctrl+C during the square | The drone landed and disarmed |

Gazebo (optional), on the same laptop with AMD graphics on 2027-01-02:

| Test | Result |
|------|--------|
| Takeoff and square with a window, ROS 2 Jazzy | Passed, at real-time speed |
| Takeoff and square without a window, ROS 2 Jazzy | Passed. Gazebo also showed the drone at 10.2 m and at the square corners |
| Takeoff without a window, ROS 2 Humble | Passed |
| Ctrl+C during the square, ROS 2 Humble | The drone landed and disarmed |
| Window closed during a flight | The flight continued, the container and the key copy were deleted |
| No screen | Stops with a clear message before starting anything |

The square flight in QGroundControl:

![QGroundControl map with the path of the 20 m square flight](docs/images/5_square_on_map.jpg)

Height during one recorded takeoff test:

![Height over time for a takeoff to 10 m and landing](docs/images/flight_height.png)

## Not tested or not included

- Real drones. This is for simulation only: the takeoff and square nodes arm
  the motors without asking.
- ARM computers such as Raspberry Pi, and Docker Desktop on Windows or macOS.
- Other ArduPilot versions. Names differ between them: Copter 4.5.7 has no DDS takeoff service.
- ROS 2 versions other than Humble and Jazzy.
- Gazebo with an NVIDIA card: not tested. It needs extra Docker tools, so NVIDIA cards are skipped.
- The Gazebo window on other graphics cards or without one, where it may be slow.
- Sensors such as cameras or lidar in Gazebo.
- A native install, and a comparison with MAVROS.

ArduPilot names its takeoff service `/ap/experimental/takeoff`, so it may change in a later release.

## References

- [ArduPilot: ROS 2](https://ardupilot.org/dev/docs/ros2.html)
- [ArduPilot 4.7.3: AP_DDS](https://github.com/ArduPilot/ardupilot/tree/Copter-4.7.3/libraries/AP_DDS)
- [ArduPilot: ROS 2 with Gazebo](https://ardupilot.org/dev/docs/ros2-gazebo.html)
- [Gazebo Harmonic](https://gazebosim.org/docs/harmonic)
- [micro-ROS agent](https://github.com/micro-ROS/micro-ROS-Agent/tree/humble)
- [ROS 2 Humble](https://docs.ros.org/en/humble/) and [ROS 2 Jazzy](https://docs.ros.org/en/jazzy/)

## License

The files in this repository use the [MIT License](LICENSE). ArduPilot is downloaded during
the build and has its own license (GPL-3.0). So is the optional ArduPilot plugin for Gazebo (LGPL-3.0).

## Author

Sidharth Mohan Nair, [GitHub](https://github.com/sidharthmohannair)
