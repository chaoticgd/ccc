unset(GIT_COMMIT)
unset(GIT_TAG)
unset(GIT_VERSION_MAJOR)
unset(GIT_VERSION_MINOR)
unset(GIT_VERSION_PATCH)

find_package(Git QUIET)
if(GIT_FOUND AND EXISTS "${CMAKE_SOURCE_DIR}/.git")
	message(STATUS "Found git")
	execute_process(
		COMMAND ${GIT_EXECUTABLE} rev-parse HEAD
		OUTPUT_VARIABLE GIT_COMMIT
		OUTPUT_STRIP_TRAILING_WHITESPACE
	)
	execute_process(
		COMMAND ${GIT_EXECUTABLE} tag --points-at HEAD
		OUTPUT_VARIABLE GIT_TAG
		OUTPUT_STRIP_TRAILING_WHITESPACE
	)

	if(GIT_TAG)
		string(REGEX MATCH "^v([0-9]*).([0-9]*).([0-9]*)" GIT_VERSION ${GIT_TAG})

		if(CMAKE_MATCH_COUNT EQUAL "3")
			set(GIT_VERSION_MAJOR ${CMAKE_MATCH_1})
			set(GIT_VERSION_MINOR ${CMAKE_MATCH_2})
			set(GIT_VERSION_PATCH ${CMAKE_MATCH_3})
		else()
			string(REGEX MATCH "^v([0-9]*).([0-9]*)" GIT_VERSION ${GIT_TAG})

			if(CMAKE_MATCH_COUNT EQUAL "2")
				set(GIT_VERSION_MAJOR ${CMAKE_MATCH_1})
				set(GIT_VERSION_MINOR ${CMAKE_MATCH_2})
				set(GIT_VERSION_PATCH "0")
			endif()
		endif()
	endif()
else()
	message(WARNING "Cannot find git")
endif()

add_library(ccc_versioninfo STATIC
	${CMAKE_SOURCE_DIR}/cmake/version_info.cpp
)
target_compile_definitions(ccc_versioninfo PRIVATE -DGIT_COMMIT="${GIT_COMMIT}" -DGIT_TAG="${GIT_TAG}")
