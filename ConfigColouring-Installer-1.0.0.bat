@echo off
setlocal enableextensions disabledelayedexpansion
REM ===================================================================
REM  ConfigColouring-Installer: installs Config Colouring into XCOM ModBuddy.
REM  Double-click it from anywhere: it finds ModBuddy itself. Run it
REM  again to update. To remove it, use ModBuddy's Tools > Extensions
REM  and Updates.
REM
REM  Copyright (C) 2026 SurferJay. Free software under the GNU GPL,
REM  version 3 or later, with permission to link with ModBuddy and
REM  Visual Studio. No warranty. LICENSE.txt at the end has the terms.
REM
REM  It builds the C# at the bottom of this file instead of shipping a
REM  DLL: Windows tags downloaded files, and .NET won't load a tagged DLL
REM  (ActivityLog: 0x80131515, "Operation is not supported").
REM ===================================================================

REM Some downloads strip this file's CRLF line endings, and without them cmd lands on the wrong lines after a goto
REM or call: references go missing, errors make no sense. So restore them and start over. cmd reads the next line
REM by byte offset, which the rewrite shifts, so the restart is on the same line. Nothing before it may use a label.
set "SELF=%~f0"
powershell -NoProfile -Command "$text = [IO.File]::ReadAllText($env:SELF); $lf = [string][char]10; $crlf = [string][char]13 + $lf; if ($text.Contains($crlf)) { exit 0 }; try { [IO.File]::WriteAllText($env:SELF, $text.Replace($lf, $crlf)) } catch { exit 2 }; exit 1" || if not errorlevel 2 (endlocal & "%~f0" %*)
if errorlevel 2 (echo This installer lost its line endings in the download and can't repair itself in this folder. & echo Download it again as a zip, or move it to a folder you can write to. & pause >nul & exit /b 1)

REM --- This addon. Everything after this block comes from the template. ---
set "NAME=Config Colouring"
set "ADDON=ConfigColouring"
set "VERSION=1.0.0"
set "PUBLISHER=SurferJay"
REM Shown on screen and written into the manifest, so no < > & | ^ % characters.
set "SUMMARY=Colours XCOM 2 config (.ini) files and marks lines the game would skip or misread. Its colours are set in Tools, Options, Config Colouring, Colours."
REM Assemblies to compile against: in the shell's editor folder, in its PrivateAssemblies folder, and in .NET 4
REM (its WPF folder included).
set "EDITOR_REFS=Microsoft.VisualStudio.Text.Data.dll Microsoft.VisualStudio.Text.Logic.dll Microsoft.VisualStudio.Text.UI.dll Microsoft.VisualStudio.Text.UI.Wpf.dll Microsoft.VisualStudio.CoreUtility.dll"
set "PRIVATE_REFS="
set "FRAMEWORK_REFS=System.ComponentModel.Composition.dll System.Core.dll System.Design.dll System.Drawing.dll System.Windows.Forms.dll WindowsBase.dll PresentationCore.dll PresentationFramework.dll System.Xaml.dll"
REM Assemblies with no fixed folder, such as interop assemblies, as Name@Version: the first copy under the shell's
REM IDE folder, else the GAC's copy of that version.
set "FIND_REFS=Microsoft.VisualStudio.ComponentModelHost@12.0 Microsoft.VisualStudio.OLE.Interop@7.1 Microsoft.VisualStudio.Shell.Interop@7.1 Microsoft.VisualStudio.Shell.Interop.8.0@8.0 Microsoft.VisualStudio.Shell.Interop.9.0@9.0 Microsoft.VisualStudio.Shell.Interop.10.0@10.0 Microsoft.VisualStudio.Shell.Interop.11.0@11.0 Microsoft.VisualStudio.Shell.Interop.12.0@12.0 Microsoft.VisualStudio.Shell.12.0@12.0 Microsoft.VisualStudio.Shell.Immutable.10.0@10.0 Microsoft.VisualStudio.Shell.Immutable.11.0@11.0"
REM --- End of the addon block. ---

set "ID=%ADDON%.%PUBLISHER%"
if /i "%~1"=="/cancelpending" goto cancelpending
title Install %NAME%
call :colours

REM The layout is 100 columns: rules are 96 wide after a 2-space indent.
echo.
echo   %GREY%%DEC%%TL%%LINE:~0,94%%TR%%ASCII%%RESET%
echo   %GREY%%VB%%RESET%  %BOLD%Config Colouring%RESET%                                                             %GREY%version 1.0.0%RESET%  %GREY%%VB%%RESET%
echo   %GREY%%VB%%RESET%  Colours XCOM 2 config (.ini) files and marks lines the game would skip or misread. Its      %GREY%%VB%%RESET%
echo   %GREY%%VB%%RESET%  colours are set in Tools, Options, Config Colouring, Colours.                               %GREY%%VB%%RESET%
echo   %GREY%%DEC%%BL%%LINE:~0,94%%BR%%ASCII%%RESET%
echo.

call :section "Checks"
REM Find ModBuddy (ModBuddy Locator Probe 0.1), reading only:
REM  1. This folder or the nearest above it, so a copy inside an SDK installs there.
REM  2. The WotC SDK in Steam, app 602410, in any library: libraryfolders.vdf lists them, appmanifest_602410.acf
REM     names its folder. Before 3, which the original XCOM 2 SDK's ModBuddy (app 299990) may write too (unverified).
REM  3. Where ModBuddy last ran from: the shell's own 2013_Config\InstallDir, for an install Steam doesn't know.
REM  4. Ask.
set "DIR=%~dp0"
:findmodbuddy
if exist "%DIR%XCOM ModBuddy.exe" goto foundmodbuddy
for %%P in ("%DIR%..") do set "UP=%%~fP"
if not "%UP:~-1%"=="\" set "UP=%UP%\"
if /i "%UP%"=="%DIR%" goto lookupmodbuddy
set "DIR=%UP%"
goto findmodbuddy

REM \x22 is a quote: a literal one would end the -Command argument.
:lookupmodbuddy
set "DIR="
for /f "delims=" %%D in ('powershell -NoProfile -Command "$found = $null; function Consider($dir) { if (-not $script:found -and $dir -and [IO.File]::Exists((Join-Path $dir 'XCOM ModBuddy.exe'))) { $script:found = [IO.Path]::GetFullPath($dir).TrimEnd('\') + '\' } }; $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath; if (-not $steam) { $steam = (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -ErrorAction SilentlyContinue).InstallPath }; if ($steam) { $steam = $steam.Replace('/', '\'); $libraries = @($steam); foreach ($vdf in (Join-Path $steam 'config\libraryfolders.vdf'), (Join-Path $steam 'steamapps\libraryfolders.vdf')) { if (Test-Path -LiteralPath $vdf) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($vdf), '\x22(?:path|\d+)\x22\s+\x22([^\x22]*:[^\x22]*)\x22')) { $libraries += $m.Groups[1].Value.Replace('\\', '\') } } }; foreach ($library in $libraries) { $acf = Join-Path $library 'steamapps\appmanifest_602410.acf'; if (Test-Path -LiteralPath $acf) { $m = [regex]::Match([IO.File]::ReadAllText($acf), '\x22installdir\x22\s+\x22([^\x22]+)\x22'); if ($m.Success) { Consider (Join-Path $library ('steamapps\common\' + $m.Groups[1].Value + '\Binaries\Win32\ModBuddy')) } } } }; Consider (Get-ItemProperty 'HKCU:\Software\Firaxis\XCOM_ModBuddy\2013_Config' -ErrorAction SilentlyContinue).InstallDir; $found" 2^>nul') do set "DIR=%%D"
if defined DIR goto foundmodbuddy

echo    %YELLOW%ModBuddy wasn't found.%RESET% Paste or drag in the SDK's folder, or its
echo    Binaries\Win32\ModBuddy folder, then press Enter. Enter on its own cancels.
:askmodbuddy
set "ANSWER="
set /p "ANSWER=%RESET%   Folder: "
if not defined ANSWER goto nomodbuddy
set "ANSWER=%ANSWER:"=%"
if not defined ANSWER goto nomodbuddy
for %%P in ("%ANSWER%") do set "ANSWER=%%~fP"
if "%ANSWER:~-1%"=="\" set "ANSWER=%ANSWER:~0,-1%"
if exist "%ANSWER%\XCOM ModBuddy.exe" set "DIR=%ANSWER%\" & goto foundmodbuddy
if exist "%ANSWER%\Binaries\Win32\ModBuddy\XCOM ModBuddy.exe" set "DIR=%ANSWER%\Binaries\Win32\ModBuddy\" & goto foundmodbuddy
echo    %RED%XCOM ModBuddy.exe isn't there.%RESET% Try another folder, or press Enter to cancel.
goto askmodbuddy

:foundmodbuddy
call :shortpath "%DIR:~0,-1%"
call :status ModBuddy "%GREY%%SHORT%%RESET%"

REM ModBuddy runs on the Visual Studio 2013 Isolated Shell, which always installs here.
set "FW=%WINDIR%\Microsoft.NET\Framework\v4.0.30319"
set "CSC=%FW%\csc.exe"
set "IDE=%ProgramFiles(x86)%\Microsoft Visual Studio 12.0\Common7\IDE"
set "EXT=%DIR%Extensions"
set "OUT=%EXT%\%ADDON%"
set "WORK=%TEMP%\%ADDON%-install"

REM Uninstalling from Extensions and Updates can't delete the loaded DLL. It renames extension.vsixmanifest to
REM .deleteme (DeleteDiscoverableFiles) and queues the folder in ExtensionManager\PendingDeletions, one value named
REM "<Id>,<Version>". On its next start ModBuddy skips the folder, then deletes it (AddScannedFile,
REM DeletePendingUninstalls), so a reinstall would vanish. ModBuddy's own installer drops that value when it
REM reinstalls a queued extension (CommitInstalledAndUninstalledExtensions); so do we, for our Id only.
REM Only an elevated ModBuddy can uninstall (UninstallInternal throws RequiresAdminRightsException), so the value
REM is in the elevated account's HKCU. Only an elevated start finishes the removal, after it has loaded; a normal
REM start leaves the folder and the value alone (tested).
set "INSTALLED=no"
set "INSTALLEDCOLOUR=%GREY%"
set "REMOVAL="
if exist "%OUT%\extension.vsixmanifest" call :installedversion "%OUT%\extension.vsixmanifest"
if exist "%OUT%\extension.vsixmanifest.deleteme" set "REMOVAL=1"
if defined REMOVAL call :installedversion "%OUT%\extension.vsixmanifest.deleteme"
if defined REMOVAL set "INSTALLED=%INSTALLED%, removal pending" & set "INSTALLEDCOLOUR=%YELLOW%"
call :status Installed "%INSTALLEDCOLOUR%%INSTALLED%%RESET%"
echo.
if defined REMOVAL goto askreinstall

call :section "Install"
echo    Builds the extension from the source in this file, puts it in
echo    Extensions\%ADDON%, and has ModBuddy load it on its next
echo    start. Nothing else is changed.
echo.
call :ask "Install?"
if errorlevel 2 goto declined
goto build

:askreinstall
call :section "Removal pending"
echo   %YELLOW%%VB%%RESET% You just removed %NAME% in ModBuddy. ModBuddy will delete this
echo   %YELLOW%%VB%%RESET% extension's files the next time it starts, along with this new install's files.
echo   %YELLOW%%VB%%RESET%
echo   %YELLOW%%VB%%RESET% %BOLD%Cancel the removal and reinstall?%RESET%
echo   %YELLOW%%VB%%RESET%
echo   %YELLOW%%VB%%RESET%  %KEYO%Y%KEYC%  Reinstall and cancel the removal. Windows asks for administrator
echo   %YELLOW%%VB%%RESET%       rights, because ModBuddy queued the removal as administrator.
echo   %YELLOW%%VB%%RESET%  %KEYO%N%KEYC%  Cancel this reinstall. To finish removing, start ModBuddy as admin
echo   %YELLOW%%VB%%RESET%       once, close it after it loads, and then re-run this install script.
echo.
call :ask "Reinstall?"
if errorlevel 2 goto declined

:build
echo.
call :section "Installing"
if not defined REMOVAL goto compile

REM Elevation needs a new process. It's this script with /cancelpending, hidden, and this window waits for it,
REM so the install carries on here. Exit code 99: the UAC prompt was refused.
powershell -NoProfile -Command "try { $p = Start-Process -FilePath $env:SELF -ArgumentList '/cancelpending' -Verb RunAs -WindowStyle Hidden -Wait -PassThru; exit $p.ExitCode } catch { exit 99 }"
if errorlevel 99 goto notelevated
if errorlevel 1 goto notcancelled
del /s /q "%OUT%\*.deleteme" >nul 2>&1
call :status Removal "%GREEN%cancelled%RESET%"

REM Build in TEMP, so a failed build never touches the installed copy.
:compile
set "MISSING="
set "REFS="
if not exist "%CSC%" set "MISSING=%CSC%"
if defined EDITOR_REFS for %%R in (%EDITOR_REFS%) do call :ref "%IDE%\CommonExtensions\Microsoft\Editor\%%R"
if defined PRIVATE_REFS for %%R in (%PRIVATE_REFS%) do call :ref "%IDE%\PrivateAssemblies\%%R"
if defined FRAMEWORK_REFS for %%R in (%FRAMEWORK_REFS%) do call :frameworkref "%%R"
if defined FIND_REFS for %%R in (%FIND_REFS%) do call :findref "%%R"
if defined MISSING goto buildmissing
rmdir /s /q "%WORK%" 2>nul
mkdir "%WORK%" 2>nul

REM Split this file: the C# after ::CSHARP:: goes to %ADDON%.cs, and each "::FILE:: <path>" section after it (a
REM pkgdef, snippets) to files\<path>, which is installed next to the DLL. In those files $InstallFolder$ becomes
REM the install folder, for files that need an absolute path and aren't a pkgdef (which has $PackageFolder$).
findstr /b /c:"::CSHARP::" "%~f0" >nul || goto damaged
powershell -NoProfile -Command "$out = @{}; $key = $null; foreach ($line in [IO.File]::ReadAllLines($env:SELF)) { if ($line -eq '::CSHARP::') { $key = $env:ADDON + '.cs' } elseif ($line.StartsWith('::FILE:: ')) { $key = 'files\' + $line.Substring(9) } elseif ($key) { [void]$out[$key].AppendLine($line); continue } else { continue }; $out[$key] = New-Object Text.StringBuilder }; foreach ($key in $out.Keys) { $path = Join-Path $env:WORK $key; [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path)); $text = $out[$key].ToString(); if ($key.StartsWith('files\')) { $text = $text.Replace('$InstallFolder$', $env:OUT) }; [IO.File]::WriteAllText($path, $text) }"
if not exist "%WORK%\%ADDON%.cs" goto damaged
"%CSC%" /nologo /target:library /optimize /out:"%WORK%\%ADDON%.dll" /lib:"%FW%\WPF" %REFS% "%WORK%\%ADDON%.cs" > "%WORK%\build.log" 2>&1
if errorlevel 1 goto buildfailed
call :status Build "%GREEN%done%RESET%"

REM An open ModBuddy keeps the DLL loaded (locked). Opening it for append, which writes nothing, tests that before
REM anything is replaced.
if exist "%OUT%\%ADDON%.dll" 2>nul (>>"%OUT%\%ADDON%.dll" call ) || goto locked
set "REPLACED="
if exist "%OUT%\extension.vsixmanifest" set "REPLACED=1"
if not exist "%OUT%" mkdir "%OUT%" 2>nul
copy /y "%WORK%\%ADDON%.dll" "%OUT%\%ADDON%.dll" >nul 2>&1 || goto cantwrite
if exist "%WORK%\files" xcopy "%WORK%\files" "%OUT%" /e /i /y /q >nul 2>&1 || goto cantwrite

REM InstallationTarget: Id is ModBuddy's AppName. Version must cover its ProductVersion, 2013.1.0 (both from
REM XCOM ModBuddy.Application.pkgdef); Firaxis's own [1.0] works only because MSI installs skip the check.
REM A pkgdef in files\ is listed as a VsPackage asset: the shell merges it into ModBuddy's configuration on the
REM rescan below, as it does the UnrealScript IDE plugin's. It adds keys under our own names; none of the host's.
REM License: the host shows it only in the VSIX install dialog (ExtensionInstallDialog), so here it's a record.
set "MANIFEST=%OUT%\extension.vsixmanifest"
 >"%MANIFEST%" echo ^<?xml version="1.0" encoding="utf-8"?^>
>>"%MANIFEST%" echo ^<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011"^>
>>"%MANIFEST%" echo   ^<Metadata^>
>>"%MANIFEST%" echo     ^<Identity Id="%ID%" Version="%VERSION%" Language="en-US" Publisher="%PUBLISHER%" /^>
>>"%MANIFEST%" echo     ^<DisplayName^>%NAME%^</DisplayName^>
>>"%MANIFEST%" echo     ^<Description xml:space="preserve"^>%SUMMARY%^</Description^>
>>"%MANIFEST%" echo     ^<License^>LICENSE.txt^</License^>
>>"%MANIFEST%" echo   ^</Metadata^>
>>"%MANIFEST%" echo   ^<Installation^>
>>"%MANIFEST%" echo     ^<InstallationTarget Id="XCOM ModBuddy" Version="[2013.1,)" /^>
>>"%MANIFEST%" echo   ^</Installation^>
>>"%MANIFEST%" echo   ^<Dependencies^>
>>"%MANIFEST%" echo     ^<Dependency Id="Microsoft.Framework.NDP" DisplayName="Microsoft .NET Framework" Version="[4.5,)" /^>
>>"%MANIFEST%" echo   ^</Dependencies^>
>>"%MANIFEST%" echo   ^<Assets^>
>>"%MANIFEST%" echo     ^<Asset Type="Microsoft.VisualStudio.MefComponent" Path="%ADDON%.dll" /^>
for %%F in ("%WORK%\files\*.pkgdef") do >>"%MANIFEST%" echo     ^<Asset Type="Microsoft.VisualStudio.VsPackage" Path="%%~nxF" /^>
>>"%MANIFEST%" echo   ^</Assets^>
>>"%MANIFEST%" echo ^</PackageManifest^>

REM The Extension Manager rescans its folders only when this file's time changes
REM (GetLastExtensionsChangedTimestamp). The host creates it, or sets its time, the same way when it installs a
REM per-machine extension (UpdateLastConfigurationChange).
type nul > "%EXT%\extensions.configurationchanged"
call :status Install "%GREEN%done%RESET%"

set "AGAIN=Start"
tasklist /fi "imagename eq XCOM ModBuddy.exe" 2>nul | find /i "XCOM ModBuddy.exe" >nul && set "AGAIN=Restart"
echo.
call :section "Done"
if defined REPLACED echo    %GREEN%Updated.%RESET% %AGAIN% ModBuddy to use the new version.
if not defined REPLACED echo    %GREEN%Installed.%RESET% %AGAIN% ModBuddy to use it.
echo    %GREY%To remove it: ModBuddy ^> Tools ^> Extensions and Updates ^> %NAME% ^> Uninstall%RESET%
set "RC=0"
goto finish

:nomodbuddy
call :failed
echo    No ModBuddy folder was given. Put this file in the SDK's Binaries\Win32\ModBuddy
echo    folder and run it there.
goto unchanged

:notelevated
call :status Removal "%RED%failed%RESET%"
call :failed
echo    Administrator rights weren't granted, so the removal is still pending.
goto unchanged

:notcancelled
call :status Removal "%RED%failed%RESET%"
call :failed
echo    Couldn't cancel ModBuddy's pending removal.
goto unchanged

:buildmissing
call :status Build "%RED%failed%RESET%"
call :failed
echo    This file is missing: %MISSING%
echo    Building needs .NET Framework 4 and ModBuddy's Visual Studio 2013 shell.
goto unchanged

:damaged
call :status Build "%RED%failed%RESET%"
call :failed
echo    This installer is damaged: the source at its end is missing. Download it again.
goto unchanged

:buildfailed
call :status Build "%RED%failed%RESET%"
call :failed
type "%WORK%\build.log"
echo.
echo    The compiler's errors are above.
goto unchanged

:locked
call :status Install "%RED%failed%RESET%"
call :failed
echo    ModBuddy is open and has %NAME% loaded, so its files are
echo    locked. Close every ModBuddy window, then run this again.
goto unchanged

:cantwrite
call :status Install "%RED%failed%RESET%"
call :failed
echo    Couldn't write to %OUT%.
echo    Run this as administrator, or check that folder's permissions.
goto unchanged

:declined
echo.
:unchanged
echo    %GREY%Nothing was changed.%RESET%
set "RC=1"

:finish
if defined WORK rmdir /s /q "%WORK%" 2>nul
echo.
call :rule
echo    %GREY%Press any key to close.%RESET%
pause >nul
endlocal & exit /b %RC%

REM Elevated, hidden, run by the Removal step: drops our Id's value from ModBuddy's deletion queue in this
REM account's HKCU.
:cancelpending
set "PENDING=HKCU\Software\Firaxis\XCOM_ModBuddy\2013\ExtensionManager\PendingDeletions"
for /f "tokens=1" %%V in ('reg query "%PENDING%" 2^>nul ^| findstr /i /l /c:"%ID%,"') do reg delete "%PENDING%" /v "%%V" /f >nul 2>&1 || exit /b 1
exit /b 0

REM The footer: a rule, the question, then a single key. choice prints the key it took; ERRORLEVEL is 1 for Y,
REM 2 for N. set /p drops a prompt's leading blanks, so the prompt starts with RESET.
:ask
call :rule
<nul set /p "=%RESET%   %YELLOW%%~1%RESET%   %KEYO%Y%KEYC% Yes   %KEYO%N%KEYC% No   "
choice /c YN /n
exit /b %ERRORLEVEL%

REM The "Not installed" section that every failure ends in.
:failed
echo.
call :section "Not installed" RED
exit /b

REM A heading inside a rule: "-- Title -------". The title is BOLD unless a colour variable is named.
:section
set "SECTIONCOLOUR=%BOLD%"
if not "%~2"=="" call set "SECTIONCOLOUR=%%%~2%%"
set "TITLE=%~1"
set "FILL=92"
:sectionlength
if not defined TITLE goto sectiondraw
set "TITLE=%TITLE:~1%"
set /a FILL-=1
goto sectionlength
:sectiondraw
call set "FILLER=%%LINE:~0,%FILL%%%"
echo   %GREY%%DEC%%LINE:~0,2%%ASCII%%RESET% %SECTIONCOLOUR%%~1%RESET% %GREY%%DEC%%FILLER%%ASCII%%RESET%
exit /b

:rule
echo   %GREY%%DEC%%LINE%%ASCII%%RESET%
exit /b

REM One row of a section: label in a fixed-width column.
:status
set "LABEL=%~1            "
echo    %LABEL:~0,12%%~2
exit /b

REM The drive, "...", and the last four folders, so the row fits; a shorter path is shown whole.
:shortpath
set "REST=%~1"
set "SHORT="
set "DEPTH=0"
:shortpathnext
for %%A in ("%REST%") do set "LEAF=%%~nxA" & set "UPPER=%%~dpA"
set "SHORT=\%LEAF%%SHORT%"
set /a DEPTH+=1
if not "%UPPER:~3%"=="" goto shortpathup
set "SHORT=%UPPER:~0,2%%SHORT%"
exit /b
:shortpathup
set "REST=%UPPER:~0,-1%"
if %DEPTH% lss 4 goto shortpathnext
set "SHORT=%REST:~0,2%\...%SHORT%"
exit /b

REM The Version attribute of the manifest's Identity. This script writes Id first, so it's the 4th "-delimited
REM token.
:installedversion
set "INSTALLED=installed"
for /f tokens^=4^ delims^=^" %%V in ('findstr /c:"<Identity " "%~1"') do set "INSTALLED=%%V"
exit /b

REM Adds a /r: for an assembly by path; records the first one that's missing.
:ref
if exist "%~1" goto refexists
if not defined MISSING set "MISSING=%~1"
exit /b
:refexists
set REFS=%REFS% /r:"%~1"
exit /b

REM .NET assemblies resolve through csc's own folder and /lib (WPF).
:frameworkref
set REFS=%REFS% /r:"%~1"
exit /b

REM Adds a /r: for Name@Version. GAC folders are <version>__<token> (.NET 2 and earlier, in assembly\GAC or
REM GAC_MSIL) or v4.0_<version>__<token> (.NET 4, in Microsoft.NET\assembly\GAC_MSIL), so the version picks one when
REM several are installed side by side.
:findref
for /f "tokens=1,2 delims=@" %%A in ("%~1") do set "REFNAME=%%A" & set "REFVERSION=%%B"
set "FOUND="
for /f "delims=" %%F in ('dir /s /b "%IDE%\%REFNAME%.dll" 2^>nul') do if not defined FOUND set "FOUND=%%F"
for %%G in ("%WINDIR%\Microsoft.NET\assembly\GAC_MSIL" "%WINDIR%\assembly\GAC_MSIL" "%WINDIR%\assembly\GAC") do for /d %%D in ("%%~G\%REFNAME%\*%REFVERSION%*") do if not defined FOUND if exist "%%D\%REFNAME%.dll" set "FOUND=%%D\%REFNAME%.dll"
if not defined FOUND goto findrefmissing
set REFS=%REFS% /r:"%FOUND%"
exit /b
:findrefmissing
if not defined MISSING set "MISSING=%REFNAME%.dll, version %REFVERSION%"
exit /b

