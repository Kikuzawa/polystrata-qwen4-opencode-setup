@echo off
REM Live read-only Strata monitor for the local Qwen4 server (127.0.0.1:8080).
set "PY=C:\Users\Kikuzen\PolyStrata\terminal\.venv\Scripts\python.exe"
set "WD=C:\Users\Kikuzen\PolyStrata\terminal"
pushd "%WD%"
"%PY%" -c "import sys; from strata_cli.cli import main; sys.exit(main(sys.argv[1:]))" monitor --url http://127.0.0.1:8080 %*
set "RC=%ERRORLEVEL%"
popd
exit /b %RC%
