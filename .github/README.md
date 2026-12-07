# ModBuddy Extentions by SurferJay
A collection of Visual Studio Extensions for the XCOM 2's ModBuddy.

<img src="Infographic-UnrealScriptIntelliSense.png" alt="IntelliSense Preview" width="30%"> <img src="Infographic-MiscExtensions.png" alt="Misc Preview" width="30%"> <img src="Graphic-ModBuddyActual.png" alt="Actual Preview" width="30%">


## Download
**[Download Extensions](https://github.com/SurferJay/ModBuddyExtensions/releases/latest/download/ModBuddyExtensionsSJ.zip)**

## Install
1. Extract the zip to any location.
2. Run the `<Extension>.bat` for each desired extension(s).
 - Compiles the DLL and initializes the `extensions.configurationchanged`.
 
 Requires Windows and the War of the Chosen SDK. Nothing in the SDK is altered.
 
 Note: Uninstall the [stock IntelliSense extension](https://www.reddit.com/r/xcom2mods/wiki/wotc_modding/guides/intellisense/) when using my UnrealScript IntelliSense.
 
## Extensions

- **UnrealScript IntelliSense**: Semantic colouring, completion, peek chaining, references, an event map, brace matching, macro resolution, override stubs, and a cached index.
- **Config Colouring**: Colours XCOM 2 config (.ini) files and marks lines the game would skip or misread.
- **Localization Colouring**: Colours XCOM 2 localization files and marks text that would break them.
- **Highlight References**: Highlights every use of the selected text, or of the word under the caret.
- **Word Select**: Double-click and Ctrl+Left/Right select words, not whole lines.

## Why Batch Files?

I prefer third party content to be open-source; a pre-compiled DLL is a potential virus. I instead ship my source code in the plain-text `.bat` installers, which self-compile into my DLLs when ran. This way, the shipped code is transparent, with the added benefit of the installers making the process hassle-free. This is my preferred middle-ground.

 ## License
 
 The extensions are free software: anyone may use, change and reshare them, as long as what they share stays open too. The
full terms are the GPL v3 or later, in [LICENSE](https://github.com/SurferJay/ModBuddyExtensions/blob/main/.github/LICENSE).