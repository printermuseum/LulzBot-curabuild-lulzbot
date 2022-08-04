mkdir .\build
cd build

cmake _DCMAKE_BUILD_TYPE=Release -G "NMake Makefiles" ..
nmake package