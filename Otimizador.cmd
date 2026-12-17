@echo off
:: Copyright (C) 2026 Giuseppe Trevizan - SPDX-License-Identifier: GPL-3.0-only
setlocal
title Otimizador do Windows

:: Abre o Otimizador.ps1 como administrador, sem esbarrar no bloqueio
:: de scripts do PowerShell (ExecutionPolicy Bypass so nesta execucao).

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" (
    echo PowerShell nao encontrado em %PS%
    pause
    exit /b 1
)

fltmc >nul 2>&1
if errorlevel 1 (
    echo Solicitando permissao de administrador...
    "%PS%" -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath \"%~f0\" -Verb RunAs"
    exit /b
)

if not exist "%~dp0Otimizador.ps1" (
    echo Arquivo Otimizador.ps1 nao encontrado. Ele precisa estar na mesma pasta deste arquivo.
    pause
    exit /b 1
)

echo Abrindo o Otimizador do Windows...
"%PS%" -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Otimizador.ps1"
if errorlevel 1 pause
