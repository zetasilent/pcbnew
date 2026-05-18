#!/bin/bash
# KiCad build dependency checker for Ubuntu
# Run with: bash check_deps.sh

PASS=0
FAIL=0

check_cmd() {
    if command -v "$1" &>/dev/null; then
        echo "[OK]   $1"
        ((PASS++))
    else
        echo "[MISS] $1  <-- not found"
        ((FAIL++))
    fi
}

check_pkg() {
    if pkg-config --exists "$1" 2>/dev/null; then
        VER=$(pkg-config --modversion "$1" 2>/dev/null)
        echo "[OK]   $1 ($VER)"
        ((PASS++))
    else
        echo "[MISS] $1  <-- not found"
        ((FAIL++))
    fi
}

check_cmake_ver() {
    if command -v cmake &>/dev/null; then
        VER=$(cmake --version | head -1 | awk '{print $3}')
        MAJOR=$(echo "$VER" | cut -d. -f1)
        MINOR=$(echo "$VER" | cut -d. -f2)
        if [ "$MAJOR" -gt 3 ] || { [ "$MAJOR" -eq 3 ] && [ "$MINOR" -ge 22 ]; }; then
            echo "[OK]   cmake $VER (>= 3.22 required)"
            ((PASS++))
        else
            echo "[FAIL] cmake $VER is too old -- need >= 3.22"
            ((FAIL++))
        fi
    else
        echo "[MISS] cmake  <-- not found"
        ((FAIL++))
    fi
}

check_wx() {
    if wx-config --version &>/dev/null; then
        VER=$(wx-config --version)
        MAJOR=$(echo "$VER" | cut -d. -f1)
        MINOR=$(echo "$VER" | cut -d. -f2)
        if [ "$MAJOR" -gt 3 ] || { [ "$MAJOR" -eq 3 ] && [ "$MINOR" -ge 2 ]; }; then
            echo "[OK]   wxWidgets $VER (>= 3.2 required)"
            ((PASS++))
        else
            echo "[FAIL] wxWidgets $VER is too old -- need >= 3.2"
            echo "       Fix: sudo add-apt-repository ppa:wxformbuilder/wxwidgets && sudo apt update && sudo apt install libwxgtk3.2-dev"
            ((FAIL++))
        fi
    else
        echo "[MISS] wxWidgets (wx-config)  <-- not found"
        echo "       Fix: sudo apt install libwxgtk3.2-dev"
        echo "       If not available: sudo add-apt-repository ppa:wxformbuilder/wxwidgets first"
        ((FAIL++))
    fi
}

echo "======================================"
echo " KiCad Dependency Check"
echo "======================================"
echo ""

echo "--- Build tools ---"
check_cmd gcc
check_cmd g++
check_cmd make
check_cmd ninja
check_cmake_ver
check_cmd git
check_cmd pkg-config
check_cmd python3
check_cmd protoc
echo ""

echo "--- wxWidgets ---"
check_wx
echo ""

echo "--- Libraries (via pkg-config) ---"
check_pkg cairo
check_pkg pixman-1
check_pkg libcurl
check_pkg zlib
check_pkg libzstd
check_pkg freetype2
check_pkg harfbuzz
check_pkg fontconfig
check_pkg libgit2
check_pkg protobuf
check_pkg python3
echo ""

echo "--- OpenGL / GLM ---"
check_pkg gl
if pkg-config --exists glm 2>/dev/null; then
    check_pkg glm
else
    # GLM is header-only, check for the header directly
    if [ -f /usr/include/glm/glm.hpp ] || [ -f /usr/local/include/glm/glm.hpp ]; then
        echo "[OK]   glm (headers found)"
        ((PASS++))
    else
        echo "[MISS] glm  <-- not found"
        echo "       Fix: sudo apt install libglm-dev"
        ((FAIL++))
    fi
fi
echo ""

echo "--- OpenCASCADE (for 3D models) ---"
if pkg-config --exists TKernel 2>/dev/null || pkg-config --exists occt 2>/dev/null; then
    echo "[OK]   OpenCASCADE"
    ((PASS++))
elif [ -f /usr/include/opencascade/Standard.hxx ] || [ -f /usr/include/oce/Standard.hxx ]; then
    echo "[OK]   OpenCASCADE (headers found)"
    ((PASS++))
else
    echo "[MISS] OpenCASCADE  <-- not found"
    echo "       Fix: sudo apt install libocct-foundation-dev libocct-modeling-algorithms-dev libocct-modeling-data-dev libocct-ocaf-dev libocct-visualization-dev"
    ((FAIL++))
fi
echo ""

echo "--- ngspice (for simulation) ---"
if [ -f /usr/include/ngspice/sharedspice.h ] || \
   [ -f /usr/local/include/ngspice/sharedspice.h ] || \
   pkg-config --exists ngspice 2>/dev/null; then
    echo "[OK]   ngspice"
    ((PASS++))
else
    echo "[MISS] ngspice  <-- not found"
    echo "       Fix: sudo apt install libngspice0-dev"
    ((FAIL++))
fi
echo ""

echo "======================================"
echo " Results: $PASS passed, $FAIL missing"
echo "======================================"

if [ "$FAIL" -eq 0 ]; then
    echo " All dependencies found -- ready to build!"
else
    echo " Fix the missing items above, then re-run this script."
    echo ""
    echo " Quick fix (install all at once):"
    echo "   sudo apt install build-essential cmake ninja-build git pkg-config \\"
    echo "     libwxgtk3.2-dev libboost-all-dev libcairo2-dev libpixman-1-dev \\"
    echo "     libcurl4-openssl-dev zlib1g-dev libzstd-dev libfreetype-dev \\"
    echo "     libharfbuzz-dev libfontconfig-dev libgl-dev libglm-dev \\"
    echo "     libgit2-dev libngspice0-dev python3-dev \\"
    echo "     libprotobuf-dev protobuf-compiler \\"
    echo "     libocct-foundation-dev libocct-modeling-algorithms-dev \\"
    echo "     libocct-modeling-data-dev libocct-ocaf-dev \\"
    echo "     libocct-visualization-dev gettext"
fi
