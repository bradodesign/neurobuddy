# Install Norte

Pick one. Each takes a few minutes. Your work stays on your device.

| You want | Do this |
|---|---|
| The Mac app | [Download and drag](#mac-download-and-drag). No terminal, nothing to build. |
| Chrome, on any computer | [Add the extension](#chrome) |
| Firefox, on any computer | [Add the extension](#firefox) (to try it, for now) |
| To try a change before it's released | [Test builds](#test-builds) |
| To change the code | [Build it](#mac-build-it-yourself) |

**The same steps, on one page with the video:** [uxmessy.com/norte/install](https://uxmessy.com/norte/install/).

## Mac: download and drag

You need macOS 13 or later, on Apple Silicon.

1. Open the [latest release](https://github.com/bradodesign/neurobuddy/releases/latest) and download the `.dmg` file.
2. Open it and drag **Norte** onto **Applications**.
3. Open Norte. The first time, macOS stops it, because Apple hasn't checked the app:
   - **macOS 15 or later:** press **Done**, not **Move to Trash**. Go to System Settings, **Privacy & Security**, scroll down to **Security** and press **Open Anyway**. Then confirm. Your Mac may ask for your password.
   - **macOS 13 or 14:** right-click Norte and choose **Open**.

You only do step 3 once for each version.

**[Watch it: 38 seconds, no sound](images/norte-install.mp4)**

![The four steps: drag Norte onto Applications, press Done on the message, press Open Anyway in Privacy and Security, and find the compass in the menu bar.](images/norte-install.gif)

### Why does my Mac warn me?

Apple checks apps from developers who pay 99 US dollars a year. Norte is free and hasn't paid. The warning means "Apple hasn't checked this", not "this is dangerous". You can read [all the code](https://github.com/bradodesign/neurobuddy), and see [GitHub build the app from it](https://github.com/bradodesign/neurobuddy/actions/workflows/build.yml).

Only do this for apps you trust, downloaded from the place their makers point to. Don't turn the protection off for the whole Mac. If you'd rather not, the [Chrome](#chrome) and [Firefox](#firefox) versions don't need it.

## Test builds

GitHub builds Norte for every change, so you can try it before it's released. You need a GitHub account.

1. Open the [Build Norte](https://github.com/bradodesign/neurobuddy/actions/workflows/build.yml) page and choose the run you want.
2. Scroll to **Artifacts**. Download **Norte for Mac**, **Norte for Chrome** or **Norte for Firefox** and unzip it.
3. Follow the steps for [Mac](#mac-download-and-drag), [Chrome](#chrome) or [Firefox](#firefox).

These are unfinished. Expect rough edges.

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

1. Download `norte-extension` from the [latest release](https://github.com/bradodesign/neurobuddy/releases/latest) and unzip it. 
2. Open `chrome://extensions` and turn on **Developer mode**.
3. Press **Load unpacked** and choose the folder.
4. Pin Norte: press the puzzle icon, then the pin.

The extension and the Mac app don't share data. Each has its own plan for the day.

## Firefox

You need Firefox 142 or later, on a computer. Mozilla has not signed it yet, so for now you can only try it:

1. Download `norte-firefox` from the [latest release](https://github.com/bradodesign/neurobuddy/releases/latest) and unzip it.
2. Open `about:debugging#/runtime/this-firefox`.
3. Press **Load Temporary Add-on** and choose the file `manifest.json`.

Firefox removes it when it closes. Your plan and your numbers may go with it.

It does the same as in Chrome. The first time you share a month or send a photo, Firefox asks for your permission too.

## Lilac or dark

Norte follows your computer. Light mode is lilac, dark mode is dark teal. To choose one yourself, open **Settings**, **Look**. The size is there too.

## Update

- **Mac:** download the new `.dmg`, drag Norte onto Applications and choose **Replace**. If you built it yourself, run **Install Norte.command** again. macOS may ask for Accessibility access again.
- **Chrome:** replace the folder, then press the reload arrow on Norte's card in `chrome://extensions`.

## Remove

- **Mac:** quit Norte and delete it from Applications. If you built it yourself, delete the `Documents/norte` folder too. To delete its settings too, run `defaults delete com.uxmessy.norte` in Terminal.
- **Chrome:** press **Remove** on Norte's card. Its data goes with it.

## If something goes wrong

| What you see | Try this |
|---|---|
| "Norte can't be opened" or "Not opened" | See step 3 of [download and drag](#mac-download-and-drag). |
| "The build failed" | Open `Documents/norte/mac-app/build.log` and paste the lines with `error:` in a [new issue](https://github.com/bradodesign/neurobuddy/issues/new). |
| Norte doesn't notice when you drift | System Settings, Privacy & Security, Accessibility: turn Norte off and on. |
| The extension shows the old look | Press the reload arrow on its card in `chrome://extensions`. |
