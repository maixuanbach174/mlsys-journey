export interface Heading {
  depth: number;
  slug: string;
  text: string;
}

const chapterNumber = (id: string) => Number(id.match(/\d+/)?.[0] ?? Infinity);

/** Order chapters by number, so that chapter 10 comes after chapter 9. */
export function sortChapters<T extends { id: string }>(chapters: readonly T[]): T[] {
  return chapters.toSorted(
    (a, b) => chapterNumber(a.id) - chapterNumber(b.id) || a.id.localeCompare(b.id),
  );
}

/** A note's title is its first heading. */
export function chapterTitle(id: string, headings: readonly Heading[]): string {
  return headings[0]?.text.replace(/[\s:]+$/, '') || id;
}

/** Everything after the title, down to level 3, with indentation starting at 0. */
export function tableOfContents(headings: readonly Heading[]): (Heading & { indent: number })[] {
  const entries = headings.slice(1).filter((heading) => heading.depth <= 3);
  const top = Math.min(...entries.map((heading) => heading.depth));
  return entries.map((heading) => ({ ...heading, indent: heading.depth - top }));
}
