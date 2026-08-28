#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "This script is intended for macOS." >&2
    exit 1
fi

if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew is required. Install it from https://brew.sh/ and run this script again." >&2
    exit 1
fi

readonly PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly BUILD_DIR="${BUILD_DIR:-${PROJECT_DIR}/build}"
readonly BUILD_TYPE="${BUILD_TYPE:-RelWithDebInfo}"

dependencies=(cmake pkg-config libomp opencv)
missing_dependencies=()

for dependency in "${dependencies[@]}"; do
    if ! brew list --versions "${dependency}" >/dev/null 2>&1; then
        missing_dependencies+=("${dependency}")
    fi
done

if ((${#missing_dependencies[@]})); then
    echo "Installing missing dependencies: ${missing_dependencies[*]}"
    brew install "${missing_dependencies[@]}"
fi

readonly OPENCV_DIR="$(brew --prefix opencv)/lib/cmake/opencv4"
readonly OPENMP_ROOT="$(brew --prefix libomp)"
readonly JOBS="$(sysctl -n hw.logicalcpu)"

echo "Configuring the project in ${BUILD_DIR}..."
cmake -S "${PROJECT_DIR}" -B "${BUILD_DIR}" \
    -DCMAKE_BUILD_TYPE="${BUILD_TYPE}" \
    -DOpenCV_DIR="${OPENCV_DIR}" \
    -DOpenMP_ROOT="${OPENMP_ROOT}"

echo "Building the project..."
cmake --build "${BUILD_DIR}" --config "${BUILD_TYPE}" --parallel "${JOBS}"

echo "Running test_sift from the repository root..."
(
    cd "${PROJECT_DIR}"
    "${BUILD_DIR}/test_sift"
)
