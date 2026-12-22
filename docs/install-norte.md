# Install Norte

Pick one. Each takes a few minutes. Everything stays on your device.

| You want | Do this |
|---|---|
| The Mac app, the easy way | [Download it](#mac-download-the-app) |
| The Mac app with the newest look | [Build it](#mac-build-it-yourself) |
| Chrome, on any computer | [Add the extension](#chrome) |

> The new lilac look is in this repository. It is **not** in the 0.6.0 download yet.

## Mac: download the app

You need macOS 13 or later, on Apple Silicon.

1. Open the [latest release](https://github.com/bradodesign/neurobuddy/releases/latest) and download the `.dmg` file.
2. Open it and drag Norte to Applications.
3. The first time, right-click Norte and choose **Open**. The app isn't signed yet, so a double-click won't work.

## Mac: build it yourself

1. On the GitHub page, press **Code**, then **Download ZIP**, and unzip it.
   To try a branch before it's merged, choose it in the branch menu first.
2. Open the `norte` folder and double-click **Install Norte.command**.
   If macOS blocks it, right-click and choose **Open**.
3. Answer the two questions: Chrome extension, and open when the Mac starts. **Enter** means no.

The installer puts the code in `Documents/norte` and the app in `Applications`, inside your home folder. A previous copy of the code is kept next to it.

If Apple's command line tools are missing, a window opens to install them. It's free and takes about 10 minutes. Then run step 2 again.

## The first time you open it

- Norte shows a symbol in the menu bar and a small window in the corner.
- It asks for **Accessibility** access, to read the title of the front window. You can say no. Norte then only sees app names.
- **⌥⌘N** shows or hides Norte.

## Chrome

1. Download `norte-extension` from the [latest release](https://github.com/bradodesign/neurobuddy/releases/latest) and unzip it. For the newest look, use the `norte/extension` folder of this repository.
2. Open `chrome://extensions` and turn on **Developer mode**.
3. Press **Load unpacked** and choose the folder.
4. Pin Norte: press the puzzle icon, then the pin.

The extension and the Mac app don't share data. Each has its own plan for the day.

## Lilac or dark

Norte follows your computer. Light mode is lilac, dark mode is dark teal. To change it, change the mode of your computer.

## Update

- **Mac:** run **Install Norte.command** again from the new folder. macOS may ask for Accessibility access again.
- **Chrome:** replace the folder, then press the reload arrow on Norte's card in `chrome://extensions`.

## Remove

- **Mac:** quit Norte, then delete `Norte.app` and the `Documents/norte` folder. To delete its settings too, run `defaults delete com.uxmessy.norte` in Terminal.
- **Chrome:** press **Remove** on Norte's card. Its data goes with it.

## If something goes wrong

| What you see | Try this |
|---|---|
| "Norte can't be opened" | Right-click the app and choose **Open**. |
| "The build failed" | Open `Documents/norte/mac-app/build.log` and paste the lines with `error:` in a [new issue](https://github.com/bradodesign/neurobuddy/issues/new). |
| Norte doesn't notice when you drift | System Settings, Privacy & Security, Accessibility: turn Norte off and on. |
| The extension shows the old look | Press the reload arrow on its card in `chrome://extensions`. |
