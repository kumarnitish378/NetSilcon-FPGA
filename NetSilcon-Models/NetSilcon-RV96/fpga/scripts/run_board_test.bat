@echo off
rem NetSilcon-RV96: Gowin build, program the Tang Nano 20K, run the board test.
rem Usage (from the NetSilcon-RV96 folder):  fpga\scripts\run_board_test.bat COM7
rem Needs: Gowin EDA (gw_sh and programmer_cli on PATH or in GOWIN_HOME), Python with pyserial + numpy.
setlocal
set PORT=%1
if "%PORT%"=="" set PORT=COM7
if "%GOWIN_HOME%"=="" set GOWIN_HOME=C:\Gowin\Gowin_V1.9.11.01_Education_x64
set ROOT=%~dp0..\..
if not exist "%ROOT%\gowin\rv96" mkdir "%ROOT%\gowin\rv96"
copy /y "%ROOT%\fpga\fw\fw_b*.mem" "%ROOT%\gowin\rv96\" >nul
pushd "%ROOT%\gowin\rv96"
echo ----- Gowin build
"%GOWIN_HOME%\IDE\bin\gw_sh.exe" "%ROOT%\fpga\scripts\gowin_rv96.tcl" > gw_sh.log 2>&1
if not exist impl\pnr\rv96.fs ( echo Gowin build failed, see gowin\rv96\gw_sh.log & popd & exit /b 1 )
echo ----- program
"%GOWIN_HOME%\Programmer\bin\programmer_cli.exe" --device GW2AR-18C --run 2 --fsFile "%CD%\impl\pnr\rv96.fs"
popd
echo ----- board
timeout /t 2 >nul
python "%ROOT%\python\rv96_host.py" %PORT% all
