# Site

Static site built with [Astro](https://astro.build). Each chapter page is generated from
`phase1/notes/pmpp-ch*.md`. Edit the notes there; nothing is copied into this folder.

## Setup

The Node version is pinned in `.nvmrc`. With [nvm](https://github.com/nvm-sh/nvm), from this folder:

```sh
nvm install   # first time only: installs the pinned version
nvm use       # in every new terminal, also before running ./check.sh
npm ci
```

`nvm install` also refreshes nvm's list of LTS versions. If your default is `lts/*`, it can then point
to a version you don't have. Setting a fixed one avoids that, for example `nvm alias default 22.11.0`.

## Commands

| Command | What it does |
|---|---|
| `npm run dev` | Runs the site at `http://localhost:4321` and reloads on changes |
| `npm run build` | Builds static files into `dist/` |
| `npm run preview` | Serves the built files |
| `npm test` | Checks types and runs the tests in `tests/` |

`./check.sh` in the repo root builds and tests the site too. It runs `npm ci` itself when needed.

## Images in notes

Put the image next to the note and use `![description](file.png)`. If the file is missing, the build
still passes, prints `[missing image] <note>: <file>`, and the page shows a placeholder.

## Adding a visualization

- Component: `src/visualizations/<Name>.astro`
- Its logic: `src/visualizations/<name>.ts`, without any page code, so it can be tested
- Its tests: `tests/<name>.test.ts`

Import the component in the page that shows it, such as `src/pages/chapters/[id].astro`.
