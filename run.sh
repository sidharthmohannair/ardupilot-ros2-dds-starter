#!/usr/bin/env bash
# Build and run ArduPilot SITL, the micro-ROS agent and ROS 2 in Docker.
# Author: Sidharth Mohan Nair
# v0.1.0 (2026-12-24): first version
# v0.2.0 (2026-12-24): square and map commands, fixed SITL address
# v0.3.0 (2026-12-27): choice of ROS 2 Humble or Jazzy
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

# The SITL image did not change in 0.2.0, so it keeps its version.
SITL_VERSION=0.1.0
ROS_VERSION=0.3.0
PREFIX=simtofly-dds
SITL_IMAGE="$PREFIX-sitl:$SITL_VERSION"

# ROS 2 version: humble (default) or jazzy. Not named ROS_DISTRO, because a ROS install on
# your computer sets that name.
SIMTOFLY_ROS=${SIMTOFLY_ROS:-humble}
case "$SIMTOFLY_ROS" in
    humble)
        BASE_IMAGE=ros:humble-ros-base-jammy@sha256:563e8d55945af6120d06e3744ab10e957fa82226851354e132cae234ef619f32
        AGENT_IMAGE=microros/micro-ros-agent@sha256:bca3642f7bf107c797b015a5857480340b8143465808b7d2efe2154d046dc335
        ;;
    jazzy)
        BASE_IMAGE=ros:jazzy-ros-base@sha256:72ddfbf080e5aa3f12270626523dbfd8f38a2becb494ef19d40850196bf33adb
        AGENT_IMAGE=microros/micro-ros-agent@sha256:8958fa178654a7f1e5052ec3797b94f7fdec1edd11d2949bb785c226dff214c4
        ;;
    *)
        echo "SIMTOFLY_ROS must be humble or jazzy, not '$SIMTOFLY_ROS'" >&2
        exit 1
        ;;
esac
ROS_IMAGE="$PREFIX-ros:$ROS_VERSION-$SIMTOFLY_ROS"

# If you change AGENT_IP or DOMAIN_ID, change docker/dds.parm too and rebuild.
NETWORK="$PREFIX-net"
SUBNET=172.30.57.0/24
AGENT_IP=172.30.57.10
SITL_IP=172.30.57.20
MAP_PORT=27561
DOMAIN_ID=57

BUILD_LIMITS=(--memory 4g --memory-swap 4g --cpu-period 100000 --cpu-quota 400000)
RUN_LIMITS=(--cpus 1 --memory 1g --memory-swap 1g --pids-limit 256)
SAFETY=(--cap-drop ALL --security-opt no-new-privileges)

usage() {
    cat <<USAGE
Usage: ./run.sh COMMAND

  build        Build the images (needs internet, slow the first time)
  build-ros    Build only the ROS 2 image, after changing a node
  up           Start the agent, SITL and the ROS 2 container
  status       Show the containers
  topics       List the /ap topics and services
  telemetry    Print live telemetry (Ctrl+C to stop)
  takeoff      GUIDED, arm, take off to 10 m, hover, land
  square       Take off, fly a 20 m square, land
  map          Show the address for a map program such as QGroundControl
  shell        Open a ROS 2 shell
  logs NAME    Show the log of: sitl, agent or ros
  down         Remove the containers and the network

ROS 2 Humble is the default. For Jazzy, put SIMTOFLY_ROS=jazzy before build, build-ros and up:
  SIMTOFLY_ROS=jazzy ./run.sh up
USAGE
}

# The classic builder is used because it applies the memory and CPU limits.
export DOCKER_BUILDKIT=0

build_ros() {
    docker build "${BUILD_LIMITS[@]}" --build-arg BASE_IMAGE="$BASE_IMAGE" \
        -f docker/ros.Dockerfile -t "$ROS_IMAGE" .
}

build() {
    docker build "${BUILD_LIMITS[@]}" -f docker/sitl.Dockerfile -t "$SITL_IMAGE" .
    build_ros
    docker pull "$AGENT_IMAGE"
}

start() {
    local name=$1
    shift
    docker run -d --init --name "$PREFIX-$name" --hostname "$name" --network "$NETWORK" \
        -e ROS_DOMAIN_ID="$DOMAIN_ID" "${RUN_LIMITS[@]}" "${SAFETY[@]}" "$@" >/dev/null
    echo "Started $PREFIX-$name"
}

up() {
    if docker network inspect "$NETWORK" >/dev/null 2>&1; then
        echo "Already started. Use './run.sh down' first for a fresh start." >&2
        exit 1
    fi
    # --internal: the containers cannot reach the internet or your local network
    docker network create --internal --subnet "$SUBNET" "$NETWORK" >/dev/null
    start agent --ip "$AGENT_IP" "$AGENT_IMAGE" udp4 --port 2019
    start sitl --ip "$SITL_IP" "$SITL_IMAGE" arducopter --model quad --speedup 1 \
        --serial0 "tcp:$MAP_PORT" --defaults /etc/sitl/copter.parm,/etc/sitl/dds.parm
    start ros "$ROS_IMAGE"
    echo "ROS 2 version: $SIMTOFLY_ROS"
}

down() {
    local name
    for name in ros sitl agent; do
        docker rm -f "$PREFIX-$name" >/dev/null 2>&1 && echo "Removed $PREFIX-$name" || true
    done
    docker network rm "$NETWORK" >/dev/null 2>&1 && echo "Removed $NETWORK" || true
}

in_ros() {
    local tty=()
    [ -t 0 ] && [ -t 1 ] && tty=(-it)
    docker exec "${tty[@]}" "$PREFIX-ros" "$@"
}

case "${1:-}" in
    build) build ;;
    build-ros) build_ros ;;
    up) up ;;
    down) down ;;
    status) docker ps -a --filter "name=^$PREFIX-" --format 'table {{.Names}}\t{{.Status}}' ;;
    topics) in_ros bash -c 'ros2 topic list | grep ^/ap; echo; ros2 service list | grep ^/ap' ;;
    telemetry) in_ros bash -c 'exec ros2 run simtofly_control telemetry_node' ;;
    takeoff) in_ros bash -c 'exec ros2 run simtofly_control takeoff_node' ;;
    square) in_ros bash -c 'exec ros2 run simtofly_control square_node' ;;
    map) echo "Connect with TCP, address $SITL_IP, port $MAP_PORT (this computer only)" ;;
    shell) in_ros bash ;;
    logs) docker logs "$PREFIX-${2:?Give a name: sitl, agent or ros}" ;;
    *) usage; [ -z "${1:-}" ] || exit 1 ;;
esac
