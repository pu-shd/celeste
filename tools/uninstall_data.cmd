@echo off
rem Modified by catoastro contributors, 2026.

set destdir=%1%

if not defined destdir ( 
  echo Specify the install directory 
  exit 1
)

if not exist %destdir% ( 
  echo directory %destdir% do not exist 
  exit 1
)

echo Uninstall skychart from %destdir%
for /F "usebackq" %%d in (`sed "s#/#\\#g" data.lst`) do (
  del /F /Q  %destdir%\%%d > null 2>&1
)

for /F "usebackq" %%d in (`sed "s#/#\\#g" docs.lst`) do (
  del /F /Q  %destdir%\%%d > null 2>&1
)

rmdir "%destdir%\doc" 2>NUL

for /F "usebackq" %%d in (`sed "s#/#\\#g" cat.lst`) do (
  del /F /Q  %destdir%\%%d > null 2>&1
)

for /F "usebackq" %%d in (`sed "s#/#\\#g" dir.lst`) do (
  rmdir /S /Q %destdir%\%%d > null 2>&1
)
del null
exit 0