REM Colours and line drawing use the console's VT sequences, Windows 10 and later. Older consoles would print the
REM codes as text, so there the lines are ASCII and the text is plain. VB is the vertical bar: a bare | in an echo
REM would be a pipe, hence ^|.
:colours
set "BOLD=" & set "GREEN=" & set "RED=" & set "YELLOW=" & set "GREY=" & set "RESET="
set "DEC=" & set "ASCII=" & set "KEYO=[" & set "KEYC=]"
set "VB=^|" & set "TL=+" & set "TR=+" & set "BL=+" & set "BR=+"
set "LINE=------------------------------------------------------------------------------------------------"
ver | findstr /r /c:" 10\.[0-9]" >nul || exit /b
for /f %%E in ('echo prompt $E^| cmd') do set "ESC=%%E"
set "BOLD=%ESC%[97m" & set "GREEN=%ESC%[92m" & set "RED=%ESC%[91m"
set "YELLOW=%ESC%[93m" & set "GREY=%ESC%[90m" & set "RESET=%ESC%[0m"
set "KEYO=%ESC%[97;100m " & set "KEYC= %ESC%[0m"
REM DEC line drawing (ESC ( 0) maps q to a horizontal line, x to a vertical one, and l k m j to the corners;
REM ESC ( B switches back. It keeps this file plain ASCII.
set "DEC=%ESC%(0" & set "ASCII=%ESC%(B"
set "VB=%ESC%(0x%ESC%(B" & set "TL=l" & set "TR=k" & set "BL=m" & set "BR=j"
set "LINE=qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq"
exit /b

::CSHARP::
// Copyright (C) 2026 SurferJay. SPDX-License-Identifier: GPL-3.0-or-later, with an additional permission to
// link with ModBuddy and Visual Studio. Terms: LICENSE.txt, at the end of the installer and beside the DLL.

// Config Colouring: a MEF editor extension for XCOM ModBuddy (VS 2013 Isolated Shell).
// Colours XCOM 2 config files (.ini): comments, sections, keys and their prefixes and indexes, values, structs and
// their fields, strings and line continuations. Lines the game would skip or misread are marked as stray.
// Its colours are set on its own page, Tools > Options > Config Colouring > Colours (below), as Localization
// Colouring's are: ModBuddy's Fonts and Colors has no Text Editor group to set them in.
//
// .ini is Firaxis's "Unreal Configuration" content type (UnrealConfigurationProvider), whose classifier gives the
// editor's standard types from an Irony scan. Ours runs beside it (classifiers aggregate) and wins where both colour.
namespace ConfigColouring {
    using System;
    using System.Collections.Generic;
    using System.ComponentModel.Composition;
    using System.IO;
    using System.Runtime.InteropServices;
    using System.Windows;
    using System.Windows.Media;
    using Microsoft.VisualStudio.Text;
    using Microsoft.VisualStudio.Text.Classification;
    using Microsoft.VisualStudio.Text.Editor;
    using Microsoft.VisualStudio.Text.Tagging;
    using Microsoft.VisualStudio.Utilities;
    using StringBuilder = System.Text.StringBuilder;

    internal static class ContentTypes {
        public const string Configuration = "Unreal Configuration"; // Firaxis's, exported with its .ini mapping
    }

// MEF reads these fields' attributes, never their values: CS0649 ("never assigned") is noise.
#pragma warning disable 649
    // Our classification types, one per Colours page item; each is also its format's name and the item's key in
    // Settings.txt. Boolean, Comment, Equals, Key index, Number and Punctuation go over the editor's standard types,
    // which the classifier gives the same spans: with no colour of their own they show the editor's.
    internal static class Classifications {
        public const string Section      = "Config Section";
        public const string Key          = "Config Key";
        public const string Prefix       = "Config Key Prefix";
        public const string Index        = "Config Key Index";
        public const string EqualsSign   = "Config Equals";
        public const string Field        = "Config Field";
        public const string Value        = "Config Value";
        public const string Number       = "Config Number";
        public const string Boolean      = "Config Boolean";
        public const string String       = "Config String";
        public const string Escape       = "Config Escape";
        public const string Punctuation  = "Config Punctuation";
        public const string Continuation = "Config Continuation";
        public const string Comment      = "Config Comment";
        public const string Stray        = "Config Stray Text";

        // clang-format off: a table, one export per line.
        [Export][Name(Section)]      internal static ClassificationTypeDefinition SectionType;
        [Export][Name(Key)]          internal static ClassificationTypeDefinition KeyType;
        [Export][Name(Prefix)]       internal static ClassificationTypeDefinition PrefixType;
        [Export][Name(Index)]        internal static ClassificationTypeDefinition IndexType;
        [Export][Name(EqualsSign)]   internal static ClassificationTypeDefinition EqualsType;
        [Export][Name(Field)]        internal static ClassificationTypeDefinition FieldType;
        [Export][Name(Value)]        internal static ClassificationTypeDefinition ValueType;
        [Export][Name(Number)]       internal static ClassificationTypeDefinition NumberType;
        [Export][Name(Boolean)]      internal static ClassificationTypeDefinition BooleanType;
        [Export][Name(String)]       internal static ClassificationTypeDefinition StringType;
        [Export][Name(Escape)]       internal static ClassificationTypeDefinition EscapeType;
        [Export][Name(Punctuation)]  internal static ClassificationTypeDefinition PunctuationType;
        [Export][Name(Continuation)] internal static ClassificationTypeDefinition ContinuationType;
        [Export][Name(Comment)]      internal static ClassificationTypeDefinition CommentType;
        [Export][Name(Stray)]        internal static ClassificationTypeDefinition StrayType;
        // clang-format on
    }
#pragma warning restore 649

    // == Formats ======================================================================================================

    // One item's colours. Fonts and Colors keeps one default per item for every theme (MEFFontAndColorCategory reads
    // the format's ForegroundColor), so Shared is a mid-tone that reads on both, about 4:1 on each: no colour reaches
    // 4.5:1 on both #1E1E1E and white. ThemeColours shows Dark or Light in its place.
    internal sealed class ThemedColour {
        public readonly Color Shared, Dark, Light;

        public ThemedColour(int shared, int dark, int light) {
            Shared = Rgb(shared);
            Dark   = Rgb(dark);
            Light  = Rgb(light);
        }

        public static bool Same(Color a, Color b) {
            return a.R == b.R && a.G == b.G && a.B == b.B;
        }

        private static Color Rgb(int rgb) {
            return Color.FromRgb((byte)(rgb >> 16), (byte)(rgb >> 8), (byte)rgb);
        }
    }

    // Hues shared with Localization Colouring's (the user's Dark set): sections purple, keys blue, the equals sign red,
    // escapes orange, stray text white on red. Strings are IntelliSense's sand, prefixes yellow (they change what the
    // line does), fields a lighter blue than keys, continuations teal. Light (and Blue, also white) keeps each hue at
    // 4.5:1 or more on white. Boolean, Comment, Key index, Number and Punctuation have none: they stay the editor's.
    internal static class Palette {
        // clang-format off: a table, aligned by column.
        public static readonly Dictionary<string, ThemedColour> Colours = new Dictionary<string, ThemedColour> {
            //                                               Shared    Dark      Light
            { Classifications.Section,      new ThemedColour(0x9E53D7, 0xB267E6, 0x8B3FC8) },
            { Classifications.Key,          new ThemedColour(0x1E90E0, 0x3CB0FF, 0x0070C1) },
            { Classifications.Prefix,       new ThemedColour(0xB4A026, 0xE8D44D, 0x806C00) },
            { Classifications.EqualsSign,   new ThemedColour(0xE14848, 0xFF6565, 0xC42B2B) },
            { Classifications.Field,        new ThemedColour(0x4E8FC0, 0x9CDCFE, 0x1F5F99) },
            { Classifications.Value,        new ThemedColour(0x7F7F7F, 0xFFFFFF, 0x000000) },
            { Classifications.String,       new ThemedColour(0x957A46, 0xFFFFFF, 0x795E26) },
            { Classifications.Escape,       new ThemedColour(0xC85D00, 0xE07000, 0xB04A00) },
            { Classifications.Continuation, new ThemedColour(0x3AA4A4, 0x4EC9B0, 0x267F99) },
            { Classifications.Stray,        new ThemedColour(0xFFFFFF, 0xFFFFFF, 0xFFFFFF) },
        };
        public static readonly Dictionary<string, ThemedColour> Backgrounds = new Dictionary<string, ThemedColour> {
            { Classifications.Stray,        new ThemedColour(0xE51400, 0xE51400, 0xE51400) },
        };
        // clang-format on

        // What shapes a line: its section, key and prefix, and where it goes on.
        public static readonly string[] Bold = {
            Classifications.Section,
            Classifications.Key,
            Classifications.Prefix,
            Classifications.Continuation,
        };
    }

    // After "Formal Language Priority", where the editor's standard types sit, so ours win over Firaxis's and over the
    // standard type under Boolean, Comment, Equals, Key index, Number and Punctuation. A format with no colour changes
    // nothing until the user picks one.
    internal abstract class Format : ClassificationFormatDefinition {
        protected Format(string name) {
            DisplayName = name;
            ThemedColour colour;
            if (Palette.Colours.TryGetValue(name, out colour)) ForegroundColor = colour.Shared;
            if (Palette.Backgrounds.TryGetValue(name, out colour)) BackgroundColor = colour.Shared;
            if (Array.IndexOf(Palette.Bold, name) >= 0) IsBold = true;
        }
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Section)]
    [Name(Classifications.Section)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class SectionFormat : Format {
        public SectionFormat() : base(Classifications.Section) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Key)]
    [Name(Classifications.Key)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class KeyFormat : Format {
        public KeyFormat() : base(Classifications.Key) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Prefix)]
    [Name(Classifications.Prefix)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class PrefixFormat : Format {
        public PrefixFormat() : base(Classifications.Prefix) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Index)]
    [Name(Classifications.Index)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class IndexFormat : Format {
        public IndexFormat() : base(Classifications.Index) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.EqualsSign)]
    [Name(Classifications.EqualsSign)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class EqualsFormat : Format {
        public EqualsFormat() : base(Classifications.EqualsSign) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Field)]
    [Name(Classifications.Field)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class FieldFormat : Format {
        public FieldFormat() : base(Classifications.Field) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Value)]
    [Name(Classifications.Value)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class ValueFormat : Format {
        public ValueFormat() : base(Classifications.Value) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Number)]
    [Name(Classifications.Number)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class NumberFormat : Format {
        public NumberFormat() : base(Classifications.Number) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Boolean)]
    [Name(Classifications.Boolean)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class BooleanFormat : Format {
        public BooleanFormat() : base(Classifications.Boolean) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.String)]
    [Name(Classifications.String)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class StringFormat : Format {
        public StringFormat() : base(Classifications.String) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Escape)]
    [Name(Classifications.Escape)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class EscapeFormat : Format {
        public EscapeFormat() : base(Classifications.Escape) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Punctuation)]
    [Name(Classifications.Punctuation)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class PunctuationFormat : Format {
        public PunctuationFormat() : base(Classifications.Punctuation) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Continuation)]
    [Name(Classifications.Continuation)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class ContinuationFormat : Format {
        public ContinuationFormat() : base(Classifications.Continuation) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Comment)]
    [Name(Classifications.Comment)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class CommentFormat : Format {
        public CommentFormat() : base(Classifications.Comment) {}
    }

    [Export(typeof(EditorFormatDefinition))]
    [ClassificationType(ClassificationTypeNames = Classifications.Stray)]
    [Name(Classifications.Stray)]
    [UserVisible(true)]
    [Order(After = "Formal Language Priority")]
    internal sealed class StrayFormat : Format {
        public StrayFormat() : base(Classifications.Stray) {}
    }

    // == The Colours page's items and the user's picks ================================================================

    internal static class BorderStyles {
        public const string None   = "None";
        public const string Solid  = "Solid";
        public const string Dashed = "Dashed";
        public const string Dotted = "Dotted";

        public static readonly string[] All = { None, Solid, Dashed, Dotted };
    }

    // One element on the Colours page: an item of ours in the "text" map, its label, what it covers, and the token
    // kind the lexer gives it.
    internal sealed class ColourItem {
        public static readonly double[] BorderWidths = { 1, 1.5, 2 };

        public readonly string    Name;
        public readonly string    Label;
        public readonly string    Hint;
        public readonly TokenKind Kind;
        // The editor's standard format under this item: "Comment", "Keyword", "Number", "Operator" or "String", each over
        // the standard classification type of the same name in lower case (StandardClassification.Implementation's
        // format definitions). Its colour shows where the item has none of its own. null: the default text.
        public readonly string    Editors;

        // clang-format off: a table, aligned by column. In the page's order: by label.
        public static readonly ColourItem[] All = {
            new ColourItem(Classifications.Boolean,      "Boolean",      TokenKind.Boolean,      "Keyword",  "true and false, any case; starts as the editor's keyword"),
            new ColourItem(Classifications.Comment,      "Comment",      TokenKind.Comment,      "Comment",  "; and // comments, on their own line or after a value; # lines too; starts as the editor's"),
            new ColourItem(Classifications.Continuation, "Continuation", TokenKind.Continuation, null,       "The \\\\ that joins the next line to this one; only at the line's very end. After a comment it takes the next line into the comment"),
            new ColourItem(Classifications.EqualsSign,   "Equals",       TokenKind.EqualsSign,   "Operator", "The = between a key and its value, in structs too"),
            new ColourItem(Classifications.Escape,       "Escape",       TokenKind.Escape,       null,       "\\\" and \\n in strings"),
            new ColourItem(Classifications.Field,        "Field",        TokenKind.Field,        null,       "Struct fields: AbilityName= in (AbilityName=\"SwordSlice\")"),
            new ColourItem(Classifications.Key,          "Key",          TokenKind.Key,          null,       "SoldierRanks=, bAllowRetreat="),
            new ColourItem(Classifications.Index,        "Key index",    TokenKind.Index,        "Number",   "The 0 in MaxEngagedEnemies[0]=; starts as the editor's number"),
            new ColourItem(Classifications.Prefix,       "Key prefix",   TokenKind.Prefix,       null,       "Before a key: + adds if new, . adds, - removes, ! empties the array; the . in Key.="),
            new ColourItem(Classifications.Number,       "Number",       TokenKind.Number,       "Number",   "4, -1, 0.5, 10.0f; starts as the editor's"),
            new ColourItem(Classifications.Punctuation,  "Punctuation",  TokenKind.Operator,     "Operator", "( ) , and a key index's [ ]; starts as the editor's"),
            new ColourItem(Classifications.Section,      "Section",      TokenKind.Section,      null,       "[XComGame.X2Ability_Default], [StandardShot X2AbilityTemplate]"),
            new ColourItem(Classifications.Stray,        "Stray text",   TokenKind.Stray,        null,       "What the game skips or misreads: a key before any section or with odd characters, no =, a key or field with no value (\"\" is an empty one), anything after a value, unclosed quotes and brackets, struct items that aren't Name=Value, a comment inside brackets, blanks after \\\\ and the statement they cut off, a line a comment's \\\\ takes in"),
            new ColourItem(Classifications.String,       "String",       TokenKind.String,       "String",   "Quoted text, quotes included"),
            new ColourItem(Classifications.Value,        "Value",        TokenKind.Value,        null,       "Unquoted values: names, enum values, paths"),
        };
        // clang-format on

        private ColourItem(string name, string label, TokenKind kind, string editors, string hint) {
            Name    = name;
            Label   = label;
            Kind    = kind;
            Editors = editors;
            Hint    = hint;
        }

        public static ColourItem Find(string name) {
            foreach (ColourItem item in All) {
                if (item.Name == name) return item;
            }
            return null;
        }

        // Bold by default (Palette.Bold). Set on every restyle, not left to the format: the host can keep an older
        // format default from its Fonts and Colors cache (Localization Colouring 1.1 to 1.2, host notes).
        public bool IsBold {
            get { return Array.IndexOf(Palette.Bold, Name) >= 0; }
        }

        public static ColourItem Of(TokenKind kind) {
            foreach (ColourItem item in All) {
                if (item.Kind == kind) return item;
            }
            return null;
        }

        // The user's colour for the theme, else ours; null: the original's (the editor's own, or no background).
        public Color? Colour(ItemStyle style, string theme, bool isBackground) {
            Color pick;
            if (style != null && (isBackground ? style.Background : style.Foreground).TryGetValue(theme, out pick)) {
                return pick;
            }
            return Default(theme, isBackground);
        }

        public Color? Default(string theme, bool isBackground) {
            ThemedColour colour;
            if ((isBackground ? Palette.Backgrounds : Palette.Colours).TryGetValue(Name, out colour)) {
                return theme == Themes.Dark ? colour.Dark : colour.Light;
            }
            return null;
        }

        // A pick of the item's own colour is no pick.
        public bool IsDefault(Color colour, string theme, bool isBackground) {
            Color? ours = Default(theme, isBackground);
            return ours.HasValue && ThemedColour.Same(colour, ours.Value);
        }

        // The border's colour; null: the text's.
        public Color? Border(ItemStyle style, string theme) {
            Color pick;
            if (style != null && style.Border.TryGetValue(theme, out pick)) return pick;
            return null;
        }

        public string BorderStyle(ItemStyle style, string theme) {
            string line;
            return style != null && style.BorderStyle.TryGetValue(theme, out line) ? line : BorderStyles.None;
        }

        public double BorderWidth(ItemStyle style, string theme) {
            double width;
            return style != null && style.BorderWidth.TryGetValue(theme, out width) ? width : BorderWidths[0];
        }
    }

    // An item's picks, every one by theme: a theme with no pick has the item's own.
    internal sealed class ItemStyle {
        public static readonly string[] Flags = { "Bold", "Italic", "Underline", "Strikethrough" };

        // clang-format off: bug, it splits the alignment at a generic type.
        public readonly Dictionary<string, Color>  Foreground    = new Dictionary<string, Color>();
        public readonly Dictionary<string, Color>  Background    = new Dictionary<string, Color>();
        public readonly Dictionary<string, Color>  Border        = new Dictionary<string, Color>();
        public readonly Dictionary<string, bool>   Bold          = new Dictionary<string, bool>();
        public readonly Dictionary<string, bool>   Italic        = new Dictionary<string, bool>();
        public readonly Dictionary<string, bool>   Underline     = new Dictionary<string, bool>();
        public readonly Dictionary<string, bool>   Strikethrough = new Dictionary<string, bool>();
        public readonly Dictionary<string, double> BorderWidth   = new Dictionary<string, double>();
        public readonly Dictionary<string, string> BorderStyle   = new Dictionary<string, string>(); // BorderStyles
        // clang-format on

        public bool IsEmpty {
            get {
                foreach (string theme in Themes.All) {
                    if (!IsEmptyIn(theme)) return false;
                }
                return true;
            }
        }

        public bool IsEmptyIn(string theme) {
            foreach (System.Collections.IDictionary picks in All()) {
                if (picks.Contains(theme)) return false;
            }
            return true;
        }

        // Drops every pick in a theme.
        public void Clear(string theme) {
            foreach (System.Collections.IDictionary picks in All()) picks.Remove(theme);
        }

        public Dictionary<string, Color> Colours(string side) {
            return side == "Foreground" ? Foreground : side == "Background" ? Background : Border;
        }

        // Bold, Italic, Underline or Strikethrough.
        public Dictionary<string, bool> Flag(string name) {
            return name == "Bold" ? Bold : name == "Italic" ? Italic : name == "Underline" ? Underline : Strikethrough;
        }

        // The theme's pick; null: the item's own.
        public bool? FlagIn(string name, string theme) {
            bool isOn;
            if (Flag(name).TryGetValue(theme, out isOn)) return isOn;
            return null;
        }

        private System.Collections.IDictionary[] All() {
            return new System.Collections.IDictionary[] {
                Foreground, Background, Border, Bold, Italic, Underline, Strikethrough, BorderWidth, BorderStyle,
            };
        }
    }

    // The Colours page's picks, kept in Settings.txt beside the DLL, every one by theme:
    // "Colour.<item>.<theme>.Foreground=#RRGGBB" (and Background, Border), "Colour.<item>.<theme>.Bold=1" (and Italic,
    // Underline, Strikethrough), "Colour.<item>.<theme>.BorderWidth=1.5" and
    // "Colour.<item>.<theme>.BorderStyle=Dotted". Changed live by the page; Save on OK, Load (dropping the rest) on
    // Cancel.
    internal static class ColourSettings {
        private const string Prefix = "Colour.";

        private static Dictionary<string, ItemStyle> _styles;

        // null when the item has no picks.
        public static ItemStyle Find(string item) {
            Loaded();
            ItemStyle style;
            return _styles.TryGetValue(item, out style) && !style.IsEmpty ? style : null;
        }

        public static ItemStyle Edit(string item) {
            Loaded();
            ItemStyle style;
            if (!_styles.TryGetValue(item, out style)) _styles[item] = style = new ItemStyle();
            return style;
        }

        // The items with a border in the theme in use. Only those are tagged: a tag in a theme without a border would
        // still draw its marker. Empty until a map is styled.
        public static List<ColourItem> Bordered() {
            var    bordered = new List<ColourItem>();
            string theme    = ThemeColours.Theme;
            if (theme == null) return bordered;
            foreach (ColourItem item in ColourItem.All) {
                if (item.BorderStyle(Find(item.Name), theme) != BorderStyles.None) bordered.Add(item);
            }
            return bordered;
        }

        public static bool IsChanged(string item, string theme) {
            ItemStyle style = Find(item);
            return style != null && !style.IsEmptyIn(theme);
        }

        public static bool IsAnyChanged(string theme) {
            foreach (ColourItem item in ColourItem.All) {
                if (IsChanged(item.Name, theme)) return true;
            }
            return false;
        }

        public static void Reset(string item, string theme) {
            Edit(item).Clear(theme);
        }

        public static void ResetAll(string theme) {
            foreach (ColourItem item in ColourItem.All) Reset(item.Name, theme);
        }

        public static void Load() {
            _styles = new Dictionary<string, ItemStyle>();
            foreach (KeyValuePair<string, string> pair in Settings.Group(Prefix)) {
                foreach (ColourItem item in ColourItem.All) {
                    string start = Prefix + item.Name + ".";
                    if (pair.Key.StartsWith(start)) Read(Edit(item.Name), pair.Key.Substring(start.Length), pair.Value);
                }
            }
            foreach (ColourItem item in ColourItem.All) Tidy(item, Edit(item.Name));
        }

        // Drops picks that are now the item's own: the page drops those when they're made, so a later default change
        // still reaches them, as Localization Colouring's does (its 1.7.21 defaults were the user's own Dark picks).
        private static void Tidy(ColourItem item, ItemStyle style) {
            foreach (string theme in Themes.All) {
                foreach (bool isBackground in new[] { false, true }) {
                    var   picks = isBackground ? style.Background : style.Foreground;
                    Color pick;
                    if (picks.TryGetValue(theme, out pick) && item.IsDefault(pick, theme, isBackground)) {
                        picks.Remove(theme);
                    }
                }
                foreach (string name in ItemStyle.Flags) {
                    bool isOwn = name == "Bold" && item.IsBold;
                    if (style.FlagIn(name, theme) == isOwn) style.Flag(name).Remove(theme);
                }
                if (item.BorderStyle(style, theme) == BorderStyles.None) style.BorderStyle.Remove(theme);
                if (item.BorderWidth(style, theme) == ColourItem.BorderWidths[0]) style.BorderWidth.Remove(theme);
            }
        }

        public static void Save() {
            Loaded();
            var values = new Dictionary<string, string>();
            foreach (KeyValuePair<string, ItemStyle> pair in _styles) {
                string    start = Prefix + pair.Key + ".";
                ItemStyle style = pair.Value;
                foreach (string side in new[] { "Foreground", "Background", "Border" }) {
                    foreach (KeyValuePair<string, Color> colour in style.Colours(side)) {
                        values[start + colour.Key + "." + side] = Hex(colour.Value);
                    }
                }
                foreach (string name in ItemStyle.Flags) {
                    foreach (KeyValuePair<string, bool> flag in style.Flag(name)) {
                        values[start + flag.Key + "." + name] = flag.Value ? "1" : "0";
                    }
                }
                foreach (KeyValuePair<string, double> width in style.BorderWidth) {
                    values[start + width.Key + ".BorderWidth"] =
                        width.Value.ToString(System.Globalization.CultureInfo.InvariantCulture);
                }
                foreach (KeyValuePair<string, string> line in style.BorderStyle) {
                    values[start + line.Key + ".BorderStyle"] = line.Value;
                }
            }
            Settings.SetGroup(Prefix, values, "the colours won't last past this session");
        }

        public static string Hex(Color colour) {
            return "#" + colour.R.ToString("X2") + colour.G.ToString("X2") + colour.B.ToString("X2");
        }

        // "#RRGGBB" or "RRGGBB"; null otherwise.
        public static Color? Parse(string text) {
            text = text.Trim().TrimStart('#');
            int rgb;
            if (text.Length != 6 || !int.TryParse(text, System.Globalization.NumberStyles.HexNumber, null, out rgb)) {
                return null;
            }
            return Color.FromRgb((byte)(rgb >> 16), (byte)(rgb >> 8), (byte)rgb);
        }

        private static void Loaded() {
            if (_styles == null) Load();
        }

        // key: "<theme>.<name>": "Dark.Foreground", "Dark.Bold", "Dark.BorderStyle". An unknown key or value is
        // dropped: it was hand-edited.
        private static void Read(ItemStyle style, string key, string value) {
            var parts = key.Split('.');
            if (parts.Length != 2 || Array.IndexOf(Themes.All, parts[0]) < 0) return;
            string theme = parts[0], name = parts[1];
            var    colour = Parse(value);

            double width;
            if (name == "Foreground" || name == "Background" || name == "Border") {
                if (colour.HasValue) style.Colours(name)[theme] = colour.Value;
            } else if (name == "BorderStyle") {
                if (Array.IndexOf(BorderStyles.All, value) >= 0) style.BorderStyle[theme] = value;
            } else if (name == "BorderWidth") {
                if (double.TryParse(value, System.Globalization.NumberStyles.Float,
                                    System.Globalization.CultureInfo.InvariantCulture, out width) &&
                    Array.IndexOf(ColourItem.BorderWidths, width) >= 0) {
                    style.BorderWidth[theme] = width;
                }
            } else if (Array.IndexOf(ItemStyle.Flags, name) >= 0 && (value == "0" || value == "1")) {
                style.Flag(name)[theme] = value == "1";
            }
        }
    }

    // Settings.txt beside the DLL: key=value lines. Our own folder, so it goes with the addon.
    internal static class Settings {
        private static Dictionary<string, string> _values;

        // Every key starting with prefix, with its value.
        public static Dictionary<string, string> Group(string prefix) {
            Load();
            var group = new Dictionary<string, string>();
            foreach (KeyValuePair<string, string> pair in _values) {
                if (pair.Key.StartsWith(prefix)) group[pair.Key] = pair.Value;
            }
            return group;
        }

        // Replaces every key starting with prefix with values (whole keys), in one write. effect: what's lost if the
        // file can't be written.
        public static void SetGroup(string prefix, Dictionary<string, string> values, string effect) {
            Load();
            foreach (string key in Group(prefix).Keys) _values.Remove(key);
            foreach (KeyValuePair<string, string> pair in values) _values[pair.Key] = pair.Value;
            try {
                var lines = new List<string>();
                foreach (KeyValuePair<string, string> pair in _values) lines.Add(pair.Key + "=" + pair.Value);
                File.WriteAllLines(FilePath, lines.ToArray());
            } catch (Exception e) {
                Log.Warn("Settings.txt couldn't be written, so " + effect + ": " + e.Message);
            }
        }

        private static string FilePath {
            get { return Path.Combine(Path.GetDirectoryName(typeof(Settings).Assembly.Location), "Settings.txt"); }
        }

        private static void Load() {
            if (_values != null) return;
            _values = new Dictionary<string, string>();
            try {
                if (!File.Exists(FilePath)) return;
                foreach (string line in File.ReadAllLines(FilePath)) {
                    int equals = line.IndexOf('=');
                    if (equals > 0) _values[line.Substring(0, equals)] = line.Substring(equals + 1);
                }
            } catch (IOException e) {
                Log.Warn("Settings.txt couldn't be read, so the colours start as the defaults: " + e.Message);
            }
        }
    }

    // == Themes =======================================================================================================

    // The theme service's id, as Shell.12.0's embedded SVsColorThemeService has it: GetGlobalService asks by this GUID.
    [ComImport]
    [Guid("0D915B59-2ED7-472A-9DE8-9161737EA1C5")]
    [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface SVsColorThemeService {}

    // ModBuddy's three colour themes, by name, in its order. Blue's editor is Light's (assumed: both white). Copied
    // from UnrealScript IntelliSense 0.47.5, user-tested there; the two addons share no code.
    internal static class Themes {
        public const string Blue  = "Blue";
        public const string Dark  = "Dark";
        public const string Light = "Light";

        public static readonly string[] All = { Blue, Dark, Light };

        // The service and its theme are managed objects (WindowManagement.ColorThemeService). A copy of their interface
        // never casts: without [TypeIdentifier] it's another type, and csc refuses one with it (CS1748, Options Probe
        // 0.5). So the interfaces (Shell.12.0's embedded IVsColorThemeService, IVsColorTheme) are found by GUID and
        // read by reflection (Options Probe 0.6).
        private static readonly Guid ServiceInterface = new Guid("EAB552CF-7858-4F05-8435-62DB6DF60684");
        private static readonly Guid ThemeInterface   = new Guid("413D8344-C0DB-4949-9DBC-69C12BADB6AC");

        // The theme in use. Another theme, or none read: Dark or Light by the editor's background.
        public static string Current(IEditorFormatMap map) {
            return InUse() ?? (IsDarkBackground(map) ? Dark : Light);
        }

        // The theme in use, as the theme service says; null for any other theme or a failure.
        public static string InUse() {
            try {
                object service = Microsoft.VisualStudio.Shell.Package.GetGlobalService(typeof(SVsColorThemeService));
                object theme   = service == null ? null : Read(service, ServiceInterface, "CurrentTheme");
                object id      = theme == null ? null : Read(theme, ThemeInterface, "ThemeId");
                if (!(id is Guid)) return null;
                if ((Guid)id == Microsoft.VisualStudio.Shell.KnownColorThemes.Blue) return Blue;
                if ((Guid)id == Microsoft.VisualStudio.Shell.KnownColorThemes.Dark) return Dark;
                if ((Guid)id == Microsoft.VisualStudio.Shell.KnownColorThemes.Light) return Light;
            } catch (Exception e) {
                Log.Warn("The theme couldn't be read, so it's told by the editor's background: " + e.Message);
            }
            return null;
        }

        private static object Read(object target, Guid face, string property) {
            foreach (Type type in target.GetType().GetInterfaces()) {
                if (type.GUID != face) continue;
                System.Reflection.PropertyInfo found = type.GetProperty(property);
                if (found != null) return found.GetValue(target, null);
            }
            return null;
        }

        private static bool IsDarkBackground(IEditorFormatMap map) {
            object value = map.GetProperties("TextView Background")["BackgroundColor"];
            if (!(value is Color)) return false;
            var colour = (Color)value;
            return (0.299 * colour.R + 0.587 * colour.G + 0.114 * colour.B) / 255 < 0.5;
        }

        // == The theme picked, not yet OK'd ===========================================================================

        // The theme service learns a pick in Environment > General only on OK (ColorTheme.Apply), and General is a
        // native page, so its Color theme box is read, read only (Options Probe 0.7): the Options dialog is a #32770,
        // each page a child #32770 kept once shown, and the box a plain ComboBox, id 276, with strings
        // (Blue | Dark | Light) and the pick selected. ModBuddy's shell is frozen (VS 2013), so the id doesn't move.
        private const int  ThemeBox          = 276;
        private const uint RootAncestor      = 2;     // GA_ROOT
        private const uint GetSelection      = 0x147; // CB_GETCURSEL
        private const uint GetItemText       = 0x148; // CB_GETLBTEXT
        private const uint GetItemTextLength = 0x149; // CB_GETLBTEXTLEN

        private delegate bool EnumProc(IntPtr window, IntPtr data);

        [DllImport("user32.dll")]
        private static extern IntPtr GetAncestor(IntPtr window, uint flags);

        [DllImport("user32.dll")]
        private static extern bool EnumChildWindows(IntPtr parent, EnumProc callback, IntPtr data);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern int GetClassName(IntPtr window, StringBuilder name, int size);

        [DllImport("user32.dll")]
        private static extern int GetDlgCtrlID(IntPtr window);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern IntPtr SendMessage(IntPtr window, uint message, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern IntPtr SendMessage(IntPtr window, uint message, IntPtr wParam, StringBuilder lParam);

        // General's pick, from any window in the Options dialog; null when General hasn't been shown this time, or the
        // box can't be read. Our page's window is under the WinForms parking window on its first showing, not yet the
        // dialog's: ask once it's shown.
        public static string Picked(IntPtr inDialog) {
            try {
                return ReadBox(inDialog);
            } catch (Exception e) {
                Log.Warn("General's Color theme couldn't be read, so the page shows the theme in use: " + e.Message);
                return null;
            }
        }

        private static string ReadBox(IntPtr inDialog) {
            IntPtr box = IntPtr.Zero;
            EnumChildWindows(GetAncestor(inDialog, RootAncestor), (window, data) => {
                var name = new StringBuilder(32);
                GetClassName(window, name, name.Capacity);
                if (name.ToString() == "ComboBox" && GetDlgCtrlID(window) == ThemeBox) box = window;
                return box == IntPtr.Zero;
            }, IntPtr.Zero);
            if (box == IntPtr.Zero) return null;
            var selected = SendMessage(box, GetSelection, IntPtr.Zero, IntPtr.Zero);
            int length   = (int)SendMessage(box, GetItemTextLength, selected, IntPtr.Zero);
            if ((int)selected < 0 || length <= 0) return null;
            var text = new StringBuilder(length + 1);
            SendMessage(box, GetItemText, selected, text);
            foreach (string theme in All) {
                if (string.Equals(theme, text.ToString(), StringComparison.OrdinalIgnoreCase)) return theme;
            }
            return null;
        }
    }

    // == Theme colours ================================================================================================

    // Puts each of our items on the theme's colours, with the user's picks from the Colours page over them. A view's
    // colours come from the editor format map of its appearance category: our format, overlaid with what Fonts and
    // Colors storage returns (DataStorage), which is our Shared colour, one for every theme. Each item is rebuilt from
    // what the map held before our first change, so a pick taken back brings the default back. SetProperties only
    // replaces the map's in-memory dictionary and raises FormatMappingChanged; nothing on that path writes settings, so
    // this runs again from the first view each session. A theme switch applies on the Options dialog's OK, which raises
    // VSColorTheme.ThemeChanged. As UnrealScript IntelliSense's ThemeColours (0.47.5), without markers.
    [Export(typeof(IWpfTextViewCreationListener))]
    [ContentType(ContentTypes.Configuration)]
    [TextViewRole(PredefinedTextViewRoles.Document)]
    internal sealed class ThemeColours : IWpfTextViewCreationListener {
        private const string Background = "TextView Background"; // DataStorage.GetTextViewBackgroundInfo.
        private const string PlainText  = "Plain Text";          // The default text (ClassificationFormatMap).

        // A marker's border when its item has no ForegroundColor (TextMarkerVisualManager: MarkerFormatDefinition
        // BorderId and FillId). A pen there takes any width and dash; ForegroundColor's is 0.5 px.
        private const string BorderPen = "MarkerFormatDefinition/BorderId";
        private const string FillBrush = "MarkerFormatDefinition/FillId";

        // Each map followed, with our items as they were before our first change. UI thread.
        private static readonly Dictionary<IEditorFormatMap, Dictionary<string, ResourceDictionary>> Maps =
            new Dictionary<IEditorFormatMap, Dictionary<string, ResourceDictionary>>();
        private static bool _isApplying; // Our own SetProperties' events.

        // After each restyle: borders are tags, so their taggers tag again.
        internal static event Action Restyled;

        // The theme the maps were last styled for: the one in use. null before the first.
        internal static string Theme { get; private set; }

        [Import]
        internal IEditorFormatMapService FormatMaps { get; set; }

        // The category's map, not GetEditorFormatMap(view): that's a ViewSpecificFormatMap, one per view, which
        // forwards to the category's.
        public void TextViewCreated(IWpfTextView textView) {
            Guard.Start();
            Guard.Run("Theme colours", () => {
                string category = textView.Options.GetOptionValue(DefaultWpfViewOptions.AppearanceCategory);
                Follow(FormatMaps.GetEditorFormatMap(category));
            });
        }

        // Puts a map's items on the theme's colours now, and again when its background, our items or the theme change.
        // Maps last the session, so each is followed once. The Colours page follows "text" this way while no
        // .ini file is open.
        internal static void Follow(IEditorFormatMap map) {
            if (Maps.ContainsKey(map)) return;
            if (Maps.Count == 0) {
                Microsoft.VisualStudio.PlatformUI.VSColorTheme.ThemeChanged += e =>
                    Guard.Run("Theme colours", ApplyAll);
            }
            Maps[map] = new Dictionary<string, ResourceDictionary>();

            map.FormatMappingChanged += (sender, e) => Guard.Run("Theme colours", () => {
                if (!_isApplying && Concerns(e)) Apply(map);
            });
            Apply(map);
            Action restyled = Restyled; // taggers made before the first styling had no theme to tag for
            if (restyled != null) restyled();
        }

        // After a change on the Colours page, or a theme switch.
        internal static void ApplyAll() {
            foreach (IEditorFormatMap map in new List<IEditorFormatMap>(Maps.Keys)) Apply(map);
            Action restyled = Restyled;
            if (restyled != null) restyled();
        }

        // An item as its format and Fonts and Colors give it, before any change of ours: the Colours page's defaults.
        internal static ResourceDictionary Original(IEditorFormatMap map, string item) {
            Dictionary<string, ResourceDictionary> originals;
            if (!Maps.TryGetValue(map, out originals)) return map.GetProperties(item);
            ResourceDictionary original;
            if (!originals.TryGetValue(item, out original)) {
                originals[item] = original = Copy(map.GetProperties(item)); // GetProperties gives the map's own.
            }
            return original;
        }

        // The editor's own colour for what an item covers when it has none of ours: its standard format's, else the
        // default text's.
        internal static Color? EditorColour(IEditorFormatMap map, ColourItem item) {
            return AsColour(map.GetProperties(item.Editors ?? PlainText)["ForegroundColor"] ??
                            map.GetProperties(PlainText)["ForegroundColor"]);
        }

        internal static Color? EditorBackground(IEditorFormatMap map) {
            return AsColour(map.GetProperties(Background)["BackgroundColor"]);
        }

        private static Color? AsColour(object value) {
            if (value is Color) return (Color)value;
            return null;
        }

        // The marker item a classification's border is drawn with (BorderTagger): ours, made by Apply. The map takes
        // any key (EditorFormatMap.SetProperties), so it needs no format definition.
        internal static string BorderOf(string item) {
            return item + " Border";
        }

        private static bool Concerns(FormatItemsEventArgs e) {
            foreach (string item in e.ChangedItems) {
                if (item == Background || item == PlainText || ColourItem.Find(item) != null) return true;
            }
            return false;
        }

        private static void Apply(IEditorFormatMap map) {
            try {
                string theme = Themes.Current(map);
                bool   batch = !map.IsInBatchUpdate;
                Theme        = theme;
                _isApplying  = true;
                if (batch) map.BeginBatchUpdate();
                try {
                    foreach (ColourItem item in ColourItem.All) {
                        ResourceDictionary styled = Styled(map, item, theme);
                        if (Look(styled) != Look(map.GetProperties(item.Name))) map.SetProperties(item.Name, styled);
                        ResourceDictionary border = Border(map, item, theme);
                        string             key    = BorderOf(item.Name);
                        if (Look(border) != Look(map.GetProperties(key))) map.SetProperties(key, border);
                    }
                } finally {
                    if (batch) map.EndBatchUpdate();
                    _isApplying = false;
                }
            } catch (Exception e) {
                Guard.Fail("Theme colours", e);
            }
        }

        // The keys the map honours for an item (ClassificationFormatMap builds text properties from them): a colour is
        // <side>Color and a <side> brush, as FontsAndColorsHelper.FillDictionaryForeground sets them.
        private static ResourceDictionary Styled(IEditorFormatMap map, ColourItem item, string theme) {
            ResourceDictionary properties = Copy(Original(map, item.Name));
            ItemStyle          style      = ColourSettings.Find(item.Name);
            SetColour(properties, "Background", item.Colour(style, theme, true));
            SetColour(properties, "Foreground", item.Colour(style, theme, false));
            properties["IsBold"] = item.IsBold;
            if (style == null) return properties;
            bool? bold = style.FlagIn("Bold", theme), italic = style.FlagIn("Italic", theme);
            bool  underline     = style.FlagIn("Underline", theme) == true;
            bool  strikethrough = style.FlagIn("Strikethrough", theme) == true;
            if (bold.HasValue) properties["IsBold"] = bold.Value;
            if (italic.HasValue) properties["IsItalic"] = italic.Value;
            if (underline || strikethrough) {
                var decorations = new TextDecorationCollection();
                if (underline) decorations.Add(TextDecorations.Underline);
                if (strikethrough) decorations.Add(TextDecorations.Strikethrough);
                decorations.Freeze();
                properties["TextDecorations"] = decorations;
            }
            return properties;
        }

        // A classification's border: a marker with our pen and no fill (none would draw a grey one).
        private static ResourceDictionary Border(IEditorFormatMap map, ColourItem item, string theme) {
            ItemStyle style      = ColourSettings.Find(item.Name);
            var       text       = item.Colour(style, theme, false) ?? EditorColour(map, item);
            var       properties = new ResourceDictionary();

            properties[FillBrush] = Brushes.Transparent;
            properties[BorderPen] = Pen(item, style, theme, text);
            return properties;
        }

        // null for a border style of None. text: the colour an unset border takes.
        private static Pen Pen(ColourItem item, ItemStyle style, string theme, Color? text) {
            string line   = item.BorderStyle(style, theme);
            var    colour = item.Border(style, theme) ?? text;
            if (line == BorderStyles.None || !colour.HasValue) return null;
            var pen = new Pen(new SolidColorBrush(colour.Value), item.BorderWidth(style, theme));
            if (line == BorderStyles.Dashed) pen.DashStyle = DashStyles.Dash;
            if (line == BorderStyles.Dotted) {
                pen.DashStyle = DashStyles.Dot;
                pen.DashCap   = PenLineCap.Square; // Dot's dashes have no length: flat caps would draw nothing.
            }
            pen.Freeze();
            return pen;
        }

        private static void SetColour(ResourceDictionary properties, string side, Color? colour) {
            if (!colour.HasValue) return; // the original's, if any
            var brush = new SolidColorBrush(colour.Value);
            brush.Freeze();
            properties[side + "Color"] = colour.Value;
            properties[side]           = brush;
        }

        // What Styled and Border set, to skip an item that already looks so: every SetProperties redraws every view.
        private static string Look(ResourceDictionary properties) {
            var look = new StringBuilder();
            foreach (string key in new[] { "ForegroundColor", "BackgroundColor", "IsBold", "IsItalic" }) {
                look.Append(properties[key]).Append('|');
            }
            var decorations = properties["TextDecorations"] as TextDecorationCollection;
            if (decorations != null) {
                foreach (TextDecoration decoration in decorations) look.Append(decoration.Location);
            }
            look.Append('|').Append(properties[FillBrush]);
            var pen = properties[BorderPen] as Pen;
            if (pen != null) {
                look.Append('|').Append(pen.Brush).Append(' ').Append(pen.Thickness).Append(' ');
                look.Append(pen.DashStyle == DashStyles.Dash ? "dash" : pen.DashStyle == DashStyles.Dot ? "dot" : "");
            }
            return look.ToString();
        }

        private static ResourceDictionary Copy(ResourceDictionary from) {
            var to = new ResourceDictionary();
            foreach (object key in from.Keys) to[key] = from[key];
            return to;
        }
    }

    // Borders around what an item covers, for items whose border isn't None: a marker per span, drawn by the editor.
    // Only in views that draw markers: TextMarkerProviderFactory makes its visual manager for INTERACTIVE, ANALYZABLE
    // and ENHANCED_SCROLLBAR_PREVIEW views. The spans are the view's own classifications (an IClassifierAggregator), so
    // a border follows exactly what the colour covers.
    [Export(typeof(IViewTaggerProvider))]
    [ContentType(ContentTypes.Configuration)]
    [TagType(typeof(TextMarkerTag))]
    internal sealed class BorderTaggerProvider : IViewTaggerProvider {
        [Import]
        internal IViewClassifierAggregatorService Classifiers { get; set; }

        // clang-format off: bug, it pads the constraint: "where         T".
        public ITagger<T> CreateTagger<T>(ITextView textView, ITextBuffer buffer) where T : ITag {
            Guard.Start();
            if (buffer != textView.TextBuffer) return null;
            return Guard.Get("Borders", () => new BorderTagger(textView, Classifiers.GetClassifier(textView)), null)
                as ITagger<T>;
        }
        // clang-format on
    }

    internal sealed class BorderTagger : ITagger<TextMarkerTag> {
        private readonly ITextView   _view;
        private readonly IClassifier _classifier;

        public event EventHandler<SnapshotSpanEventArgs> TagsChanged;

        public BorderTagger(ITextView view, IClassifier classifier) {
            _view       = view;
            _classifier = classifier;

            EventHandler<ClassificationChangedEventArgs> changed = (sender, e) =>
                Guard.Run("Borders", () => Raise(e.ChangeSpan));
            Action restyled = () => Raise(new SnapshotSpan(_view.TextSnapshot, 0, _view.TextSnapshot.Length));
            _classifier.ClassificationChanged += changed;
            ThemeColours.Restyled             += restyled;
            _view.Closed += (sender, e) => Guard.Run("Borders", () => {
                _classifier.ClassificationChanged -= changed;
                ThemeColours.Restyled             -= restyled;
            });
        }

        // A list, not yield: an iterator runs after the call returns, outside Guard.
        public IEnumerable<ITagSpan<TextMarkerTag>> GetTags(NormalizedSnapshotSpanCollection spans) {
            return Guard.Get("Borders", () => Tags(spans), new List<ITagSpan<TextMarkerTag>>());
        }

        private List<ITagSpan<TextMarkerTag>> Tags(NormalizedSnapshotSpanCollection spans) {
            var              tags     = new List<ITagSpan<TextMarkerTag>>();
            List<ColourItem> bordered = ColourSettings.Bordered();
            if (bordered.Count == 0) return tags;
            foreach (SnapshotSpan span in spans) {
                foreach (ClassificationSpan classified in _classifier.GetClassificationSpans(span)) {
                    foreach (ColourItem item in bordered) {
                        if (!classified.ClassificationType.IsOfType(item.Name)) continue;
                        tags.Add(new TagSpan<TextMarkerTag>(classified.Span,
                                                            new TextMarkerTag(ThemeColours.BorderOf(item.Name))));
                        break;
                    }
                }
            }
            return tags;
        }

        private void Raise(SnapshotSpan span) {
            EventHandler<SnapshotSpanEventArgs> handler = TagsChanged;
            if (handler != null) handler(this, new SnapshotSpanEventArgs(span));
        }
    }

    // == Classifier ===================================================================================================

    [Export(typeof(IClassifierProvider))]
    [ContentType(ContentTypes.Configuration)]
    internal sealed class ConfigClassifierProvider : IClassifierProvider {
        [Import]
        internal IClassificationTypeRegistryService Registry { get; set; }

        public IClassifier GetClassifier(ITextBuffer buffer) {
            Guard.Start();
            return Guard.Get(
                "Config colouring",
                () => buffer.Properties.GetOrCreateSingletonProperty(() => new ConfigClassifier(buffer, Registry)),
                null);
        }
    }

    // A statement can run over several lines (\\ continuations), and a key before the file's first section is stray,
    // so a line's colours depend on lines around it: each edit raises ClassificationChanged over what it can reach.
    internal sealed class ConfigClassifier : IClassifier {
        // clang-format off: bug, it splits the alignment at an array type.
        private readonly IClassificationType[] _types;     // Ours, by TokenKind.
        private readonly IClassificationType[] _standards; // The editor's under ours, by TokenKind; null for none.
        private ITextSnapshot                  _sectionsOf;
        private int                            _firstSection;
        // clang-format on

        public event EventHandler<ClassificationChangedEventArgs> ClassificationChanged;

        public ConfigClassifier(ITextBuffer buffer, IClassificationTypeRegistryService registry) {
            int count  = Enum.GetValues(typeof(TokenKind)).Length;
            _types     = new IClassificationType[count];
            _standards = new IClassificationType[count];
            foreach (ColourItem item in ColourItem.All) {
                _types[(int)item.Kind] = registry.GetClassificationType(item.Name);
                if (item.Editors == null) continue;
                _standards[(int)item.Kind] = registry.GetClassificationType(item.Editors.ToLowerInvariant());
            }
            buffer.Changed += (sender, e) => Guard.Run("Config colouring", () => Changed(e));
        }

        // Each statement under its own Guard: a bug leaves its lines plain, not the whole span the editor asked for.
        public IList<ClassificationSpan> GetClassificationSpans(SnapshotSpan span) {
            var           spans    = new List<ClassificationSpan>();
            ITextSnapshot snapshot = span.Snapshot;
            var           lines    = new SnapshotLines(snapshot);
            int           last     = snapshot.GetLineNumberFromPosition(span.End);
            int           line     = snapshot.GetLineNumberFromPosition(span.Start);
            while (line <= last) {
                int next = line + 1; // past a statement that failed: its first line stays plain
                Guard.Run("Config colouring", () => next = AddStatement(lines, line, span, spans));
                line = next;
            }
            return spans;
        }

        // Adds the spans of the statement holding line, from line on; returns the line after the statement.
        private int AddStatement(SnapshotLines lines, int line, SnapshotSpan span, List<ClassificationSpan> spans) {
            int           first, last;
            List<Token>[] tokens = ConfigLexer.LexAt(lines, line, FirstSection(lines), out first, out last);
            for (int n = line; n <= last; n++) {
                ITextSnapshotLine text = span.Snapshot.GetLineFromLineNumber(n);
                foreach (Token token in tokens[n - first]) {
                    var tokenSpan = new SnapshotSpan(span.Snapshot, text.Start + token.Start, token.Length);
                    if (!tokenSpan.IntersectsWith(span)) continue;
                    IClassificationType standard = _standards[(int)token.Kind];
                    IClassificationType ours     = _types[(int)token.Kind];
                    if (standard != null) spans.Add(new ClassificationSpan(tokenSpan, standard));
                    if (ours != null) spans.Add(new ClassificationSpan(tokenSpan, ours));
                }
            }
            return last + 1;
        }

        private int FirstSection(SnapshotLines lines) {
            if (_sectionsOf != lines.Snapshot) {
                _firstSection = ConfigLexer.FirstSection(lines);
                _sectionsOf   = lines.Snapshot;
            }
            return _firstSection;
        }

        // An edit recolours its statements, the line above's when it ends in \\ (a comment's \\ shows whether the
        // next line is a comment), the next statement (a \\ added or taken away moves where it starts), every line
        // a \\ from there reaches (ConfigLexer.Reach), and, when the first section moves, every line above it.
        private void Changed(TextContentChangedEventArgs e) {
            EventHandler<ClassificationChangedEventArgs> handler = ClassificationChanged;
            if (handler == null || e.Changes.Count == 0) return;
            var lines = new SnapshotLines(e.After);
            int from = lines.Count - 1, to = 0;
            foreach (ITextChange change in e.Changes) {
                from = Math.Min(from, e.After.GetLineNumberFromPosition(change.NewPosition));
                to   = Math.Max(to, e.After.GetLineNumberFromPosition(change.NewEnd));
            }
            int before = ConfigLexer.FirstSection(new SnapshotLines(e.Before)), after = FirstSection(lines);
            if (before != after) {
                from = 0;
                to   = Math.Max(to, Math.Min(Math.Max(before, after), lines.Count - 1));
            }
            if (from > 0 && lines[from - 1].TrimEnd().EndsWith("\\\\", StringComparison.Ordinal)) from--;
            from = ConfigLexer.StatementStart(lines, from);
            to   = ConfigLexer.StatementEnd(lines, to);
            if (to + 1 < lines.Count) to = ConfigLexer.StatementEnd(lines, to + 1);
            to = ConfigLexer.Reach(lines, to);
            ITextSnapshotLine end = e.After.GetLineFromLineNumber(to);
            int               at  = e.After.GetLineFromLineNumber(from).Start;
            handler(this,
                    new ClassificationChangedEventArgs(new SnapshotSpan(e.After, at, end.EndIncludingLineBreak - at)));
        }
    }

    // The lines the lexer reads: a snapshot's, or the Colours sample's.
    internal interface ILines {
        int Count { get; }

        string this[int line] { get; }
    }

    // Each line read once per instance: a statement's lines are read again by every line it holds.
    internal sealed class SnapshotLines : ILines {
        public readonly ITextSnapshot Snapshot;

        private readonly Dictionary<int, string> _read = new Dictionary<int, string>();

        public SnapshotLines(ITextSnapshot snapshot) {
            Snapshot = snapshot;
        }

        public int Count {
            get { return Snapshot.LineCount; }
        }

        public string this[int line] {
            get {
                string text;
                if (!_read.TryGetValue(line, out text)) {
                    _read[line] = text = Snapshot.GetLineFromLineNumber(line).GetText();
                }
                return text;
            }
        }
    }

    internal sealed class TextLines : ILines {
        private readonly string[] _lines;

        public TextLines(string text) {
            _lines = text.Split(new[] { "\r\n" }, StringSplitOptions.None);
        }

        public int Count {
            get { return _lines.Length; }
        }

        public string this[int line] {
            get { return _lines[line]; }
        }
    }

    internal enum TokenKind {
        Comment,
        Section,
        Key,
        Prefix,
        Index,
        Operator,
        EqualsSign,
        Field,
        Value,
        Number,
        Boolean,
        String,
        Escape,
        Continuation,
        Stray,
    }

    internal struct Token {
        public readonly int       Start;
        public readonly int       Length;
        public readonly TokenKind Kind;

        public Token(int start, int length, TokenKind kind) {
            Start  = start;
            Length = length;
            Kind   = kind;
        }
    }

    // == Lexer ========================================================================================================

    // XCOM 2's config files, as its engine reads them. Evidence: the SDK's Config folder, where each XCom*.ini is what
    // the engine made of the Default*.ini files.
    //   ; comment        a statement's first non-blank char; after a whole value, struct or section too
    //   [Section]        [XComGame.X2Ability_Default] or [StandardShot X2AbilityTemplate]
    //   Key=Value        a prefix may come first: + adds if new, . adds, - removes, ! empties the array; Key[0]= sets
    //                    one element
    //   Key=(A=1,B="x")  a struct, possibly nested
    //   ... \\           a line ending in \\, not in a comment, goes on with the next: the engine joins them. Blanks
    //                    after the \\ end the statement there: DefaultCamera.ini's two such lines are split in
    //                    XComCamera.ini. So does text after it. The \\ itself is fine; what follows it is stray,
    //                    and so is the whole next statement, every \\ in it too, from its first column (user's rule).
    //   ; note \\        a comment ending in \\ takes the next line into the comment (Zelfana). A comment or blank
    //                    line there loses nothing, so the \\ shows as a continuation, armed but harmless: comment
    //                    blocks may use \\ as text. Anything else is lost: the \\ and that whole line are stray.
    // A statement is lexed whole, its lines joined as the engine joins them, then cut back into lines.
    // A bare value keeps a comment and what follows it (XComAI.ini: "DownThrottleUnitCount=4  ; Number of..."), but a
    // number, bool or name stops reading before it, so Firaxis comments there freely, with ';' and '//'
    // (DefaultGameData_SoldierSkills.ini: "...MULTIPLIER=1.0	// Double the damage"): either after a blank, or right
    // after a whole number, true or false, is coloured as a comment. A string key would keep that text (untested).
    // In a ( ) group a ';' or '//' breaks the value (user's report, backlog): stray to the end of its line, as is what
    // follows a \\ that isn't at its line's end. A group with a Name= item is a struct: its other items, and empty
    // ones (",,"), are stray; one without is an array, whose items are bare. Each item is one value: more is stray.
    // A key or field with no value is stray: Firaxis writes an empty value as "" (DefaultEngine.ini's
    // NarrativeImportSettings), and an empty one in a mod is most likely a slip.
    // What has no effect is marked: a key before the first section has no class to go to, and a key holding anything
    // but letters, digits, _ - and . (DefaultMetaData.ini's Class.Property keys; an index aside) names nothing (stray);
    // a line starting // or # names no property (a comment). "Key.=" is read as "Key=" (DefaultGameData.ini's
    // ExcludeGameplayTags.= in XComGameData.ini): its '.' is a prefix.
    internal static class ConfigLexer {
        private const int Longest = 500; // lines in a statement; past it, a statement is cut short (lexed in parts)

        // A \\ at the line's very end (blanks after it end the line), not in a comment: a comment's takes the next line
        // into the comment instead (IsSwallowed).
        public static bool Continues(string line) {
            return line.EndsWith("\\\\", StringComparison.Ordinal) && !HasComment(line);
        }

        // A ';' outside quotes, a '//' at the start or after a blank, or a '#' first: where Lex starts comments, and
        // where a ';' or '//' breaks a group (stray there, but the \\ after it is as much the comment's).
        private static bool HasComment(string line) {
            int start = SkipBlanks(line, 0);
            if (start < line.Length && line[start] == '#') return true;
            bool isQuoted = false;
            for (int i = start; i < line.Length; i++) {
                char c = line[i];
                if (isQuoted && c == '\\') {
                    i++;
                } else if (c == '"') {
                    isQuoted = !isQuoted;
                } else if (!isQuoted && (c == ';' || (c == '/' && i + 1 < line.Length && line[i + 1] == '/' &&
                                                      (i == start || char.IsWhiteSpace(line[i - 1]))))) {
                    return true;
                }
            }
            return false;
        }

        public static int StatementStart(ILines lines, int line) {
            int first = line;
            while (first > 0 && line - first < Longest && Continues(lines[first - 1])) first--;
            return first;
        }

        public static int StatementEnd(ILines lines, int line) {
            int last = line;
            while (last < lines.Count - 1 && last - line < Longest && Continues(lines[last])) last++;
            return last;
        }

        public static void StatementAt(ILines lines, int line, out int first, out int last) {
            first = StatementStart(lines, line);
            last  = StatementEnd(lines, first);
        }

        // The first line opening a section, or Count when none does.
        public static int FirstSection(ILines lines) {
            for (int line = 0; line < lines.Count; line = StatementEnd(lines, line) + 1) {
                string text  = lines[line];
                int    start = SkipBlanks(text, 0);
                if (start < text.Length && text[start] == '[' && text.IndexOf(']', start) > 0) return line;
            }
            return lines.Count;
        }

        // The tokens of the statement holding line, first to last, with what the lines above do to it: a line a
        // comment's \\ takes in stands alone (Swallowed), and a statement after a broken \\ is stray (Lex). The
        // classifier and the Colours sample lex through here.
        public static List<Token>[] LexAt(ILines lines, int line, int firstSection, out int first, out int last) {
            if (IsSwallowed(lines, line)) {
                first = last = line;
                return new[] { Swallowed(lines, line) };
            }
            StatementAt(lines, line, out first, out last);
            List<Token>[] tokens = Lex(lines, first, last, first < firstSection, IsBrokenTail(lines, first));
            CommentEnd(lines, last, tokens[last - first]);
            return tokens;
        }

        // A \\ the lexer read as a continuation that doesn't end its line: it joins nothing, so what follows is lost.
        private static bool IsBroken(Token token, int length) {
            return token.Kind == TokenKind.Continuation && token.Start + token.Length < length;
        }

        // The last line an edit to line's statement can recolour: after a \\, broken or in a comment, the next
        // statement depends on it, and so on down a chain of them.
        public static int Reach(ILines lines, int line) {
            int last = line;
            while (last + 1 < lines.Count && last - line < Longest &&
                   lines[last].TrimEnd().EndsWith("\\\\", StringComparison.Ordinal)) {
                last = StatementEnd(lines, last + 1);
            }
            return last;
        }

        // A line taken into the comment above it: the next after a comment ending in \\, and after any line it took
        // that ends in one. Upward, a line ending in \\ with no comment joins its statement, or was taken itself.
        public static bool IsSwallowed(ILines lines, int line) {
            for (int above = line - 1; above >= 0 && line - above <= Longest; above--) {
                string text = lines[above];
                if (!text.EndsWith("\\\\", StringComparison.Ordinal)) return false;
                if (HasComment(text)) return true;
            }
            return false;
        }

        // A statement right after a broken \\, one with blanks or text after it: the line the \\ meant to join, and
        // the rest. Its \\ is the continuation that doesn't end its line, in the statement above as lexed.
        private static bool IsBrokenTail(ILines lines, int first) {
            if (first == 0 || IsSwallowed(lines, first - 1)) return false;
            int start, end;
            StatementAt(lines, first - 1, out start, out end);
            int length = lines[end].Length;
            foreach (Token token in Lex(lines, start, end, false, false)[end - start]) {
                if (IsBroken(token, length)) return true;
            }
            return false;
        }

        // A taken line that's a comment, or blank, loses nothing: it shows as itself. Anything else is lost, so it's
        // stray whole, its own \\ included.
        private static List<Token> Swallowed(ILines lines, int line) {
            string text   = lines[line];
            var    tokens = new List<Token>();
            int    start  = SkipBlanks(text, 0);
            if (start == text.Length) return tokens;
            if (!IsCommentLine(text)) {
                tokens.Add(new Token(0, text.Length, TokenKind.Stray));
                return tokens;
            }
            tokens.Add(new Token(start, text.Length - start, TokenKind.Comment));
            CommentEnd(lines, line, tokens);
            return tokens;
        }

        // A comment's closing \\, carved out of the tokens under it: a continuation when the line it takes in loses
        // nothing (a comment, a blank line, the file's end), else stray.
        private static void CommentEnd(ILines lines, int line, List<Token> tokens) {
            string text = lines[line];
            if (!text.EndsWith("\\\\", StringComparison.Ordinal) || !HasComment(text)) return;
            int at = text.Length - 2;
            for (int i = tokens.Count - 1; i >= 0; i--) {
                Token token = tokens[i];
                if (token.Start + token.Length <= at) continue;
                tokens.RemoveAt(i);
                if (token.Start < at) tokens.Insert(i, new Token(token.Start, at - token.Start, token.Kind));
            }
            bool isHarmless = line + 1 >= lines.Count || SkipBlanks(lines[line + 1], 0) == lines[line + 1].Length ||
                              IsCommentLine(lines[line + 1]);
            tokens.Add(new Token(at, 2, isHarmless ? TokenKind.Continuation : TokenKind.Stray));
        }

        // A line that's a comment from its first non-blank: ';', '#' or '//'.
        private static bool IsCommentLine(string text) {
            int start = SkipBlanks(text, 0);
            if (start >= text.Length) return false;
            char c = text[start];
            return c == ';' || c == '#' || (c == '/' && start + 1 < text.Length && text[start + 1] == '/');
        }

        // The tokens of lines first to last, a list per line, each in its own line's columns. isBeforeSections: no
        // section opens above first. isBroken: a broken \\ above cut it off, so every line of it is stray whole, its
        // \\ included.
        public static List<Token>[] Lex(ILines lines, int first, int last, bool isBeforeSections, bool isBroken) {
            int count  = last - first + 1;
            var result = new List<Token>[count];
            var starts = new int[count + 1]; // each line's start in the joined text; the last entry is its end
            var joined = new StringBuilder();
            for (int n = 0; n < count; n++) {
                result[n]   = new List<Token>();
                starts[n]   = joined.Length;
                string text = lines[first + n];
                int    body = text.Length;
                if (Continues(text)) {
                    body -= 2;
                    result[n].Add(new Token(body, 2, TokenKind.Continuation));
                } else if (n == count - 1 && !HasComment(text)) {
                    body = BrokenContinuation(text);
                    if (body < text.Length) {
                        result[n].Add(new Token(body, 2, TokenKind.Continuation));
                        result[n].Add(new Token(body + 2, text.Length - body - 2, TokenKind.Stray));
                    }
                }
                joined.Append(text, 0, body);
            }
            starts[count] = joined.Length;

            if (isBroken) {
                for (int n = 0; n < count; n++) {
                    string text = lines[first + n];
                    result[n].Clear();
                    if (SkipBlanks(text, 0) < text.Length) result[n].Add(new Token(0, text.Length, TokenKind.Stray));
                }
                return result;
            }

            var tokens = new List<Token>();
            new Statement(joined.ToString(), starts, tokens).Lex(isBeforeSections);
            foreach (Token token in tokens) Split(token, starts, result);
            foreach (List<Token> line in result) line.Sort((a, b) => a.Start.CompareTo(b.Start));
            return result;
        }

        // Where a \\ with blanks after it starts, or the line's length.
        private static int BrokenContinuation(string text) {
            int end = TrimmedEnd(text, 0, text.Length);
            if (end == text.Length || end < 2 || text[end - 1] != '\\' || text[end - 2] != '\\') return text.Length;
            return end - 2;
        }

        // A token of the joined text, into the lines it covers.
        private static void Split(Token token, int[] starts, List<Token>[] result) {
            int end = token.Start + token.Length;
            for (int n = 0; n < result.Length; n++) {
                int from = Math.Max(token.Start, starts[n]), to = Math.Min(end, starts[n + 1]);
                if (to > from) result[n].Add(new Token(from - starts[n], to - from, token.Kind));
            }
        }

        // 4, -1, .5, 10.0f, 1e-3, 0x1F.
        public static bool IsNumber(string s, int start, int end) {
            int i = start;
            if (i < end && (s[i] == '+' || s[i] == '-')) i++;
            if (end - i > 2 && s[i] == '0' && (s[i + 1] == 'x' || s[i + 1] == 'X')) {
                for (i += 2; i < end; i++) {
                    if (!Uri.IsHexDigit(s[i])) return false;
                }
                return true;
            }
            int digits = 0;
            while (i < end && char.IsDigit(s[i])) {
                i++;
                digits++;
            }
            if (i < end && s[i] == '.') {
                for (i++; i < end && char.IsDigit(s[i]); i++) digits++;
            }
            if (digits == 0) return false;
            if (i < end && (s[i] == 'e' || s[i] == 'E')) {
                int exponent = ++i;
                if (i < end && (s[i] == '+' || s[i] == '-')) exponent = ++i;
                while (i < end && char.IsDigit(s[i])) i++;
                if (i == exponent) return false;
            }
            if (i < end && (s[i] == 'f' || s[i] == 'F')) i++;
            return i == end;
        }

        public static bool IsBoolean(string s, int start, int end) {
            string word = s.Substring(start, end - start);
            return word.Equals("true", StringComparison.OrdinalIgnoreCase) ||
                   word.Equals("false", StringComparison.OrdinalIgnoreCase);
        }

        public static int SkipBlanks(string s, int i) {
            while (i < s.Length && char.IsWhiteSpace(s[i])) i++;
            return i;
        }

        public static int TrimmedEnd(string s, int start, int end) {
            while (end > start && char.IsWhiteSpace(s[end - 1])) end--;
            return end;
        }

        // One statement's joined text, lexed. Positions are in the joined text.
        private sealed class Statement {
            // clang-format off: bug, it splits the alignment at a generic type.
            private readonly string      _s;
            private readonly int[]       _starts;
            private readonly List<Token> _tokens;
            // clang-format on

            public Statement(string s, int[] starts, List<Token> tokens) {
                _s      = s;
                _starts = starts;
                _tokens = tokens;
            }

            public void Lex(bool isBeforeSections) {
                int start = SkipBlanks(_s, 0);
                int end   = TrimmedEnd(_s, start, _s.Length);
                if (start >= end) return;
                char c = _s[start];
                if (c == ';' || c == '#' || (c == '/' && start + 1 < end && _s[start + 1] == '/')) {
                    Add(start, end, TokenKind.Comment);
                    return;
                }
                if (c == '[') {
                    LexSection(start, end);
                    return;
                }
                int equals = _s.IndexOf('=', start);
                int keyEnd = equals < 0 ? start : TrimmedEnd(_s, start, equals);
                int name   = "+-.!".IndexOf(c) >= 0 ? start + 1 : start;
                if (isBeforeSections || keyEnd <= name || !IsKey(name, keyEnd)) {
                    Add(start, end, TokenKind.Stray); // no section, no =, or no key
                    return;
                }
                int value = SkipBlanks(_s, equals + 1);
                if (value >= end || _s[value] == ';' || IsPair(value, '/')) {
                    Add(start, equals + 1, TokenKind.Stray); // no value: "" is an empty one
                    AddTail(value, end);
                    return;
                }
                LexKey(start, keyEnd, TokenKind.Key);
                Add(equals, equals + 1, TokenKind.EqualsSign);
                if (_s[value] == '"') {
                    AddTail(LexString(value, end), end);
                } else if (_s[value] == '(') {
                    AddTail(LexGroup(value, end), end);
                } else {
                    LexBare(value, end);
                }
            }

            private void LexSection(int start, int end) {
                int close = _s.IndexOf(']', start);
                if (close < 0 || close >= end) {
                    Add(start, end, TokenKind.Stray);
                    return;
                }
                Add(start, close + 1, TokenKind.Section);
                AddTail(close + 1, end);
            }

            // kind: Key, with a prefix allowed, or Field. Name[Index] splits.
            private void LexKey(int start, int end, TokenKind kind) {
                if (kind == TokenKind.Key && "+-.!".IndexOf(_s[start]) >= 0) {
                    Add(start, start + 1, TokenKind.Prefix);
                    start = SkipBlanks(_s, start + 1);
                }
                if (kind == TokenKind.Key && _s[end - 1] == '.') {
                    Add(end - 1, end, TokenKind.Prefix);
                    end = TrimmedEnd(_s, start, end - 1);
                }
                int open = _s.IndexOf('[', start, end - start);
                if (open < 0 || _s[end - 1] != ']') {
                    Add(start, end, kind);
                    return;
                }
                Add(start, open, kind);
                Add(open, open + 1, TokenKind.Operator);
                Add(open + 1, end - 1, TokenKind.Index);
                Add(end - 1, end, TokenKind.Operator);
            }

            // Returns the index after the closing quote, or end if there's none.
            private int LexString(int open, int end) {
                int close = -1;
                for (int i = open + 1; i < end; i++) {
                    if (_s[i] == '\\') {
                        i++;
                    } else if (_s[i] == '"') {
                        close = i;
                        break;
                    }
                }
                if (close < 0) {
                    // Unclosed: flag the opening quote, colour the rest as the string it was meant to be.
                    Add(open, open + 1, TokenKind.Stray);
                    LexStringText(open + 1, end);
                    return end;
                }
                LexStringText(open, close + 1);
                return close + 1;
            }

            // Runs of String, broken by escapes: \ and the char after it.
            private void LexStringText(int start, int end) {
                int run = start;
                for (int i = start; i < end; i++) {
                    if (_s[i] != '\\' || i + 1 >= end) continue;
                    Add(run, i, TokenKind.String);
                    Add(i, i + 2, TokenKind.Escape);
                    run = ++i + 1;
                }
                Add(run, end, TokenKind.String);
            }

            // Letters, digits, _ - and ., then an index and a '.' (see the header), blanks after the prefix aside.
            private bool IsKey(int start, int end) {
                start = SkipBlanks(_s, start);
                if (_s[end - 1] == '.') end = TrimmedEnd(_s, start, end - 1);
                if (end > start && _s[end - 1] == ']') {
                    int open = _s.IndexOf('[', start, end - start);
                    if (open < 0) return false;
                    end = open;
                }
                if (end <= start) return false;
                for (int i = start; i < end; i++) {
                    if (!char.IsLetterOrDigit(_s[i]) && "_-.".IndexOf(_s[i]) < 0) return false;
                }
                return true;
            }

            // A ( ) group: ( ) , are punctuation, = equals, a word before = a field, strings as above, other words
            // numbers, bools or values, groups nested. Returns the index after its ')', or end with its '(' flagged.
            // Each item is one value, or Name= and one value: a field with none, and whatever follows the value, are
            // stray. A ';' or '//' starting a word breaks the group: stray to its line's end; so does what follows a
            // \\ there, which isn't at the line's end, so doesn't join the next.
            private int LexGroup(int open, int end) {
                int first = _tokens.Count;
                Add(open, open + 1, TokenKind.Operator);
                var  items    = new List<Item>();
                var  item     = new Item(_tokens.Count);
                int  i        = open + 1;
                bool isClosed = false;
                while (i < end && !isClosed) {
                    char c = _s[i];
                    if (char.IsWhiteSpace(c)) {
                        i++;
                    } else if (c == ';' || IsPair(i, '/') || IsPair(i, '\\')) {
                        i = Cut(i, end);
                    } else if (c == ',' || c == ')') {
                        item.End   = _tokens.Count;
                        item.Comma = c == ',' ? _tokens.Count : -1;
                        items.Add(item);
                        Add(i, i + 1, TokenKind.Operator);
                        isClosed = c == ')';
                        item     = new Item(_tokens.Count);
                        i++;
                    } else if (c == '=') {
                        if (!item.IsField || item.HasEquals) item.Extra(_tokens.Count);
                        item.HasEquals = true;
                        Add(i, i + 1, TokenKind.EqualsSign);
                        i++;
                    } else {
                        if (item.HasValue) item.Extra(_tokens.Count);
                        if (c == '(') {
                            i = LexGroup(i, end);
                        } else if (c == '"') {
                            i = LexString(i, end);
                        } else {
                            int word = i;
                            while (i < end && "(),=\";".IndexOf(_s[i]) < 0 && !char.IsWhiteSpace(_s[i])) i++;
                            int next = SkipBlanks(_s, i);
                            if (next < end && _s[next] == '=' && !item.IsField) {
                                if (!item.IsEmpty) item.Extra(_tokens.Count);
                                LexKey(word, i, TokenKind.Field);
                                item.IsField = item.IsEmpty;
                                item.IsEmpty = false;
                                continue;
                            }
                            Add(word, i, Word(word, i));
                        }
                        item.HasValue = !item.IsField || item.HasEquals;
                        item.IsEmpty  = false;
                    }
                }
                if (!isClosed) {
                    item.End = _tokens.Count;
                    items.Add(item);
                    _tokens[first] = new Token(open, 1, TokenKind.Stray);
                }
                StrayItems(items, items.Exists(x => x.IsField));
                return isClosed ? i : end;
            }

            // A ';', '//' or mid-line \\ in a group: stray to its line's end, the \\ itself a continuation.
            private int Cut(int i, int end) {
                int lineEnd = Math.Min(end, LineEnd(i));
                if (IsPair(i, '\\')) {
                    Add(i, i + 2, TokenKind.Continuation);
                    i = SkipBlanks(_s, i + 2);
                }
                Add(i, lineEnd, TokenKind.Stray);
                return lineEnd;
            }

            // Items that aren't whole: in a struct, an empty one's comma and any that isn't Name=Value; in any group,
            // a field with no value and what follows a value. Last first, so the token indexes before stay put.
            private void StrayItems(List<Item> items, bool isStruct) {
                for (int n = items.Count - 1; n >= 0; n--) {
                    Item item = items[n];
                    if (item.IsEmpty) {
                        if (isStruct && item.Comma >= 0) Retag(item.Comma, item.Comma + 1);
                    } else if ((isStruct && !item.IsField) || (item.IsField && !item.HasValue)) {
                        Retag(item.Start, item.End);
                    } else if (item.ExtraFrom >= 0) {
                        Retag(item.ExtraFrom, item.End);
                    }
                }
            }

            // Tokens first to end, as one stray token over their span.
            private void Retag(int first, int end) {
                if (end <= first) return;
                int start = _tokens[first].Start, stop = _tokens[end - 1].Start + _tokens[end - 1].Length;
                _tokens.RemoveRange(first, end - first);
                _tokens.Insert(first, new Token(start, stop - start, TokenKind.Stray));
            }

            private bool IsPair(int i, char c) {
                return _s[i] == c && i + 1 < _s.Length && _s[i + 1] == c;
            }

            // One item of a group, by its tokens: Start to End, Comma (the comma that ends it) and ExtraFrom (the first
            // past its value).
            private sealed class Item {
                public readonly int Start;
                public int          End;
                public int          Comma     = -1;
                public int          ExtraFrom = -1;
                public bool         IsEmpty   = true;
                public bool         IsField;
                public bool         HasEquals;
                public bool         HasValue;

                public Item(int start) {
                    Start = start;
                }

                public void Extra(int token) {
                    if (ExtraFrom < 0) ExtraFrom = token;
                }
            }

            // A value with no quotes or parentheses, up to its comment (see the header). A '"' in it is stray: it
            // would be kept as text.
            private void LexBare(int start, int end) {
                int comment = end;
                for (int i = start; i < end; i++) {
                    if (_s[i] != ';' && !IsPair(i, '/')) continue;
                    if (char.IsWhiteSpace(_s[i - 1]) || IsNumber(_s, start, i) || IsBoolean(_s, start, i)) {
                        comment = i;
                        break;
                    }
                }
                int       valueEnd = TrimmedEnd(_s, start, comment);
                TokenKind kind     = Word(start, valueEnd);
                int       run      = start;
                for (int i = start; i < valueEnd; i++) {
                    if (_s[i] != '"') continue;
                    Add(run, i, kind);
                    Add(i, i + 1, TokenKind.Stray);
                    run = i + 1;
                }
                Add(run, valueEnd, kind);
                Add(comment, end, TokenKind.Comment);
            }

            private TokenKind Word(int start, int end) {
                if (IsNumber(_s, start, end)) return TokenKind.Number;
                return IsBoolean(_s, start, end) ? TokenKind.Boolean : TokenKind.Value;
            }

            // What follows a whole value or section: a comment, else stray.
            private void AddTail(int start, int end) {
                start = SkipBlanks(_s, start);
                if (start < end && IsPair(start, '\\')) {
                    Add(start, start + 2, TokenKind.Continuation); // mid-line: see LexGroup
                    start = SkipBlanks(_s, start + 2);
                }
                if (start >= end) return;
                Add(start, end, _s[start] == ';' || IsPair(start, '/') ? TokenKind.Comment : TokenKind.Stray);
            }

            // The end of the physical line holding i.
            private int LineEnd(int i) {
                int n = 1;
                while (_starts[n] <= i) n++;
                return _starts[n];
            }

            private void Add(int start, int end, TokenKind kind) {
                if (end > start) _tokens.Add(new Token(start, end - start, kind));
            }
        }
    }
}

// == Colours page =====================================================================================================

// Tools > Options > Config Colouring > Colours: Localization Colouring's page (1.7.22, user-tested) with config's
// elements and sample, in the layout of UnrealScript IntelliSense's: per element and theme, a foreground, background
// and border (colour, weight, style), bold, italic, underline and strikethrough. Everything on the page is the theme
// shown's: Reset, Copy and Paste too. Edits show at once in open editors, the focus strip and the sample (ThemeColours
// applies them); OK keeps them in Settings.txt, Cancel puts back what was kept. No font or size: they'd change line
// height and column alignment.
namespace ConfigColouring {
    using System;
    using System.Collections.Generic;
    using System.ComponentModel;
    using System.ComponentModel.Composition;
    using System.Runtime.InteropServices;
    using System.Windows;
    using System.Windows.Controls;
    using System.Windows.Controls.Primitives;
    using System.Windows.Input;
    using System.Windows.Media;
    using System.Windows.Shapes;
    using System.Windows.Threading;
    using Microsoft.VisualStudio.ComponentModelHost;
    using Microsoft.VisualStudio.Text;
    using Microsoft.VisualStudio.Text.Classification;
    using Microsoft.VisualStudio.Text.Editor;
    using Microsoft.VisualStudio.Text.Formatting;
    using Microsoft.VisualStudio.Utilities;
    using IWin32Window        = System.Windows.Forms.IWin32Window;
    using ShellPackage        = Microsoft.VisualStudio.Shell.Package;
    using UIElementDialogPage = Microsoft.VisualStudio.Shell.UIElementDialogPage;
    using WpfColor            = System.Windows.Media.Color; // ColorDialog has a Color of its own
    using Gdi                 = System.Drawing;
    using Native              = ConfigColouring.Eyedropper.Native;
    using Gdi2D               = System.Drawing.Drawing2D;
    using Picks = System.Collections.Generic.Dictionary<string, System.Nullable<System.Windows.Media.Color>>;

    // Loaded on demand, when the Options dialog asks for the page: the pkgdef's ToolsOptionsPages key names the page's
    // GUID, and MPF reads [ProvideOptionPage] to find its type (Package.GetPropertyPage). Its keys are written in the
    // pkgdef by hand, as ProvideOptionPageAttribute.Register writes them; plain-text names need no satellite DLL.
    [Guid(Id)]
    [Microsoft.VisualStudio.Shell.ProvideOptionPage(typeof(ColoursPage), "Config Colouring", "Colours", 0, 0,
                                                    false)]
    public sealed class ColoursPackage : ShellPackage {
        public const string Id = "d0f0baca-d079-4af4-91d8-a2ca5c113fc4";
    }

    // Made by MPF, by reflection (so public, with a public constructor). One per session, and
    // UIElementDialogPage.Window reads Child once, so the content is built once and refreshed on each showing. The
    // native dialog calls every override bare: an exception escaping one closed ModBuddy (Options Probe 0.3).
    [Guid(Id)]
    public sealed class ColoursPage : UIElementDialogPage {
        public const string Id = "4e34fb28-7f69-42df-8ab2-ef437c34a47f";

        private UIElement   _child;
        private ColoursView _view;

        protected override UIElement Child {
            get {
                if (_child != null) return _child;
                Guard.Start();
                _view  = Guard.Get("Colours page", () => new ColoursView(() => Window), null);
                _child = _view ?? Failed();
                return _child;
            }
        }

        private static UIElement Failed() {
            return new TextBlock {
                Text         = "This page failed to load. Log.txt in Extensions\\ConfigColouring says why.",
                TextWrapping = TextWrapping.Wrap,
            };
        }

        // Shows the theme in use, then General's pick once the dialog holds our window (Themes.Picked).
        protected override void OnActivate(CancelEventArgs e) {
            base.OnActivate(e);
            Guard.Run("Colours page", () => {
                if (_view == null) return;
                _view.Refresh(null);
                IntPtr window = Window.Handle;
                Dispatcher.CurrentDispatcher.BeginInvoke(new Action(() => _view.Refresh(Themes.Picked(window))));
            });
        }

        public override void SaveSettingsToStorage() {
            Guard.Run("Saving colours", ColourSettings.Save);
        }

        // DialogPage calls this after OK and Cancel (OnClosed): Cancel puts back what was saved.
        public override void LoadSettingsFromStorage() {
            Guard.Run("Loading colours", () => {
                ColourSettings.Load();
                ThemeColours.ApplyAll();
                if (_view == null) return;
                _view.ClearNote();
                _view.Refresh(null);
            });
        }
    }

    // The page's content. Plain WPF: the Options dialog is an unthemed window. Enter is the dialog's OK, so nothing
    // here needs it: colours apply as typed.
    internal sealed class ColoursView : Grid {
        private const double FieldWidth = 208; // the label column takes its longest label, Background, plus a gap

        // What the last Copy or Paste did, shown beside the buttons. It stays at least NoteTime, so a quick next step
        // doesn't wipe it; after that the next action clears it, so someone who walks away still sees what they did.
        // OK and Cancel clear it: the view lives for the session. Short: the space is.
        private static readonly TimeSpan NoteTime = TimeSpan.FromSeconds(15);

        private string                   _clipboardNote;
        private bool                     _isNoteStale;
        private readonly DispatcherTimer _noteTimer = new DispatcherTimer { Interval = NoteTime };

        private readonly IEditorFormatMap _formats; // "text": the editor's, the strip's and the sample's
        private readonly ComboBox         _themes = new ComboBox { Width = 110 };
        private readonly Button           _copy;
        private readonly Button           _paste;
        private readonly TextBlock        _note  = Grey(null);
        private readonly ListBox          _items = new ListBox();
        private readonly TextBlock        _name  = new TextBlock { FontWeight = FontWeights.SemiBold };
        private readonly TextBlock        _hint  = Grey(null);
        private readonly ColourField      _foreground;
        private readonly ColourField      _background;
        private readonly ColourField      _border;
        private readonly ComboBox    _borderWidth     = new ComboBox { Width = 50, Margin = new Thickness(6, 0, 0, 0) };
        private readonly ComboBox    _borderStyle     = new ComboBox { Width = 72, Margin = new Thickness(6, 0, 0, 0) };
        private readonly UniformGrid _styles          = new UniformGrid { Rows = 1 };
        private readonly TextBlock        _stripLabel = new TextBlock { Margin = new Thickness(0, 0, 0, 3) };
        private readonly ColourStrip      _strip;
        private readonly Button           _resetItem = PlainButton("Reset item");
        private readonly Button           _resetAll  = PlainButton("Reset all");
        private ColourItem                _item      = ColourItem.All[0]; // kept across showings: one view a session
        private string                    _theme     = Themes.Dark;
        private bool                      _isFilling;

        public ColoursView(Func<IWin32Window> owner) {
            var components = (IComponentModel)ShellPackage.GetGlobalService(typeof(SComponentModel));
            var parts      = components.GetService<SampleParts>();
            _formats       = components.GetService<IEditorFormatMapService>().GetEditorFormatMap("text");
            ThemeColours.Follow(_formats);

            _foreground = new ColourField(owner, colour => SetColour("Foreground", colour), true);
            _background = new ColourField(owner, colour => SetColour("Background", colour), true);
            _border     = new ColourField(owner, colour => SetColour("Border", colour), false);
            _strip      = new ColourStrip(parts, _formats);
            _copy       = IconButton("M4.5,4.5 h8 v8.5 h-8 Z M9.5,4.5 V1.5 H1.5 V10 H4.5", Copy);
            _paste      = IconButton("M2,2.5 h10 v11 h-10 Z M4.5,1 h5 v3 h-5 Z M4.5,7.5 h5 M4.5,10 h3.5", Paste);

            _noteTimer.Tick += (sender, e) => {
                _noteTimer.Stop();
                _isNoteStale = true;
            };

            foreach (string theme in Themes.All) _themes.Items.Add(new ComboBoxItem { Tag = theme });
            _themes.SelectionChanged += (sender, e) => {
                var row = _themes.SelectedItem as ComboBoxItem;
                if (_isFilling || row == null) return;
                _theme = (string)row.Tag;
                Acted();
                Fill();
            };
            foreach (ColourItem item in ColourItem.All) _items.Items.Add(new ListBoxItem { Tag = item });
            _items.SelectionChanged += (sender, e) => {
                var row = _items.SelectedItem as ListBoxItem;
                if (_isFilling || row == null) return;
                _item = (ColourItem)row.Tag;
                Acted();
                Fill();
            };
            foreach (double width in ColourItem.BorderWidths) {
                _borderWidth.Items.Add(new ComboBoxItem { Content = width.ToString(), Tag = width });
            }
            foreach (string style in BorderStyles.All) {
                _borderStyle.Items.Add(new ComboBoxItem { Content = style, Tag = style });
            }
            _borderWidth.SelectionChanged += (sender, e) => {
                var row = _borderWidth.SelectedItem as ComboBoxItem;
                if (!_isFilling && row != null) Change(() => SetBorderWidth((double)row.Tag));
            };
            _borderStyle.SelectionChanged += (sender, e) => {
                var row = _borderStyle.SelectedItem as ComboBoxItem;
                if (!_isFilling && row != null) Change(() => SetBorderStyle((string)row.Tag));
            };
            AddStyle("B", "Bold", b => b.FontWeight = FontWeights.Bold);
            AddStyle("I", "Italic", b => b.FontStyle = FontStyles.Italic);
            AddStyle("U", "Underline", b => b.Content = Decorated("U", TextDecorations.Underline));
            AddStyle("S", "Strikethrough", b => b.Content = Decorated("S", TextDecorations.Strikethrough));
            _resetItem.Click += (sender, e) => Change(() => ColourSettings.Reset(_item.Name, _theme));
            _resetAll.Click += (sender, e) => Change(() => ColourSettings.ResetAll(_theme));

            RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star), MinHeight = 90 });
            RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            Place(ThemeRow(), 0);
            Place(ItemRow(), 1);
            Place(StripRow(), 2);
            Place(SampleRow(parts), 3);
            Place(ButtonRow(), 4);
            Refresh(null);
        }

        // On each showing, and after OK or Cancel. picked: General's theme, else the one in use.
        public void Refresh(string picked) {
            _theme = picked ?? Themes.Current(_formats);
            Fill();
        }

        // == Layout ===================================================================================================

        private FrameworkElement ThemeRow() {
            var row = new DockPanel { Margin = new Thickness(0, 0, 0, 9) };
            row.Children.Add(Docked(new Label {
                Content           = "Settings for _theme:",
                Target            = _themes,
                Padding           = new Thickness(0, 0, 8, 0),
                VerticalAlignment = VerticalAlignment.Center,
            }));
            row.Children.Add(Docked(_themes));
            _copy.Margin  = new Thickness(6, 0, 0, 0);
            _paste.Margin = new Thickness(4, 0, 0, 0);
            row.Children.Add(Docked(_copy));
            row.Children.Add(Docked(_paste));
            _note.Margin       = new Thickness(8, 0, 0, 0);
            _note.TextWrapping = TextWrapping.NoWrap;
            _note.TextTrimming = TextTrimming.CharacterEllipsis;
            row.Children.Add(_note);
            return row;
        }

        private FrameworkElement ItemRow() {
            var list  = new DockPanel { Width = 164, Margin = new Thickness(0, 0, 12, 0) };
            var label = new Label { Content = "_Code elements:", Target = _items, Padding = new Thickness(0, 0, 0, 3) };
            DockPanel.SetDock(label, Dock.Top);
            list.Children.Add(label);
            list.Children.Add(_items);
            DockPanel.SetDock(list, Dock.Left);

            _name.TextTrimming = TextTrimming.CharacterEllipsis;
            _hint.TextWrapping = TextWrapping.NoWrap;
            _hint.TextTrimming = TextTrimming.CharacterEllipsis;
            var fields         = new Grid { HorizontalAlignment = HorizontalAlignment.Left };
            fields.Margin      = new Thickness(0, 8, 0, 0);
            fields.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            fields.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(FieldWidth) });
            for (int i = 0; i < 4; i++) fields.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            _borderWidth.ToolTip = "Border weight";
            _borderStyle.ToolTip = "Border style";
            AutomationName(_borderWidth, "Border weight");
            AutomationName(_borderStyle, "Border style");
            _border.Children.Insert(0, Docked(_borderWidth, Dock.Right)); // docked right in order: style outermost
            _border.Children.Insert(0, Docked(_borderStyle, Dock.Right));
            AddField(fields, 0, _foreground.Label, _foreground);
            AddField(fields, 1, _background.Label, _background);
            AddField(fields, 2, _border.Label, _border);
            AddField(fields, 3, new TextBlock { Text = "Style", VerticalAlignment = VerticalAlignment.Center }, _styles);

            var item = new StackPanel();
            item.Children.Add(_name);
            item.Children.Add(_hint);
            item.Children.Add(fields);

            var row = new DockPanel { Height = 156, Margin = new Thickness(0, 0, 0, 9) };
            row.Children.Add(list);
            row.Children.Add(item);
            return row;
        }

        private FrameworkElement StripRow() {
            var panel = new StackPanel { Margin = new Thickness(0, 0, 0, 9) };
            panel.Children.Add(_stripLabel);
            panel.Children.Add(Framed(_strip));
            return panel;
        }

        private FrameworkElement SampleRow(SampleParts parts) {
            var sample = new ColourSample(parts, item => {
                ListBoxItem row = RowOf(item);
                if (row == null) return;
                _items.SelectedItem = row;
                _items.ScrollIntoView(row); // the list shows a few elements of many
            });
            var panel  = new DockPanel();
            var label  = new TextBlock { Text = "Sample:", Margin = new Thickness(0, 0, 0, 3) };
            DockPanel.SetDock(label, Dock.Top);
            panel.Children.Add(label);
            panel.Children.Add(Framed(sample));
            return panel;
        }

        private FrameworkElement ButtonRow() {
            var row          = new DockPanel { Margin = new Thickness(0, 9, 0, 0) };
            _resetAll.Margin = new Thickness(6, 0, 0, 0);
            row.Children.Add(Docked(_resetItem));
            row.Children.Add(Docked(_resetAll));
            TextBlock hint           = Grey("Click code in the sample to pick its item.");
            hint.HorizontalAlignment = HorizontalAlignment.Right;
            row.Children.Add(hint);
            return row;
        }

        private void AddStyle(string glyph, string name, Action<ToggleButton> look) {
            var button     = new ToggleButton { Content = glyph, Height = 22 };
            button.Margin  = new Thickness(_styles.Children.Count == 0 ? 0 : 4, 0, 0, 0);
            button.Tag     = name;
            button.ToolTip = name;
            AutomationName(button, name);
            look(button);
            button.Click += (sender, e) => Change(() => SetStyle(name, button.IsChecked == true));
            _styles.Children.Add(button);
        }

        private static void AddField(Grid grid, int row, FrameworkElement label, FrameworkElement field) {
            Grid.SetRow(label, row);
            Grid.SetRow(field, row);
            Grid.SetColumn(field, 1);
            label.Margin = new Thickness(label.Margin.Left, label.Margin.Top, 8, label.Margin.Bottom);
            field.Margin = new Thickness(0, 0, 0, 6);
            grid.Children.Add(label);
            grid.Children.Add(field);
        }

        private void Place(UIElement element, int row) {
            Grid.SetRow(element, row);
            Children.Add(element);
        }

        private static UIElement Docked(UIElement element) {
            return Docked(element, Dock.Left);
        }

        private static UIElement Docked(UIElement element, Dock dock) {
            DockPanel.SetDock(element, dock);
            return element;
        }

        private static Border Framed(UIElement child) {
            return new Border { BorderBrush = Brushes.Gray, BorderThickness = new Thickness(1), Child = child };
        }

        private static Button IconButton(string geometry, Action click) {
            var icon = new Path {
                Data   = Geometry.Parse(geometry),
                Stroke = Brushes.Black,
                Width  = 14,
                Height = 14,
            };
            var button    = new Button { Content = icon, Width = 24, Height = 22, Padding = new Thickness(0) };
            button.Click += (sender, e) => click();
            return button;
        }

        private static TextBlock Grey(string text) {
            return new TextBlock {
                Text              = text,
                Foreground        = Brushes.DimGray,
                VerticalAlignment = VerticalAlignment.Center,
                TextWrapping      = TextWrapping.Wrap,
            };
        }

        private static TextBlock Decorated(string text, TextDecorationCollection decorations) {
            return new TextBlock { Text = text, TextDecorations = decorations };
        }

        internal static Button PlainButton(string text) {
            return new Button { Content = text, Padding = new Thickness(10, 1, 10, 1) };
        }

        internal static void AutomationName(DependencyObject element, string name) {
            System.Windows.Automation.AutomationProperties.SetName(element, name);
        }

        private ListBoxItem RowOf(ColourItem item) {
            foreach (ListBoxItem row in _items.Items) {
                if (row.Tag == item) return row;
            }
            return null;
        }

        // == Changes ==================================================================================================

        private void Change(Action change) {
            Acted();
            change();
            ThemeColours.ApplyAll();
            Fill();
        }

        // A Copy or Paste's result; restarts the note's time.
        private void Note(string text) {
            _clipboardNote = text;
            _isNoteStale   = false;
            _noteTimer.Stop();
            _noteTimer.Start();
        }

        // Any action on the page: drops a note that has had its time.
        private void Acted() {
            if (!_isNoteStale) return;
            _clipboardNote = null;
            _isNoteStale   = false;
        }

        // On OK and Cancel.
        public void ClearNote() {
            _noteTimer.Stop();
            _clipboardNote = null;
            _isNoteStale   = false;
        }

        // side: Foreground, Background or Border. A colour the same as ours drops the pick, so a later default change
        // still reaches it. A border coloured while its style is None turns on, solid.
        private void SetColour(string side, Color? colour) {
            Change(() => {
                ItemStyle style = ColourSettings.Edit(_item.Name);
                var       ours  = side == "Border" ? null : _item.Default(_theme, side == "Background");
                if (!colour.HasValue || ours.HasValue && ThemedColour.Same(colour.Value, ours.Value)) {
                    style.Colours(side).Remove(_theme);
                } else {
                    style.Colours(side)[_theme] = colour.Value;
                }
                if (side == "Border" && colour.HasValue && _item.BorderStyle(style, _theme) == BorderStyles.None) {
                    SetBorderStyle(BorderStyles.Solid);
                }
            });
        }

        // None and the first weight are the defaults: no pick.
        private void SetBorderStyle(string line) {
            SetBorderStyle(ColourSettings.Edit(_item.Name), _theme, line);
        }

        private static void SetBorderStyle(ItemStyle style, string theme, string line) {
            if (line == BorderStyles.None) {
                style.BorderStyle.Remove(theme);
            } else {
                style.BorderStyle[theme] = line;
            }
        }

        private void SetBorderWidth(double width) {
            SetBorderWidth(ColourSettings.Edit(_item.Name), _theme, width);
        }

        private static void SetBorderWidth(ItemStyle style, string theme, double width) {
            if (width == ColourItem.BorderWidths[0]) {
                style.BorderWidth.Remove(theme);
            } else {
                style.BorderWidth[theme] = width;
            }
        }

        // A style the same as the item's own drops the pick, as for colours.
        private void SetStyle(string name, bool isOn) {
            SetStyle(ColourSettings.Edit(_item.Name), _theme, name, PickOf(isOn, IsOwn(_item, name)));
        }

        private static void SetStyle(ItemStyle style, string theme, string name, bool? pick) {
            if (pick.HasValue) {
                style.Flag(name)[theme] = pick.Value;
            } else {
                style.Flag(name).Remove(theme);
            }
        }

        // Bold as the palette says (ColourItem.IsBold); none of ours is italic or decorated by default.
        private static bool IsOwn(ColourItem item, string name) {
            return name == "Bold" && item.IsBold;
        }

        private bool IsOn(string name) {
            return IsOn(_item, name);
        }

        // In the theme shown.
        private bool IsOn(ColourItem item, string name) {
            ItemStyle style = ColourSettings.Find(item.Name);
            bool?     pick  = style != null ? style.FlagIn(name, _theme) : null;
            return pick ?? IsOwn(item, name);
        }

        // A style's pick, or none when it's the item's own.
        private static bool? PickOf(bool isOn, bool isOwn) {
            if (isOn == isOwn) return null;
            return isOn;
        }

        // == Copy and Paste ===========================================================================================

        // The clipboard holds one JSON object per element, a line each, so a single line can be shared and pasted.
        // A line is everything the page shows for the element in one theme, every key written:
        //   {"element": "Placeholder", "foreground": "#B267E6", "background": "default", "border": "default",
        //    "borderStyle": "None", "borderWidth": 1, "bold": true, "italic": false, ...}
        // Colours are written as they show in this theme, ours included, so pasting into another theme gives the same
        // look; "default" is the fallback (the editor's colour, no background, a border in the text's colour). Paste
        // sets everything in the theme shown, and nothing in the others.
        // Paste reads hand-written lines too: single quotes, bare keys and values, fg and bg, any order, "none" or ""
        // for default. A key a line leaves out goes back to the default, so 1.7.14's colour-only lines still paste.
        // Lines that aren't objects (the comment, a stray brace) are ignored; an object that names no element or holds
        // a bad value is skipped and counted. Values the same as the element's own drop the pick, as on the page.
        private static readonly string[] ColourKeys = { "foreground", "background", "border" };
        private static readonly string[] StyleKeys  = { "bold", "italic", "underline", "strikethrough" };

        // One element's settings from a line; null: the default.
        private sealed class Snapshot {
            // clang-format off: bug, it splits the alignment at a generic or nullable type.
            public readonly Picks                    Colours = new Picks();
            public readonly Dictionary<string, bool> Styles  = new Dictionary<string, bool>();
            public string                            BorderStyle;
            public double?                           BorderWidth;
            // clang-format on
        }

        private void Copy() {
            var lines = new List<List<string>>();
            foreach (ColourItem item in ColourItem.All) {
                ItemStyle style = ColourSettings.Find(item.Name);
                var       shown = new[] { item.Colour(style, _theme, false), item.Colour(style, _theme, true),
                                          item.Border(style, _theme) };
                var       line  = new List<string> { "\"element\": \"" + item.Label + "\"" };
                for (int i = 0; i < ColourKeys.Length; i++) {
                    string value = shown[i].HasValue ? ColourSettings.Hex(shown[i].Value) : "default";
                    line.Add("\"" + ColourKeys[i] + "\": \"" + value + "\"");
                }
                line.Add("\"borderStyle\": \"" + item.BorderStyle(style, _theme) + "\"");
                line.Add("\"borderWidth\": " +
                         item.BorderWidth(style, _theme).ToString(System.Globalization.CultureInfo.InvariantCulture));
                foreach (string name in StyleKeys) {
                    line.Add("\"" + name + "\": " + (IsOn(item, Capitalised(name)) ? "true" : "false"));
                }
                lines.Add(line);
            }

            // Each key in a column: a line per element reads as a table.
            var widths = new int[lines[0].Count];
            foreach (List<string> line in lines) {
                for (int i = 0; i < line.Count; i++) widths[i] = Math.Max(widths[i], line[i].Length);
            }
            var text = new System.Text.StringBuilder();
            text.Append("// Config Colouring colours, theme " + _theme + "\r\n");
            foreach (List<string> line in lines) {
                text.Append('{');
                for (int i = 0; i < line.Count; i++) {
                    bool isLast = i == line.Count - 1;
                    text.Append(isLast ? line[i] : (line[i] + ",").PadRight(widths[i] + 2));
                }
                text.Append("}\r\n");
            }
            Note(UseClipboard(() => Clipboard.SetText(text.ToString())) ? "Copied to the clipboard."
                                                                        : "Clipboard busy; copy again.");
            Fill();
        }

        private void Paste() {
            string text = null;
            if (!UseClipboard(() => text = Clipboard.GetText())) {
                Note("Clipboard busy; paste again.");
                Fill();
                return;
            }
            int                              skipped;
            Dictionary<ColourItem, Snapshot> pasted = ParseLines(text ?? "", out skipped);
            if (pasted.Count == 0) {
                Note(skipped > 0 ? "Nothing pasted; skipped " + skipped + "." : "No element lines to paste.");
                Fill();
                return;
            }
            Change(() => {
                foreach (KeyValuePair<ColourItem, Snapshot> entry in pasted) Apply(entry.Key, entry.Value);
            });
            Note("Pasted " + pasted.Count + (skipped > 0 ? ", skipped " + skipped + "." : "."));
            Fill();
        }

        // Puts an element's settings in the theme shown to the snapshot's.
        private void Apply(ColourItem item, Snapshot pasted) {
            ItemStyle style = ColourSettings.Edit(item.Name);
            foreach (KeyValuePair<string, Color?> colour in pasted.Colours) {
                string side   = Capitalised(colour.Key);
                var    ours   = side == "Border" ? null : item.Default(_theme, side == "Background");
                bool   isOurs = colour.Value.HasValue == ours.HasValue &&
                              (!ours.HasValue || ThemedColour.Same(colour.Value.Value, ours.Value));
                if (isOurs || !colour.Value.HasValue) {
                    style.Colours(side).Remove(_theme);
                } else {
                    style.Colours(side)[_theme] = colour.Value.Value;
                }
            }
            foreach (string name in StyleKeys) {
                string capitalised = Capitalised(name);
                bool   isOwn       = IsOwn(item, capitalised);
                bool   isOn;
                SetStyle(style, _theme, capitalised,
                         pasted.Styles.TryGetValue(name, out isOn) ? PickOf(isOn, isOwn) : null);
            }
            SetBorderStyle(style, _theme, pasted.BorderStyle ?? BorderStyles.None);
            SetBorderWidth(style, _theme, pasted.BorderWidth ?? ColourItem.BorderWidths[0]);
        }

        private static Dictionary<ColourItem, Snapshot> ParseLines(string text, out int skipped) {
            var pasted = new Dictionary<ColourItem, Snapshot>();
            skipped    = 0;
            foreach (string raw in text.Split('\n')) {
                string line = raw.Trim().TrimEnd(',');
                if (!line.StartsWith("{") || !line.EndsWith("}")) continue;

                Dictionary<string, string> fields = ParseObject(line.Substring(1, line.Length - 2));
                ColourItem                 item   = null;
                string                     label;
                if (fields != null && fields.TryGetValue("element", out label)) item = ItemLabelled(label);
                Snapshot snapshot = item != null ? SnapshotOf(fields) : null;
                if (snapshot == null) {
                    skipped++;
                    continue;
                }
                pasted[item] = snapshot;
            }
            return pasted;
        }

        // A line's fields as settings; null if one holds a value that isn't one. Unknown keys (from a later version)
        // are ignored.
        private static Snapshot SnapshotOf(Dictionary<string, string> fields) {
            var snapshot = new Snapshot();
            foreach (string part in ColourKeys) snapshot.Colours[part] = null;
            foreach (KeyValuePair<string, string> field in fields) {
                string key       = field.Key == "fg" ? "foreground" : field.Key == "bg" ? "background" : field.Key;
                string value     = field.Value.Trim();
                bool   isDefault = value.Length == 0 || value.Equals("default", StringComparison.OrdinalIgnoreCase) ||
                                 value.Equals("none", StringComparison.OrdinalIgnoreCase);
                if (snapshot.Colours.ContainsKey(key)) {
                    if (isDefault) continue;
                    var colour = ColourSettings.Parse(value);
                    if (!colour.HasValue) return null;
                    snapshot.Colours[key] = colour;
                } else if (Array.IndexOf(StyleKeys, key) >= 0) {
                    if (value == "1" || value.Equals("true", StringComparison.OrdinalIgnoreCase)) {
                        snapshot.Styles[key] = true;
                    } else if (value == "0" || value.Equals("false", StringComparison.OrdinalIgnoreCase)) {
                        snapshot.Styles[key] = false;
                    } else {
                        return null;
                    }
                } else if (key == "borderstyle") {
                    string line = null;
                    foreach (string known in BorderStyles.All) {
                        if (known.Equals(value, StringComparison.OrdinalIgnoreCase)) line = known;
                    }
                    if (line == null) return null;
                    snapshot.BorderStyle = line;
                } else if (key == "borderwidth") {
                    double width;
                    if (!double.TryParse(value, System.Globalization.NumberStyles.Float,
                                         System.Globalization.CultureInfo.InvariantCulture, out width) ||
                        Array.IndexOf(ColourItem.BorderWidths, width) < 0) {
                        return null;
                    }
                    snapshot.BorderWidth = width;
                }
            }
            return snapshot;
        }

        // "bold" to "Bold": the page's names for styles and sides.
        private static string Capitalised(string name) {
            return char.ToUpperInvariant(name[0]) + name.Substring(1);
        }

        // A flat object's body: key: value pairs split by commas. Keys and values may be "double" or 'single'
        // quoted, or bare. Keys come back lower case. Null if it doesn't read.
        private static Dictionary<string, string> ParseObject(string body) {
            var fields = new Dictionary<string, string>();
            int at     = 0;
            while (true) {
                string key = ReadToken(body, ref at);
                if (key == null) return fields.Count > 0 ? fields : null;
                if (!Skip(body, ref at, ':')) return null;
                string value = ReadToken(body, ref at);
                if (value == null) return null;
                fields[key.ToLowerInvariant()] = value;
                if (!Skip(body, ref at, ',')) return SkipBlanks(body, ref at) == body.Length ? fields : null;
            }
        }

        // A quoted string or a bare word, after any blanks. Null at the end, or for an unclosed quote.
        private static string ReadToken(string body, ref int at) {
            if (SkipBlanks(body, ref at) == body.Length) return null;
            char quote = body[at];
            if (quote == '"' || quote == '\'') {
                int close = body.IndexOf(quote, at + 1);
                if (close < 0) return null;
                string quoted = body.Substring(at + 1, close - at - 1);
                at            = close + 1;
                return quoted;
            }
            int start = at;
            while (at < body.Length && body[at] != ':' && body[at] != ',' && !char.IsWhiteSpace(body[at])) at++;
            return at > start ? body.Substring(start, at - start) : null;
        }

        private static bool Skip(string body, ref int at, char wanted) {
            if (SkipBlanks(body, ref at) == body.Length || body[at] != wanted) return false;
            at++;
            return true;
        }

        private static int SkipBlanks(string body, ref int at) {
            while (at < body.Length && char.IsWhiteSpace(body[at])) at++;
            return at;
        }

        private static ColourItem ItemLabelled(string label) {
            foreach (ColourItem item in ColourItem.All) {
                if (item.Label.Equals(label.Trim(), StringComparison.OrdinalIgnoreCase)) return item;
            }
            return null;
        }

        // Another program can hold the clipboard open for a moment (COMException CLIPBRD_E_CANT_OPEN).
        private static bool UseClipboard(Action use) {
            try {
                use();
                return true;
            } catch (COMException) {
                return false;
            }
        }

        // == Showing ==================================================================================================

        private void Fill() {
            _isFilling   = true;
            string inUse = Themes.Current(_formats);
            foreach (ComboBoxItem row in _themes.Items) {
                string theme = (string)row.Tag;
                row.Content  = theme == inUse ? theme + " (in use)" : theme;
                if (theme == _theme) _themes.SelectedItem = row;
            }
            ListBoxItem selected = RowOf(_item);
            if (_items.SelectedItem != selected) {
                _items.SelectedItem = selected;
                _items.ScrollIntoView(selected);
            }
            foreach (ListBoxItem row in _items.Items) row.Content = RowContent((ColourItem)row.Tag, _theme);

            // One note, the latest: the space beside the buttons is short.
            _note.Text     = _clipboardNote ?? (_theme != inUse ? "The sample shows " + inUse + "." : "");
            _note.ToolTip  = _note.Text.Length > 0 ? _note.Text : null;
            _copy.ToolTip  = "Copy every element's settings in " + _theme + " to the clipboard, as text";
            _paste.ToolTip = "Paste settings into " + _theme + " from the clipboard";

            ItemStyle style = ColourSettings.Find(_item.Name);
            _name.Text      = _item.Label;
            _hint.Text      = _item.Hint;
            _hint.ToolTip   = _item.Hint;
            var text        = _item.Colour(style, _theme, false);
            var editor      = ThemeColours.EditorColour(_formats, _item);
            _foreground.Show("Foreground", text, IsPicked(style, "Foreground"),
                             _item.Editors != null ? "Editor" : "Editor text", editor);
            _background.Show("Background", _item.Colour(style, _theme, true), IsPicked(style, "Background"), "None",
                             ThemeColours.EditorBackground(_formats));
            _border.Show("Border", _item.Border(style, _theme), IsPicked(style, "Border"), null, text ?? editor);
            Select(_borderWidth, _item.BorderWidth(style, _theme));
            Select(_borderStyle, _item.BorderStyle(style, _theme));
            foreach (ToggleButton button in _styles.Children) button.IsChecked = IsOn((string)button.Tag);

            _stripLabel.Text = _item.Label + ":";
            _strip.Show(_item);
            _resetItem.IsEnabled = ColourSettings.IsChanged(_item.Name, _theme);
            _resetAll.IsEnabled  = ColourSettings.IsAnyChanged(_theme);
            _resetItem.ToolTip   = "Put " + _item.Label + " back to its defaults in " + _theme;
            _resetAll.ToolTip    = "Put every element back to its defaults in " + _theme;
            _isFilling           = false;
        }

        private bool IsPicked(ItemStyle style, string side) {
            return style != null && style.Colours(side).ContainsKey(_theme);
        }

        private static void Select(ComboBox box, object tag) {
            foreach (ComboBoxItem row in box.Items) {
                if (Equals(row.Tag, tag)) box.SelectedItem = row;
            }
        }

        // "changed": in the theme shown.
        private static UIElement RowContent(ColourItem item, string theme) {
            var row = new DockPanel { LastChildFill = false };
            row.Children.Add(new TextBlock { Text = item.Label });
            if (ColourSettings.IsChanged(item.Name, theme)) {
                TextBlock mark = Grey("changed");
                mark.Margin    = new Thickness(12, 0, 0, 0);
                DockPanel.SetDock(mark, Dock.Right);
                row.Children.Add(mark);
            }
            return row;
        }
    }

    // A colour: a swatch opening the system's colour picker (with an eyedropper), its hex code to type, and, for most,
    // Default to drop the pick. With no colour of its own it shows the one it falls back to, greyed, as
    // "Editor text  #DCDCDC".
    internal sealed class ColourField : DockPanel {
        public readonly Label Label = new Label { Padding = new Thickness(0) };


        // clang-format off: bug, it splits the alignment at a generic or nullable type.
        private readonly Func<IWin32Window> _owner;
        private readonly Action<Color?>     _changed;
        private readonly Border             _swatch  = new Border { Width = 16, Height = 14 };
        private readonly TextBox            _hex     = new TextBox { BorderThickness = new Thickness(0) };
        private readonly TextBlock          _empty   = new TextBlock { IsHitTestVisible = false };
        private readonly Button             _default;
        private Color?                      _colour;
        private Color?                      _fallback;
        private bool                        _isPicked;
        private bool                        _isFilling;
        // clang-format on

        public ColourField(Func<IWin32Window> owner, Action<Color?> changed, bool hasDefault) {
            _owner                        = owner;
            _changed                      = changed;
            Label.VerticalAlignment       = VerticalAlignment.Center;
            _swatch.BorderBrush           = Brushes.Gray;
            _swatch.BorderThickness       = new Thickness(1);
            _hex.FontFamily               = new FontFamily("Consolas");
            _hex.VerticalContentAlignment = VerticalAlignment.Center;
            _empty.Foreground             = Brushes.Gray;
            _empty.FontFamily             = _hex.FontFamily;
            _empty.VerticalAlignment      = VerticalAlignment.Center;
            _empty.Margin                 = new Thickness(3, 0, 0, 0);
            _empty.TextTrimming           = TextTrimming.CharacterEllipsis;
            Label.Target                  = _hex;

            if (hasDefault) {
                _default         = ColoursView.PlainButton("Default");
                _default.Width   = 62;
                _default.Margin  = new Thickness(6, 0, 0, 0);
                _default.Click += (sender, e) => _changed(null);
                DockPanel.SetDock(_default, Dock.Right);
                Children.Add(_default);
            }

            var pick = new Button {
                Content = _swatch,
                Padding = new Thickness(1),
                Margin  = new Thickness(2, 1, 2, 1),
                ToolTip = "Pick a colour",
            };
            pick.Click += (sender, e) => Pick();
            DockPanel.SetDock(pick, Dock.Left);

            var text = new Grid();
            text.Children.Add(_hex);
            text.Children.Add(_empty);
            var row = new DockPanel();
            row.Children.Add(pick);
            row.Children.Add(text);
            Children.Add(new Border {
                BorderBrush     = SystemColors.ControlDarkBrush,
                BorderThickness = new Thickness(1),
                Background      = SystemColors.WindowBrush,
                Child           = row,
            });

            _hex.TextChanged += (sender, e) => Typed();
            _hex.LostKeyboardFocus += (sender, e) => ShowText();
        }

        // colour: ours or the user's; fallback: what shows when there's none, greyed after word (if any).
        public void Show(string name, Color? colour, bool isPicked, string word, Color? fallback) {
            Label.Content = name;
            ColoursView.AutomationName(_hex, name);
            if (_default != null) {
                _default.ToolTip   = "Restore the default " + name.ToLowerInvariant();
                _default.IsEnabled = isPicked;
            }
            string hex         = fallback.HasValue ? ColourSettings.Hex(fallback.Value) : "";
            _empty.Text        = word == null ? hex : word + "  " + hex;
            _isPicked          = isPicked;
            _colour            = colour;
            _fallback          = fallback;
            Color? shown       = colour ?? fallback;
            _swatch.Background = shown.HasValue ? new SolidColorBrush(shown.Value) : null;
            if (!_hex.IsKeyboardFocused) ShowText(); // refilling would move the caret mid-typing
        }

        private void ShowText() {
            _isFilling        = true;
            _hex.Text         = _colour.HasValue ? ColourSettings.Hex(_colour.Value) : "";
            _empty.Visibility = _colour.HasValue ? Visibility.Collapsed : Visibility.Visible;
            _isFilling        = false;
        }

        // A whole code applies; an empty box goes back to the default; anything else is still being typed.
        private void Typed() {
            _empty.Visibility = _hex.Text.Length == 0 && !_colour.HasValue ? Visibility.Visible : Visibility.Collapsed;
            if (_isFilling) return;
            if (_hex.Text.Trim().Length == 0) {
                _changed(null);
                return;
            }
            Color? colour = ColourSettings.Parse(_hex.Text);
            if (colour.HasValue) _changed(colour);
        }

        // Each colour shows as it's chosen; Cancel puts back what was there.
        private void Pick() {
            var before = _isPicked ? _colour : null;
            var start  = _colour ?? _fallback ?? Colors.Black; // the dialog's own start when it's given none
            using (var dialog = new LiveColourDialog(start, colour => _changed(colour))) {
                dialog.FullOpen = true;
                dialog.Color    = System.Drawing.Color.FromArgb(start.R, start.G, start.B);
                bool isPicked   = dialog.ShowDialog(_owner()) == System.Windows.Forms.DialogResult.OK;
                if (isPicked) {
                    _changed(Color.FromRgb(dialog.Color.R, dialog.Color.G, dialog.Color.B));
                } else if (dialog.HasShown) {
                    _changed(before);
                }
            }
        }
    }

    // The system colour picker, telling each colour as it's chosen, before OK. ColorDialog always hooks its dialog
    // (CommonDialog.HookProc), and the dialog fills its Red, Green and Blue boxes (COLOR_RED to COLOR_BLUE, 706 to 708,
    // colordlg.h) for every click in the spectrum, the luminance bar or a swatch, and as they're typed in: each
    // change sends WM_COMMAND with EN_CHANGE. We set its colour as a hook procedure is meant to, with SETRGBSTRING:
    // the dialog then updates every control itself (typing into the boxes left Lum stale, 1.7.5). Its mixer gets a
    // Hex box, Save and an eyedropper (MixerRow, canvas board CustomColours, D).
    internal sealed class LiveColourDialog : System.Windows.Forms.ColorDialog {
        private const int InitDialog    = 0x110; // WM_INITDIALOG
        private const int Destroy       = 0x002; // WM_DESTROY
        private const int Command       = 0x111; // WM_COMMAND
        private const int EditColour    = 0x133; // WM_CTLCOLOREDIT
        private const int EditChanged   = 0x300; // EN_CHANGE
        private const int EditFocusLost = 0x200; // EN_KILLFOCUS
        private const int Red           = 706;
        private const int Green         = 707;
        private const int Blue          = 708;

        private readonly Action<WpfColor> _chosen;
        private WpfColor                  _last;
        private MixerRow                  _mixer;
        private Eyedropper                _eyedropper;
        private CustomGrid                _grid;
        private bool                      _isSetting; // our own changes: the page is told once, after them
        private bool                      _isWriting; // our own text in the Hex box
        private bool                      _isHexValid = true;

        // Full open, a colour that's neither basic nor custom still updates the custom colour controls (SETRGBSTRING).
        private static readonly int SetColourMessage = (int)RegisterWindowMessage("commdlg_SetRGBColor");

        [DllImport("user32.dll")]
        private static extern uint GetDlgItemInt(IntPtr dialog, int id, out bool isRead, bool isSigned);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern uint RegisterWindowMessage(string name);

        [DllImport("user32.dll")]
        private static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wParam, IntPtr lParam);

        // start: what the dialog opens on; told only once the colour moves from it.
        public LiveColourDialog(WpfColor start, Action<WpfColor> chosen) {
            _last   = start;
            _chosen = chosen;
        }

        public bool HasShown { get; private set; }

        // Called by the native dialog with nothing around it: guarded. Nonzero for a message the dialog must skip.
        protected override IntPtr HookProc(IntPtr window, int message, IntPtr wParam, IntPtr lParam) {
            int command = unchecked((int)wParam.ToInt64());
            if (message == Command && _grid != null && command == MixerRow.SaveId) { // BN_CLICKED (0) on Save
                Guard.Run("Custom colours", () => Save(window));
                return (IntPtr)1; // never the dialog's own Add
            }
            Eyedropper drawn = _eyedropper;
            if (message == 0x2B && drawn != null && // WM_DRAWITEM; TRUE: drawn
                Guard.Get("Eyedropper", () => drawn.Draw(lParam, Read(window)), false)) {
                return (IntPtr)1;
            }
            if (message == EditColour && _mixer != null && lParam == _mixer.Hex) {
                return Guard.Get("Hex box", () => HexColours(wParam), IntPtr.Zero);
            }
            IntPtr result = base.HookProc(window, message, wParam, lParam);
            int    id     = command & 0xFFFF;
            int    code   = command >> 16 & 0xFFFF;
            if (message == Command && code == EditChanged && id >= Red && id <= Blue) {
                if (!_isSetting) Guard.Run("Colour picker", () => Tell(window));
            } else if (message == Command && _mixer != null && id == MixerRow.HexId) {
                if (code == EditChanged && !_isWriting) Guard.Run("Hex box", () => Typed(window));
                if (code == EditFocusLost) Guard.Run("Hex box", () => WriteHex(window));
            } else if (message == InitDialog) {
                Guard.Run("Colour picker", () => Build(window));
            }
            CustomGrid grid = _grid;
            if (grid != null && message != InitDialog) {
                if (message == Destroy) _grid = null;
                Guard.Run("Custom colours", () => grid.Handle(message));
            }
            Eyedropper eyedropper = _eyedropper;
            if (eyedropper != null && message != InitDialog) {
                if (message == Destroy) _eyedropper = null;
                Guard.Run("Eyedropper", () => eyedropper.Handle(message, command));
            }
            return result;
        }

        // Only on the full dialog we know: MixerRow is null otherwise, and the dialog stays as Windows made it.
        private void Build(IntPtr window) {
            _mixer = MixerRow.Build(window);
            if (_mixer == null) return;
            CustomColourStore.Load();
            _eyedropper = new Eyedropper(window, _mixer.DropperArea, _mixer.Save, () => Read(window),
                                         colour => Set(window, colour));
            _grid       = new CustomGrid(window, _mixer.Grid, colour => Set(window, colour));
            WriteHex(window);
        }

        // Into the first empty slot; with all used, ReplacePrompt asks which.
        private void Save(IntPtr window) {
            WpfColor? colour = Read(window);
            if (!colour.HasValue) return; // a box mid-typing
            CustomColourStore.Load();     // another addon may have saved since this dialog opened
            _grid.Show();
            int slot = CustomColourStore.FirstEmpty;
            if (slot < 0) {
                int? chosen = ReplacePrompt.Ask(window, colour.Value, CustomColourStore.Cells);
                if (!chosen.HasValue) return;
                slot = chosen.Value;
            }
            CustomColourStore.Put(slot, colour.Value);
            _grid.Show();
        }

        // The colour in the boxes; null while one is mid-typing.
        private static WpfColor? Read(IntPtr window) {
            bool isRed, isGreen, isBlue;
            uint red   = GetDlgItemInt(window, Red, out isRed, false);
            uint green = GetDlgItemInt(window, Green, out isGreen, false);
            uint blue  = GetDlgItemInt(window, Blue, out isBlue, false);
            if (!isRed || !isGreen || !isBlue || red > 255 || green > 255 || blue > 255) return null;
            return WpfColor.FromRgb((byte)red, (byte)green, (byte)blue);
        }

        private void Set(IntPtr window, WpfColor colour) {
            Quietly(window, () => SendSetColour(window, colour));
        }

        private static void SendSetColour(IntPtr window, WpfColor colour) {
            SendMessage(window, SetColourMessage, IntPtr.Zero, (IntPtr)(colour.R | colour.G << 8 | colour.B << 16));
        }

        // The dialog sets the boxes one at a time, each step a mix: the page hears only the end of our own changes.
        private void Quietly(IntPtr window, Action change) {
            _isSetting = true;
            try {
                change();
            } finally {
                _isSetting = false;
            }
            Tell(window);
        }

        // A box mid-typing is skipped. The eyedropper's button sits on the preview, which the dialog repaints.
        private void Tell(IntPtr window) {
            if (_eyedropper != null) _eyedropper.Redraw();
            if (_grid != null) _grid.Redraw();
            WpfColor? colour = Read(window);
            if (!colour.HasValue || ThemedColour.Same(colour.Value, _last)) return;
            _last    = colour.Value;
            HasShown = true;
            if (_mixer != null && Native.GetFocus() != _mixer.Hex) WriteHex(window);
            _chosen(colour.Value);
        }

        // == Hex box ==================================================================================================

        // Applies as soon as the text reads as a colour; until then it's red and the colour stays.
        private void Typed(IntPtr window) {
            WpfColor? colour = ParseHex(Native.TextOf(_mixer.Hex));
            if (_isHexValid != colour.HasValue) {
                _isHexValid = colour.HasValue;
                Native.InvalidateRect(_mixer.Hex, IntPtr.Zero, true);
            }
            if (colour.HasValue) Set(window, colour.Value);
        }

        // The colour's own #RRGGBB, when the box isn't being typed in.
        private void WriteHex(IntPtr window) {
            WpfColor? colour = Read(window);
            if (_mixer == null || !colour.HasValue) return;
            _isWriting  = true;
            _isHexValid = true;
            try {
                Native.SetWindowText(_mixer.Hex, ColourSettings.Hex(colour.Value));
            } finally {
                _isWriting = false;
            }
        }

        // The dialog returns the hook's brush for WM_CTLCOLOREDIT. Zero: the dialog's own colours.
        private IntPtr HexColours(IntPtr dc) {
            if (_isHexValid) return IntPtr.Zero;
            Native.SetTextColor(dc, 0x3834D1); // COLORREF of #D13438
            Native.SetBkColor(dc, Native.GetSysColor(5));
            return Native.GetSysColorBrush(5); // COLOR_WINDOW
        }

        // #RRGGBB, RRGGBB, #RGB or 0xRRGGBB, blanks around; null for anything else.
        internal static WpfColor? ParseHex(string text) {
            string hex = text.Trim();
            if (hex.StartsWith("#")) {
                hex = hex.Substring(1);
            } else if (hex.StartsWith("0x", StringComparison.OrdinalIgnoreCase)) {
                hex = hex.Substring(2);
            }
            if (hex.Length == 3) hex = new string(new[] { hex[0], hex[0], hex[1], hex[1], hex[2], hex[2] });
            return hex.Length == 6 && hex.Trim().Length == 6 ? ColourSettings.Parse(hex) : null;
        }
    }

    // The mixer's fourth row (canvas board CustomColours, D): Hex and Save under the fields, lined up with them, and
    // the eyedropper on the preview's bottom-right corner. Define Custom Colors >> only opens the mixer, which is
    // always open here, so it's hidden; Save is its Add to Custom Colors button, moved and renamed, its click ours.
    // Every position comes from the dialog's own controls, so it follows their font and DPI. Our dialog instance only.
    internal sealed class MixerRow {
        public const int  HexId    = 762; // ours; the dialog's run 700 to 731
        public const int  SaveId   = 712; // COLOR_ADD, renamed Save
        private const int LabelId  = 763;
        private const int Current  = 709; // COLOR_CURRENT: the preview
        private const int Hue      = 703;
        private const int Sat      = 704;
        private const int Lum      = 705;
        private const int Blue     = 708;
        private const int LumLabel = 725; // COLOR_LUMACCEL
        private const int Mix      = 719; // COLOR_MIX: Define Custom Colors >>
        private const int GridId   = 721; // COLOR_CUSTOM1: the frame the custom slots are painted in
        private const int Basics   = 720; // COLOR_BOX1: the basic colours, 8 across

        public readonly IntPtr Hex;
        public readonly IntPtr Save;
        public readonly Native.Rect DropperArea;
        public readonly Native.Rect Grid;

        // null unless every control we place by is there.
        public static MixerRow Build(IntPtr dialog) {
            foreach (int id in new[] { Current, SaveId, Hue, Sat, Lum, Blue, LumLabel, Mix, GridId, Basics }) {
                if (Native.GetDlgItem(dialog, id) == IntPtr.Zero) return null;
            }
            return new MixerRow(dialog);
        }

        private MixerRow(IntPtr dialog) {
            Native.ShowWindow(Native.GetDlgItem(dialog, Mix), 0); // SW_HIDE

            Native.Rect hue    = Area(dialog, Hue);
            Native.Rect lum    = Area(dialog, Lum);
            Native.Rect blue   = Area(dialog, Blue);
            Native.Rect label  = Area(dialog, LumLabel);
            int         pitch  = Area(dialog, Sat).Top - hue.Top;
            int         top    = lum.Top + pitch;
            int         height = lum.Bottom - lum.Top;
            int         width  = DialogUnits(dialog, 38); // "#RRGGBB" with room; an RGB box is 18
            int         gap    = DialogUnits(dialog, 4);
            IntPtr      font   = Native.SendMessage(dialog, 0x31, IntPtr.Zero, IntPtr.Zero); // WM_GETFONT

            // Styled as the Blue box, less ES_NUMBER (hex has letters) and its alignment.
            IntPtr blueBox = Native.GetDlgItem(dialog, Blue);
            uint   style   = (uint)Native.GetWindowLong(blueBox, -16) & ~0x2003u | 0x80; // ES_AUTOHSCROLL
            uint   exStyle = (uint)Native.GetWindowLong(blueBox, -20);
            IntPtr caption =
                Native.CreateWindowEx(0, "STATIC", "&Hex:", Native.Child | Native.Visible | 0x2, label.Left,
                                      top + label.Top - lum.Top, label.Right - label.Left, label.Bottom - label.Top,
                                      dialog, (IntPtr)LabelId, IntPtr.Zero, IntPtr.Zero); // SS_RIGHT
            Hex = Native.CreateWindowEx(exStyle, "EDIT", "", style | Native.TabStop, hue.Left, top, width, height,
                                        dialog, (IntPtr)HexId, IntPtr.Zero, IntPtr.Zero);
            Native.SendMessage(caption, 0x30, font, IntPtr.Zero); // WM_SETFONT
            Native.SendMessage(Hex, 0x30, font, IntPtr.Zero);
            Native.SendMessage(Hex, 0xC5, (IntPtr)16, IntPtr.Zero); // EM_LIMITTEXT: room for blanks, 0x

            Save = Native.GetDlgItem(dialog, SaveId);
            Native.SetWindowText(Save, "&Save");
            int saveLeft = hue.Left + width + gap;
            Native.SetWindowPos(Save, IntPtr.Zero, saveLeft, top, blue.Right - saveLeft, height,
                                Native.NoZOrder | Native.NoActivate);
            Native.AddTooltip(dialog, Save, "Save to Custom Colors");

            // Tab order is z order: after Blue come the label, Hex, Save.
            const uint Keep = Native.NoMove | Native.NoSize | Native.NoActivate;
            Native.SetWindowPos(caption, blueBox, 0, 0, 0, 0, Keep);
            Native.SetWindowPos(Hex, caption, 0, 0, 0, 0, Keep);
            Native.SetWindowPos(Save, Hex, 0, 0, 0, 0, Keep);

            // The preview's border is 1 px; the button sits the same inset in from its bottom and right inner edges.
            Native.Rect preview = Area(dialog, Current);
            int         size    = (preview.Bottom - preview.Top) / 2;
            int         inset   = Math.Max(2, size / 7);
            DropperArea         = new Native.Rect {
                Right  = preview.Right - 1 - inset,
                Bottom = preview.Bottom - 1 - inset,
            };
            DropperArea.Left = DropperArea.Right - size - 2;
            DropperArea.Top  = DropperArea.Bottom - size;

            // Four rows of slots, down over the hidden Define Custom Colors >>, so OK and Cancel stay put (canvas
            // board CustomColours32). As wide as the basic colours, so the columns line up under theirs.
            Native.Rect basics = Area(dialog, Basics);
            Grid               = Area(dialog, GridId);
            Grid.Left          = basics.Left;
            Grid.Right         = basics.Right;
            Grid.Bottom        = Area(dialog, Mix).Bottom;
        }

        // A control's rectangle in the dialog's client coordinates.
        private static Native.Rect Area(IntPtr dialog, int id) {
            Native.Rect area;
            Native.GetWindowRect(Native.GetDlgItem(dialog, id), out area);
            Native.MapWindowPoints(IntPtr.Zero, dialog, ref area, 2);
            return area;
        }

        private static int DialogUnits(IntPtr dialog, int across) {
            var units = new Native.Rect { Right = across };
            Native.MapDialogRect(dialog, ref units);
            return units.Right;
        }
    }

    // The custom colours, in one file for all our addons: Extensions\ColourPalette.SJ.ini. Its [CustomColours] section
    // has a key per slot as the dialog lays them out, Row1Slot1 to Row4Slot8, each "#RRGGBB" or "" for an empty slot.
    // A key missing or not a colour is an empty slot (hand-edited). Other sections are kept as they are (a later
    // version's).
    // Each addon has its own copy of this code, even in one process, so the file is all they share: it's read when a
    // dialog opens and again before Save writes it. Save writes at once, whether the dialog ends in OK or Cancel:
    // saving a colour is its own act. Safe beside the extension folders: the host's scan reads only
    // extension.vsixmanifest files (ScanInstalledExtensions), and its rescan keys on extensions.configurationchanged's
    // time alone. Uninstalling every addon leaves it behind (a few hundred bytes).
    // Up to IntelliSense 0.48.2 and Localization Colouring 1.7.21 it was one line, "CustomColours=#RRGGBB,,...". It's
    // read while there's no section, and the next save replaces it.
    internal static class CustomColourStore {
        public const int     Rows    = 4;
        public const int     Columns = 8;
        public const int     Slots   = Rows * Columns;
        private const string Section = "CustomColours";
        private const string OldLine = "CustomColours=";

        private static readonly string[] Intro = {
            "; Custom colours shared by SurferJay's ModBuddy extensions: one palette for all their colour dialogs.",
            "; A colour saved in any of them shows in every one.",
            "; One key per slot, rows and slots as the dialog shows them: \"#RRGGBB\", or \"\" for an empty slot.",
        };

        private static readonly System.Text.RegularExpressions.Regex Entry = new System.Text.RegularExpressions.Regex(
            @"^Row(\d)Slot(\d)\s*=\s*""?([^""]*)""?$", System.Text.RegularExpressions.RegexOptions.IgnoreCase);

        // Beside our own folder, in Extensions.
        private static readonly string FilePath =
            System.IO.Path.Combine(System.IO.Path.GetDirectoryName(
                                       System.IO.Path.GetDirectoryName(typeof(CustomColourStore).Assembly.Location)),
                                   "ColourPalette.SJ.ini");

        private static WpfColor?[] _cells;

        public static WpfColor?[] Cells {
            get {
                if (_cells == null) Load();
                return _cells;
            }
        }

        public static int FirstEmpty {
            get { return Array.IndexOf(Cells, null); }
        }

        // The file as it is now: another addon may have saved since. Every slot is empty when it can't be read.
        public static void Load() {
            _cells         = new WpfColor?[Slots];
            string[] lines = null;
            try {
                if (System.IO.File.Exists(FilePath)) lines = System.IO.File.ReadAllLines(FilePath);
            } catch (Exception e) {
                Log.Warn("ColourPalette.SJ.ini couldn't be read, so the custom colours show empty: " + e.Message);
            }
            if (lines != null) Read(lines);
        }

        public static void Put(int slot, WpfColor colour) {
            Cells[slot] = colour;
            Write();
        }

        private static void Read(string[] lines) {
            bool isOurs     = false;
            bool hasSection = false;
            foreach (string line in lines) {
                string text = line.Trim();
                if (text.StartsWith("[")) {
                    isOurs      = text.Equals("[" + Section + "]", StringComparison.OrdinalIgnoreCase);
                    hasSection |= isOurs;
                    continue;
                }
                System.Text.RegularExpressions.Match entry = isOurs ? Entry.Match(text) : null;
                if (entry == null || !entry.Success) continue;
                int row  = int.Parse(entry.Groups[1].Value);
                int slot = int.Parse(entry.Groups[2].Value);
                if (row < 1 || row > Rows || slot < 1 || slot > Columns) continue;
                _cells[(row - 1) * Columns + slot - 1] = ColourSettings.Parse(entry.Groups[3].Value);
            }
            if (hasSection) return;
            foreach (string line in lines) {
                if (!line.StartsWith(OldLine)) continue;
                ReadList(line.Substring(OldLine.Length), (n, colour) => _cells[n] = colour);
            }
        }

        // Each colour of a "#RRGGBB,,..." list, by slot: the one-line format's.
        private static void ReadList(string list, Action<int, WpfColor> found) {
            string[] slots = list.Split(',');
            for (int i = 0; i < Math.Min(slots.Length, Slots); i++) {
                WpfColor? colour = ColourSettings.Parse(slots[i]);
                if (colour.HasValue) found(i, colour.Value);
            }
        }

        // The intro, our section, then any other section as it was. Drops the one-line format.
        private static bool Write() {
            try {
                var lines = new List<string>(Intro) { "", "[" + Section + "]" };
                for (int i = 0; i < Slots; i++) {
                    string hex = _cells[i].HasValue ? ColourSettings.Hex(_cells[i].Value) : "";
                    lines.Add("Row" + (i / Columns + 1) + "Slot" + (i % Columns + 1) + " = \"" + hex + "\"");
                }
                if (System.IO.File.Exists(FilePath)) {
                    lines.AddRange(OtherSections(System.IO.File.ReadAllLines(FilePath)));
                }
                System.IO.File.WriteAllLines(FilePath, lines.ToArray());
                return true;
            } catch (Exception e) {
                Log.Warn("ColourPalette.SJ.ini couldn't be written, so the custom colour won't last: " + e.Message);
                return false;
            }
        }

        private static List<string> OtherSections(string[] lines) {
            var  kept      = new List<string>();
            bool isKeeping = false;
            foreach (string line in lines) {
                string text = line.Trim();
                if (text.StartsWith("[")) {
                    isKeeping = !text.Equals("[" + Section + "]", StringComparison.OrdinalIgnoreCase);
                    if (isKeeping) kept.Add("");
                }
                if (isKeeping) kept.Add(line);
            }
            return kept;
        }

    }

    // The custom colours, drawn by us in place of the dialog's own (control COLOR_CUSTOM1, 721, hidden). The dialog's
    // grid frames the slot matching the current colour and marks a focus slot, and keeps its slots only per dialog;
    // ours shows plain swatches from CustomColourStore. Click a filled one to take its colour. WPF in a child window
    // over the grid's place; the dialog may paint its grid there anyway, so it's drawn again after each paint.
    // Four rows make the slots small, like the basic colours': 6 px apart across, 4 down (their margins).
    internal sealed class CustomGrid {
        private const int Repaint = 0x8005; // WM_APP + 5, to the dialog

        private readonly IntPtr _dialog;
        private readonly System.Windows.Interop.HwndSource _source;
        private readonly System.Windows.Controls.Primitives.UniformGrid _slots;
        private readonly Action<WpfColor> _pick;
        private bool                      _isRepaintPosted;

        public CustomGrid(IntPtr dialog, Native.Rect area, Action<WpfColor> pick) {
            _dialog = dialog;
            _pick   = pick;
            Native.ShowWindow(Native.GetDlgItem(dialog, 721), 0); // SW_HIDE

            var parameters = new System.Windows.Interop.HwndSourceParameters("Custom colours") {
                ParentWindow = dialog,          WindowStyle = unchecked((int)(Native.Child | Native.Visible)),
                PositionX = area.Left,          PositionY = area.Top,
                Width = area.Right - area.Left, Height = area.Bottom - area.Top,
            };
            _slots             = new System.Windows.Controls.Primitives.UniformGrid { Columns = 8 };
            _source            = new System.Windows.Interop.HwndSource(parameters);
            Matrix fromDevice  = _source.CompositionTarget.TransformFromDevice;
            _slots.Width       = parameters.Width * fromDevice.M11;
            _slots.Height      = parameters.Height * fromDevice.M22;
            _source.RootVisual = new Border { Background = SystemColors.ControlBrush, Child = _slots };
            Show();
        }

        // The store's colours, refreshed.
        public void Show() {
            _slots.Children.Clear();
            WpfColor?[] cells = CustomColourStore.Cells;
            for (int i = 0; i < cells.Length; i++) _slots.Children.Add(Slot(i, cells[i]));
        }

        // Filled slots take a click; a hover outlines them, as nothing stays selected.
        private UIElement Slot(int index, WpfColor? colour) {
            var swatch = new Border {
                Margin          = new Thickness(3, 2, 3, 2),
                Background      = colour.HasValue ? new SolidColorBrush(colour.Value) : Brushes.White,
                BorderBrush     = Brushes.Gray,
                BorderThickness = new Thickness(1),
                ToolTip =
                    "Custom " + (index + 1) + ": " + (colour.HasValue ? ColourSettings.Hex(colour.Value) : "empty"),
            };
            if (!colour.HasValue) return swatch;
            swatch.Cursor      = Cursors.Hand;
            swatch.MouseEnter += (sender, e) => swatch.BorderBrush  = SystemColors.HighlightBrush;
            swatch.MouseLeave += (sender, e) => swatch.BorderBrush  = Brushes.Gray;
            swatch.MouseLeftButtonUp += (sender, e) => _pick(colour.Value);
            return swatch;
        }

        public void Redraw() {
            if (_isRepaintPosted) return;
            _isRepaintPosted = Native.PostMessage(_dialog, Repaint, IntPtr.Zero, IntPtr.Zero);
        }

        // A message to the dialog, after its own handling.
        public void Handle(int message) {
            if (message == 0x00F) { // WM_PAINT
                Redraw();
            } else if (message == Repaint) {
                _isRepaintPosted = false;
                Native.RedrawWindow(_source.Handle, IntPtr.Zero, IntPtr.Zero, 0x101); // RDW_INVALIDATE | RDW_UPDATENOW
            } else if (message == 0x002) {                                            // WM_DESTROY
                _source.Dispose();
            }
        }
    }

    // Asks which custom slot to replace when all hold a colour (canvas board CustomColours): the slots drawn large,
    // click one. Cancel, the close box or Esc keeps them all. Owned by the colour dialog and centred on it.
    internal sealed class ReplacePrompt : Window {
        private int? _slot;

        public static int? Ask(IntPtr dialog, WpfColor colour, WpfColor?[] cells) {
            var prompt = new ReplacePrompt(dialog, colour, cells);
            prompt.ShowDialog();
            return prompt._slot;
        }

        private ReplacePrompt(IntPtr dialog, WpfColor colour, WpfColor?[] cells) {
            // A plain dialog frame, as the colour dialog's own: Windows draws the caption and its close button.
            // NoResize drops minimize and maximize; WS_EX_DLGMODALFRAME drops the icon.
            Title                                                      = "Replace a custom colour";
            WindowStyle                                                = WindowStyle.SingleBorderWindow;
            ResizeMode                                                 = ResizeMode.NoResize;
            SizeToContent                                              = SizeToContent.WidthAndHeight;
            ShowInTaskbar                                              = false;
            Background                                                 = SystemColors.ControlBrush;
            new System.Windows.Interop.WindowInteropHelper(this).Owner = dialog;
            SourceInitialized += (sender, e) => {
                IntPtr self = new System.Windows.Interop.WindowInteropHelper(this).Handle;
                Native.SetWindowLong(self, -20, Native.GetWindowLong(self, -20) | 0x1); // GWL_EXSTYLE
                const uint Reframe = 0x20; // SWP_FRAMECHANGED: the frame drops the icon now
                Native.SetWindowPos(self, IntPtr.Zero, 0, 0, 0, 0,
                                    Native.NoMove | Native.NoSize | Native.NoZOrder | Native.NoActivate | Reframe);
                Centre(dialog);
            };

            var question = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 0, 0, 10) };
            question.Children.Add(new TextBlock {
                Text              = "All " + cells.Length + " are in use. Click the one to replace with",
                VerticalAlignment = VerticalAlignment.Center,
            });
            question.Children.Add(Swatch(colour, 18, 18, new Thickness(8, 0, 6, 0)));
            question.Children.Add(new TextBlock {
                Text              = ColourSettings.Hex(colour),
                FontFamily        = new FontFamily("Consolas"),
                VerticalAlignment = VerticalAlignment.Center,
            });

            // Each slot keeps a gap to its right and below; the grid gives the last ones back, so Cancel's right edge
            // lines up with the last column's.
            var slots = new UniformGrid { Columns = 8, Margin = new Thickness(0, 0, -6, -2) };
            for (int i = 0; i < cells.Length; i++) {
                int    slot = i;
                string hex  = cells[i].HasValue ? ColourSettings.Hex(cells[i].Value) : "empty";
                var    pick = new Button {
                    Content = Swatch(cells[i] ?? Colors.White, 32, 24, new Thickness(0)),
                    Padding = new Thickness(1),
                    Margin  = new Thickness(0, 0, 6, 6),
                    ToolTip = "Replace custom " + (i + 1) + " (" + hex + ")",
                };
                ColoursView.AutomationName(pick, "Replace custom " + (i + 1) + ", " + hex);
                pick.Click += (sender, e) => {
                    _slot        = slot;
                    DialogResult = true;
                };
                slots.Children.Add(pick);
            }

            var cancel = new Button { Content = "Cancel", Width = 76, IsCancel = true };
            var hint   = new TextBlock {
                Text              = "Esc cancels.",
                Foreground        = Brushes.DimGray,
                VerticalAlignment = VerticalAlignment.Center,
            };
            DockPanel.SetDock(cancel, Dock.Right);
            var buttons = new DockPanel { Margin = new Thickness(0, 4, 0, 0) };
            buttons.Children.Add(cancel);
            buttons.Children.Add(hint);

            var page = new StackPanel { Margin = new Thickness(14, 12, 14, 14) };
            page.Children.Add(question);
            page.Children.Add(slots);
            page.Children.Add(buttons);
            Content = page;
        }

        private static Border Swatch(WpfColor colour, double width, double height, Thickness margin) {
            return new Border {
                Width           = width,
                Height          = height,
                Margin          = margin,
                Background      = new SolidColorBrush(colour),
                BorderBrush     = Brushes.Gray,
                BorderThickness = new Thickness(1),
            };
        }

        // Over the colour dialog's centre, in screen pixels.
        private void Centre(IntPtr dialog) {
            IntPtr      self = new System.Windows.Interop.WindowInteropHelper(this).Handle;
            Native.Rect under, own;
            Native.GetWindowRect(dialog, out under);
            Native.GetWindowRect(self, out own);
            int x = (under.Left + under.Right - (own.Right - own.Left)) / 2;
            int y = (under.Top + under.Bottom - (own.Bottom - own.Top)) / 2;
            Native.SetWindowPos(self, IntPtr.Zero, x, y, 0, 0, Native.NoSize | Native.NoZOrder | Native.NoActivate);
        }
    }

    // The colour dialog's eyedropper: a button on the preview's bottom-right corner (MixerRow). Click it, then any
    // pixel on screen, in any app; the pointer is the eyedropper meanwhile (PickingPointer). While picking, low-level
    // hooks see the pointer everywhere: each move previews its pixel in the dialog (and so in the page and open files),
    // the picking click and its release are swallowed so they never reach the app under them, and Esc or a right-click
    // puts back the colour from before. The hooks are in only while picking. Windows drops a hook that's slow to return
    // (LowLevelHooksTimeout), so the callbacks only post to the dialog, coalescing moves; the pixel is read there.
    internal sealed class Eyedropper {
        private const int ButtonId = 760; // not one of the dialog's (700 to 731, IDOK, IDCANCEL)

        // Posted to the dialog by the hooks.
        private const int Moved     = 0x8000; // WM_APP
        private const int Picked    = 0x8001;
        private const int Cancelled = 0x8002;
        private const int Released  = 0x8003; // the swallowed release came: the hooks can go
        private const int Repaint   = 0x8004; // the dialog has painted the preview under the button

        private readonly IntPtr _dialog;
        private readonly IntPtr _button;
        private readonly Func<WpfColor?> _read;
        private readonly Action<WpfColor> _set;
        private readonly Native.LowLevelProc _onMouse; // kept: the hooks hold only a pointer to them
        private readonly Native.LowLevelProc _onKey;
        private IntPtr                       _icon;
        private int                          _iconSize;
        private IntPtr                       _mouseHook;
        private IntPtr                       _keyHook;
        private EyedropperChip               _chip;
        private WpfColor                     _before;
        private WpfColor? _shown;
        private Native.Point _click;
        private bool         _isPicking;
        private bool         _isMovePosted;
        private bool         _isRepaintPosted;
        private int          _release; // the button-up or key to swallow after a pick or cancel

        // area: the button's place, in the dialog's client coordinates; after: the control it follows in tab order.
        public Eyedropper(IntPtr dialog, Native.Rect area, IntPtr after, Func<WpfColor?> read, Action<WpfColor> set) {
            _dialog  = dialog;
            _read    = read;
            _set     = set;
            _onMouse = OnMouse;
            _onKey   = OnKey;

            // Owner-drawn (Draw): a push button paints a square behind its rounded border.
            int width  = area.Right - area.Left;
            int height = area.Bottom - area.Top;
            _button    = Native.CreateWindowEx(
                0, "BUTTON", "Pick from screen", Native.Child | Native.Visible | Native.TabStop | Native.OwnerDrawn,
                area.Left, area.Top, width, height, dialog, (IntPtr)ButtonId, IntPtr.Zero, IntPtr.Zero);
            if (_button == IntPtr.Zero) return;
            Native.SetWindowPos(_button, after, 0, 0, 0, 0, Native.NoMove | Native.NoSize | Native.NoActivate);
            _iconSize = Math.Max(12, height - 6);
            _icon     = EyedropperGlyph.Icon(_iconSize);
            Native.AddTooltip(dialog, _button, "Pick a colour from the screen. Esc cancels.");
        }

        // WM_DRAWITEM's DRAWITEMSTRUCT: a button face inside a rounded border, and the preview's colour in the corners
        // outside it, so no square shows behind the button (canvas board CustomColours, D). Pushed while picking: a
        // highlight border, 2 px. under: the preview's colour. false if the item isn't this button.
        public bool Draw(IntPtr drawItem, WpfColor? under) {
            var item = (Native.DrawItem)Marshal.PtrToStructure(drawItem, typeof(Native.DrawItem));
            if (item.Id != ButtonId) return false;
            Native.Rect area    = item.Area;
            bool        pushed  = (item.State & 0x1) != 0; // ODS_SELECTED
            uint        corners = under.HasValue ? (uint)(under.Value.R | under.Value.G << 8 | under.Value.B << 16)
                                                 : Native.GetSysColor(15);    // COLOR_BTNFACE
            uint        line    = pushed ? Native.GetSysColor(13) : 0x8A8A8A; // COLOR_HIGHLIGHT
            IntPtr      behind  = Native.CreateSolidBrush(corners);
            IntPtr      face    = Native.CreateSolidBrush(Native.GetSysColor(5)); // COLOR_WINDOW
            IntPtr      pen     = Native.CreatePen(0, pushed ? 2 : 1, line);
            IntPtr      oldPen  = Native.SelectObject(item.Dc, pen);
            IntPtr      oldFill = Native.SelectObject(item.Dc, face);
            try {
                Native.FillRect(item.Dc, ref area, behind);
                Native.RoundRect(item.Dc, area.Left, area.Top, area.Right, area.Bottom, 6, 6);
                Native.DrawIconEx(item.Dc, (area.Left + area.Right - _iconSize) / 2,
                                  (area.Top + area.Bottom - _iconSize) / 2, _icon, _iconSize, _iconSize, 0, IntPtr.Zero,
                                  3); // DI_NORMAL
                // Only from the keyboard: ODS_NOFOCUSRECT is set while the dialog's UI state hides focus cues, as
                // after mouse use (WM_CHANGEUISTATE). 1.7.11 drew it on every focus, so a click left one behind.
                if ((item.State & 0x10) != 0 && (item.State & 0x200) == 0) { // ODS_FOCUS, not ODS_NOFOCUSRECT
                    var focus = new Native.Rect {
                        Left   = area.Left + 3,
                        Top    = area.Top + 3,
                        Right  = area.Right - 3,
                        Bottom = area.Bottom - 3,
                    };
                    Native.DrawFocusRect(item.Dc, ref focus);
                }
            } finally {
                Native.SelectObject(item.Dc, oldPen);
                Native.SelectObject(item.Dc, oldFill);
                Native.DeleteObject(pen);
                Native.DeleteObject(face);
                Native.DeleteObject(behind);
            }
            return true;
        }

        // The dialog paints the preview over the button (they overlap, and it paints the preview itself): draw the
        // button again once it has, after a colour change or a paint.
        public void Redraw() {
            if (_button == IntPtr.Zero || _isRepaintPosted) return;
            _isRepaintPosted = Native.PostMessage(_dialog, Repaint, IntPtr.Zero, IntPtr.Zero);
        }

        // A message to the dialog, after its own handling.
        public void Handle(int message, int command) {
            if (message == 0x111 && (command & 0xFFFF) == ButtonId && (command >> 16 & 0xFFFF) == 0) { // BN_CLICKED
                Start();
            } else if (message == 0x00F) { // WM_PAINT
                Redraw();
            } else if (message == Repaint) {
                _isRepaintPosted = false;
                Native.RedrawWindow(_button, IntPtr.Zero, IntPtr.Zero, 0x101); // RDW_INVALIDATE | RDW_UPDATENOW
            } else if (message == Moved) {
                _isMovePosted = false;
                if (_isPicking) Preview(null);
            } else if (message == Picked) {
                Preview(_click);
                Stop();
            } else if (message == Cancelled) {
                _set(_before);
                Stop();
            } else if (message == Released) {
                Unhook();
            } else if (message == 0x002) { // WM_DESTROY: OK by Enter while picking, say
                Unhook();
                Stop();
                if (_icon != IntPtr.Zero) Native.DestroyIcon(_icon);
                _icon = IntPtr.Zero;
            }
        }

        // == Picking ==================================================================================================

        private void Start() {
            if (_isPicking || _mouseHook != IntPtr.Zero) return;
            WpfColor? now = _read();
            if (!now.HasValue) return; // a box mid-typing: nothing to come back to
            _before  = now.Value;
            _shown   = now;
            _release = 0;

            IntPtr module = Native.GetModuleHandle(null);
            _mouseHook    = Native.SetWindowsHookEx(Native.MouseHook, _onMouse, module, 0);
            _keyHook      = Native.SetWindowsHookEx(Native.KeyboardHook, _onKey, module, 0);
            if (_mouseHook == IntPtr.Zero || _keyHook == IntPtr.Zero) {
                Log.Warn("The eyedropper couldn't watch the mouse and keyboard (error " + Marshal.GetLastWin32Error() +
                         "), so it can't pick.");
                Unhook();
                return;
            }
            _isPicking = true;
            Native.SendMessage(_button, Native.SetState, (IntPtr)1, IntPtr.Zero); // pushed while picking
            _chip = new EyedropperChip(_dialog);
            PickingPointer.Swap();
            Preview(null);
        }

        // The pixel at a point, or under the pointer, into the dialog and the chip.
        private void Preview(Native.Point? at) {
            WpfColor? colour = Pixel(at);
            if (!colour.HasValue) return;
            if (!_shown.HasValue || !ThemedColour.Same(colour.Value, _shown.Value)) {
                _shown = colour;
                _set(colour.Value);
            }
            if (_chip != null) _chip.Show(colour.Value);
        }

        private void Stop() {
            _isPicking = false;
            PickingPointer.Restore();
            if (_chip != null) _chip.Close();
            _chip = null;
            if (_button != IntPtr.Zero) Native.SendMessage(_button, Native.SetState, IntPtr.Zero, IntPtr.Zero);
        }

        private void Unhook() {
            if (_mouseHook != IntPtr.Zero) Native.UnhookWindowsHookEx(_mouseHook);
            if (_keyHook != IntPtr.Zero) Native.UnhookWindowsHookEx(_keyHook);
            _mouseHook = _keyHook = IntPtr.Zero;
        }

        // Physical pixels on every monitor: the pointer and the screen DC are read in a per-monitor-aware thread
        // context (Windows 10 1607 on). In the process's own, a monitor scaled unlike the system's gives scaled
        // coordinates. Before 1607: the process's own. at: the hook's point, already physical.
        private static WpfColor? Pixel(Native.Point? at) {
            IntPtr old = Native.PerMonitor();
            try {
                Native.Point point;
                if (at.HasValue) {
                    point = at.Value;
                } else if (!Native.GetCursorPos(out point)) {
                    return null;
                }
                IntPtr screen = Native.GetDC(IntPtr.Zero);
                try {
                    uint pixel = Native.GetPixel(screen, point.X, point.Y);
                    if (pixel == 0xFFFFFFFF) return null; // CLR_INVALID: off every screen
                    return WpfColor.FromRgb((byte)pixel, (byte)(pixel >> 8), (byte)(pixel >> 16)); // 0x00BBGGRR
                } finally {
                    Native.ReleaseDC(IntPtr.Zero, screen);
                }
            } finally {
                Native.Restore(old);
            }
        }

        // == Hooks: only post =========================================================================================

        // Nonzero swallows the input. Called by Windows with nothing around it: guarded.
        private IntPtr OnMouse(int code, IntPtr message, IntPtr data) {
            if (code >= 0 && Guard.Get("Eyedropper", () => Mouse((int)message, data), false)) return (IntPtr)1;
            return Native.CallNextHookEx(IntPtr.Zero, code, message, data);
        }

        private IntPtr OnKey(int code, IntPtr message, IntPtr data) {
            if (code >= 0 && Guard.Get("Eyedropper", () => Key((int)message, data), false)) return (IntPtr)1;
            return Native.CallNextHookEx(IntPtr.Zero, code, message, data);
        }

        // MSLLHOOKSTRUCT starts with pt, in per-monitor-aware screen coordinates.
        private bool Mouse(int message, IntPtr data) {
            if (message == _release) {
                _release = 0;
                Native.PostMessage(_dialog, Released, IntPtr.Zero, IntPtr.Zero);
                return true;
            }
            if (!_isPicking) return false;
            if (message == Native.MouseMove) {
                if (!_isMovePosted) _isMovePosted = Native.PostMessage(_dialog, Moved, IntPtr.Zero, IntPtr.Zero);
                return false; // the app under the pointer still sees it move
            }
            if (message != Native.LeftDown && message != Native.RightDown) return false;
            _isPicking = false;
            _click     = new Native.Point { X = Marshal.ReadInt32(data), Y = Marshal.ReadInt32(data, 4) };
            _release   = message == Native.LeftDown ? Native.LeftUp : Native.RightUp;
            Native.PostMessage(_dialog, message == Native.LeftDown ? Picked : Cancelled, IntPtr.Zero, IntPtr.Zero);
            return true;
        }

        // KBDLLHOOKSTRUCT starts with vkCode. Esc's repeats are swallowed too: one reaching the dialog would cancel it.
        private bool Key(int message, IntPtr data) {
            if (Marshal.ReadInt32(data) != Native.Escape) return false;
            bool isDown = message == Native.KeyDown || message == Native.SystemKeyDown;
            if (_release == Native.KeyUp) {
                if (isDown) return true;
                _release = 0;
                Native.PostMessage(_dialog, Released, IntPtr.Zero, IntPtr.Zero);
                return true;
            }
            if (!_isPicking || !isDown) return false;
            _isPicking = false;
            _release   = Native.KeyUp;
            Native.PostMessage(_dialog, Cancelled, IntPtr.Zero, IntPtr.Zero);
            return true;
        }

        // == Win32 ====================================================================================================

        internal static class Native {
            public const int              MouseHook      = 14; // WH_MOUSE_LL
            public const int              KeyboardHook   = 13; // WH_KEYBOARD_LL
            public const int              MouseMove      = 0x200;
            public const int              LeftDown       = 0x201;
            public const int              LeftUp         = 0x202;
            public const int              RightDown      = 0x204;
            public const int              RightUp        = 0x205;
            public const int              KeyDown        = 0x100;
            public const int              KeyUp          = 0x101;
            public const int              SystemKeyDown  = 0x104;
            public const int              Escape         = 0x1B;
            public const uint             Child          = 0x40000000;
            public const uint             Visible        = 0x10000000;
            public const uint             TabStop        = 0x00010000;
            public const uint             OwnerDrawn     = 0xB;  // BS_OWNERDRAW
            public const int              SetState       = 0xF3; // BM_SETSTATE
            public const uint             NoSize         = 0x1;
            public const uint             NoMove         = 0x2;
            public const uint             NoZOrder       = 0x4;
            public const uint             NoActivate     = 0x10;
            public const uint             PreviousWindow = 3; // GW_HWNDPREV
            public static readonly IntPtr Top            = IntPtr.Zero;

            public delegate IntPtr LowLevelProc(int code, IntPtr message, IntPtr data);

            [StructLayout(LayoutKind.Sequential)]
            public struct Point {
                public int X, Y;
            }

            [StructLayout(LayoutKind.Sequential)]
            public struct Rect {
                public int Left, Top, Right, Bottom;
            }

            // TTTOOLINFOW with comctl32 6's lpReserved: ColorDialog shows under visual styles, so 6 is the one loaded.
            [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
            private struct ToolInfo {
                public int    Size;
                public int    Flags;
                public IntPtr Window;
                public IntPtr Id;
                public Rect   Area;
                public IntPtr Instance;
                public string Text;
                public IntPtr Param;
                public IntPtr Reserved;
            }

            [DllImport("user32.dll", SetLastError = true)]
            public static extern IntPtr SetWindowsHookEx(int hook, LowLevelProc proc, IntPtr module, uint thread);

            [DllImport("user32.dll")]
            public static extern bool UnhookWindowsHookEx(IntPtr hook);

            [DllImport("user32.dll")]
            public static extern IntPtr CallNextHookEx(IntPtr hook, int code, IntPtr message, IntPtr data);

            [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
            public static extern IntPtr GetModuleHandle(string name);

            [DllImport("user32.dll")]
            public static extern bool PostMessage(IntPtr window, int message, IntPtr wParam, IntPtr lParam);

            [DllImport("user32.dll")]
            public static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wParam, IntPtr lParam);

            [DllImport("user32.dll", CharSet = CharSet.Unicode)]
            private static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wParam, ref ToolInfo info);

            [DllImport("user32.dll")]
            public static extern IntPtr GetDlgItem(IntPtr dialog, int id);

            [DllImport("user32.dll")]
            public static extern bool GetWindowRect(IntPtr window, out Rect area);

            [DllImport("user32.dll")]
            public static extern int MapWindowPoints(IntPtr from, IntPtr to, ref Rect area, int count);

            [DllImport("user32.dll", CharSet = CharSet.Unicode)]
            public static extern IntPtr CreateWindowEx(uint exStyle, string className, string text, uint style, int x,
                                                       int y, int width, int height, IntPtr parent, IntPtr menu,
                                                       IntPtr instance, IntPtr param);

            [DllImport("user32.dll")]
            public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height,
                                                   uint flags);

            [DllImport("user32.dll")]
            public static extern IntPtr GetWindow(IntPtr window, uint relation);

            [DllImport("user32.dll")]
            public static extern bool DestroyIcon(IntPtr icon);

            [StructLayout(LayoutKind.Sequential)]
            public struct DrawItem {
                public uint   Type;
                public uint   Id;
                public uint   Item;
                public uint   Action;
                public uint   State;
                public IntPtr Window;
                public IntPtr Dc;
                public Rect   Area;
                public IntPtr Data;
            }

            [DllImport("gdi32.dll")]
            public static extern IntPtr CreateSolidBrush(uint colour);

            [DllImport("gdi32.dll")]
            public static extern IntPtr CreatePen(int style, int width, uint colour);

            [DllImport("gdi32.dll")]
            public static extern IntPtr SelectObject(IntPtr dc, IntPtr gdiObject);

            [DllImport("gdi32.dll")]
            public static extern bool DeleteObject(IntPtr gdiObject);

            [DllImport("gdi32.dll")]
            public static extern bool RoundRect(IntPtr dc, int left, int top, int right, int bottom, int width,
                                                int height);

            [DllImport("user32.dll")]
            public static extern int FillRect(IntPtr dc, ref Rect area, IntPtr brush);

            [DllImport("user32.dll")]
            public static extern bool DrawFocusRect(IntPtr dc, ref Rect area);

            [DllImport("user32.dll")]
            public static extern bool DrawIconEx(IntPtr dc, int x, int y, IntPtr icon, int width, int height, uint step,
                                                 IntPtr flickerFree, uint flags);

            [DllImport("user32.dll")]
            public static extern bool ShowWindow(IntPtr window, int command);

            [DllImport("user32.dll")]
            public static extern bool MapDialogRect(IntPtr dialog, ref Rect area);

            [DllImport("user32.dll")]
            public static extern int GetWindowLong(IntPtr window, int index);

            [DllImport("user32.dll")]
            public static extern int SetWindowLong(IntPtr window, int index, int value);

            [DllImport("user32.dll", CharSet = CharSet.Unicode)]
            public static extern bool SetWindowText(IntPtr window, string text);

            [DllImport("user32.dll", CharSet = CharSet.Unicode)]
            private static extern int GetWindowText(IntPtr window, System.Text.StringBuilder text, int size);

            [DllImport("user32.dll")]
            public static extern IntPtr GetFocus();

            [DllImport("user32.dll")]
            public static extern bool RedrawWindow(IntPtr window, IntPtr area, IntPtr region, uint flags);

            [DllImport("user32.dll")]
            public static extern bool InvalidateRect(IntPtr window, IntPtr area, bool erase);

            [DllImport("gdi32.dll")]
            public static extern uint SetTextColor(IntPtr dc, uint colour);

            [DllImport("gdi32.dll")]
            public static extern uint SetBkColor(IntPtr dc, uint colour);

            [DllImport("user32.dll")]
            public static extern uint GetSysColor(int index);

            [DllImport("user32.dll")]
            public static extern IntPtr GetSysColorBrush(int index);

            public static string TextOf(IntPtr window) {
                var text = new System.Text.StringBuilder(64);
                GetWindowText(window, text, text.Capacity);
                return text.ToString();
            }

            [DllImport("user32.dll")]
            public static extern bool GetCursorPos(out Point point);

            [DllImport("user32.dll")]
            public static extern IntPtr GetDC(IntPtr window);

            [DllImport("user32.dll")]
            public static extern int ReleaseDC(IntPtr window, IntPtr dc);

            [DllImport("gdi32.dll")]
            public static extern uint GetPixel(IntPtr dc, int x, int y);

            [DllImport("user32.dll")]
            private static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);

            // DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE; returns the context to restore, or zero where there's none.
            public static IntPtr PerMonitor() {
                try {
                    return SetThreadDpiAwarenessContext((IntPtr)(-3));
                } catch (EntryPointNotFoundException) {
                    return IntPtr.Zero; // before Windows 10 1607
                }
            }

            public static void Restore(IntPtr old) {
                if (old != IntPtr.Zero) SetThreadDpiAwarenessContext(old);
            }

            // A tooltip owned by the dialog, so it goes with it. TTS_ALWAYSTIP | TTS_NOPREFIX; TTF_IDISHWND |
            // TTF_SUBCLASS, so it watches the button's mouse by itself.
            public static void AddTooltip(IntPtr dialog, IntPtr tool, string text) {
                const uint Popup = 0x80000000, TopMost = 0x8;
                IntPtr tip = CreateWindowEx(TopMost, "tooltips_class32", null, Popup | 0x1 | 0x2, 0, 0, 0, 0, dialog,
                                            IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
                if (tip == IntPtr.Zero) return;
                var info = new ToolInfo {
                    Size   = Marshal.SizeOf(typeof(ToolInfo)),
                    Flags  = 0x1 | 0x10,
                    Window = dialog,
                    Id     = tool,
                    Text   = text,
                };
                SendMessage(tip, 0x432, IntPtr.Zero, ref info); // TTM_ADDTOOLW
            }
        }
    }

    // The eyedropper's look (canvas board EyedropperIcons, option 6): flat colour with dark outlines, a grey bulb and
    // collar, a light glass neck and a blue tube. Drawn upright in a 24-unit box, then turned 45 degrees about its
    // centre so the tip points down-left; the tip is the pointer's hotspot.
    internal static class EyedropperGlyph {
        private static readonly Gdi.Color Outline = Gdi.Color.FromArgb(0x33, 0x33, 0x33);
        private static readonly Gdi.Color Tube    = Gdi.Color.FromArgb(0x3F, 0x7F, 0xCB);
        private static readonly Gdi.Color Neck    = Gdi.Color.FromArgb(0xC9, 0xDF, 0xF2);
        private static readonly Gdi.Color Bulb    = Gdi.Color.FromArgb(0x6E, 0x84, 0x94);
        private static readonly Gdi.Color Collar  = Gdi.Color.FromArgb(0x87, 0x98, 0xA6);

        private const float TipLength = 10.9f; // from the centre down to the tip, upright
        private const float HaloWidth = 1.15f; // the pointer's white edge, past the outline

        /// <summary>The button's icon; the caller destroys it.</summary>
        public static IntPtr Icon(int size) {
            using (Gdi.Bitmap bitmap = Draw(size, false)) return bitmap.GetHicon();
        }

        /// <summary>The picking pointer, haloed so it reads on any background; the caller destroys it.</summary>
        public static IntPtr Cursor(int size) {
            float tip = TipLength * (float)Math.Sqrt(0.5) * size / 24f;
            float mid = size / 2f;
            using (Gdi.Bitmap bitmap = Draw(size, true)) {
                IntPtr   icon = bitmap.GetHicon();
                IconInfo info;
                if (!GetIconInfo(icon, out info)) {
                    DestroyIcon(icon);
                    return IntPtr.Zero;
                }
                info.IsIcon   = false;
                info.HotspotX = (int)Math.Round(mid - tip);
                info.HotspotY = (int)Math.Round(mid + tip);
                IntPtr cursor = CreateIconIndirect(ref info);
                DeleteObject(info.Mask); // GetIconInfo's copies
                DeleteObject(info.Colour);
                DestroyIcon(icon);
                return cursor;
            }
        }

        private static Gdi.Bitmap Draw(int size, bool isHaloed) {
            var bitmap = new Gdi.Bitmap(size, size, Gdi.Imaging.PixelFormat.Format32bppArgb);
            using (Gdi.Graphics graphics = Gdi.Graphics.FromImage(bitmap))
            using (var tube = new Gdi2D.GraphicsPath())
            using (Gdi2D.GraphicsPath neck = Box(9.6f, 10.6f, 4.8f, 1.6f, 0))
            using (Gdi2D.GraphicsPath bulb = Box(8.6f, 0.8f, 6.8f, 7.4f, 3.4f))
            using (Gdi2D.GraphicsPath collar = Box(7f, 8.1f, 10f, 2.6f, 1.2f)) {
                graphics.SmoothingMode = Gdi2D.SmoothingMode.AntiAlias;
                graphics.ScaleTransform(size / 24f, size / 24f);
                graphics.TranslateTransform(12, 12);
                graphics.RotateTransform(45);
                graphics.TranslateTransform(-12, -12);

                // Its sides curve in to a short nib (the board's quadratic curves, as Beziers).
                tube.AddLine(9.6f, 12.2f, 9.6f, 18.6f);
                tube.AddBezier(9.6f, 18.6f, 9.6f, 19.267f, 9.933f, 19.933f, 10.6f, 20.6f);
                tube.AddLines(new[] {
                    new Gdi.PointF(11.1f, 21.1f), new Gdi.PointF(11.1f, 22.9f), new Gdi.PointF(12.9f, 22.9f),
                    new Gdi.PointF(12.9f, 21.1f), new Gdi.PointF(13.4f, 20.6f),
                });
                tube.AddBezier(13.4f, 20.6f, 14.067f, 19.933f, 14.4f, 19.267f, 14.4f, 18.6f);
                tube.AddLine(14.4f, 18.6f, 14.4f, 12.2f);
                tube.CloseFigure();

                var shapes = new[] { tube, neck, bulb, collar };
                var fills  = new[] { Tube, Neck, Bulb, Collar };
                if (isHaloed) {
                    using (Gdi.Pen halo = Pen(Gdi.Color.White, 1.3f + 2 * HaloWidth)) {
                        foreach (Gdi2D.GraphicsPath shape in shapes) graphics.DrawPath(halo, shape);
                    }
                }
                // Under 24 px (the button) the highlights and a full outline turn it to a dark smudge.
                bool isSmall = size < 24;
                using (Gdi.Pen outline = Pen(Outline, isSmall ? 1f : 1.3f))
                using (Gdi.Pen shine = Pen(Outline, 1.1f)) {
                    for (int i = 0; i < shapes.Length; i++) {
                        using (var fill = new Gdi.SolidBrush(fills[i])) graphics.FillPath(fill, shapes[i]);
                        graphics.DrawPath(outline, shapes[i]);
                    }
                    if (isSmall) return bitmap;
                    graphics.DrawLine(shine, 10.9f, 2.8f, 10.9f, 5.6f);
                    graphics.DrawLine(shine, 11.3f, 13.6f, 11.3f, 17.8f);
                }
            }
            return bitmap;
        }

        private static Gdi.Pen Pen(Gdi.Color colour, float width) {
            var pen      = new Gdi.Pen(colour, width);
            pen.LineJoin = Gdi2D.LineJoin.Round;
            pen.StartCap = pen.EndCap = Gdi2D.LineCap.Round;
            return pen;
        }

        // A rectangle, its corners rounded by radius.
        private static Gdi2D.GraphicsPath Box(float x, float y, float width, float height, float radius) {
            var path = new Gdi2D.GraphicsPath();
            if (radius <= 0) {
                path.AddRectangle(new Gdi.RectangleF(x, y, width, height));
                return path;
            }
            float d = radius * 2;
            path.AddArc(x, y, d, d, 180, 90);
            path.AddArc(x + width - d, y, d, d, 270, 90);
            path.AddArc(x + width - d, y + height - d, d, d, 0, 90);
            path.AddArc(x, y + height - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct IconInfo {
            public bool   IsIcon;
            public int    HotspotX;
            public int    HotspotY;
            public IntPtr Mask;
            public IntPtr Colour;
        }

        [DllImport("user32.dll")]
        private static extern bool GetIconInfo(IntPtr icon, out IconInfo info);

        [DllImport("user32.dll")]
        private static extern IntPtr CreateIconIndirect(ref IconInfo info);

        [DllImport("user32.dll")]
        private static extern bool DestroyIcon(IntPtr icon);

        [DllImport("gdi32.dll")]
        private static extern bool DeleteObject(IntPtr gdiObject);
    }

    // While picking, every standard pointer shape is the eyedropper, so it shows over any app: the pick takes the click
    // there anyway, and an app sets its pointer from these shapes. SetSystemCursor takes, and destroys, a copy per
    // shape. Putting them back reloads the user's own scheme (SPI_SETCURSORS): saved copies come back wrong at other
    // pointer sizes. Also done on ModBuddy's exit or crash; a killed ModBuddy leaves the eyedropper until sign-out,
    // or until the scheme is applied again in Mouse settings.
    internal static class PickingPointer {
        // clang-format off: a table, OCR_* in winuser.h's order.
        private static readonly uint[] Shapes = {
            32512, 32513, 32514, 32515, 32516, // NORMAL, IBEAM, WAIT, CROSS, UP
            32642, 32643, 32644, 32645, 32646, // SIZENWSE, SIZENESW, SIZEWE, SIZENS, SIZEALL
            32648, 32649, 32650, 32651,        // NO, HAND, APPSTARTING, HELP
        };
        // clang-format on

        private static bool _isSwapped;
        private static bool _isWatching;

        [DllImport("user32.dll")]
        private static extern bool SetSystemCursor(IntPtr cursor, uint shape);

        [DllImport("user32.dll")]
        private static extern IntPtr CopyIcon(IntPtr icon);

        [DllImport("user32.dll")]
        private static extern bool DestroyCursor(IntPtr cursor);

        [DllImport("user32.dll")]
        private static extern bool SystemParametersInfo(uint action, uint param, IntPtr data, uint flags);

        [DllImport("user32.dll")]
        private static extern int GetSystemMetrics(int index);

        /// <summary>The pointer's size: SM_CXCURSOR, as the system draws its own.</summary>
        public static int Size {
            get { return GetSystemMetrics(13); }
        }

        public static void Swap() {
            if (_isSwapped) return;
            IntPtr cursor = EyedropperGlyph.Cursor(Size);
            if (cursor == IntPtr.Zero) return;
            try {
                foreach (uint shape in Shapes) {
                    IntPtr copy = CopyIcon(cursor);
                    if (copy != IntPtr.Zero && SetSystemCursor(copy, shape)) _isSwapped = true;
                }
            } finally {
                DestroyCursor(cursor);
            }
            if (!_isSwapped || _isWatching) return;
            _isWatching = true;
            AppDomain.CurrentDomain.ProcessExit += (sender, e) => Restore();
            AppDomain.CurrentDomain.UnhandledException += (sender, e) => Restore();
        }

        public static void Restore() {
            if (!_isSwapped) return;
            _isSwapped = false;
            SystemParametersInfo(0x57, 0, IntPtr.Zero, 0); // SPI_SETCURSORS
        }
    }

    // The chip beside the pointer while picking: swatch and hex. Click-through, never activated, and kept off the
    // pointer so it's never what's sampled. Placed in the process's own coordinates, as GetCursorPos gives them there.
    internal sealed class EyedropperChip : Window {
        private const int Offset = 20;

        private readonly Border    _swatch = new Border { Width = 26, Height = 26, CornerRadius = new CornerRadius(3) };
        private readonly TextBlock _hex    = new TextBlock { FontFamily = new FontFamily("Consolas"), FontSize = 13 };
        private IntPtr             _window;

        [DllImport("user32.dll")]
        private static extern int GetWindowLong(IntPtr window, int index);

        [DllImport("user32.dll")]
        private static extern int SetWindowLong(IntPtr window, int index, int value);

        public EyedropperChip(IntPtr owner) {
            WindowStyle        = WindowStyle.None;
            ResizeMode         = ResizeMode.NoResize;
            AllowsTransparency = true;
            Background         = Brushes.Transparent;
            ShowInTaskbar      = false;
            ShowActivated      = false;
            Topmost            = true;
            SizeToContent      = SizeToContent.WidthAndHeight;
            new System.Windows.Interop.WindowInteropHelper(this).Owner = owner;

            _swatch.BorderBrush     = new SolidColorBrush(WpfColor.FromArgb(0x4D, 0, 0, 0));
            _swatch.BorderThickness = new Thickness(1);
            _hex.FontWeight         = FontWeights.SemiBold;
            var hint                = new TextBlock { Text = "Click to pick. Esc cancels.", FontSize = 11 };
            hint.Foreground         = Brushes.DimGray;
            var text                = new StackPanel { Margin = new Thickness(8, 0, 0, 0) };
            text.Children.Add(_hex);
            text.Children.Add(hint);
            var row = new StackPanel { Orientation = Orientation.Horizontal };
            row.Children.Add(_swatch);
            row.Children.Add(text);
            Content = new Border {
                Background      = Brushes.White,
                BorderBrush     = Brushes.Gray,
                BorderThickness = new Thickness(1),
                CornerRadius    = new CornerRadius(4),
                Padding         = new Thickness(5, 5, 10, 5),
                Child           = row,
            };

            // WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE: click-through, kept out of Alt+Tab and focus.
            SourceInitialized += (sender, e) => {
                _window = new System.Windows.Interop.WindowInteropHelper(this).Handle;
                SetWindowLong(_window, -20, GetWindowLong(_window, -20) | 0x20 | 0x80 | 0x08000000);
            };
        }

        public void Show(WpfColor colour) {
            _swatch.Background = new SolidColorBrush(colour);
            _hex.Text          = ColourSettings.Hex(colour);
            if (!IsVisible) Show();
            Place();
        }

        // Below right of the pointer, flipped at its screen's edges. The eyedropper reaches up and right from its tip,
        // so above means a whole pointer's height up.
        private void Place() {
            Native.Point pointer;
            Native.Rect  area;
            if (_window == IntPtr.Zero || !Native.GetCursorPos(out pointer)) return;
            Native.GetWindowRect(_window, out area);
            int width  = area.Right - area.Left;
            int height = area.Bottom - area.Top;
            var screen = System.Windows.Forms.Screen.FromPoint(new System.Drawing.Point(pointer.X, pointer.Y)).Bounds;
            int x      = pointer.X + Offset + width <= screen.Right ? pointer.X + Offset : pointer.X - Offset - width;
            int y      = pointer.Y + Offset + height <= screen.Bottom ? pointer.Y + Offset
                                                                      : pointer.Y - PickingPointer.Size - height;
            Native.SetWindowPos(_window, IntPtr.Zero, x, y, 0, 0,
                                           Native.NoSize | Native.NoZOrder |
                                               Native.NoActivate);
        }
    }

    // == The sample and the focus strip ===============================================================================

    // What the sample and the strip need to make editor views, from MEF.
    [Export]
    internal sealed class SampleParts {
        // clang-format off: bug, it breaks every auto-property after the first onto three lines.
        [Import]
        internal ITextBufferFactoryService Buffers { get; set; }

        [Import]
        internal IContentTypeRegistryService ContentTypes { get; set; }

        [Import]
        internal ITextEditorFactoryService Editors { get; set; }

        [Import]
        internal IEditorOptionsFactoryService Options { get; set; }
        // clang-format on
    }

    // The sample: every element at least once, each line under 60 characters so the sample never scrolls sideways.
    // Its colours are the real ones: the buffer is a config file, which our classifier colours as any other.
    internal static class SampleCode {
        public const string Text = "; Keys above the first section go nowhere.\r\n" +
                                   "Charges=3\r\n" +
                                   "[XComGame.X2Ability_Claymore]\r\n" +
                                   "+AbilityNames=\"ThrowClaymore\"   ; Reapers only\r\n" +
                                   "MaxCharges[0]=2\r\n" +
                                   "bDetonateOnDeath=True\r\n" +
                                   "-ExcludedUnits=AdvPsiWitchM3\r\n" +
                                   "!DamageTypes=ClearArray\r\n" +
                                   ".DamageTypes=Explosion\r\n" +
                                   "FlyOver=\"Say \\\"boom\\\" now\"\r\n" +
                                   "Damage=(Amount=4, Spread=0.5, Tags=(eTag_Blast), \\\\\r\n" +
                                   "\tShred=1)\r\n" +
                                   "Radius=(Inner=2, \\\\   \r\n" +
                                   "\tOuter=4)\r\n" +
                                   "; A comment's \\\\ takes the next line in: \\\\\r\n" +
                                   "; harmless while it's a comment too.\r\n" +
                                   "Label=\"Claymore Mine\" oops";

        // The line holding the most of an item, as lexed in the whole sample; dim: its other tokens, to be faded, in
        // the sample's positions.
        public static int LineOf(ColourItem item, List<Span> dim) {
            List<Token>[] tokens = Tokens();
            int           best   = 0;
            int           count  = -1;
            for (int line = 0; line < tokens.Length; line++) {
                int here = tokens[line].FindAll(token => token.Kind == item.Kind).Count;
                if (here <= count) continue;
                best  = line;
                count = here;
            }
            string[] lines = Lines();
            int      start = 0;
            for (int line = 0; line < best; line++) start += lines[line].Length + 2; // and its \r\n
            foreach (Token token in tokens[best]) {
                if (token.Kind != item.Kind) dim.Add(new Span(start + token.Start, token.Length));
            }
            return best;
        }

        // The element of the token at a column of a line; null between tokens.
        public static ColourItem ItemAt(int line, int column) {
            foreach (Token token in Tokens()[line]) {
                if (column >= token.Start && column < token.Start + token.Length) return ColourItem.Of(token.Kind);
            }
            return null;
        }

        private static string[] Lines() {
            return Text.Split(new[] { "\r\n" }, StringSplitOptions.None);
        }

        // Every line's tokens, a statement at a time, as the classifier lexes them.
        private static List<Token>[] Tokens() {
            var lines   = new TextLines(Text);
            var tokens  = new List<Token>[lines.Count];
            int section = ConfigLexer.FirstSection(lines);
            for (int line = 0; line < lines.Count;) {
                int first, last;
                ConfigLexer.LexAt(lines, line, section, out first, out last).CopyTo(tokens, first);
                line = last + 1;
            }
            return tokens;
        }
    }

    // A read-only editor view over a scratch config buffer, so it draws with the editor's "text" map and shows
    // each change as the editor will. ANALYZABLE: the editor draws markers (borders) only in views with that role,
    // INTERACTIVE or ENHANCED_SCROLLBAR_PREVIEW (TextMarkerProviderFactory). Not focusable, and the caret hidden: it's
    // for looking at.
    internal static class CodeView {
        public static IWpfTextView Make(SampleParts parts, string text) {
            ITextBuffer buffer =
                parts.Buffers.CreateTextBuffer(text, parts.ContentTypes.GetContentType(ContentTypes.Configuration));
            IEditorOptions options = parts.Options.CreateOptions();
            options.SetOptionValue(DefaultTextViewOptions.ViewProhibitUserInputId, true);
            IWpfTextView view =
                parts.Editors.CreateTextView(buffer, parts.Editors.CreateTextViewRoleSet("ANALYZABLE"), options);
            view.Caret.IsHidden      = true;
            FrameworkElement element = view.VisualElement;
            element.Cursor           = Cursors.Arrow;
            element.Focusable        = false;
            TextOptions.SetTextFormattingMode(element, TextFormattingMode.Display);
            return view;
        }
    }

    // The whole sample, with a scroll bar of its own: a bare view has none, and the editor's would scroll past the last
    // line. A click on text picks its element; the cursor is a hand over text that can be picked. Never closed: the
    // page lives for the session.
    internal sealed class ColourSample : DockPanel {
        private readonly IWpfTextView       _view;
        private readonly Action<ColourItem> _picked;
        private readonly ScrollBar          _scroll = new ScrollBar { Orientation = Orientation.Vertical };

        public ColourSample(SampleParts parts, Action<ColourItem> picked) {
            _picked = picked;
            _view   = CodeView.Make(parts, SampleCode.Text);

            FrameworkElement element = _view.VisualElement;
            // Handled: the editor's own click would select text.
            element.PreviewMouseLeftButtonDown += (sender, e) => {
                e.Handled       = true;
                ColourItem item = ItemAt(e.GetPosition(element));
                if (item != null) _picked(item);
            };
            element.PreviewMouseMove += (sender, e) => {
                element.Cursor = ItemAt(e.GetPosition(element)) != null ? Cursors.Hand : Cursors.Arrow;
            };
            element.PreviewMouseWheel += (sender, e) => {
                e.Handled = true;
                int    lines = SystemParameters.WheelScrollLines;
                double notch = lines < 0 ? _view.ViewportHeight : lines * _view.LineHeight;
                ScrollTo(Offset - e.Delta / 120.0 * notch);
            };
            _scroll.Scroll      += (sender, e) => ScrollTo(e.NewValue);
            _view.LayoutChanged += (sender, e) => Guard.Run("Colours sample", Update);

            DockPanel.SetDock(_scroll, Dock.Right);
            Children.Add(_scroll);
            Children.Add(element);
        }

        // The farthest the view scrolls: the last line's bottom at the viewport's.
        private double Range {
            get { return Math.Max(0, _view.TextSnapshot.LineCount * _view.LineHeight - _view.ViewportHeight); }
        }

        // Pixels from the first line's top to the viewport's. No hidden text here, so a line's number is its row.
        private double Offset {
            get {
                ITextViewLine top = _view.TextViewLines.FirstVisibleLine;
                return top.Start.GetContainingLine().LineNumber * _view.LineHeight + _view.ViewportTop - top.Top;
            }
        }

        private void ScrollTo(double offset) {
            double height = _view.LineHeight;
            offset        = Math.Max(0, Math.Min(Range, offset));
            int line      = Math.Min((int)(offset / height), _view.TextSnapshot.LineCount - 1);
            _view.DisplayTextLineContainingBufferPosition(_view.TextSnapshot.GetLineFromLineNumber(line).Start,
                                                          line * height - offset, ViewRelativePosition.Top);
        }

        // The thumb follows the view; collapsed when the whole sample fits.
        private void Update() {
            double range         = Range;
            _scroll.Visibility   = range > 0 ? Visibility.Visible : Visibility.Collapsed;
            _scroll.Maximum      = range;
            _scroll.ViewportSize = _view.ViewportHeight;
            _scroll.LargeChange  = _view.ViewportHeight;
            _scroll.SmallChange  = _view.LineHeight;
            _scroll.Value        = Math.Max(0, Math.Min(range, Offset));
        }

        // The element of the text under the mouse; null for anything else.
        private ColourItem ItemAt(Point at) {
            ITextViewLine line = _view.TextViewLines.GetTextViewLineContainingYCoordinate(at.Y + _view.ViewportTop);
            SnapshotPoint? point =
                line == null ? null : line.GetBufferPositionFromXCoordinate(at.X + _view.ViewportLeft);
            if (!point.HasValue) return null;
            ITextSnapshotLine whole = point.Value.GetContainingLine();
            return SampleCode.ItemAt(whole.LineNumber, point.Value.Position - whole.Start.Position);
        }
    }

    // The focus strip: the picked element's line, everything else on it faded under a veil of the editor's background,
    // so the element stands out wherever it is in the sample. The view holds the whole sample, scrolled to that line:
    // a line's colours depend on the lines around it (a section above, a continuation), so it can't stand alone.
    internal sealed class ColourStrip : Decorator {
        internal const string DimLayer = "Config Colours Dim";

#pragma warning disable 649 // MEF reads the attributes, never the value.
        [Export]
        [Name(DimLayer)]
        [Order(After = PredefinedAdornmentLayers.Text)]
        internal static AdornmentLayerDefinition DimLayerDefinition;
#pragma warning restore 649

        private readonly IEditorFormatMap _formats;
        private readonly List<Span>       _dim = new List<Span>();
        private readonly IWpfTextView     _view;
        private ColourItem                _item;
        private int                       _line;
        private bool                      _isScrollPosted;

        public ColourStrip(SampleParts parts, IEditorFormatMap formats) {
            _formats             = formats;
            _view                = CodeView.Make(parts, SampleCode.Text);
            _view.LayoutChanged += (sender, e) => Guard.Run("Colours strip", Laid);
            Height               = 20;

            FrameworkElement element            = _view.VisualElement;
            element.PreviewMouseLeftButtonDown += (sender, e) => e.Handled = true; // no selecting
            element.PreviewMouseWheel          += (sender, e) => e.Handled = true; // one line, kept
            Child                               = element;
        }

        public void Show(ColourItem item) {
            if (item == _item) return;
            _item = item;
            _dim.Clear();
            _line = SampleCode.LineOf(item, _dim);
            if (_view.TextViewLines != null && !_view.InLayout) Laid(); // else on its first layout
        }

        // The line at the top, then the veil. LayoutChanged is raised inside the layout, which can't be started again
        // from there (WpfTextView.PerformLayout: ReentrantLayout), so the scroll is posted; it lays the view out again,
        // which lands here with the line in place.
        private void Laid() {
            if (_item == null) return;
            if (_view.TextViewLines.FirstVisibleLine.Start.GetContainingLine().LineNumber == _line) {
                Dim();
                return;
            }
            if (_isScrollPosted) return;
            _isScrollPosted = true;
            Dispatcher.BeginInvoke(new Action(() => {
                _isScrollPosted        = false;
                ITextSnapshotLine line = _view.TextSnapshot.GetLineFromLineNumber(_line);
                _view.DisplayTextLineContainingBufferPosition(line.Start, 0, ViewRelativePosition.Top);
            }), DispatcherPriority.Background);
        }

        // Again on each layout: a format change (a pick, a theme) lays the view out again.
        private void Dim() {
            IAdornmentLayer layer = _view.GetAdornmentLayer(DimLayer);
            layer.RemoveAllAdornments();
            Color? background = ThemeColours.EditorBackground(_formats);
            if (!background.HasValue) return;
            var veil = new SolidColorBrush(Color.FromArgb(0xA6, background.Value.R, background.Value.G,
                                                          background.Value.B)); // 65%
            veil.Freeze();
            var cover = new SolidColorBrush(background.Value); // the lines around it, out of sight
            cover.Freeze();
            foreach (ITextViewLine shown in _view.TextViewLines) {
                if (shown.Start.GetContainingLine().LineNumber == _line) continue;
                var area =
                    new RectangleGeometry(new Rect(_view.ViewportLeft, shown.Top, _view.ViewportWidth, shown.Height));
                layer.AddAdornment(AdornmentPositioningBehavior.TextRelative, shown.Extent, null,
                                   new Path { Data = area, Fill = cover }, null);
            }
            foreach (Span span in _dim) {
                var      dim      = new SnapshotSpan(_view.TextSnapshot, span);
                Geometry geometry = _view.TextViewLines.GetMarkerGeometry(dim);
                if (geometry == null) continue;
                layer.AddAdornment(AdornmentPositioningBehavior.TextRelative, dim, null,
                                   new Path { Data = geometry, Fill = veil }, null);
            }
        }
    }
}

// == Shared: Diagnostics ==============================================================================================
// Everything goes to Log.txt beside the DLL: our own folder, so it works without "/log" and goes with the addon.
//   Log.Info    a milestone, or a fallback the user can see.
//   Log.Warn    an expected failure (unreadable file, missing setting): what broke and its effect. Silent.
//   Guard.Run   a bug: its stack is logged, and the user gets one alert per feature per session. Guard.Get returns
//               a fallback instead.
// A line that repeats is written once, then counted at 10, 100, 1000...: a button that fails 100 times logs why
// once, then "100 times".
//
// Every entry point runs under Guard, and calls Guard.Start first if it can be the addon's first: our bugs get our
// alert and Log.txt, never the host's box. That includes what the host also catches: the editor's GuardedOperations
// (tagger and classifier calls, view, caret, selection and buffer events, key and mouse processors, view and margin
// creation) would show its own once-a-session "editor extension" box and drop the whole span or view (Localization
// Colouring 1.7.0). Return a list from a tagger, not yield: an iterator runs after Guard has returned. Unguarded,
// things go worse: command filters (Exec, QueryStatus: a throw skips the next filter, so keys die), completion, Quick
// Info and signature sources (sessions call them bare), popup presenters' properties (the session stack reads them
// bare), Options page overrides (the native dialog calls them bare: a throw from OnActivate closed ModBuddy, Options
// Probe 0.3), native callbacks (a dialog's HookProc, Windows hook procedures: an exception can't cross the native
// frames that call them), tool window constructors (readonly fields set in one can't be set under Guard: make them
// plain), worker threads and tasks (a thread's exception ends the process; a task's vanishes).
// WPF handlers and dispatcher callbacks are the one exception: our own Dispatcher.UnhandledException hook (Start)
// marks ours handled and alerts. ErrorHandler is a backstop for GuardedOperations: it logs "(unguarded)", the host
// still shows its box, so such a line is a missing Guard.
namespace ConfigColouring {
    using System;
    using System.Collections.Generic;
    using System.ComponentModel.Composition;
    using System.Diagnostics;
    using System.IO;
    using System.Reflection;
    using System.Threading;
    using System.Windows;
    using System.Windows.Threading;
    using Microsoft.VisualStudio.Text;

    internal static class Log {
        private const string                            Addon    = "Config Colouring 1.0.0";
        private const long                              MaxBytes = 1 << 20; // the next session starts a new file
        private static readonly object                  Gate     = new object();
        private static readonly Dictionary<string, int> Counts   = new Dictionary<string, int>();
        private static bool                             _isStarted;

        public static readonly string FilePath =
            Path.Combine(Path.GetDirectoryName(typeof(Log).Assembly.Location), "Log.txt");

        /// <summary>A milestone, or a fallback the user can see.</summary>
        public static void Info(string text) {
            Write(text, text, null);
        }

        /// <summary>An expected failure: what broke and its effect, in one line.</summary>
        public static void Warn(string text) {
            Write(text, "Warning: " + text, null);
        }

        /// <summary>A bug, with its stack. Guard calls this and alerts too.</summary>
        public static void Error(string what, Exception e) {
            // Same feature, type and place in our code: one bug, whatever the message says.
            string key = what + "|" + e.GetType().FullName + "|" + Frames.Ours(e, false);
            Write(key, what + " failed:", e.ToString());
        }

        private static void Write(string key, string line, string detail) {
            lock (Gate) {
                int count;
                Counts.TryGetValue(key, out count);
                Counts[key] = ++count;
                if (!IsPowerOfTen(count)) return;
                if (count > 1) {
                    line   = "Again, " + count + " times this session: " + line.TrimEnd(':');
                    detail = null;
                }
                try {
                    if (!_isStarted) StartSession();
                    string text = DateTime.Now.ToString("HH:mm:ss") + "  " + line + Environment.NewLine;
                    if (detail != null) text += Indent(detail);
                    File.AppendAllText(FilePath, text);
                } catch (Exception) {
                    // Our own folder can't be written (permissions): nowhere left to say so.
                }
            }
        }

        // The header comes with the first line: a clean session leaves the file alone.
        private static void StartSession() {
            _isStarted = true;
            var file   = new FileInfo(FilePath);
            if (file.Exists && file.Length > MaxBytes) {
                string old = Path.ChangeExtension(FilePath, ".old.txt");
                File.Delete(old);
                file.MoveTo(old);
            }
            File.AppendAllText(FilePath, Environment.NewLine + "== " + DateTime.Now.ToString("yyyy-MM-dd HH:mm") +
                                             "  " + Addon + ", process " + Process.GetCurrentProcess().Id + " ==" +
                                             Environment.NewLine);
        }

        private static bool IsPowerOfTen(int n) {
            while (n % 10 == 0) n /= 10;
            return n == 1;
        }

        private static string Indent(string text) {
            const string Margin = "          ";
            return Margin + text.Replace(Environment.NewLine, Environment.NewLine + Margin) + Environment.NewLine;
        }
    }

    /// <summary>Runs an entry point; a bug in it is logged and alerted instead of reaching the host.</summary>
    internal static class Guard {
        private static readonly object          Gate    = new object();
        private static readonly HashSet<string> Alerted = new HashSet<string>();
        private static int                      _isStarted;

        /// <summary>Hooks the last-chance handlers. Call from the addon's first entry point.</summary>
        public static void Start() {
            if (Interlocked.Exchange(ref _isStarted, 1) == 1) return;
            AppDomain.CurrentDomain.UnhandledException += OnProcessCrash;
            Dispatcher ui = UiDispatcher();
            if (ui == null) return;
            if (ui.CheckAccess()) {
                ui.UnhandledException += OnUiException;
            } else {
                ui.BeginInvoke(new Action(() => ui.UnhandledException += OnUiException));
            }
        }

        /// <summary>Runs action; a bug is logged and alerted. Cancellation isn't a bug.</summary>
        public static void Run(string what, Action action) {
            try {
                action();
            } catch (OperationCanceledException) {
            } catch (Exception e) {
                Fail(what, e);
            }
        }

        /// <summary>Returns func's result, or fallback once a bug is logged and alerted.</summary>
        public static T Get<T>(string what, Func<T> func, T fallback) {
            try {
                return func();
            } catch (OperationCanceledException) {
                return fallback;
            } catch (Exception e) {
                Fail(what, e);
                return fallback;
            }
        }

        /// <summary>Logs and alerts an exception caught elsewhere, such as on a worker thread.</summary>
        public static void Fail(string what, Exception e) {
            Log.Error(what, e);
            Alert(what);
        }

        // == Last-chance handlers =====================================================================================

        // Only ours are marked handled; the host's go on as they always did.
        private static void OnUiException(object sender, DispatcherUnhandledExceptionEventArgs e) {
            string where = Frames.Ours(e.Exception, true);
            if (where == null) return;
            e.Handled = true;
            Fail(where, e.Exception);
        }

        // A worker thread's exception ends the process whatever we do; this only says why.
        private static void OnProcessCrash(object sender, UnhandledExceptionEventArgs e) {
            var    exception = e.ExceptionObject as Exception;
            string where     = exception != null ? Frames.Ours(exception, true) : null;
            if (where != null) Log.Error(where + " (ModBuddy closed)", exception);
        }

        // == Alerts ===================================================================================================

        // Once per feature per session, when ModBuddy is idle, as the editor's ExtensionErrorHandler does.
        private static void Alert(string what) {
            lock (Gate) {
                if (!Alerted.Add(what)) return;
            }
            Dispatcher ui = UiDispatcher();
            if (ui != null) ui.BeginInvoke(new Action(() => ShowAlert(what)), DispatcherPriority.ApplicationIdle);
        }

        private static void ShowAlert(string what) {
            string text = what + " failed. ModBuddy is fine, but this may not work again until it's restarted.\n\n" +
                          "Log.txt says why:\n" + Log.FilePath + "\n\nOpen it?";
            Window           owner  = Application.Current.MainWindow;
            MessageBoxResult answer = owner != null
                                          ? MessageBox.Show(owner, text, "Config Colouring", MessageBoxButton.YesNo,
                                                            MessageBoxImage.Error)
                                          : MessageBox.Show(text, "Config Colouring", MessageBoxButton.YesNo,
                                                            MessageBoxImage.Error);
            if (answer != MessageBoxResult.Yes) return;
            try {
                Process.Start(Log.FilePath);
            } catch (Exception e) {
                Log.Warn("Log.txt couldn't be opened: " + e.Message);
            }
        }

        private static Dispatcher UiDispatcher() {
            return Application.Current != null ? Application.Current.Dispatcher : null;
        }
    }

    // GuardedOperations calls every exported handler with every exception it catches, the host's included.
    [Export(typeof(IExtensionErrorHandler))]
    internal sealed class ErrorHandler : IExtensionErrorHandler {
        public void HandleError(object sender, Exception exception) {
            string where = Frames.Ours(exception, true);
            if (where != null) Log.Error(where + " (unguarded)", exception); // the host alerts on its own
        }
    }

    internal static class Frames {
        private static readonly Assembly Assembly = typeof(Frames).Assembly;

        /// <summary>"Type.Method" of our outermost frame (the entry point) or innermost (where it broke).</summary>
        /// <returns>null when no frame is ours, inner exceptions included.</returns>
        public static string Ours(Exception e, bool outermost) {
            for (; e != null; e = e.InnerException) {
                StackFrame[] frames = new StackTrace(e, false).GetFrames();
                if (frames == null) continue;
                for (int n = 0; n < frames.Length; n++) {
                    MethodBase method = frames[outermost ? frames.Length - 1 - n : n].GetMethod();
                    if (method != null && method.DeclaringType != null && method.DeclaringType.Assembly == Assembly) {
                        return Name(method);
                    }
                }
            }
            return null;
        }

        // Lambdas live in compiler-made types and methods ("<>c__DisplayClass4", "<Start>b__0"): name their owner.
        private static string Name(MethodBase method) {
            Type type = method.DeclaringType;
            while (type.Name.StartsWith("<") && type.DeclaringType != null) type = type.DeclaringType;
            string name = method.Name;
            if (name.StartsWith("<") && name.IndexOf('>') > 1) name = name.Substring(1, name.IndexOf('>') - 1);
            return type.Name + "." + name;
        }
    }
}
// == End of shared code ===============================================================================================
::FILE:: ConfigColouring.pkgdef
[$RootKey$\Packages\{d0f0baca-d079-4af4-91d8-a2ca5c113fc4}]
@="Config Colouring"
"InprocServer32"="$WinDir$\SYSTEM32\MSCOREE.DLL"
"Class"="ConfigColouring.ColoursPackage"
"CodeBase"="$PackageFolder$\ConfigColouring.dll"
[$RootKey$\ToolsOptionsPages\Config Colouring]
@="Config Colouring"
"Package"="{d0f0baca-d079-4af4-91d8-a2ca5c113fc4}"
[$RootKey$\ToolsOptionsPages\Config Colouring\Colours]
@="Colours"
"Package"="{d0f0baca-d079-4af4-91d8-a2ca5c113fc4}"
"Page"="{4e34fb28-7f69-42df-8ab2-ef437c34a47f}"
::FILE:: LICENSE.txt
Config Colouring, an extension for XCOM ModBuddy.
Copyright (C) 2026 SurferJay

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public
License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later
version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied
warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

Additional permission under GNU GPL version 3 section 7

If you modify this Program, or any covered work, by linking or combining it with XCOM ModBuddy, the Microsoft Visual
Studio 2013 Isolated Shell, the Microsoft .NET Framework, or any of their libraries (or a modified version of those),
containing parts covered by the terms of their own licenses, the licensors of this Program grant you additional
permission to convey the resulting work.

The GNU General Public License, version 3, follows.

================================================================================================================

                    GNU GENERAL PUBLIC LICENSE
                       Version 3, 29 June 2007

 Copyright (C) 2007 Free Software Foundation, Inc. <https://fsf.org/>
 Everyone is permitted to copy and distribute verbatim copies
 of this license document, but changing it is not allowed.

                            Preamble

  The GNU General Public License is a free, copyleft license for
software and other kinds of works.

  The licenses for most software and other practical works are designed
to take away your freedom to share and change the works.  By contrast,
the GNU General Public License is intended to guarantee your freedom to
share and change all versions of a program--to make sure it remains free
software for all its users.  We, the Free Software Foundation, use the
GNU General Public License for most of our software; it applies also to
any other work released this way by its authors.  You can apply it to
your programs, too.

  When we speak of free software, we are referring to freedom, not
price.  Our General Public Licenses are designed to make sure that you
have the freedom to distribute copies of free software (and charge for
them if you wish), that you receive source code or can get it if you
want it, that you can change the software or use pieces of it in new
free programs, and that you know you can do these things.

  To protect your rights, we need to prevent others from denying you
these rights or asking you to surrender the rights.  Therefore, you have
certain responsibilities if you distribute copies of the software, or if
you modify it: responsibilities to respect the freedom of others.

  For example, if you distribute copies of such a program, whether
gratis or for a fee, you must pass on to the recipients the same
freedoms that you received.  You must make sure that they, too, receive
or can get the source code.  And you must show them these terms so they
know their rights.

  Developers that use the GNU GPL protect your rights with two steps:
(1) assert copyright on the software, and (2) offer you this License
giving you legal permission to copy, distribute and/or modify it.

  For the developers' and authors' protection, the GPL clearly explains
that there is no warranty for this free software.  For both users' and
authors' sake, the GPL requires that modified versions be marked as
changed, so that their problems will not be attributed erroneously to
authors of previous versions.

  Some devices are designed to deny users access to install or run
modified versions of the software inside them, although the manufacturer
can do so.  This is fundamentally incompatible with the aim of
protecting users' freedom to change the software.  The systematic
pattern of such abuse occurs in the area of products for individuals to
use, which is precisely where it is most unacceptable.  Therefore, we
have designed this version of the GPL to prohibit the practice for those
products.  If such problems arise substantially in other domains, we
stand ready to extend this provision to those domains in future versions
of the GPL, as needed to protect the freedom of users.

  Finally, every program is threatened constantly by software patents.
States should not allow patents to restrict development and use of
software on general-purpose computers, but in those that do, we wish to
avoid the special danger that patents applied to a free program could
make it effectively proprietary.  To prevent this, the GPL assures that
patents cannot be used to render the program non-free.

  The precise terms and conditions for copying, distribution and
modification follow.

                       TERMS AND CONDITIONS

  0. Definitions.

  "This License" refers to version 3 of the GNU General Public License.

  "Copyright" also means copyright-like laws that apply to other kinds of
works, such as semiconductor masks.

  "The Program" refers to any copyrightable work licensed under this
License.  Each licensee is addressed as "you".  "Licensees" and
"recipients" may be individuals or organizations.

  To "modify" a work means to copy from or adapt all or part of the work
in a fashion requiring copyright permission, other than the making of an
exact copy.  The resulting work is called a "modified version" of the
earlier work or a work "based on" the earlier work.

  A "covered work" means either the unmodified Program or a work based
on the Program.

  To "propagate" a work means to do anything with it that, without
permission, would make you directly or secondarily liable for
infringement under applicable copyright law, except executing it on a
computer or modifying a private copy.  Propagation includes copying,
distribution (with or without modification), making available to the
public, and in some countries other activities as well.

  To "convey" a work means any kind of propagation that enables other
parties to make or receive copies.  Mere interaction with a user through
a computer network, with no transfer of a copy, is not conveying.

  An interactive user interface displays "Appropriate Legal Notices"
to the extent that it includes a convenient and prominently visible
feature that (1) displays an appropriate copyright notice, and (2)
tells the user that there is no warranty for the work (except to the
extent that warranties are provided), that licensees may convey the
work under this License, and how to view a copy of this License.  If
the interface presents a list of user commands or options, such as a
menu, a prominent item in the list meets this criterion.

  1. Source Code.

  The "source code" for a work means the preferred form of the work
for making modifications to it.  "Object code" means any non-source
form of a work.

  A "Standard Interface" means an interface that either is an official
standard defined by a recognized standards body, or, in the case of
interfaces specified for a particular programming language, one that
is widely used among developers working in that language.

  The "System Libraries" of an executable work include anything, other
than the work as a whole, that (a) is included in the normal form of
packaging a Major Component, but which is not part of that Major
Component, and (b) serves only to enable use of the work with that
Major Component, or to implement a Standard Interface for which an
implementation is available to the public in source code form.  A
"Major Component", in this context, means a major essential component
(kernel, window system, and so on) of the specific operating system
(if any) on which the executable work runs, or a compiler used to
produce the work, or an object code interpreter used to run it.

  The "Corresponding Source" for a work in object code form means all
the source code needed to generate, install, and (for an executable
work) run the object code and to modify the work, including scripts to
control those activities.  However, it does not include the work's
System Libraries, or general-purpose tools or generally available free
programs which are used unmodified in performing those activities but
which are not part of the work.  For example, Corresponding Source
includes interface definition files associated with source files for
the work, and the source code for shared libraries and dynamically
linked subprograms that the work is specifically designed to require,
such as by intimate data communication or control flow between those
subprograms and other parts of the work.

  The Corresponding Source need not include anything that users
can regenerate automatically from other parts of the Corresponding
Source.

  The Corresponding Source for a work in source code form is that
same work.

  2. Basic Permissions.

  All rights granted under this License are granted for the term of
copyright on the Program, and are irrevocable provided the stated
conditions are met.  This License explicitly affirms your unlimited
permission to run the unmodified Program.  The output from running a
covered work is covered by this License only if the output, given its
content, constitutes a covered work.  This License acknowledges your
rights of fair use or other equivalent, as provided by copyright law.

  You may make, run and propagate covered works that you do not
convey, without conditions so long as your license otherwise remains
in force.  You may convey covered works to others for the sole purpose
of having them make modifications exclusively for you, or provide you
with facilities for running those works, provided that you comply with
the terms of this License in conveying all material for which you do
not control copyright.  Those thus making or running the covered works
for you must do so exclusively on your behalf, under your direction
and control, on terms that prohibit them from making any copies of
your copyrighted material outside their relationship with you.

  Conveying under any other circumstances is permitted solely under
the conditions stated below.  Sublicensing is not allowed; section 10
makes it unnecessary.

  3. Protecting Users' Legal Rights From Anti-Circumvention Law.

  No covered work shall be deemed part of an effective technological
measure under any applicable law fulfilling obligations under article
11 of the WIPO copyright treaty adopted on 20 December 1996, or
similar laws prohibiting or restricting circumvention of such
measures.

  When you convey a covered work, you waive any legal power to forbid
circumvention of technological measures to the extent such circumvention
is effected by exercising rights under this License with respect to
the covered work, and you disclaim any intention to limit operation or
modification of the work as a means of enforcing, against the work's
users, your or third parties' legal rights to forbid circumvention of
technological measures.

  4. Conveying Verbatim Copies.

  You may convey verbatim copies of the Program's source code as you
receive it, in any medium, provided that you conspicuously and
appropriately publish on each copy an appropriate copyright notice;
keep intact all notices stating that this License and any
non-permissive terms added in accord with section 7 apply to the code;
keep intact all notices of the absence of any warranty; and give all
recipients a copy of this License along with the Program.

  You may charge any price or no price for each copy that you convey,
and you may offer support or warranty protection for a fee.

  5. Conveying Modified Source Versions.

  You may convey a work based on the Program, or the modifications to
produce it from the Program, in the form of source code under the
terms of section 4, provided that you also meet all of these conditions:

    a) The work must carry prominent notices stating that you modified
    it, and giving a relevant date.

    b) The work must carry prominent notices stating that it is
    released under this License and any conditions added under section
    7.  This requirement modifies the requirement in section 4 to
    "keep intact all notices".

    c) You must license the entire work, as a whole, under this
    License to anyone who comes into possession of a copy.  This
    License will therefore apply, along with any applicable section 7
    additional terms, to the whole of the work, and all its parts,
    regardless of how they are packaged.  This License gives no
    permission to license the work in any other way, but it does not
    invalidate such permission if you have separately received it.

    d) If the work has interactive user interfaces, each must display
    Appropriate Legal Notices; however, if the Program has interactive
    interfaces that do not display Appropriate Legal Notices, your
    work need not make them do so.

  A compilation of a covered work with other separate and independent
