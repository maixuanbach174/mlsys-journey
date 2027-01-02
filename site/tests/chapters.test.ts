import assert from 'node:assert/strict';
import { test } from 'node:test';
import { chapterTitle, sortChapters, tableOfContents } from '../src/lib/chapters.ts';

const heading = (depth: number, text: string) => ({ depth, text, slug: text.toLowerCase() });

test('chapters are ordered by number, not by text', () => {
  const ids = ['pmpp-ch10', 'pmpp-ch9', 'pmpp-ch01'].map((id) => ({ id }));
  assert.deepEqual(sortChapters(ids).map(({ id }) => id), ['pmpp-ch01', 'pmpp-ch9', 'pmpp-ch10']);
});

test('the title is the first heading without a trailing colon', () => {
  assert.equal(chapterTitle('pmpp-ch01', [heading(1, 'Ch. 1:'), heading(2, 'Intro')]), 'Ch. 1');
  assert.equal(chapterTitle('pmpp-ch01', []), 'pmpp-ch01');
});

test('the table of contents skips the title and deep headings', () => {
  const toc = tableOfContents([heading(1, 'Title'), heading(2, 'A'), heading(3, 'B'), heading(4, 'C')]);
  assert.deepEqual(toc.map(({ text, indent }) => [text, indent]), [['A', 0], ['B', 1]]);
  assert.deepEqual(tableOfContents([heading(1, 'Title')]), []);
});
