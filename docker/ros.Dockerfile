# ROS 2 Humble with ardupilot_msgs and the simtofly_control package
# Author: Sidharth Mohan Nair
# v0.1.0 (2026-12-24): first version

FROM ros:humble-ros-base-jammy@sha256:563e8d55945af6120d06e3744ab10e957fa82226851354e132cae234ef619f32

ARG ARDUPILOT_TAG=Copter-4.7.3
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends ros-humble-geographic-msgs \
    && rm -rf /var/lib/apt/lists/*

# Message and service definitions from the same ArduPilot tag as SITL
RUN git clone --depth 1 --filter=blob:none --sparse --branch "${ARDUPILOT_TAG}" \
        https://github.com/ArduPilot/ardupilot.git /tmp/ardupilot \
    && git -C /tmp/ardupilot sparse-checkout set Tools/ros2/ardupilot_msgs \
    && mkdir -p /ros2_ws/src \
    && cp -r /tmp/ardupilot/Tools/ros2/ardupilot_msgs /ros2_ws/src/ \
    && rm -rf /tmp/ardupilot
WORKDIR /ros2_ws
RUN . /opt/ros/humble/setup.sh \
    && MAKEFLAGS=-j4 colcon build --executor sequential --packages-select ardupilot_msgs \
        --cmake-args -DBUILD_TESTING=OFF

COPY ros2_ws/src/simtofly_control src/simtofly_control
RUN . /opt/ros/humble/setup.sh \
    && colcon build --packages-select simtofly_control \
    && useradd --create-home --uid 1000 ros

# Load ROS for "docker run" and for every "docker exec ... bash -c" command
RUN printf '. /opt/ros/humble/setup.bash\n. /ros2_ws/install/setup.bash\n' > /etc/ros_env.sh \
    && echo '. /etc/ros_env.sh' >> /home/ros/.bashrc
ENV BASH_ENV=/etc/ros_env.sh

USER ros
WORKDIR /home/ros
CMD ["sleep", "infinity"]
