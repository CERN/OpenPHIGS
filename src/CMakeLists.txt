CMAKE_MINIMUM_REQUIRED(VERSION 3.5...3.31)
PROJECT(PHIGS)
include(GNUInstallDirs)

SET(CMAKE_MODULE_PATH ${PHIGS_SOURCE_DIR}/cmake)

# macOS: use Mesa from Homebrew rather than Apple's OpenGL framework
option(USE_MESA "Use Mesa from Homebrew on macOS (needs USE_GLEW)" ON)
if (APPLE AND USE_GLEW AND USE_MESA)
  include(MacOSMesa)
endif()

FIND_PACKAGE(PNG REQUIRED)
FIND_PACKAGE(OpenGL REQUIRED)
FIND_PACKAGE(X11 REQUIRED)
FIND_PACKAGE(XMU REQUIRED)

set(PHIGS_WIDGET_TOOLKIT "Motif" CACHE STRING "GUI toolkit: Motif, Xaw, or GTK4")
set_property(CACHE PHIGS_WIDGET_TOOLKIT PROPERTY STRINGS Motif Xaw GTK4)
option(USE_GTK4 "Use GTK4 for input and message widgets" OFF)
option(USE_XAW "Use Xaw instead of Motif" OFF)
if(USE_GTK4)
  set(PHIGS_WIDGET_TOOLKIT "GTK4")
elseif(USE_XAW)
  set(PHIGS_WIDGET_TOOLKIT "Xaw")
endif()
string(TOUPPER "${PHIGS_WIDGET_TOOLKIT}" PHIGS_WIDGET_TOOLKIT_UPPER)

set(PHIGS_WIDGET_LIBRARIES "")
set(PHIGS_XAW_LIBRARY "")
set(PHIGS_XT_LIBRARY "")
if(PHIGS_WIDGET_TOOLKIT_UPPER STREQUAL "MOTIF")
  FIND_PACKAGE(Motif REQUIRED)
  set(PHIGS_WIDGET_LIBRARIES ${MOTIF_LIBRARIES})
  set(PHIGS_XT_LIBRARY ${X11_Xt_LIB})
  add_definitions(-DPHIGS_WITH_MOTIF -DMOTIF)
elseif(PHIGS_WIDGET_TOOLKIT_UPPER STREQUAL "XAW")
  set(PHIGS_WIDGET_LIBRARIES ${X11_Xaw_LIB})
  set(PHIGS_XAW_LIBRARY ${X11_Xaw_LIB})
  set(PHIGS_XT_LIBRARY ${X11_Xt_LIB})
  add_definitions(-DPHIGS_WITH_XAW)
elseif(PHIGS_WIDGET_TOOLKIT_UPPER STREQUAL "GTK4")
  FIND_PACKAGE(PkgConfig REQUIRED)
  PKG_CHECK_MODULES(GTK4 REQUIRED IMPORTED_TARGET gtk4)
  set(PHIGS_WIDGET_LIBRARIES PkgConfig::GTK4)
  add_definitions(-DPHIGS_WITH_GTK4)
else()
  message(FATAL_ERROR "Unsupported PHIGS_WIDGET_TOOLKIT '${PHIGS_WIDGET_TOOLKIT}'. Use Motif, Xaw, or GTK4.")
endif()
message(STATUS "PHIGS: GUI toolkit=${PHIGS_WIDGET_TOOLKIT}")

FIND_PACKAGE(GLEW)
FIND_PACKAGE(epoxy)
if (OPENPHIGS_GLEW_SOURCE)
  # GLEW is part of the phigs library
  set(GLEW_LIBRARIES "")
endif()
FIND_LIBRARY(MATH_LIBRARY m)

option(USE_ASAN "Enable AddressSanitizer for memory leak and error detection" OFF)

if(USE_ASAN)
  set(CMAKE_C_FLAGS "${CMAKE_C_FLAGS} -fsanitize=address,undefined -fno-omit-frame-pointer")
  set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -fsanitize=address,undefined -fno-omit-frame-pointer")
  set(CMAKE_Fortran_FLAGS "${CMAKE_Fortran_FLAGS} -fsanitize=address,undefined -fno-omit-frame-pointer")
  set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -fsanitize=address,undefined")
  set(CMAKE_SHARED_LINKER_FLAGS "${CMAKE_SHARED_LINKER_FLAGS} -fsanitize=address,undefined")
