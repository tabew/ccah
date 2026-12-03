@echo off
chcp 936 >nul
title Claude Code - GPT 模式
setlocal EnableDelayedExpansion

rem ============================================================
rem  Claude Code 多 API 模式（LiteLLM 做 Anthropic -> OpenAI 转换）
rem
rem    claude-gpt                 默认模型
rem    claude-gpt ls              列出可用模型
rem    claude-gpt 模型名 [参数]    指定模型启动，参数原样传给 claude
rem
rem  加新上游：编辑 config.yaml 的 model_list，再 claude-gpt ls 看
rem  原版 claude 命令不受影响
rem ============================================================

set "ROOT=%~dp0"
set "CLAUDE_CONFIG_DIR=%ROOT%cfg"
rem 走本地代理，别被系统代理劫持
set "NO_PROXY=127.0.0.1,localhost,::1"
set "no_proxy=127.0.0.1,localhost,::1"
rem 跳过远程价格表拉取，避免启动时 SSL 重试卡 25 秒
set "LITELLM_LOCAL_MODEL_COST_MAP=True"

set "CFG=%ROOT%config.yaml"
set "LITELLM=%ROOT%.venv\Scripts\litellm.exe"
set "CC_MODEL="
set "CC_ARGS="

if "%~1"=="" goto check
if /i "%~1"=="ls" goto list
if /i "%~1"=="list" goto list
if /i "%~1"=="help" goto help
if /i "%~1"=="-h" goto help
if /i "%~1"=="--help" goto help

rem 第一个参数以 - 开头，说明没指定模型，全部当 claude 参数
set "FIRST=%~1"
if "!FIRST:~0,1!"=="-" goto allargs

set "CC_MODEL=%~1"
shift
:collect
if "%~1"=="" goto check
set CC_ARGS=!CC_ARGS! "%~1"
shift
goto collect

:allargs
if "%~1"=="" goto check
set CC_ARGS=!CC_ARGS! "%~1"
shift
goto allargs

:list
echo.
echo  可用的模型名（用法：claude-gpt 模型名）：
echo.
for /f "tokens=2 delims=:" %%a in ('findstr /c:"model_name:" "%CFG%"') do echo    %%a
echo.
echo  例：claude-gpt tab-deepseek-chat
echo      claude-gpt gpt-4o -p "帮我看看这个报错"
echo.
goto end

:help
echo.
echo  claude-gpt                 用默认模型启动
echo  claude-gpt ls              列出全部模型
echo  claude-gpt 模型名 [参数]    指定模型启动
echo.
echo  新增上游：编辑 %CFG%
echo  （复制一个 model_list 块，改 model / api_base / api_key）
echo.
goto end

:check
if not exist "%CFG%" (
  echo [错误] 找不到 %CFG%
  echo 请先复制 examples\config.yaml 为 config.yaml 并填入自己的 API Key。
  pause
  exit /b 1
)
if not exist "%LITELLM%" (
  echo [错误] 找不到 %LITELLM%
  echo 请先按 README 安装 LiteLLM： python -m venv .venv ^&^& .venv\Scripts\pip install "litellm[proxy]"
  pause
  exit /b 1
)

rem ---- 本地转换器是否在跑 ----
curl -sf -o nul --max-time 2 http://127.0.0.1:4000/health/liveliness
if not errorlevel 1 goto ready

echo 本地转换器未运行，正在启动（首次约 20 秒）... 1>&2
start "ClaudeProxy" /min "%LITELLM%" --config "%CFG%" --host 127.0.0.1 --port 4000

set /a tries=0
:wait
set /a tries+=1
curl -sf -o nul --max-time 2 http://127.0.0.1:4000/health/liveliness
if not errorlevel 1 goto ready
if %tries% geq 40 goto failed
ping -n 2 127.0.0.1 >nul
goto wait

:failed
echo.
echo [失败] 40 秒内没起来，手动执行看看报错：
echo   "%LITELLM%" --config "%CFG%"
echo.
pause
exit /b 1

:ready
set CC_CMD=claude
if defined CC_MODEL set CC_CMD=claude --model "%CC_MODEL%"
if defined CC_ARGS set CC_CMD=!CC_CMD! !CC_ARGS!

rem 提示走 stderr，不污染 -p 的标准输出
if defined CC_MODEL (
  echo 模型: !CC_MODEL! 1>&2
) else (
  echo 模型: 默认 1>&2
)
echo. 1>&2

!CC_CMD!

rem 只有双击/无参数时才停住，带参数运行（脚本调用）直接退出
if not defined CC_MODEL if not defined CC_ARGS pause

:end
endlocal
