# Setup guide

From an empty computer to a first simulated flight. There is also a [short video](https://youtu.be/EuRZ5zRtqCY).

Author: Sidharth Mohan Nair. Version 0.1.0 (2026-12-24): first version.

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
./run.sh build
```

This compiles ArduPilot Copter 4.7.3 with DDS, builds the ROS 2 package and downloads the
micro-ROS agent. It is slow the first time. If nothing changed, a second build takes seconds.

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

After changing a node in `ros2_ws/src/simtofly_control`, run `./run.sh build`,
`./run.sh down` and `./run.sh up`.

Most ArduPilot topics are sent as "best effort". In your own nodes, subscribe with
`qos_profile_sensor_data`. A default subscription receives nothing from them.

## 7. Stop

```bash
./run.sh down
```

This removes the three containers and their network. The images stay. To remove the two built
images as well:

```bash
docker rmi simtofly-dds-sitl:0.1.0 simtofly-dds-ros:0.1.0
```

## 8. Isolation and settings

| Setting | Value | Where |
|---------|-------|-------|
| Network | Private `172.30.57.0/24`, no internet, no published ports | `run.sh` |
| Agent address | `172.30.57.10`, UDP port 2019 | `run.sh` and `docker/dds.parm` |
| ROS domain ID | 57 | `run.sh` and `docker/dds.parm` |
| Limits while running | 1 CPU and 1 GB memory per container | `run.sh` |
| Limits while building | 4 CPUs and 4 GB memory | `run.sh` |

The agent address and domain ID must be the same in both files. Rebuild after changing them.

## 9. Troubleshooting

| Problem | Reason and fix |
|---------|----------------|
| `Already started` | The setup is running. Use `./run.sh down` for a fresh start |
| `No such container` | Run `./run.sh up` first |
| `Service /ap/prearm_check not found` | SITL and the agent are not connected. Look at `./run.sh status` and `./run.sh logs agent`, then use `down` and `up` |
| `No data from ArduPilot` | Same as above |
| `Pre-arm checks did not pass within 120 s` | Use `down` and `up`. A very busy computer can slow the simulation |
| Network error mentioning an overlapping address | Another network uses `172.30.57.0/24`. Change `SUBNET` and `AGENT_IP` in `run.sh` and the address in `docker/dds.parm`, then rebuild |

The last two rows did not happen in testing. They are listed as likely causes.
