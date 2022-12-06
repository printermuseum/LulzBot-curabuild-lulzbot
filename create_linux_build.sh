#!/bin/bash
source ./env_deb.sh

mkdir build
cd build

cmake ..

make