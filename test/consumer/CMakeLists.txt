#
# Dannan Libtorrent - libtorrent for the Stack
#
# Copyright (C) 2026 Tom Cully <mail@tomcully.com>
# Licensed under the GNU GPLv3 - see <https://www.gnu.org/licenses/gpl-3.0.html>
#
# A consumer of the packaged library, as a stack project uses it: libtorrent
# found by its own CMake configuration under the package's prefix, which in
# turn finds exactly the stack's Boost; the program reaches the library through
# its RUNPATH. LibtorrentRasterbar_ROOT names the tree.

cmake_minimum_required(VERSION 3.24)
project(dannan_libtorrent_consumer LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${PROJECT_BINARY_DIR})

foreach(required EXPECTED_LIBTORRENT_VERSION EXPECTED_BOOST_VERSION LibtorrentRasterbar_ROOT)
  if(NOT ${required})
    message(FATAL_ERROR "${required} is required (the packaged versions, such as 2.0.11 and 1.92.0, and the prefix)")
  endif()
endforeach()
find_package(LibtorrentRasterbar ${EXPECTED_LIBTORRENT_VERSION} EXACT CONFIG REQUIRED)
message(STATUS "libtorrent ${LibtorrentRasterbar_VERSION} from ${LibtorrentRasterbar_DIR}, Boost ${Boost_VERSION} from ${Boost_DIR}")
if(NOT Boost_VERSION VERSION_EQUAL EXPECTED_BOOST_VERSION)
  message(FATAL_ERROR "libtorrent's configuration found Boost ${Boost_VERSION}, not ${EXPECTED_BOOST_VERSION}")
endif()

function(version_number out version)
  string(REPLACE "." ";" parts "${version}")
  list(GET parts 0 major)
  list(GET parts 1 minor)
  list(GET parts 2 patch)
  math(EXPR number "${major} * ${ARGV2} + ${minor} * 100 + ${patch}")
  set(${out} ${number} PARENT_SCOPE)
endfunction()
version_number(boost_number ${EXPECTED_BOOST_VERSION} 100000)
version_number(libtorrent_number ${EXPECTED_LIBTORRENT_VERSION} 10000)

add_executable(consumer consumer.cpp)
target_link_libraries(consumer PRIVATE LibtorrentRasterbar::torrent-rasterbar)
target_compile_definitions(consumer PRIVATE EXPECTED_BOOST_VERSION=${boost_number} EXPECTED_LIBTORRENT_VERSION=${libtorrent_number}
                                            EXPECTED_LIBRARY_DIR="${LibtorrentRasterbar_ROOT}/lib/")
target_compile_options(consumer PRIVATE -Wall -Wextra -Wpedantic)
target_link_options(consumer PRIVATE -Wl,--enable-new-dtags)
set_target_properties(consumer PROPERTIES BUILD_RPATH "${LibtorrentRasterbar_ROOT}/lib")