works, which are not by their nature extensions of the covered work,
and which are not combined with it such as to form a larger program,
in or on a volume of a storage or distribution medium, is called an
"aggregate" if the compilation and its resulting copyright are not
used to limit the access or legal rights of the compilation's users
beyond what the individual works permit.  Inclusion of a covered work
in an aggregate does not cause this License to apply to the other
parts of the aggregate.

  6. Conveying Non-Source Forms.

  You may convey a covered work in object code form under the terms
of sections 4 and 5, provided that you also convey the
machine-readable Corresponding Source under the terms of this License,
in one of these ways:

    a) Convey the object code in, or embodied in, a physical product
    (including a physical distribution medium), accompanied by the
    Corresponding Source fixed on a durable physical medium
    customarily used for software interchange.

    b) Convey the object code in, or embodied in, a physical product
    (including a physical distribution medium), accompanied by a
    written offer, valid for at least three years and valid for as
    long as you offer spare parts or customer support for that product
    model, to give anyone who possesses the object code either (1) a
    copy of the Corresponding Source for all the software in the
    product that is covered by this License, on a durable physical
    medium customarily used for software interchange, for a price no
    more than your reasonable cost of physically performing this
    conveying of source, or (2) access to copy the
    Corresponding Source from a network server at no charge.

    c) Convey individual copies of the object code with a copy of the
    written offer to provide the Corresponding Source.  This
    alternative is allowed only occasionally and noncommercially, and
    only if you received the object code with such an offer, in accord
    with subsection 6b.

    d) Convey the object code by offering access from a designated
    place (gratis or for a charge), and offer equivalent access to the
    Corresponding Source in the same way through the same place at no
    further charge.  You need not require recipients to copy the
    Corresponding Source along with the object code.  If the place to
    copy the object code is a network server, the Corresponding Source
    may be on a different server (operated by you or a third party)
    that supports equivalent copying facilities, provided you maintain
    clear directions next to the object code saying where to find the
    Corresponding Source.  Regardless of what server hosts the
    Corresponding Source, you remain obligated to ensure that it is
    available for as long as needed to satisfy these requirements.

    e) Convey the object code using peer-to-peer transmission, provided
    you inform other peers where the object code and Corresponding
    Source of the work are being offered to the general public at no
    charge under subsection 6d.

  A separable portion of the object code, whose source code is excluded
