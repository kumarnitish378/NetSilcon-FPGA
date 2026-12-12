@echo off
rem Talk to stories260K on the Tang Nano 20K. Loads the chip design only if the board does not answer,
rem uploads the model only if the board does not hold it already.
cd /d "%~dp0"
set PY=C:\Users\nitis\AppData\Local\Programs\Python\Python314\python.exe
set PC=C:\Gowin\Gowin_V1.9.11.03_Education_x64\Programmer\bin\programmer_cli.exe
set FS=%~dp0gowin\rvm\impl\pnr\rv96s.fs
pushd rvs\NetSilcon-Models\NetSilcon-RV96\python
"%PY%" llama_chat.py COM7 %*
if not errorlevel 3 goto done
popd
echo Loading the chip design onto the board...
"%PC%" --device GW2AR-18C --run 2 --fsFile "%FS%" > prog_chat.log 2>&1
findstr /c:"Finished" prog_chat.log >nul || (echo Programming failed, see prog_chat.log & pause & exit /b)
timeout /t 2 /nobreak > nul
pushd rvs\NetSilcon-Models\NetSilcon-RV96\python
"%PY%" llama_chat.py COM7 %*
:done
popd
pause
