@echo off
setlocal enableextensions disabledelayedexpansion
REM ===================================================================
REM  HighlightReferences-Installer: installs Highlight References into XCOM ModBuddy.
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
set "NAME=Highlight References"
set "ADDON=HighlightReferences"
set "VERSION=1.0.0"
set "PUBLISHER=SurferJay"
REM Shown on screen and written into the manifest, so no < > & | ^ % characters.
set "SUMMARY=Highlights every use of the selected text, or of the word under the caret, in .uc, .ini and localization files."
REM Assemblies to compile against: in the shell's editor folder, in its PrivateAssemblies folder, and in .NET 4
REM (its WPF folder included).
set "EDITOR_REFS=Microsoft.VisualStudio.Text.Data.dll Microsoft.VisualStudio.Text.Logic.dll Microsoft.VisualStudio.Text.UI.dll Microsoft.VisualStudio.CoreUtility.dll"
set "PRIVATE_REFS="
set "FRAMEWORK_REFS=System.ComponentModel.Composition.dll System.Core.dll WindowsBase.dll PresentationCore.dll PresentationFramework.dll System.Xaml.dll"
REM Assemblies with no fixed folder, such as interop assemblies, as Name@Version: the first copy under the shell's
REM IDE folder, else the GAC's copy of that version.
set "FIND_REFS="
REM --- End of the addon block. ---

set "ID=%ADDON%.%PUBLISHER%"
if /i "%~1"=="/cancelpending" goto cancelpending
title Install %NAME%
call :colours

REM The layout is 100 columns: rules are 96 wide after a 2-space indent.
echo.
echo   %GREY%%DEC%%TL%%LINE:~0,94%%TR%%ASCII%%RESET%
echo   %GREY%%VB%%RESET%  %BOLD%Highlight References%RESET%                                                         %GREY%version 1.0.0%RESET%  %GREY%%VB%%RESET%
echo   %GREY%%VB%%RESET%  Highlights every use of the selected text, or of the word under the caret, in .uc, .ini     %GREY%%VB%%RESET%
echo   %GREY%%VB%%RESET%  and localization files.                                                                     %GREY%%VB%%RESET%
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

// Highlight References: a MEF editor extension for XCOM ModBuddy (VS 2013 Isolated Shell).
// Highlights every occurrence of the selected text, or of the word under the caret when nothing is selected, in
// .uc, .ini and localization files.
//
// Textual, not semantic: matched case-insensitively, since UnrealScript identifiers and ini keys are
// case-insensitive, and only where a match doesn't run into a neighbouring word. Word characters are Word Select's
// (UnicodeWordExtent.IsWordChar): letters, digits, '_' and '$'.
// The word logic is our own, not UnicodeWordExtent's: its FindCurrentWordCoords throws IndexOutOfRangeException
// with the caret at the end of the file (it reads past the last line, which has no line break), and its script and
// grapheme rules don't matter here.
// The colour is the host's own marker, "Highlighted Reference" in Fonts and Colors
// (HighlightedReferenceMarkerDefinition in Microsoft.VisualStudio.Editor.Implementation).
using System;
using System.Collections.Generic;
using System.ComponentModel.Composition;
using Microsoft.VisualStudio.Text;
using Microsoft.VisualStudio.Text.Editor;
using Microsoft.VisualStudio.Text.Tagging;
using Microsoft.VisualStudio.Utilities;

namespace HighlightReferences {
    // "Unreal Script" and "Unreal Configuration" are Firaxis's (UnrealLanguageSupport.dll). "Unreal Localization"
    // comes from our LocalizationColouring addon; without it, the name matches no buffer (TagAggregator.Match
    // compares names with IContentType.IsOfType), so it's harmless.
    // INTERACTIVE: views the user works in (documents, peek), as the host's own FindScopeHighlightTaggerProvider. Not
    // code shown for looking at, such as IntelliSense's Colours sample, whose parked caret would highlight a word.
    [Export(typeof(IViewTaggerProvider))]
    [TextViewRole(PredefinedTextViewRoles.Interactive)]
    [ContentType("Unreal Script")]
    [ContentType("Unreal Configuration")]
    [ContentType("Unreal Localization")]
    [TagType(typeof(TextMarkerTag))]
    internal sealed class HighlightReferencesTaggerProvider : IViewTaggerProvider {
        // clang-format off: bug, it pads the constraint: "where         T".
        public ITagger<T> CreateTagger<T>(ITextView textView, ITextBuffer buffer) where T : ITag {
            Guard.Start();
            return Guard.Get("Highlight References", () => Create<T>(textView, buffer), null);
        }