endif()
if (APPLE)
  set(CMAKE_C_COMPILER gcc)
  set(CMAKE_C_COMPILER_ID GNU)
  set(CMAKE_CPP_COMPILER cpp)
  set(CMAKE_Fortran_COMPILER gfortran)
  set(CMAKE_EXE_LINKER_FLAGS  "-Wl,-ld_classic,-dead_strip")
endif()

set(OPENGL_GL_PREFERENCE "GLVND")

# Choose between Epoxy or GLEW
if (USE_GLEW)
set(USE_GLEW ON)
else()
set(USE_GLEW OFF)
endif()
if (OPENPHIGS_FORCE_32)
  set(CMAKE_VERBOSE_MAKEFILE ON)
  list(PREPEND CMAKE_SYSTEM_LIBRARY_PATH "/usr/lib")
  message(STATUS "${CMAKE_SYSTEM_LIBRARY_PATH}")
  set( FIND_LIBRARY_USE_LIB32_PATHS  ON)
  set( FIND_LIBRARY_USE_LIB64_PATHS  OFF)
  set(CMAKE_SIZEOF_VOID_P 4)
  STRING(REPLACE "lib64" "lib" OPENSSL_CRYPTO_LIBRARY "${OPENSSL_CRYPTO_LIBRARY}")
  message(STATUS "PHIGS: Guess for 32bit: OPENSSL_CRYPTO_LIBRARY=${OPENSSL_CRYPTO_LIBRARY}")
endif()

set(GLEW_VERBOSE ON)

# for debugging
add_definitions(-g)
# add_definitions(-DGLDEBUG)   # to get GL debugging messages and trap severe once
# add_definitions(-DTEST)
# add_definitions(-DDEBUGA)
# add_definitions(-DDEBUG)
# add_definitions(-DDEBUGL)
# add_definitions(-DDEBUGINP)
# add_definitions(-DDEBUGCL)
#
# use GLEW or epoxy
if (USE_GLEW)
  add_definitions(-DGLEW)
  set (GL_INCLUDES ${GLEW_INCLUDE_DIR})
else()
  add_definitions(-DEpoxy)
  set (GL_INCLUDES ${Epoxy_INCLUDE_DIR})
endif()

# gl2ps
FIND_PATH(GL2PS_INCLUDE_DIR gl2ps.h)
FIND_LIBRARY(GL2PS_LIBRARY NAMES gl2ps)
add_definitions(-DGLEW)
set (GL_INCLUDES ${GL2PS_INCLUDE_DIR})

message(STATUS "GL Includes=${GL_INCLUDES}")
include_directories(${X11_INCLUDE_DIR} ${MOTIF_INCLUDE_DIR} ${GTK4_INCLUDE_DIRS} ${GL_INCLUDES})

# Default settings
SET(CMAKE_C_FLAGS  "$ENV{CFLAGS} -g -O0 -fPIC -Wno-deprecated-non-prototype")
SET(CMAKE_CXX_FLAGS "$ENV{CXXFLAGS} -g -O0  -fPIC -Wno-deprecated-non-prototype")
SET(CMAKE_Fortran_FLAGS "$ENV{FFLAGS} -finit-local-zero -g -O0 -fPIC")
SET(CMAKE_EXE_LINKER_FLAGS "$ENV{LDFLAGS}")

# Use this for memory debugging. Call as e.g. LSAN_OPTIONS=suppressions=lsan.supp  distrib/tests_c/test_c7 
#SET(CMAKE_C_FLAGS  "$ENV{CFLAGS} -DMOTIF -fsanitize=address -g -O0 -fPIC -Wno-deprecated-non-prototype")
#SET(CMAKE_CXX_FLAGS "$ENV{CXXFLAGS} -DMOTIF -fsanitize=address -g -O0  -fPIC -Wno-deprecated-non-prototype")
#SET(CMAKE_Fortran_FLAGS "$ENV{FFLAGS} -DMOTIF -fsanitize=address -finit-local-zero -g -O0 -fPIC")
#SET(CMAKE_EXE_LINKER_FLAGS "$ENV{LDFLAGS} -fsanitize=address")


