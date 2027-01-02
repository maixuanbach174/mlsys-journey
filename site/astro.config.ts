import { satteri } from '@astrojs/markdown-satteri';
import { defineConfig } from 'astro/config';
import { missingImages, scrollableTables } from './src/lib/markdown.ts';

export default defineConfig({
  markdown: {
    processor: satteri({
      mdastPlugins: [missingImages],
      hastPlugins: [scrollableTables],
    }),
  },
  // The notes, and the images next to them, live outside site/.
  vite: { server: { fs: { allow: ['.', '../phase1/notes'] } } },
});
