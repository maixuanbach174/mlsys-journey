import { defineCollection } from 'astro:content';
import { glob } from 'astro/loaders';

// NOTES_DIR lets the tests build the site from fixture notes.
const base = process.env.NOTES_DIR ?? '../phase1/notes';

export const collections = {
  chapters: defineCollection({ loader: glob({ base, pattern: 'pmpp-ch*.md' }) }),
};
