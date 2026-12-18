@echo off
chcp 65001 >nul
title Zynx Optimizer
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ZynxOptimizer.ps1"
