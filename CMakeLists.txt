cmake_minimum_required(VERSION 3.14)
project(ccc)

enable_testing()

if(NOT CMAKE_BUILD_TYPE)
	set(CMAKE_BUILD_TYPE Release)
endif()

if(${CMAKE_SOURCE_DIR} STREQUAL ${CMAKE_BINARY_DIR})
	message(FATAL_ERROR "In-tree build detected. You should do an out-of-tree build instead:\n\tcmake -B bin/ --preset <preset>\nwhere <preset> is one of the options listed by cmake --list-presets.")
endif()

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

separate_arguments(FIRST_PARTY_FLAGS)

if(USE_MUSL_LIBC)
	set(CMAKE_FIND_LIBRARY_SUFFIXES ".a")
	set(BUILD_SHARED_LIBS OFF)
	set(CMAKE_EXE_LINKER_FLAGS "-static")
endif()

if(NOT MSVC)
	include(CheckPIESupported)
	check_pie_supported(OUTPUT_VARIABLE PIE_SUPPORTED_OUTPUT LANGUAGES C CXX)

	if((NOT CMAKE_C_LINK_PIE_SUPPORTED) OR (NOT CMAKE_CXX_LINK_PIE_SUPPORTED))
		message(WARNING "Position independent code not supported at link time:\n${PIE_SUPPORTED_OUTPUT}")
	endif()
endif()

include(cmake/version_finder.cmake)

add_library(ccc STATIC
	src/ccc/ast.cpp
	src/ccc/ast.h
	src/ccc/ast_json.cpp
	src/ccc/ast_json.h
	src/ccc/data_refinement.cpp
	src/ccc/data_refinement.h
	src/ccc/dependency.cpp
	src/ccc/dependency.h
	src/ccc/dwarf_attributes.cpp
	src/ccc/dwarf_attributes.h
	src/ccc/dwarf_forge.cpp
	src/ccc/dwarf_forge.h
	src/ccc/dwarf_importer.cpp
	src/ccc/dwarf_importer.h
	src/ccc/dwarf_printer.cpp
	src/ccc/dwarf_printer.h
	src/ccc/dwarf_section.cpp
	src/ccc/dwarf_section.h
	src/ccc/dwarf_to_ast.cpp
	src/ccc/dwarf_to_ast.h
	src/ccc/elf.cpp
	src/ccc/elf.h
	src/ccc/elf_symtab.cpp
	src/ccc/elf_symtab.h
	src/ccc/importer_flags.cpp
	src/ccc/importer_flags.h
	src/ccc/int128.cpp
	src/ccc/int128.h
	src/ccc/mdebug_analysis.cpp
	src/ccc/mdebug_analysis.h
	src/ccc/mdebug_importer.cpp
	src/ccc/mdebug_importer.h
	src/ccc/mdebug_section.cpp
	src/ccc/mdebug_section.h
	src/ccc/mdebug_symbols.cpp
	src/ccc/mdebug_symbols.h
	src/ccc/print_cpp.cpp
	src/ccc/print_cpp.h
	src/ccc/registers.cpp
	src/ccc/registers.h
	src/ccc/sndll.cpp
	src/ccc/sndll.h
	src/ccc/stabs.cpp
	src/ccc/stabs.h
	src/ccc/stabs_to_ast.cpp
	src/ccc/stabs_to_ast.h
	src/ccc/symbol_database.cpp
	src/ccc/symbol_database.h
	src/ccc/symbol_file.cpp
	src/ccc/symbol_file.h
	src/ccc/symbol_json.cpp
	src/ccc/symbol_json.h
	src/ccc/symbol_table.cpp
	src/ccc/symbol_table.h
	src/ccc/util.cpp
	src/ccc/util.h
)
target_compile_options(ccc PRIVATE ${FIRST_PARTY_FLAGS})
target_link_libraries(ccc rapidjson)

add_library(ccc_platform STATIC
	src/platform/file.cpp
	src/platform/file.h
)
target_compile_options(ccc_platform PRIVATE ${FIRST_PARTY_FLAGS})

set(TEST_SOURCES
	test/demangler_tests.cpp
	test/collision_tests.cpp
	test/ccc/dwarf_importer_tests.cpp
	test/ccc/elf_tests.cpp
	test/ccc/int128_tests.cpp
	test/ccc/mdebug_importer_tests.cpp
	test/ccc/stabs_tests.cpp
	test/ccc/symbol_database_tests.cpp
	test/ccc/util_tests.cpp
)

