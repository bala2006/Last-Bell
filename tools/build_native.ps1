param(
    [ValidateSet('windows', 'android', 'both')][string]$Target = 'both',
    [string]$Python = "$env:USERPROFILE/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe",
    [string]$CMake = 'C:/Program Files/CMake/bin/cmake.exe',
    [string]$Sdk = "$env:LOCALAPPDATA/Android/Sdk",
    [string]$Compiler = '',
    [int]$Jobs = 8
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$ninja = Join-Path $Sdk 'cmake/3.31.0/bin/ninja.exe'
$bindings = Join-Path $taskRoot 'native/godot-cpp'
if (-not (Test-Path -LiteralPath "$bindings/CMakeLists.txt")) {
    & git clone https://github.com/godotengine/godot-cpp.git $bindings
    if ($LASTEXITCODE -ne 0) { throw 'Cannot fetch Godot C++ bindings.' }
    & git -C $bindings checkout b051e694cf493d417f5aa945c656cb77ae9011a9
    if ($LASTEXITCODE -ne 0) { throw 'Cannot select pinned Godot C++ revision.' }
}
& $Python "$taskRoot/tools/native_codegen.py"
if ($LASTEXITCODE -ne 0) { throw 'Native code generation failed.' }
foreach ($platform in @('windows', 'android')) {
    if ($Target -ne 'both' -and $Target -ne $platform) { continue }
    $buildDir = Join-Path $taskRoot "native/build/$platform"
    New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
    Set-Content -LiteralPath (Join-Path $buildDir ".gdignore") -Value "# Compiler objects are not 3D model assets."
    $configure = @('-S', "$taskRoot/native", '-B', $buildDir, '-G', 'Ninja', '-DCMAKE_BUILD_TYPE=Release', "-DCMAKE_MAKE_PROGRAM=$ninja", "-DPython3_EXECUTABLE=$Python", '-DGODOTCPP_DISABLE_EXCEPTIONS=ON')
    if ($platform -eq 'android') {
        $configure += @("-DCMAKE_TOOLCHAIN_FILE=$Sdk/ndk/28.2.13676358/build/cmake/android.toolchain.cmake", '-DANDROID_ABI=arm64-v8a', '-DANDROID_PLATFORM=android-24', '-DANDROID_STL=c++_static', '-DGODOTCPP_TARGET=template_release')
    } else {
        if ($Compiler -eq '') { $Compiler = "$taskRoot/.audit/toolchain/llvm-mingw-20261006-ucrt-x86_64/bin/clang++.exe" }
        if (-not (Test-Path -LiteralPath $Compiler)) { throw 'Pass -Compiler with the LLVM-MinGW clang++.exe path.' }
        $configure += @("-DCMAKE_CXX_COMPILER=$Compiler", '-DGODOTCPP_TARGET=template_debug')
    }
    & $CMake @configure
    if ($LASTEXITCODE -ne 0) { throw "$platform configuration failed." }
    & $CMake --build $buildDir --parallel $Jobs
    if ($LASTEXITCODE -ne 0) { throw "$platform compilation failed." }
}
