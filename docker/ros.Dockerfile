# ROS 2 (Humble or Jazzy) with ardupilot_msgs and the simtofly_control package
# Author: Sidharth Mohan Nair
# v0.1.0 (2026-12-24): first version
# v0.3.0 (2026-12-27): ROS 2 version chosen by run.sh

# run.sh sets BASE_IMAGE. The base image sets ROS_DISTRO.
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

ARG ARDUPILOT_TAG=Copter-4.7.3
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends "ros-${ROS_DISTRO}-geographic-msgs" \
    && rm -rf /var/lib/apt/lists/*

# Message and service definitions from the same ArduPilot tag as SITL
RUN git clone --depth 1 --filter=blob:none --sparse --branch "${ARDUPILOT_TAG}" \
        https://github.com/ArduPilot/ardupilot.git /tmp/ardupilot \
    && git -C /tmp/ardupilot sparse-checkout set Tools/ros2/ardupilot_msgs \
    && mkdir -p /ros2_ws/src \
    && cp -r /tmp/ardupilot/Tools/ros2/ardupilot_msgs /ros2_ws/src/ \
    && rm -rf /tmp/ardupilot
WORKDIR /ros2_ws
RUN . "/opt/ros/${ROS_DISTRO}/setup.sh" \
    && MAKEFLAGS=-j4 colcon build --executor sequential --packages-select ardupilot_msgs \
        --cmake-args -DBUILD_TESTING=OFF

COPY ros2_ws/src/simtofly_control src/simtofly_control
RUN . "/opt/ros/${ROS_DISTRO}/setup.sh" \
    && colcon build --packages-select simtofly_control \
    && useradd --create-home ros

# Load ROS for "docker run" and for every "docker exec ... bash -c" command
RUN printf '. /opt/ros/$ROS_DISTRO/setup.bash\n. /ros2_ws/install/setup.bash\n' > /etc/ros_env.sh \
    && echo '. /etc/ros_env.sh' >> /home/ros/.bashrc
ENV BASH_ENV=/etc/ros_env.sh

USER ros
WORKDIR /home/ros
CMD ["sleep", "infinity"]