add_executable(demangle src/demangle.cpp)
target_compile_options(demangle PRIVATE ${FIRST_PARTY_FLAGS})
target_link_libraries(demangle ccc demanglegnu ccc_versioninfo)

add_executable(stdump src/stdump.cpp)
target_compile_options(stdump PRIVATE ${FIRST_PARTY_FLAGS})
target_link_libraries(stdump ccc ccc_platform ccc_versioninfo demanglegnu)

add_executable(uncc src/uncc.cpp)
target_compile_options(uncc PRIVATE ${FIRST_PARTY_FLAGS})
target_link_libraries(uncc ccc ccc_platform ccc_versioninfo demanglegnu)

add_executable(tests src/tests.cpp ${TEST_SOURCES})
target_compile_options(tests PRIVATE ${FIRST_PARTY_FLAGS})
target_include_directories(tests PUBLIC src/)
target_link_libraries(tests ccc ccc_platform ccc_versioninfo demanglegnu gtest)
add_test(NAME tests COMMAND tests ${CMAKE_SOURCE_DIR}/testdata)

if(ENABLE_FUZZ_TESTING)
	if(CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
		add_executable(fuzztest src/fuzztest.cpp)
		target_compile_options(fuzztest PUBLIC ${FIRST_PARTY_FLAGS} -fsanitize=fuzzer,address,signed-integer-overflow)
		target_link_options(fuzztest PUBLIC -fsanitize=fuzzer,address,signed-integer-overflow)
		target_link_libraries(fuzztest ccc ccc_platform ccc_versioninfo demanglegnu)
	else()
		message(FATAL_ERROR "The ENABLE_FUZZ_TESTING option only supports clang.")
	endif()
endif()

if(WIN32)
	target_sources(demangle PUBLIC src/ccc.manifest)
	target_sources(stdump PUBLIC src/ccc.manifest)
	target_sources(uncc PUBLIC src/ccc.manifest)
	target_sources(tests PUBLIC src/ccc.manifest)
endif()

add_subdirectory(thirdparty/getopt EXCLUDE_FROM_ALL)
add_subdirectory(thirdparty/demanglegnu)

set(gtest_force_shared_crt on)
set(GOOGLETEST_VERSION 1.18.0)
add_subdirectory(thirdparty/googletest EXCLUDE_FROM_ALL)

add_subdirectory(thirdparty/rapidjson EXCLUDE_FROM_ALL)

include(cmake/release_namer.cmake)

install(TARGETS demangle stdump uncc DESTINATION .)
install(FILES
	"${CMAKE_SOURCE_DIR}/ghidra_scripts/CCCDecompileAllFunctions.java"
	"${CMAKE_SOURCE_DIR}/README.md"
	"${CMAKE_SOURCE_DIR}/License.txt"
	"${CMAKE_SOURCE_DIR}/thirdparty/getopt/GetOptLicense.txt"
	"${CMAKE_SOURCE_DIR}/thirdparty/demanglegnu/DemanglerLicenseGPL.txt"
	"${CMAKE_SOURCE_DIR}/thirdparty/demanglegnu/DemanglerLicenseLGPL.txt"
	"${CMAKE_SOURCE_DIR}/thirdparty/googletest/GoogleTestLicense.txt"
	"${CMAKE_SOURCE_DIR}/thirdparty/rapidjson/RapidJSONLicense.txt"
	DESTINATION .
)

set(CPACK_PACKAGE_NAME "Chaos Compiler Collection")
set(CPACK_PACKAGE_VENDOR "chaoticgd")
set(CPACK_PACKAGE_DESCRIPTION "A library and set of command line tools for parsing debugging symbols from PS2 games.")
set(CPACK_PACKAGE_VERSION_MAJOR ${GIT_VERSION_MAJOR})
set(CPACK_PACKAGE_VERSION_MINOR ${GIT_VERSION_MINOR})
set(CPACK_PACKAGE_VERSION_PATCH ${GIT_VERSION_PATCH})
set(CPACK_PACKAGE_HOMEPAGE_URL "https://github.com/chaoticgd/ccc")
set(CPACK_PACKAGE_FILE_NAME ${RELEASE_NAME})
set(CPACK_STRIP_FILES TRUE)
set(CPACK_COMPRESSION_LEVEL 9)
include(CPack)
