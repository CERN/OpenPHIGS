# Use the Mesa libraries from Homebrew consistently on macOS.
#
# The GLEW of Homebrew always takes its function pointers from Apple's OpenGL
# framework, while the windows are created with the GLX of Mesa. This only works
# as long as Mesa hands over to Apple's driver, which is limited to shader
# version 1.20. With other Mesa drivers, for example llvmpipe, programs crash.
# Therefore, link with Mesa only, and build a GLEW which uses GLX into the
# OpenPHIGS library.
#
# Sets OPENPHIGS_MESA_LIBDIR, OPENPHIGS_MESA_INCLUDE and OPENPHIGS_GLEW_SOURCE.
# Has to be included before FIND_PACKAGE(OpenGL).

set(_brew_prefixes $ENV{HOMEBREW_PREFIX} /opt/homebrew /usr/local)
find_library(MESA_GL_LIBRARY NAMES GL PATHS ${_brew_prefixes} PATH_SUFFIXES lib NO_DEFAULT_PATH)
find_library(MESA_GLU_LIBRARY NAMES GLU PATHS ${_brew_prefixes} PATH_SUFFIXES lib NO_DEFAULT_PATH)
find_path(MESA_INCLUDE_DIR NAMES GL/glx.h PATHS ${_brew_prefixes} PATH_SUFFIXES include NO_DEFAULT_PATH)
if (NOT MESA_GL_LIBRARY OR NOT MESA_GLU_LIBRARY OR NOT MESA_INCLUDE_DIR)
  message(FATAL_ERROR "Mesa not found. Run 'brew install mesa mesa-glu' or configure with -DUSE_MESA=OFF")
endif()

# GLEW sources: use -DGLEW_SOURCE_DIR=<path> to avoid the download
set(_glew_version 2.3.1)
set(_glew_sha256 b64790f94b926acd7e8f84c5d6000a86cb43967bd1e688b03089079799c9e889)
set(GLEW_SOURCE_DIR "" CACHE PATH "Unpacked GLEW ${_glew_version} sources, downloaded if empty")
set(_glew_dir "${GLEW_SOURCE_DIR}")
if (NOT _glew_dir)
  set(_glew_dir ${CMAKE_BINARY_DIR}/glew-${_glew_version})
  if (NOT EXISTS ${_glew_dir}/src/glew.c)
    set(_glew_tgz ${CMAKE_BINARY_DIR}/glew-${_glew_version}.tgz)
    message(STATUS "Downloading GLEW ${_glew_version}")
    file(DOWNLOAD
      https://github.com/nigels-com/glew/releases/download/glew-${_glew_version}/glew-${_glew_version}.tgz
      ${_glew_tgz}
      EXPECTED_HASH SHA256=${_glew_sha256}
      TLS_VERIFY ON)
    execute_process(COMMAND ${CMAKE_COMMAND} -E tar xzf ${_glew_tgz} WORKING_DIRECTORY ${CMAKE_BINARY_DIR})
  endif()
endif()
if (NOT EXISTS ${_glew_dir}/src/glew.c)
  message(FATAL_ERROR "No GLEW sources in ${_glew_dir}")
endif()

set(OPENPHIGS_GLEW_SOURCE ${_glew_dir}/src/glew.c)
set(OPENPHIGS_MESA_INCLUDE ${_glew_dir}/include ${MESA_INCLUDE_DIR})
get_filename_component(OPENPHIGS_MESA_LIBDIR ${MESA_GL_LIBRARY} DIRECTORY)

# make FIND_PACKAGE(OpenGL) use Mesa instead of the framework
set(OPENGL_INCLUDE_DIR ${MESA_INCLUDE_DIR} CACHE PATH "OpenGL headers" FORCE)
set(OPENGL_gl_LIBRARY ${MESA_GL_LIBRARY} CACHE FILEPATH "OpenGL library" FORCE)
set(OPENGL_glu_LIBRARY ${MESA_GLU_LIBRARY} CACHE FILEPATH "GLU library" FORCE)
message(STATUS "Using Mesa: ${MESA_GL_LIBRARY} ${MESA_GLU_LIBRARY}, GLEW from ${_glew_dir}")