from the Corresponding Source as a System Library, need not be
included in conveying the object code work.

  A "User Product" is either (1) a "consumer product", which means any
tangible personal property which is normally used for personal, family,
or household purposes, or (2) anything designed or sold for incorporation
into a dwelling.  In determining whether a product is a consumer product,
doubtful cases shall be resolved in favor of coverage.  For a particular
product received by a particular user, "normally used" refers to a
typical or common use of that class of product, regardless of the status
of the particular user or of the way in which the particular user
actually uses, or expects or is expected to use, the product.  A product
is a consumer product regardless of whether the product has substantial
commercial, industrial or non-consumer uses, unless such uses represent
the only significant mode of use of the product.

  "Installation Information" for a User Product means any methods,
procedures, authorization keys, or other information required to install
and execute modified versions of a covered work in that User Product from
a modified version of its Corresponding Source.  The information must
suffice to ensure that the continued functioning of the modified object
code is in no case prevented or interfered with solely because
modification has been made.

  If you convey an object code work under this section in, or with, or
specifically for use in, a User Product, and the conveying occurs as
part of a transaction in which the right of possession and use of the
User Product is transferred to the recipient in perpetuity or for a
fixed term (regardless of how the transaction is characterized), the
Corresponding Source conveyed under this section must be accompanied
by the Installation Information.  But this requirement does not apply
if neither you nor any third party retains the ability to install
modified object code on the User Product (for example, the work has
been installed in ROM).

  The requirement to provide Installation Information does not include a
