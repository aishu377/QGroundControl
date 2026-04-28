cmake_minimum_required(VERSION 3.20)

target_include_directories(QGroundControl PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
)

qt_add_resources(QGroundControl "CropXploreResources"
    PREFIX "/CropXplore"
    FILES
        qml/cropxplore_logo.png
        qml/LoginPage.qml
        qml/OtpPage.qml
        qml/FlightLogsPage.qml
)