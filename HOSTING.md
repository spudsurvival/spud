# Putting SPUD online (for the maintainer)

Everything here is free. Do it once; after that, a new version is two minutes.

## Once

1. **Make a GitHub account** at github.com (free). Pick a short name: it ends up in the web address.
2. **Put your name in the site:** in a terminal, in this folder:  `sh set-github-name.sh yourname`
3. **Make the repository:** on GitHub, the **+** at the top right > **New repository**. Name it **spud**, Public,
   tick nothing else, **Create**.
4. **Upload the files:** on the new repository's page, **uploading an existing file**. Drag in everything in this
   folder (the `docs` folder too), then **Commit changes**.
5. **Turn the website on:** repository **Settings > Pages**. Under "Branch" pick **main** and the **/docs** folder,
   **Save**. In a minute or two the site is live at `https://yourname.github.io/spud/`.
6. **Make the first release:** repository page > **Releases** (right side) > **Create a new release**. Tag: `v201`
   (the build number). Drag in **SPUD-public-v201.zip**. **Publish release**. The installer always takes the newest
   release.

## Each new version

1. Upload the changed files to the repository (same as step 4: it replaces them).
2. Make a new release with the new build number and its SPUD-public zip.

## Good to know

- The big things (Wikipedia, maps, books, AI models) are never on GitHub: SPUD downloads them from their own free
  sources. The whole repository is a few MB.
- GitHub shows the installer's code to anyone who looks, which is what makes "paste this line" trustworthy.
- Never upload anything personal: the public package was swept for that. Keep it that way.