requirement to continue to provide support service, warranty, or updates
for a work that has been modified or installed by the recipient, or for
the User Product in which it has been modified or installed.  Access to a
network may be denied when the modification itself materially and
adversely affects the operation of the network or violates the rules and
protocols for communication across the network.

  Corresponding Source conveyed, and Installation Information provided,
in accord with this section must be in a format that is publicly
documented (and with an implementation available to the public in
source code form), and must require no special password or key for
unpacking, reading or copying.

  7. Additional Terms.

  "Additional permissions" are terms that supplement the terms of this
License by making exceptions from one or more of its conditions.
Additional permissions that are applicable to the entire Program shall
be treated as though they were included in this License, to the extent
that they are valid under applicable law.  If additional permissions
apply only to part of the Program, that part may be used separately
under those permissions, but the entire Program remains governed by
this License without regard to the additional permissions.

  When you convey a copy of a covered work, you may at your option
remove any additional permissions from that copy, or from any part of
it.  (Additional permissions may be written to require their own
removal in certain cases when you modify the work.)  You may place
additional permissions on material, added by you to a covered work,
for which you have or can give appropriate copyright permission.

  Notwithstanding any other provision of this License, for material you
add to a covered work, you may (if authorized by the copyright holders of
that material) supplement the terms of this License with terms:

    a) Disclaiming warranty or limiting liability differently from the
    terms of sections 15 and 16 of this License; or

    b) Requiring preservation of specified reasonable legal notices or
    author attributions in that material or in the Appropriate Legal
    Notices displayed by works containing it; or

    c) Prohibiting misrepresentation of the origin of that material, or
    requiring that modified versions of such material be marked in
    reasonable ways as different from the original version; or

    d) Limiting the use for publicity purposes of names of licensors or
    authors of the material; or

    e) Declining to grant rights under trademark law for use of some
    trade names, trademarks, or service marks; or

    f) Requiring indemnification of licensors and authors of that
    material by anyone who conveys the material (or modified versions of
    it) with contractual assumptions of liability to the recipient, for
    any liability that these contractual assumptions directly impose on
    those licensors and authors.

  All other non-permissive additional terms are considered "further
