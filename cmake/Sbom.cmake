# Use package metadata for installed dependencies and the selected source when
# FetchContent supplies a library. In particular, the JsonCpp fallback can
# differ from the version reported by pkg-config.
if(oatpp_FOUND)
  set(sbom_oatpp_version "${oatpp_VERSION}")
else()
  get_directory_property(sbom_oatpp_version DIRECTORY "${oatpp_SOURCE_DIR}" DEFINITION oatpp_VERSION)
endif()
if(yaml-cpp_FOUND)
  set(sbom_yaml_version "${yaml-cpp_VERSION}")
else()
  get_target_property(sbom_yaml_version yaml-cpp VERSION)
endif()
get_target_property(sbom_miniz_version miniz VERSION)
if(WIN32)
  set(sbom_jsoncpp_version "${jsoncpp_VERSION}")
elseif(PVLEDGER_STATIC AND NOT PVL_JSON_ARCHIVE)
  get_directory_property(sbom_jsoncpp_version DIRECTORY "${jsoncpp_SOURCE_DIR}" DEFINITION PROJECT_VERSION)
else()
  set(sbom_jsoncpp_version "${JSONCPP_VERSION}")
endif()
set(sbom_openssl_license "Apache-2.0")
if(OPENSSL_VERSION VERSION_LESS "3.0")
  set(sbom_openssl_license "OpenSSL")
endif()

function(pvl_sbom_library name version purl license_field license)
  # Package versions may be unavailable from an installed package config.
  set(version_fields "")
  if(version)
    string(REPLACE "\\" "\\\\" version "${version}")
    string(REPLACE "\"" "\\\"" version "${version}")
    set(version_fields ", \"version\": \"${version}\", \"purl\": \"${purl}@${version}\"")
  endif()
  string(CONFIGURE [=[{"type": "library", "bom-ref": "@name@", "name": "@name@"@version_fields@, "licenses": [{"license": {"@license_field@": "@license@"}}]}]=]
    component @ONLY)
  list(APPEND sbom_components "${component}")
  list(APPEND sbom_dependencies "\"${name}\"")
  set(sbom_components "${sbom_components}" PARENT_SCOPE)
  set(sbom_dependencies "${sbom_dependencies}" PARENT_SCOPE)
endfunction()

pvl_sbom_library(oatpp "${sbom_oatpp_version}" pkg:github/oatpp/oatpp id Apache-2.0)
pvl_sbom_library(yaml-cpp "${sbom_yaml_version}" pkg:github/jbeder/yaml-cpp id MIT)
pvl_sbom_library(sqlite "${SQLite3_VERSION}" pkg:generic/sqlite name "SQLite public domain dedication")
pvl_sbom_library(openssl "${OPENSSL_VERSION}" pkg:generic/openssl id "${sbom_openssl_license}")
pvl_sbom_library(jsoncpp "${sbom_jsoncpp_version}" pkg:github/open-source-parsers/jsoncpp id MIT)
pvl_sbom_library(miniz "${sbom_miniz_version}" pkg:github/richgel999/miniz id MIT)

list(JOIN sbom_components ",\n    " sbom_components)
list(JOIN sbom_dependencies ", " sbom_dependencies)
set(sbom_output "${CMAKE_CURRENT_BINARY_DIR}/pvledger.cdx.json")
set(sbom_input "${CMAKE_CURRENT_BINARY_DIR}/CMakeFiles/pvledger.cdx.json")
file(CONFIGURE OUTPUT "${sbom_input}" CONTENT [=[
{
  "$schema": "https://cyclonedx.org/schema/bom-1.6.schema.json",
  "bomFormat": "CycloneDX",
  "specVersion": "1.6",
  "version": 1,
  "metadata": {
    "component": {
      "type": "application",
      "bom-ref": "pvledger",
      "name": "PVLedger",
      "version": "@PROJECT_VERSION@",
      "purl": "pkg:github/pvadimr/pvledger@@PROJECT_VERSION@",
      "licenses": [{"license": {"id": "AGPL-3.0-only"}}]
    },
    "properties": [{"name": "pvledger:target-os", "value": "@CMAKE_SYSTEM_NAME@"}]
  },
  "components": [
    @sbom_components@
  ],
  "dependencies": [{"ref": "pvledger", "dependsOn": [@sbom_dependencies@]}],
  "compositions": [{"aggregate": "incomplete", "assemblies": ["pvledger"]}]
}
]=] @ONLY)

add_custom_command(OUTPUT "${sbom_output}"
  COMMAND "${CMAKE_COMMAND}" -E copy "${sbom_input}" "${sbom_output}"
  DEPENDS "${sbom_input}" COMMENT "Generating PVLedger CycloneDX SBOM" VERBATIM)
add_custom_target(pvledger-sbom DEPENDS "${sbom_output}")
add_dependencies(pvledger pvledger-sbom)
if(TARGET pvledger-win-helper)
  add_dependencies(pvledger-win-helper pvledger-sbom)
endif()
install(FILES "${sbom_output}" DESTINATION ${CMAKE_INSTALL_DATADIR}/pvledger COMPONENT PVLedger)