        // The view asks once per buffer in its graph; only the document buffer gets tags.
        private static ITagger<T> Create<T>(ITextView textView, ITextBuffer buffer) where T : ITag {
            if (textView.TextBuffer != buffer) return null;
            return textView.Properties.GetOrCreateSingletonProperty(() => new HighlightReferencesTagger(textView))
                as ITagger<T>;
        }
        // clang-format on
    }

    internal sealed class HighlightReferencesTagger : ITagger<TextMarkerTag> {
        private const string Feature = "Highlight References";

        private static readonly TextMarkerTag Highlight =
            new TextMarkerTag("MarkerFormatDefinition/HighlightedReference");
        private static readonly ITagSpan<TextMarkerTag>[] None = new ITagSpan<TextMarkerTag>[0];

        private readonly ITextView _view;
        private string             _text; // What to highlight; null for nothing.

        public HighlightReferencesTagger(ITextView view) {
            _view                             = view;
            _view.Caret.PositionChanged      += OnCaretMoved;
            _view.Selection.SelectionChanged += OnSelectionChanged;
            _view.LayoutChanged              += OnLayoutChanged;
            _view.Closed                     += OnClosed;
            Update();
        }

        public event EventHandler<SnapshotSpanEventArgs> TagsChanged;

        // A list, not yield: an iterator would run after Guard has returned.
        public IEnumerable<ITagSpan<TextMarkerTag>> GetTags(NormalizedSnapshotSpanCollection spans) {
            return Guard.Get<IEnumerable<ITagSpan<TextMarkerTag>>>(Feature, () => Find(spans), None);
        }

        // == Events ===================================================================================================

        private void OnCaretMoved(object sender, CaretPositionChangedEventArgs e) {
            Guard.Run(Feature, Update);
        }

        // Dragging or Shift+arrows grow the selection; the caret event alone can arrive before the selection has
        // its new extent.
        private void OnSelectionChanged(object sender, EventArgs e) {
            Guard.Run(Feature, Update);
        }

        // Edits can change the word under the caret without moving it (Delete, say).
        private void OnLayoutChanged(object sender, TextViewLayoutChangedEventArgs e) {
            if (e.NewSnapshot != e.OldSnapshot) Guard.Run(Feature, Update);
        }

        private void OnClosed(object sender, EventArgs e) {
            Guard.Run(Feature, () => {
                _view.Caret.PositionChanged      -= OnCaretMoved;
                _view.Selection.SelectionChanged -= OnSelectionChanged;
                _view.LayoutChanged              -= OnLayoutChanged;
                _view.Closed                     -= OnClosed;
            });
        }

        // == Search ===================================================================================================

        // Only the requested spans are searched, so the cost follows what's on screen, not the file size. A match
        // never crosses a line, since the text to highlight is from one line.
        private List<ITagSpan<TextMarkerTag>> Find(NormalizedSnapshotSpanCollection spans) {
            var    found = new List<ITagSpan<TextMarkerTag>>();
            string text  = _text;
            if (text == null || spans.Count == 0) return found;

            ITextSnapshot snapshot = spans[0].Snapshot;
            int           searched = 0; // Lines already searched end here; spans can share a line.
            foreach (SnapshotSpan span in spans) {
                int start = Math.Max(span.Start.GetContainingLine().Start.Position, searched);
                int end   = span.End.GetContainingLine().End.Position;
                if (start >= end) continue;
                searched = end;

                foreach (int at in Matches(snapshot.GetText(start, end - start), text)) {
                    var match = new SnapshotSpan(snapshot, start + at, text.Length);
                    found.Add(new TagSpan<TextMarkerTag>(match, Highlight));
                }
            }
            return found;
        }

        /// <summary>Where text occurs whole in lines, ignoring case.</summary>
        internal static List<int> Matches(string lines, string text) {
            var found = new List<int>();
            int at    = lines.IndexOf(text, StringComparison.OrdinalIgnoreCase);
            while (at >= 0) {
                int next = at + 1; // a part match can hide a whole one: "x.x" twice in "xx.x.x", the second whole
                if (IsWhole(lines, at, at + text.Length)) {
                    found.Add(at);
                    next = at + text.Length;
                }
                at = lines.IndexOf(text, next, StringComparison.OrdinalIgnoreCase);
            }
            return found;
        }

