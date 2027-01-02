# Builds only the ArduPilot plugin from ardupilot_gazebo. The other plugins there (camera,
# parachute) need OpenCV and GStreamer and are not used here.
# Author: Sidharth Mohan Nair
# v0.4.0 (2027-01-02): first version
cmake_minimum_required(VERSION 3.22)
project(simtofly_gazebo_plugin CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(gz-sim8 REQUIRED)
find_package(RapidJSON REQUIRED)

set(SOURCE_DIR "" CACHE PATH "ardupilot_gazebo source folder")
add_library(ArduPilotPlugin SHARED
    ${SOURCE_DIR}/src/ArduPilotPlugin.cc
    ${SOURCE_DIR}/src/SocketUDP.cc
    ${SOURCE_DIR}/src/Util.cc)
target_include_directories(ArduPilotPlugin PRIVATE ${SOURCE_DIR}/include)
target_link_libraries(ArduPilotPlugin PRIVATE gz-sim8::gz-sim8)
