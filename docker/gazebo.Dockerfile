# Gazebo Harmonic with the official ArduPilot plugin (optional)
# Author: Sidharth Mohan Nair
# v0.4.0 (2027-01-02): first version

FROM ubuntu:22.04@sha256:f8094bc50f643efc04935a4bc01e4050c7e117cfaefc6653c8215aa876f7762f AS base
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && curl -fsSL https://packages.osrfoundation.org/gazebo.gpg \
        -o /usr/share/keyrings/gazebo.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/gazebo.gpg] https://packages.osrfoundation.org/gazebo/ubuntu-stable jammy main" \
        > /etc/apt/sources.list.d/gazebo.list \
    && rm -rf /var/lib/apt/lists/*

FROM base AS builder
# A fixed commit, because this repository has no release tags
ARG PLUGIN_COMMIT=08b6199d7bfd16a984ed91b5bfb494533ad2720b
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential cmake git libgz-sim8-dev rapidjson-dev \
    && rm -rf /var/lib/apt/lists/*
RUN git init -q /src && cd /src \
    && git fetch -q --depth 1 https://github.com/ArduPilot/ardupilot_gazebo.git "${PLUGIN_COMMIT}" \
    && git checkout -q FETCH_HEAD
COPY docker/gazebo/CMakeLists.txt /build/CMakeLists.txt
RUN cmake -S /build -B /build/out -DCMAKE_BUILD_TYPE=Release -DSOURCE_DIR=/src \
    && cmake --build /build/out -j2 \
    && strip /build/out/libArduPilotPlugin.so
# Listen on the container network, and use the Iris without the camera gimbal
RUN sed -i 's|<fdm_addr>127.0.0.1</fdm_addr>|<fdm_addr>0.0.0.0</fdm_addr>|' \
        /src/models/iris_with_ardupilot/model.sdf \
    && sed -i 's|model://iris_with_gimbal|model://iris_with_ardupilot|' /src/worlds/iris_runway.sdf \
    && grep -q '<fdm_addr>0.0.0.0<' /src/models/iris_with_ardupilot/model.sdf \
    && grep -q 'model://iris_with_ardupilot' /src/worlds/iris_runway.sdf

FROM base
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        gz-sim8-cli libgz-sim8-plugins libgl1-mesa-dri libegl-mesa0 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 1000 gazebo
# The physics engine, the renderer for the window, and "gz topic". Gazebo looks for the engines
# without a version in the name. Ubuntu has those links only in the large -dev packages.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        gz-transport13-cli libgz-physics7-dartsim libgz-rendering8-ogre2 \
    && rm -rf /var/lib/apt/lists/* \
    && cd /usr/lib/*-linux-gnu \
    && ln -s libgz-physics7-dartsim-plugin.so.7 \
        gz-physics-7/engine-plugins/libgz-physics-dartsim-plugin.so \
    && ln -s libgz-rendering8-ogre2.so.8 gz-rendering-8/engine-plugins/libgz-rendering-ogre2.so \
    && test -e gz-physics-7/engine-plugins/libgz-physics-dartsim-plugin.so \
    && test -e gz-rendering-8/engine-plugins/libgz-rendering-ogre2.so
# Parts of the Gazebo window that its packages do not install by themselves
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libqt5svg5 qml-module-qt-labs-folderlistmodel qml-module-qt-labs-settings \
        qml-module-qtcharts qml-module-qtgraphicaleffects qml-module-qtlocation \
        qml-module-qtpositioning qml-module-qtqml-models2 qml-module-qtquick-controls \
        qml-module-qtquick-controls2 qml-module-qtquick-dialogs qml-module-qtquick-layouts \
        qml-module-qtquick-templates2 qml-module-qtquick-window2 qml-module-qtquick2 \
    && rm -rf /var/lib/apt/lists/*
# Shader files for the window. Ubuntu has them only in a -dev package.
COPY --from=builder /usr/share/gz/gz-rendering8 /usr/share/gz/gz-rendering8
COPY --from=builder /build/out/libArduPilotPlugin.so /opt/simtofly/plugins/
COPY --from=builder /src/models/iris_with_ardupilot /opt/simtofly/models/iris_with_ardupilot
COPY --from=builder /src/models/iris_with_standoffs /opt/simtofly/models/iris_with_standoffs
COPY --from=builder /src/models/runway /opt/simtofly/models/runway
COPY --from=builder /src/worlds/iris_runway.sdf /opt/simtofly/worlds/iris_runway.sdf
COPY --from=builder /src/LICENSE.md /opt/simtofly/LICENSE-ardupilot_gazebo.md
# The same partition lets the window container find the simulation container
ENV GZ_SIM_SYSTEM_PLUGIN_PATH=/opt/simtofly/plugins \
    GZ_SIM_RESOURCE_PATH=/opt/simtofly/models:/opt/simtofly/worlds \
    GZ_PARTITION=simtofly

USER gazebo
WORKDIR /home/gazebo
CMD ["gz", "sim", "-s", "-r", "iris_runway.sdf"]
