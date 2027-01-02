import { getCollection, render } from 'astro:content';
import { chapterTitle, sortChapters } from './chapters.ts';

/** Every chapter in reading order, rendered from its note. */
export async function loadChapters() {
  const entries = sortChapters(await getCollection('chapters'));
  // Without this, a wrong notes path would build and publish an empty site.
  if (entries.length === 0) throw new Error('No chapter notes found');

  return Promise.all(
    entries.map(async (entry) => {
      const { Content, headings } = await render(entry);
      const title = chapterTitle(entry.id, headings);
      return { id: entry.id, href: `/chapters/${entry.id}/`, title, headings, Content };
    }),
  );
}
