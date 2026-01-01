# ArduPilot ROS 2 DDS Starter

Complete setup for ArduPilot and ROS 2 communication using DDS.
Includes SITL simulation, Gazebo integration, and Docker support.

[![ROS 2 Humble](https://img.shields.io/badge/ROS%202-Humble-blue)](https://docs.ros.org/en/humble/)
[![Ubuntu 22.04](https://img.shields.io/badge/Ubuntu-22.04-orange)](https://ubuntu.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![ArduPilot](https://img.shields.io/badge/ArduPilot-DDS-yellow)](https://ardupilot.org/)
[![Docker](https://img.shields.io/badge/Docker-supported-blue)](https://www.docker.com/)

---

## What You'll Build

A complete simulation environment where ROS 2 nodes communicate directly with ArduPilot through DDS.

```
┌─────────────────┐         ┌──────────────────┐         ┌─────────────────┐
│  ArduPilot SITL │◄───────►│  Micro-XRCE-DDS  │◄───────►│   ROS 2 Nodes   │
│    (Copter)     │   UDP   │      Agent       │   DDS   │   (Your Code)   │
└─────────────────┘         └──────────────────┘         └─────────────────┘
```

**After completing this setup, you can:**
- Access ArduPilot telemetry as ROS 2 topics
- Send commands to the drone from ROS 2 nodes
- Run autonomous flight scripts in simulation
- Visualize in Gazebo with full 3D physics (optional)

---

## Prerequisites

| Requirement | Specification |
|-------------|---------------|
| Operating System | Ubuntu 22.04 LTS |
| RAM | 8 GB minimum (16 GB for Gazebo) |
| Disk Space | 20 GB free |
| Internet | Required for installation |

---

## Installation

### Step 1 — Clone the Repository

```bash
git clone https://github.com/sidharthmohannair/ardupilot-ros2-dds-starter.git
cd ardupilot-ros2-dds-starter
```

### Step 2 — Choose Your Path

| Path | Best For | Time |
|------|----------|------|
| **Native** | Learning, development, debugging | ~30 min |
| **Docker** | Quick start, reproducible environment | ~5 min |

---

### Step 3A — Native Installation

Run each script in order. Each script is independent and can be re-run if needed.

```bash
# Install ROS 2 Humble
./setup/native/install_ros2.sh

# Install ArduPilot SITL + DDS dependencies
./setup/native/install_ardupilot.sh

# Optional: Install Gazebo for 3D simulation
./setup/native/install_gazebo.sh
```

Restart your terminal after installation completes.

> **Note:** Scripts are safe to re-run if interrupted. For best results, use a fresh Ubuntu 22.04 installation or VM. If scripts fail, follow the manual steps in the detailed guide.

> **Detailed guide:** [docs/01_native_setup.md](docs/01_native_setup.md)

---

### Step 3B — Docker Installation

```bash
cd setup/docker
docker compose up --build
```

This starts ArduPilot SITL, DDS Agent, and ROS 2 environment in containers.

> **Detailed guide:** [docs/02_docker_setup.md](docs/02_docker_setup.md)

---

## Step 4 — Verify Installation

Open **four terminals** and run the following:

**Terminal 1 — Start DDS Agent**
```bash
source /opt/ros/humble/setup.bash
source ~/ros2_ws/install/setup.bash
ros2 run micro_ros_agent micro_ros_agent udp4 --port 2019
```

**Terminal 2 — Start ArduPilot SITL**
```bash
cd ~/ros2_ws/src/ardupilot
./Tools/autotest/sim_vehicle.py -v ArduCopter --console --enable-DDS
```

**Terminal 3 — Check ROS 2 Topics**
```bash
source /opt/ros/humble/setup.bash
source ~/ros2_ws/install/setup.bash
ros2 topic list | grep /ap
```

You should see topics like:
```
/ap/battery/battery0
/ap/navsat/navsat0
/ap/pose/filtered
/ap/time
/ap/twist/filtered
```

**Terminal 4 — Monitor Drone Position**
```bash
source /opt/ros/humble/setup.bash
source ~/ros2_ws/install/setup.bash
ros2 topic echo /ap/pose/filtered
```

---

## Step 5 — First Flight

Run the example takeoff script:

```bash
source /opt/ros/humble/setup.bash
source ~/ros2_ws/install/setup.bash
ros2 run simtofly_control takeoff_node
```

The drone will:
1. Switch to GUIDED mode
2. Arm motors
3. Take off to 10 meters

> **Detailed guide:** [docs/03_first_flight.md](docs/03_first_flight.md)

---

## What's Next?

| Goal | Guide |
|------|-------|
| Add 3D visualization with Gazebo | [docs/04_gazebo_integration.md](docs/04_gazebo_integration.md) |
| Write custom control nodes | [docs/05_custom_nodes.md](docs/05_custom_nodes.md) |
| Fix common issues | [docs/troubleshooting.md](docs/troubleshooting.md) |

---

## Project Structure

<details>
<summary>Click to expand</summary>

```
ardupilot-ros2-dds-starter/
├── README.md
├── LICENSE
├── setup/
│   ├── native/
│   │   ├── install_ros2.sh
│   │   ├── install_ardupilot.sh
│   │   └── install_gazebo.sh
│   └── docker/
│       ├── Dockerfile
│       ├── docker-compose.yml
│       └── .env.example
├── config/
│   ├── dds_xrce_profile.xml
│   └── rviz/
│       └── default.rviz
├── ros2_ws/
│   └── src/
│       ├── simtofly_bringup/
│       │   └── launch/
│       │       ├── sitl.launch.py
│       │       └── sitl_gazebo.launch.py
│       └── simtofly_control/
│           └── simtofly_control/
│               ├── takeoff_node.py
│               └── velocity_control_node.py
└── docs/
    ├── 01_native_setup.md
    ├── 02_docker_setup.md
    ├── 03_first_flight.md
    ├── 04_gazebo_integration.md
    └── troubleshooting.md
```

</details>

---

## Tested Configuration

| Component | Version |
|-----------|---------|
| Ubuntu | 22.04 LTS |
| ROS 2 | Humble Hawksbill |
| Gazebo | Harmonic |
| ArduPilot | Copter 4.5+ |

---

## Troubleshooting

<details>
<summary><strong>No /ap topics visible</strong></summary>

Check that DDS Agent is running and SITL shows `DDS client connected`:
```bash
# Verify DDS Agent is listening
sudo netstat -ulnp | grep 2019

# Check SITL console for "DDS client: 0, connected: 1"
```

</details>

<details>
<summary><strong>DDS Agent won't start</strong></summary>

Port might be in use. Kill existing processes:
```bash
pkill micro_ros_agent
```

</details>

<details>
<summary><strong>Build fails with memory error</strong></summary>

Use single-threaded build:
```bash
colcon build --parallel-workers 1
```

</details>

> **More solutions:** [docs/troubleshooting.md](docs/troubleshooting.md)

---

## Contributing

Contributions are welcome. Please open an issue to discuss changes before submitting a pull request.

---

## Citation

If you use this project in academic work, please cite:

```bibtex
@software{nair2025ardupilot_ros2_dds,
  author = {Nair, Sidharth Mohan},
  title = {ArduPilot ROS 2 DDS Starter},
  year = {2025},
  url = {https://github.com/sidharthmohannair/ardupilot-ros2-dds-starter}
}
```

---

## License

MIT License. See [LICENSE](LICENSE) for details.

---

## Author

**Sidharth Mohan Nair**

[![GitHub](https://img.shields.io/badge/GitHub-sidharthmohannair-black?logo=github)](https://github.com/sidharthmohannair)

---

## Acknowledgments

- [ArduPilot](https://ardupilot.org/) — Open source autopilot
- [ROS 2](https://ros.org/) — Robot Operating System
- [Micro-XRCE-DDS](https://micro-xrce-dds.docs.eprosima.com/) — DDS bridge for embedded systems

---

<p align="center">
<strong>SimToFly</strong> — From Simulation to Real Flight
</p>
