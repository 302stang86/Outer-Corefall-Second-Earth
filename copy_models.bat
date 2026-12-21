@echo off
REM Copies your model files into the game so it can find them.
REM Edit the two paths below if your folders are somewhere else.
set SOURCE_FULL=C:\Users\mitch\Downloads\Outer world game files\GLB files
set SOURCE_LOD=C:\Users\mitch\Downloads\Outer world game files\LOD files
set TARGET=%~dp0assets\models
if not exist "%TARGET%" mkdir "%TARGET%"
if exist "%SOURCE_LOD%" copy /Y "%SOURCE_LOD%\*.glb" "%TARGET%\"
if exist "%SOURCE_FULL%" copy /Y "%SOURCE_FULL%\*.glb" "%TARGET%\"
echo.
echo Done. Now open the project in Godot (see docs\FIRST_TEST_GUIDE.md).
pause