restrictions" within the meaning of section 10.  If the Program as you
received it, or any part of it, contains a notice stating that it is
governed by this License along with a term that is a further
restriction, you may remove that term.  If a license document contains
a further restriction but permits relicensing or conveying under this
License, you may add to a covered work material governed by the terms
of that license document, provided that the further restriction does
not survive such relicensing or conveying.

  If you add terms to a covered work in accord with this section, you
must place, in the relevant source files, a statement of the
additional terms that apply to those files, or a notice indicating
where to find the applicable terms.

  Additional terms, permissive or non-permissive, may be stated in the
form of a separately written license, or stated as exceptions;
the above requirements apply either way.

  8. Termination.

  You may not propagate or modify a covered work except as expressly
provided under this License.  Any attempt otherwise to propagate or
modify it is void, and will automatically terminate your rights under
this License (including any patent licenses granted under the third
paragraph of section 11).

  However, if you cease all violation of this License, then your
license from a particular copyright holder is reinstated (a)
provisionally, unless and until the copyright holder explicitly and
finally terminates your license, and (b) permanently, if the copyright
holder fails to notify you of the violation by some reasonable means
prior to 60 days after the cessation.

  Moreover, your license from a particular copyright holder is
reinstated permanently if the copyright holder notifies you of the
violation by some reasonable means, this is the first time you have
received notice of violation of this License (for any work) from that
copyright holder, and you cure the violation prior to 30 days after
your receipt of the notice.

  Termination of your rights under this section does not terminate the
