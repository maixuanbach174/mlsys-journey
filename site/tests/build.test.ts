import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const site = fileURLToPath(new URL('../', import.meta.url));
const out = mkdtempSync(join(tmpdir(), 'site-test-'));
const page = (id: string) => readFileSync(join(out, 'chapters', id, 'index.html'), 'utf8');

function build(notes: string) {
  const args = ['node_modules/astro/bin/astro.mjs', 'build', '--force', '--outDir', out];
  const env = { ...process.env, NOTES_DIR: `./tests/fixtures/${notes}` };
  const result = spawnSync(process.execPath, args, { cwd: site, env, encoding: 'utf8' });
  return { status: result.status, log: result.stdout + result.stderr };
}

let fixture: ReturnType<typeof build>;
before(() => {
  fixture = build('notes');
  assert.equal(fixture.status, 0, fixture.log);
});
after(() => rmSync(out, { recursive: true }));

test('only chapter notes get a page', () => {
  assert.match(page('pmpp-ch01'), /<title>First chapter<\/title>/);
  assert.ok(existsSync(join(out, 'chapters/pmpp-ch10/index.html')));
  assert.ok(!existsSync(join(out, 'chapters/concepts')));
});

test('a missing image is a warning and a placeholder', () => {
  for (const name of ['missing-inline.png', 'missing-reference.png']) {
    assert.ok(fixture.log.includes(`tests/fixtures/notes/pmpp-ch01.md: ${name}`), fixture.log);
  }
  assert.match(page('pmpp-ch01'), /\[Missing image: missing-inline\.png\]/);
  assert.match(page('pmpp-ch01'), /\[Missing image: by reference\]/);
});

test('an image that exists is published without a warning', () => {
  const src = page('pmpp-ch01').match(/<img[^>]*\ssrc="([^"]+)"/)?.[1];
  assert.ok(src && existsSync(join(out, src)), `image not in the output: ${src}`);
  assert.ok(!fixture.log.includes('notes/pmpp-ch01.md: present.png'));
});

test('code is highlighted and tables have a scroll container', () => {
  assert.match(page('pmpp-ch01'), /<pre[^>]*class="astro-code[^>]*>.*<span style="color:/s);
  assert.match(page('pmpp-ch01'), /<div class="table-scroll"[^>]*>\s*<table>/);
});

test('table of contents links point to headings on the page', () => {
  const html = page('pmpp-ch01');
  const nav = html.match(/<nav aria-label="Table of contents".*?<\/nav>/s)?.[0] ?? '';
  const slugs = [...nav.matchAll(/href="#([^"]+)"/g)].map((match) => match[1]);
  assert.deepEqual(slugs, ['images', 'code', 'table']);
  for (const slug of slugs) assert.ok(html.includes(`id="${slug}"`), slug);
});

test('previous and next links follow the chapter order', () => {
  const links = (id: string) =>
    ['prev', 'next'].map((rel) => page(id).match(new RegExp(`rel="${rel}" href="([^"]+)"`))?.[1]);
  assert.deepEqual(links('pmpp-ch01'), [undefined, '/chapters/pmpp-ch02/']);
  assert.deepEqual(links('pmpp-ch02'), ['/chapters/pmpp-ch01/', '/chapters/pmpp-ch10/']);
  assert.deepEqual(links('pmpp-ch10'), ['/chapters/pmpp-ch02/', undefined]);
});

test('the build fails when there are no chapter notes', () => {
  const { status, log } = build('does-not-exist');
  assert.notEqual(status, 0);
  assert.match(log, /No chapter notes found/);
});
