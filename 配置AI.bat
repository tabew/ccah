@echo off
chcp 936 >nul
title AI 配置器
setlocal

rem 自动寻找带 tkinter 的 Python：优先 py 启动器，其次 python，最后常见安装路径
set "PY="
for /f "delims=" %%i in ('where py 2^>nul') do if not defined PY set "PY=%%i"
if not defined PY for /f "delims=" %%i in ('where python 2^>nul') do if not defined PY set "PY=%%i"
if not defined PY if exist "%LOCALAPPDATA%\Programs\Python\Python313\python.exe" set "PY=%LOCALAPPDATA%\Programs\Python\Python313\python.exe"
if not defined PY if exist "%LOCALAPPDATA%\Programs\Python\Python312\python.exe" set "PY=%LOCALAPPDATA%\Programs\Python\Python312\python.exe"

if not defined PY (
  echo [错误] 没找到 Python 3，请先安装 python.org 的官方版本（自带 tkinter）。
  pause
  exit /b 1
)

"%PY%" -c "import tkinter" >nul 2>&1
if errorlevel 1 (
  echo [错误] 当前 Python 没有 tkinter：%PY%
  echo 请改用 python.org 官方安装包，或安装 tk 支持后再试。
  pause
  exit /b 1
)

"%PY%" "%~dp0ai_config.py" %*

if errorlevel 1 (
  echo.
  echo 程序异常退出，上面是错误信息。
  pause
)