        private void Update() {
            string text = _view.Selection.IsEmpty ? WordAt(_view.Caret.Position.BufferPosition) : SelectedText();
            if (string.Equals(text, _text, StringComparison.OrdinalIgnoreCase)) return;
            _text = text;

            // Edited lines are re-tagged by the view anyway (TextMarkerVisualManager.OnLayoutChanged), so only new
            // text needs a full refresh.
            EventHandler<SnapshotSpanEventArgs> handler = TagsChanged;
            if (handler != null) {
                ITextSnapshot snapshot = _view.TextBuffer.CurrentSnapshot;
                handler(this, new SnapshotSpanEventArgs(new SnapshotSpan(snapshot, 0, snapshot.Length)));
            }
        }

        // The whole selection, so double-click then drag across "Mod Configuration Menu" highlights the phrase,
        // not just the word at the caret. Blanks at either end are dropped. A box selection or one spanning lines
        // highlights nothing: it's not something to search for.
        private string SelectedText() {
            ITextSelection selection = _view.Selection;
            if (selection.Mode != TextSelectionMode.Stream || selection.SelectedSpans.Count != 1) return null;
            SnapshotSpan span = selection.SelectedSpans[0];
            if (span.Start.GetContainingLine().LineNumber != span.End.GetContainingLine().LineNumber) return null;
            string text = span.GetText().Trim();
            return text.Length > 0 ? text : null;
        }

        private static string WordAt(SnapshotPoint caret) {
            ITextSnapshotLine line = caret.GetContainingLine();
            return WordAt(line.GetText(), caret.Position - line.Start.Position);
        }

        /// <summary>
        /// The word at column at, else the one just before it, so the caret at a word's end counts (as in
        /// FindCurrentWordCoords). Numbers are skipped: highlighting every 0 or 1 is noise. A selected number still
        /// highlights.
        /// </summary>
        internal static string WordAt(string text, int at) {
            if (at >= text.Length || !IsWordChar(text[at])) { // past the end too: a point in the line break
                if (at == 0 || at > text.Length || !IsWordChar(text[at - 1])) return null;
                at--;
            }

            int start = at;
            int end   = at + 1;
            while (start > 0 && IsWordChar(text[start - 1])) start--;
            while (end < text.Length && IsWordChar(text[end])) end++;
            return char.IsDigit(text[start]) ? null : text.Substring(start, end - start);
        }

        // A match is whole unless an end runs into a neighbouring word: a word character on both sides of it.
        // Only the ends are checked, so phrases work too: "Mod Configuration Menu" doesn't match inside
        // "XMod Configuration Menus", and "(Foo" still matches in "x(Foo".
        private static bool IsWhole(string text, int start, int end) {
            if (start > 0 && IsWordChar(text[start - 1]) && IsWordChar(text[start])) return false;
            return end == text.Length || !IsWordChar(text[end]) || !IsWordChar(text[end - 1]);
        }

        private static bool IsWordChar(char c) {
            return char.IsLetterOrDigit(c) || c == '_' || c == '$';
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
// Colouring 1.0.0). Return a list from a tagger, not yield: an iterator runs after Guard has returned. Unguarded,
// things go worse: command filters (Exec, QueryStatus: a throw skips the next filter, so keys die), completion, Quick
// Info and signature sources (sessions call them bare), popup presenters' properties (the session stack reads them
// bare), Options page overrides (the native dialog calls them bare: a throw from OnActivate closed ModBuddy, Options
// Probe 0.3), native callbacks (a dialog's HookProc, Windows hook procedures: an exception can't cross the native
// frames that call them), tool window constructors (readonly fields set in one can't be set under Guard: make them
// plain), worker threads and tasks (a thread's exception ends the process; a task's vanishes).
// WPF handlers and dispatcher callbacks are the one exception: our own Dispatcher.UnhandledException hook (Start)
// marks ours handled and alerts. ErrorHandler is a backstop for GuardedOperations: it logs "(unguarded)", the host
// still shows its box, so such a line is a missing Guard.
namespace HighlightReferences {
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
        private const string                            Addon    = "Highlight References 1.0";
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
                                          ? MessageBox.Show(owner, text, "Highlight References", MessageBoxButton.YesNo,
                                                            MessageBoxImage.Error)
                                          : MessageBox.Show(text, "Highlight References", MessageBoxButton.YesNo,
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
::FILE:: LICENSE.txt
Highlight References, an extension for XCOM ModBuddy.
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