if (OPENPHIGS_FORCE_32)
  set(CMAKE_C_FLAGS " -m32 ${CMAKE_C_FLAGS}")
  set(CMAKE_CXX_FLAGS " -m32 ${CMAKE_CXX_FLAGS}")
  set(CMAKE_Fortran_FLAGS " -m32 ${CMAKE_Fortran_FLAGS}")
  set(CMAKE_EXE_LINKER_FLAGS  "-m32 ${CMAKE_EXE_LINKER_FLAGS}")
endif()

set(CMAKE_VERBOSE_MAKEFILE ON)

if (OPENPHIGS_GLEW_SOURCE)
INCLUDE_DIRECTORIES(BEFORE
    ${OPENPHIGS_MESA_INCLUDE}
    ${PHIGS_SOURCE_DIR}/include/phigs
    )
    set (XLIBS "-L${OPENPHIGS_MESA_LIBDIR} -lX11 -lGL")
elseif (APPLE)
INCLUDE_DIRECTORIES(
    /opt/X11/include
    ${PHIGS_SOURCE_DIR}/include/phigs
    )
    set (XLIBS "-L/opt/X11/lib -lX11 -lGL")
else()
INCLUDE_DIRECTORIES(
    ${PHIGS_SOURCE_DIR}/include/phigs
    )
    set (XLIBS "")
endif()

if (USE_GLEW)
  SET(PHIGS_LIBRARIES
      phigs
      ${XLIBS}
      ${PHIGS_WIDGET_LIBRARIES}
      ${XMU_LIBRARY}
      ${PNG_LIBRARY}
      ${PHIGS_XAW_LIBRARY}
      ${PHIGS_XT_LIBRARY}
      ${X11_LIBRARIES}
      ${GLEW_LIBRARIES}
      ${OPENGL_LIBRARIES}
      ${GL2PS_LIBRARY}
      ${MATH_LIBRARY}
      )
else()
  SET(PHIGS_LIBRARIES
      phigs
      ${XLIBS}
      ${PHIGS_WIDGET_LIBRARIES}
      ${XMU_LIBRARY}
      ${PNG_LIBRARY}
      ${PHIGS_XAW_LIBRARY}
      ${PHIGS_XT_LIBRARY}
      ${X11_LIBRARIES}
      ${OPENGL_LIBRARIES}
      ${Epoxy_LIBRARY}
      ${GL2PS_LIBRARY}
      ${MATH_LIBRARY}
      )
endif()
message(STATUS "PHIGS: Linking with libraries ${PHIGS_LIBRARIES}")
ADD_SUBDIRECTORY(include)
ADD_SUBDIRECTORY(libphigs)
ADD_SUBDIRECTORY(tools)
ADD_SUBDIRECTORY(test_c)
ADD_SUBDIRECTORY(test_f)

find_package(Doxygen)
if (DOXYGEN_FOUND)
    set(DOXYGEN_IN ${CMAKE_CURRENT_SOURCE_DIR}/Doxyfile.in)
    set(DOXYGEN_OUT ${CMAKE_CURRENT_BINARY_DIR}/Doxyfile)
    configure_file(${DOXYGEN_IN} ${DOXYGEN_OUT} @ONLY)
    add_custom_target(docs
        COMMAND ${DOXYGEN_EXECUTABLE} ${DOXYGEN_OUT}
        WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}
        COMMENT "Generating API documentation with Doxygen"
        VERBATIM)
    install(FILES ${CMAKE_CURRENT_BINARY_DIR}/doc/man ${CMAKE_CURRENT_BINARY_DIR}/doc/html ${CMAKE_CURRENT_BINARY_DIR}/doc/latex DESTINATION ${CMAKE_INSTALL_DOCDIR})
endif()

# uncomment for debugging
#get_cmake_property(_variableNames VARIABLES)
#list (SORT _variableNames)
#foreach (_variableName ${_variableNames})
#    message(STATUS "${_variableName}=${${_variableName}}")
#endforeach()

