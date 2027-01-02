# Setup guide

From an empty computer to a first simulated flight. There are also two short videos:
[ROS 2 Jazzy](https://youtu.be/l3JTQhmJG9Y) and [ROS 2 Humble](https://youtu.be/EuRZ5zRtqCY).

Author: Sidharth Mohan Nair. Version 0.1.0 (2026-12-24): first version.
Version 0.2.0 (2026-12-25): square flight, map view, ROS-only build.
Version 0.3.0 (2026-12-27): ROS 2 Jazzy. 2026-12-29: Jazzy video linked.
Version 0.4.0 (2027-01-02): optional Gazebo.

## 1. What you need

| Need | Detail |
|------|--------|
| Linux with Docker | Tested on Ubuntu 22.04 with Docker 29.1.3. Docker Compose is not needed |
| Memory | The build may use up to 4 GB, so have more than that free |
| Disk | About 10 GB free for the build |
| Internet | For the build only |

Check that Docker works for your user:

```bash
docker ps
```

If you see `permission denied`, add yourself to the `docker` group, then log out and in again.
Members of this group have root-level control of the computer.

```bash
sudo usermod -aG docker $USER
```

## 2. Get the code and build

```bash
git clone https://github.com/sidharthmohannair/ardupilot-ros2-dds-starter.git
cd ardupilot-ros2-dds-starter
```

Choose the ROS 2 version. For **Jazzy**, run this first. For **Humble**, skip it:

```bash
export SIMTOFLY_ROS=jazzy
```

Then build:

```bash
./run.sh build
```

The `export` line applies to the current terminal only. It matters for `build`, `build-ros`
and `up`. All other commands are the same for both versions.

To change the version later, stop the setup, set the version, then build and start again:

| Change to | Commands |
|-----------|----------|
| Jazzy | `./run.sh down`, `export SIMTOFLY_ROS=jazzy`, `./run.sh build`, `./run.sh up` |
| Humble | `./run.sh down`, `unset SIMTOFLY_ROS`, `./run.sh build`, `./run.sh up` |

This compiles ArduPilot Copter 4.7.3 with DDS, builds the ROS 2 package and downloads the
micro-ROS agent. It is slow the first time. If nothing changed, a second build takes seconds.

Sizes with Humble:

| Image | Size on disk |
|-------|--------------|
| `simtofly-dds-ros` | 1.15 GB |
| micro-ROS agent | 662 MB |
| `simtofly-dds-sitl` | 125 MB |

Docker also keeps the ArduPilot build layers (about 3 GB), so that later builds are fast.

## 3. Start

```bash
./run.sh up
./run.sh status
```

Three containers should be `Up`:

| Container | Job |
|-----------|-----|
| `simtofly-dds-agent` | Connects ArduPilot to ROS 2 |
| `simtofly-dds-sitl` | The simulated drone |
| `simtofly-dds-ros` | ROS 2 and the example nodes |

![Three containers running](images/1_start_status.png)

## 4. Check the connection

```bash
./run.sh topics
```

You should see 18 topics and 6 services. The ones used here are:

| Name | Type | Content |
|------|------|---------|
| `/ap/status` | topic | Mode and armed state |
| `/ap/pose/filtered` | topic | Position from home, z is height in metres |
| `/ap/twist/filtered` | topic | Speed |
| `/ap/battery` | topic | Battery voltage |
| `/ap/navsat` | topic | GPS position |
| `/ap/prearm_check` | service | Is the drone ready to arm in its current mode? |
| `/ap/mode_switch` | service | Change flight mode (GUIDED is 4, LAND is 9) |
| `/ap/arm_motors` | service | Arm or disarm |
| `/ap/experimental/takeoff` | service | Take off to a height in metres |

![List of topics and services](images/2_topics_services.png)

If the list is empty, wait a few seconds and try again.

## 5. First flight

Terminal 1, live telemetry:

```bash
./run.sh telemetry
```

Terminal 2, the flight:

```bash
./run.sh takeoff
```

Output from a test flight (time stamps removed):

```
Waiting for ArduPilot
Mode is GUIDED
Waiting for the pre-arm checks (GPS and EKF need some time)
Pre-arm checks passed
Armed
Taking off to 10.0 m
Reached 9.5 m, hovering for 5 s
Height after hover: 10.0 m
Mode is LAND
Landed and disarmed, height -0.0 m
Flight complete
```

Hovering at 10 m, with telemetry in the top terminal:

![Hovering at 10 m](images/3_flight_hover_10m.png)

Landed and disarmed:

![Flight complete](images/4_flight_complete.png)

After a fresh start, the pre-arm checks need about 40 seconds. The whole flight took about
80 seconds. Press Ctrl+C during the flight to land early.

The mode is changed before the pre-arm check on purpose. ArduPilot checks readiness for the
current mode, and GUIDED also needs a position estimate. A check done in STABILIZE can pass
while arming in GUIDED is still refused.

## 6. Try more

Open a ROS 2 shell:

```bash
./run.sh shell
```

Then, inside it:

```bash
ros2 topic echo --once /ap/geopose/filtered
ros2 topic hz /ap/pose/filtered
ros2 service call /ap/prearm_check std_srvs/srv/Trigger
ros2 run simtofly_control takeoff_node --ros-args -p altitude:=5.0 -p hover_time:=2.0
```

After changing a node in `ros2_ws/src/simtofly_control`, run `./run.sh build-ros`,
`./run.sh down` and `./run.sh up`. This does not compile ArduPilot again.

Most ArduPilot topics are sent as "best effort". In your own nodes, subscribe with
`qos_profile_sensor_data`. A default subscription receives nothing from them.

## 7. Fly a square

```bash
./run.sh square
```

The drone takes off to 10 m, flies a 20 m square and lands close to where it started
(0.5 m away in testing). The node sends
velocity commands to `/ap/cmd_vel` and corrects them with the position from
`/ap/pose/filtered`. If the commands stop, ArduPilot stops the drone after 3 seconds.

If someone else changes the flight mode during the square, for example from a map program,
the node stops and leaves the drone to them.

Size and speed can be changed from the ROS 2 shell:

```bash
ros2 run simtofly_control square_node --ros-args -p side:=30.0 -p speed:=2.0
```

## 8. Watch on a map (optional)

The normal start has no window of its own. A ground station program such as QGroundControl,
running on the same computer, can show the drone on a map.

1. Disconnect real drones from the program first, so you do not control the wrong one.
2. Start the setup with `./run.sh up`. `./run.sh map` prints the address.
3. In QGroundControl, open the application settings, then the communication links.
4. Add a link: type TCP, address `172.30.57.20`, port `27561`. Save and connect.
5. Run `./run.sh square` and watch.

![QGroundControl map with the path of the 20 m square flight](images/5_square_on_map.jpg)

Tested with QGroundControl 5.0.8. Menu names can differ in other versions.

ROS 2 still flies the drone over DDS. The map program uses a separate MAVLink connection.
No port is published, so other computers cannot connect.

## 9. Fly in Gazebo (optional)

Gazebo Harmonic shows the drone in 3D. ArduPilot, the agent and the ROS 2 programs stay the same.
Only the physics comes from Gazebo. Build the image once, after `./run.sh build`:

```bash
./run.sh build-gazebo
```

It downloads about 0.7 GB. The image has 1.29 GB. Have about 6 GB of disk free for the build.

Stop the normal start first, because both use the same names and network:

```bash
./run.sh down
./run.sh up-gazebo
./run.sh takeoff
./run.sh square
```

| Start | Window | Access to your screen |
|-------|--------|-----------------------|
| `./run.sh up-gazebo` | Yes, the camera follows the drone | Only the container `simtofly-dds-gazebo-window` |
| `./run.sh up-gazebo-headless` | No | None |

![The simulated Iris drone flying over the runway in Gazebo](images/6_gazebo_flight.jpg)

All other commands work as before, also `telemetry` and `map`. If you close the window, the
simulation keeps running. To open it again, use `down` and `up-gazebo`.

The window needs a local screen and the `xauth` program, which Ubuntu Desktop has. The
[README](../README.md#access-to-your-screen) explains what the window container can access.

For lidar, other vehicles or RViz, use the official
[ardupilot_gz](https://github.com/ArduPilot/ardupilot_gz).

## 10. Stop

```bash
./run.sh down
```

This removes all containers of this setup and their network. The images stay. To remove the two built
images as well:

```bash
docker rmi simtofly-dds-sitl:0.1.0 simtofly-dds-ros:0.3.0-humble
```

With Jazzy, the second name ends with `-jazzy`. The Gazebo image is `simtofly-dds-gazebo:0.4.0`.

## 11. Isolation and settings

| Setting | Value | Where |
|---------|-------|-------|
| Network | Private `172.30.57.0/24`, no internet, no published ports | `run.sh` |
| Agent address | `172.30.57.10`, UDP port 2019 | `run.sh` and `docker/dds.parm` |
| Simulator address for map programs | `172.30.57.20`, TCP port 27561 | `run.sh` |
| Gazebo addresses | `172.30.57.30`, window `172.30.57.31` | `run.sh` |
| ROS domain ID | 57 | `run.sh` and `docker/dds.parm` |
| Limits while running | 1 CPU and 1 GB memory per container, Gazebo and its window 4 CPUs and 2 GB each | `run.sh` |
| Limits while building | 4 CPUs and 4 GB memory | `run.sh` |

The agent address and domain ID must be the same in both files. Rebuild after changing them.

## 12. Troubleshooting

| Problem | Reason and fix |
|---------|----------------|
| `Already started` | The setup is running. Use `./run.sh down` for a fresh start |
| `No such container` | Run `./run.sh up` first |
| `Service /ap/prearm_check not found` | SITL and the agent are not connected. Look at `./run.sh status` and `./run.sh logs agent`, then use `down` and `up` |
| `No data from ArduPilot` | Same as above |
| `Pre-arm checks did not pass within 120 s` | Use `down` and `up`. A very busy computer can slow the simulation |
| `No local screen found` | There is no X11 screen, for example over SSH. Use `up-gazebo-headless` |
| `The window could not start` | The lines above it show the reason. The simulation still runs without the window |
| The Gazebo window is slow | No working graphics driver was found. Use `up-gazebo-headless` |
| Network error mentioning an overlapping address | Another network uses `172.30.57.0/24`. Change `SUBNET`, `AGENT_IP` and `SITL_IP` in `run.sh` and the address in `docker/dds.parm`, then rebuild |

The rows about the 120 s limit, a slow window and the network error did not happen in testing. They are listed as likely causes.
