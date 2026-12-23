# ArduPilot Copter SITL with DDS
# Author: Sidharth Mohan Nair
# v0.1.0 (2026-12-24): first version

FROM ubuntu:22.04@sha256:f8094bc50f643efc04935a4bc01e4050c7e117cfaefc6653c8215aa876f7762f AS builder

ARG ARDUPILOT_TAG=Copter-4.7.3
ARG DDS_GEN_TAG=v4.7.1
ARG BUILD_JOBS=4
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential ca-certificates default-jdk-headless git \
        python3 python3-dev python3-pip python3-setuptools \
    && pip3 install --no-cache-dir empy==3.3.4 pexpect lxml future \
    && rm -rf /var/lib/apt/lists/*

# Code generator that ArduPilot needs when DDS is enabled
RUN git clone --depth 1 --recurse-submodules --shallow-submodules \
        --branch "${DDS_GEN_TAG}" \
        https://github.com/ArduPilot/Micro-XRCE-DDS-Gen.git /opt/dds-gen \
    && cd /opt/dds-gen \
    && ./gradlew --no-daemon assemble
ENV PATH="/opt/dds-gen/scripts:${PATH}"

# Only the submodules that the SITL build needs
RUN git clone --depth 1 --branch "${ARDUPILOT_TAG}" \
        https://github.com/ArduPilot/ardupilot.git /opt/ardupilot
WORKDIR /opt/ardupilot
RUN git submodule update --init --recursive --depth 1 \
        modules/waf modules/mavlink modules/DroneCAN \
        modules/Micro-XRCE-DDS-Client modules/Micro-CDR modules/lwip \
        modules/littlefs
RUN ./waf configure --board sitl --enable-DDS --disable-tests
RUN ./waf -j"${BUILD_JOBS}" copter \
    && strip build/sitl/bin/arducopter

FROM ubuntu:22.04@sha256:f8094bc50f643efc04935a4bc01e4050c7e117cfaefc6653c8215aa876f7762f

RUN useradd --create-home --uid 1000 sitl
COPY --from=builder /opt/ardupilot/build/sitl/bin/arducopter /usr/local/bin/arducopter
COPY --from=builder /opt/ardupilot/Tools/autotest/default_params/copter.parm /etc/sitl/copter.parm
COPY docker/dds.parm /etc/sitl/dds.parm

USER sitl
WORKDIR /home/sitl
CMD ["arducopter", "--model", "quad", "--speedup", "1", "--serial0", "tcp:0", \
     "--defaults", "/etc/sitl/copter.parm,/etc/sitl/dds.parm"]
