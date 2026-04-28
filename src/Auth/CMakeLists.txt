cmake_minimum_required(VERSION 3.20)

qt_add_library(CropXploreAuth STATIC
    AuthManager.cpp
    AuthManager.h
    FlightLogManager.cpp
    FlightLogManager.h
    FlightLogLocalManager.cpp
    FlightLogLocalManager.h
    SyncManager.cpp
    SyncManager.h
)

target_include_directories(CropXploreAuth
    PRIVATE
        ${CMAKE_SOURCE_DIR}/src/Vehicle
        ${CMAKE_SOURCE_DIR}/src
        ${CMAKE_SOURCE_DIR}/src/MAVLink
        ${CMAKE_SOURCE_DIR}/src/MAVLink/LibEvents
        ${CMAKE_BINARY_DIR}/_deps/mavlink-build/include/mavlink
        ${CMAKE_BINARY_DIR}/_deps/mavlink-build/include/mavlink/all
        ${CMAKE_BINARY_DIR}
)

target_link_libraries(CropXploreAuth
    PUBLIC
        Qt6::Core
        Qt6::Network
        Qt6::Sql
        Qt6::Qml
)

target_link_libraries(QGroundControl
    PRIVATE
        CropXploreAuth
)