# Online to MP4

**A small Mac app that saves online videos as MP4 or MP3. Paste a link, press Download.**

[yt-dlp](https://github.com/yt-dlp/yt-dlp) is a great tool for saving videos, but you have to use it from the command line and set up several other tools alongside it. Online to MP4 is a simple interface (GUI) for it that also does the setup for you. It's a personal tool I use for video editing.

![The app window with one finished download, one in progress and one waiting](docs/window.png)

## What it can do

- Saves video at the best quality available, 1080p, 720p or 480p, or just the sound as an MP3
- Takes links you paste, or drag onto the window
- Lines up several downloads and runs them one at a time, with progress, speed and time left
- Uses your browser's sign-in, if you turn that on, for videos that need an account (Chrome, Safari, Firefox or Edge)
- Explains what went wrong in plain words, with the full log there if you want it
- Cleans up partial files when you cancel, and lets you retry when a download fails
- Sends a notification when a video is ready

## How it works

On first launch, the app downloads the tools it needs (under 300 MB) into its own folder. You don't need Homebrew, and nothing is installed system-wide.

For each link, the app looks up the title, runs yt-dlp, and turns its output into a progress bar. Video and sound often arrive as two files, which ffmpeg joins into one.

## Tech stack

| Part | Built with |
| --- | --- |
| App | Swift 6 and SwiftUI |
| Running the tools | Foundation's `Process`, read line by line as an async stream |
| Checking downloads | SHA-256 with CryptoKit |
| Downloading videos | [yt-dlp](https://github.com/yt-dlp/yt-dlp), with [deno](https://github.com/denoland/deno) for YouTube |
| Joining files and making MP3s | [ffmpeg](https://github.com/eugeneware/ffmpeg-static) |

It uses no outside Swift packages.

## Install it

There is no ready-made download yet, because sharing a Mac app without security warnings needs a paid Apple Developer account. You can build it yourself for free in a few minutes. You need a Mac with macOS 14 or later, and Xcode 16 or later from the App Store.

1. On this page, click **Code > Download ZIP** and unzip it, or clone the repo.
2. Open `OnlineToMP4.xcodeproj` in Xcode.
3. Press the Run button (Command-R). The app opens and downloads its tools.
4. To keep the app, choose **Product > Show Build Folder in Finder**, open `Products/Debug`, and drag `OnlineToMP4.app` into your Applications folder.

## Use it

1. Copy the link of a video page and click **Paste**.
2. Pick a **Quality**. Choose "Audio only (MP3)" for just the sound.
3. Videos go to your Downloads folder. Click **Change…** to save them somewhere else.
4. Click **Download**. You can add more links while it works.
5. When it says Done, click **Show in Finder**.

You can also drag a link onto the window. It starts right away with the quality and folder already chosen.

If a video is private or age-restricted, sign in to the site in your browser, turn on **Use browser cookies**, pick that browser, and click **Retry**.

If something fails, the reason appears under the video. Open **Log** at the bottom for the details.

## Safety and permissions

**The tools are checked before they are installed.** Each one has to match a SHA-256 checksum, a fingerprint of the file. The one for ffmpeg is built into the app. The ones for yt-dlp and deno come from the same GitHub release as the file, so they catch damaged downloads but not a compromised release.

**The App Sandbox is off.** A sandboxed app can't run downloaded programs or read browser cookies, so this app can't go on the Mac App Store.

macOS may ask for permission to use:

- **Downloads folder:** to save videos
- **Notifications:** to tell you when a download finishes
- **Keychain:** only for cookies from Chrome or Edge
- **Full Disk Access:** only for cookies from Safari. Turn it on in System Settings > Privacy & Security

## Good to know

- Only download videos you have the right to save. The app can't download DRM-protected videos.
- If a site stops working, choose **OnlineToMP4 > Update yt-dlp** in the menu bar.
- "Best" picks the highest resolution. Above 1080p, sites often only offer formats that QuickTime can't play. Use [VLC](https://www.videolan.org) for those, or choose 1080p.
- A link to a whole playlist downloads every video in it as one item.
- To reset the tools, delete `~/Library/Application Support/OnlineToMP4/bin` and reopen the app.

## How the code is organized

| Folder | What's in it |
| --- | --- |
| `OnlineToMP4/App` | Starting and quitting the app, and the menu command |
| `OnlineToMP4/Models` | A download and its options |
| `OnlineToMP4/Services` | Running yt-dlp, reading its output, installing the tools |
| `OnlineToMP4/ViewModels` | The download queue, tool setup and the log |
| `OnlineToMP4/Views` | Everything you see |