licenses of parties who have received copies or rights from you under
this License.  If your rights have been terminated and not permanently
reinstated, you do not qualify to receive new licenses for the same
material under section 10.

  9. Acceptance Not Required for Having Copies.

  You are not required to accept this License in order to receive or
run a copy of the Program.  Ancillary propagation of a covered work
occurring solely as a consequence of using peer-to-peer transmission
to receive a copy likewise does not require acceptance.  However,
nothing other than this License grants you permission to propagate or
modify any covered work.  These actions infringe copyright if you do
not accept this License.  Therefore, by modifying or propagating a
covered work, you indicate your acceptance of this License to do so.

  10. Automatic Licensing of Downstream Recipients.

  Each time you convey a covered work, the recipient automatically
receives a license from the original licensors, to run, modify and
propagate that work, subject to this License.  You are not responsible
for enforcing compliance by third parties with this License.

  An "entity transaction" is a transaction transferring control of an
organization, or substantially all assets of one, or subdividing an
organization, or merging organizations.  If propagation of a covered
work results from an entity transaction, each party to that
transaction who receives a copy of the work also receives whatever
licenses to the work the party's predecessor in interest had or could
give under the previous paragraph, plus a right to possession of the
Corresponding Source of the work from the predecessor in interest, if
the predecessor has it or can get it with reasonable efforts.

  You may not impose any further restrictions on the exercise of the
