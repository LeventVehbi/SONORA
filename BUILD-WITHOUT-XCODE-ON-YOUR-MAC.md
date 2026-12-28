# Build SONORA without installing Xcode on your Mac

This uses GitHub's hosted macOS build machine. You do not need to install Xcode or use Terminal on your own Mac.

## What you need
- A free GitHub account.
- A web browser.

## Steps
1. Sign in to GitHub and create a **new repository**. Give it a name such as `SONORA`.
2. Choose **Public** or **Private**, then create the repository.
3. On the empty repository page, choose **Add file → Upload files**.
4. Open the unzipped SONORA folder on your computer. Upload the *contents* of that folder, including the hidden `.github` folder. The `.github/workflows/build-macos.yml` file is essential.
   - If your browser's file picker hides `.github`, enable showing hidden files, or use GitHub's web editor to create `.github/workflows/build-macos.yml` and paste the workflow from this project.
5. Commit the uploaded files to the `main` branch.
6. Open the repository's **Actions** tab. Select **Build SONORA for macOS** and click **Run workflow** if it has not started automatically.
7. Wait for the run to finish successfully. Open the completed run and download the **SONORA-macOS-app** artifact.
8. Unzip `SONORA-macOS.zip`, then move `SONORA.app` to Applications.

## First launch
This build is unsigned. macOS may block it on first launch. If so, Control-click `SONORA.app`, choose **Open**, then confirm **Open**. Only do this for a build from your own repository.

## Important limitations
- This workflow compiles the existing source; it does not prove the app works correctly with every audio device. The project has not yet been compiled or hardware-tested by the authoring environment.
- SONORA processes audio played inside its own audio engine (for example, imported files and supported live input). It does not provide system-wide EQ for Spotify, Safari, Apple Music, or other unrelated apps.
- GitHub's workflow uses a hosted macOS runner with Xcode; you do not need Xcode installed locally.