rights granted or affirmed under this License.  For example, you may
not impose a license fee, royalty, or other charge for exercise of
rights granted under this License, and you may not initiate litigation
(including a cross-claim or counterclaim in a lawsuit) alleging that
any patent claim is infringed by making, using, selling, offering for
sale, or importing the Program or any portion of it.

  11. Patents.

  A "contributor" is a copyright holder who authorizes use under this
License of the Program or a work on which the Program is based.  The
work thus licensed is called the contributor's "contributor version".

  A contributor's "essential patent claims" are all patent claims
owned or controlled by the contributor, whether already acquired or
hereafter acquired, that would be infringed by some manner, permitted
by this License, of making, using, or selling its contributor version,
but do not include claims that would be infringed only as a
consequence of further modification of the contributor version.  For
purposes of this definition, "control" includes the right to grant
patent sublicenses in a manner consistent with the requirements of
this License.

  Each contributor grants you a non-exclusive, worldwide, royalty-free
patent license under the contributor's essential patent claims, to
make, use, sell, offer for sale, import and otherwise run, modify and
propagate the contents of its contributor version.

  In the following three paragraphs, a "patent license" is any express
agreement or commitment, however denominated, not to enforce a patent
(such as an express permission to practice a patent or covenant not to
sue for patent infringement).  To "grant" such a patent license to a
party means to make such an agreement or commitment not to enforce a
patent against the party.

  If you convey a covered work, knowingly relying on a patent license,
and the Corresponding Source of the work is not available for anyone
to copy, free of charge and under the terms of this License, through a
publicly available network server or other readily accessible means,
then you must either (1) cause the Corresponding Source to be so
available, or (2) arrange to deprive yourself of the benefit of the
patent license for this particular work, or (3) arrange, in a manner
consistent with the requirements of this License, to extend the patent
license to downstream recipients.  "Knowingly relying" means you have
actual knowledge that, but for the patent license, your conveying the
covered work in a country, or your recipient's use of the covered work
in a country, would infringe one or more identifiable patents in that
country that you have reason to believe are valid.

  If, pursuant to or in connection with a single transaction or
arrangement, you convey, or propagate by procuring conveyance of, a
covered work, and grant a patent license to some of the parties
receiving the covered work authorizing them to use, propagate, modify
or convey a specific copy of the covered work, then the patent license
you grant is automatically extended to all recipients of the covered
work and works based on it.

  A patent license is "discriminatory" if it does not include within
the scope of its coverage, prohibits the exercise of, or is
conditioned on the non-exercise of one or more of the rights that are
specifically granted under this License.  You may not convey a covered
work if you are a party to an arrangement with a third party that is
in the business of distributing software, under which you make payment
to the third party based on the extent of your activity of conveying
the work, and under which the third party grants, to any of the
parties who would receive the covered work from you, a discriminatory
patent license (a) in connection with copies of the covered work
conveyed by you (or copies made from those copies), or (b) primarily
for and in connection with specific products or compilations that
contain the covered work, unless you entered into that arrangement,
or that patent license was granted, prior to 28 March 2007.

  Nothing in this License shall be construed as excluding or limiting
any implied license or other defenses to infringement that may
otherwise be available to you under applicable patent law.

  12. No Surrender of Others' Freedom.

  If conditions are imposed on you (whether by court order, agreement or
otherwise) that contradict the conditions of this License, they do not
excuse you from the conditions of this License.  If you cannot convey a
covered work so as to satisfy simultaneously your obligations under this
License and any other pertinent obligations, then as a consequence you may
not convey it at all.  For example, if you agree to terms that obligate you
to collect a royalty for further conveying from those to whom you convey
the Program, the only way you could satisfy both those terms and this
License would be to refrain entirely from conveying the Program.

  13. Use with the GNU Affero General Public License.

  Notwithstanding any other provision of this License, you have
permission to link or combine any covered work with a work licensed
under version 3 of the GNU Affero General Public License into a single
combined work, and to convey the resulting work.  The terms of this
License will continue to apply to the part which is the covered work,
but the special requirements of the GNU Affero General Public License,
section 13, concerning interaction through a network will apply to the
combination as such.

  14. Revised Versions of this License.

  The Free Software Foundation may publish revised and/or new versions of
the GNU General Public License from time to time.  Such new versions will
be similar in spirit to the present version, but may differ in detail to
address new problems or concerns.

  Each version is given a distinguishing version number.  If the
Program specifies that a certain numbered version of the GNU General
Public License "or any later version" applies to it, you have the
option of following the terms and conditions either of that numbered
version or of any later version published by the Free Software
Foundation.  If the Program does not specify a version number of the
GNU General Public License, you may choose any version ever published
by the Free Software Foundation.

  If the Program specifies that a proxy can decide which future
versions of the GNU General Public License can be used, that proxy's
public statement of acceptance of a version permanently authorizes you
to choose that version for the Program.

  Later license versions may give you additional or different
permissions.  However, no additional obligations are imposed on any
author or copyright holder as a result of your choosing to follow a
later version.

  15. Disclaimer of Warranty.

  THERE IS NO WARRANTY FOR THE PROGRAM, TO THE EXTENT PERMITTED BY
APPLICABLE LAW.  EXCEPT WHEN OTHERWISE STATED IN WRITING THE COPYRIGHT
HOLDERS AND/OR OTHER PARTIES PROVIDE THE PROGRAM "AS IS" WITHOUT WARRANTY
OF ANY KIND, EITHER EXPRESSED OR IMPLIED, INCLUDING, BUT NOT LIMITED TO,
THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
PURPOSE.  THE ENTIRE RISK AS TO THE QUALITY AND PERFORMANCE OF THE PROGRAM
IS WITH YOU.  SHOULD THE PROGRAM PROVE DEFECTIVE, YOU ASSUME THE COST OF
ALL NECESSARY SERVICING, REPAIR OR CORRECTION.

  16. Limitation of Liability.

  IN NO EVENT UNLESS REQUIRED BY APPLICABLE LAW OR AGREED TO IN WRITING
WILL ANY COPYRIGHT HOLDER, OR ANY OTHER PARTY WHO MODIFIES AND/OR CONVEYS
THE PROGRAM AS PERMITTED ABOVE, BE LIABLE TO YOU FOR DAMAGES, INCLUDING ANY
GENERAL, SPECIAL, INCIDENTAL OR CONSEQUENTIAL DAMAGES ARISING OUT OF THE
USE OR INABILITY TO USE THE PROGRAM (INCLUDING BUT NOT LIMITED TO LOSS OF
DATA OR DATA BEING RENDERED INACCURATE OR LOSSES SUSTAINED BY YOU OR THIRD
PARTIES OR A FAILURE OF THE PROGRAM TO OPERATE WITH ANY OTHER PROGRAMS),
EVEN IF SUCH HOLDER OR OTHER PARTY HAS BEEN ADVISED OF THE POSSIBILITY OF
SUCH DAMAGES.

  17. Interpretation of Sections 15 and 16.

  If the disclaimer of warranty and limitation of liability provided
above cannot be given local legal effect according to their terms,
reviewing courts shall apply local law that most closely approximates
an absolute waiver of all civil liability in connection with the
Program, unless a warranty or assumption of liability accompanies a
copy of the Program in return for a fee.

                     END OF TERMS AND CONDITIONS

            How to Apply These Terms to Your New Programs

  If you develop a new program, and you want it to be of the greatest
possible use to the public, the best way to achieve this is to make it
free software which everyone can redistribute and change under these terms.

  To do so, attach the following notices to the program.  It is safest
to attach them to the start of each source file to most effectively
state the exclusion of warranty; and each file should have at least
the "copyright" line and a pointer to where the full notice is found.

    <one line to give the program's name and a brief idea of what it does.>
    Copyright (C) <year>  <name of author>

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.

Also add information on how to contact you by electronic and paper mail.

  If the program does terminal interaction, make it output a short
notice like this when it starts in an interactive mode:

    <program>  Copyright (C) <year>  <name of author>
    This program comes with ABSOLUTELY NO WARRANTY; for details type `show w'.
    This is free software, and you are welcome to redistribute it
    under certain conditions; type `show c' for details.

The hypothetical commands `show w' and `show c' should show the appropriate
parts of the General Public License.  Of course, your program's commands
might be different; for a GUI interface, you would use an "about box".

  You should also get your employer (if you work as a programmer) or school,
if any, to sign a "copyright disclaimer" for the program, if necessary.
For more information on this, and how to apply and follow the GNU GPL, see
<https://www.gnu.org/licenses/>.

  The GNU General Public License does not permit incorporating your program
into proprietary programs.  If your program is a subroutine library, you
may consider it more useful to permit linking proprietary applications with
the library.  If this is what you want to do, use the GNU Lesser General
Public License instead of this License.  But first, please read
<https://www.gnu.org/licenses/why-not-lgpl.html>.
