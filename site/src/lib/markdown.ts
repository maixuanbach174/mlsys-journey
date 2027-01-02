import { statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineHastPlugin, type MdastNode, type MdastPluginDefinition } from 'satteri';

const repoRoot = fileURLToPath(new URL('../../../', import.meta.url));

const publicDir = fileURLToPath(new URL('../../public/', import.meta.url));

/** False when the link has a '%' that is not an escape, as in '100%.png'. */
function isDecodable(url: string): boolean {
  try {
    decodeURI(url);
    return true;
  } catch {
    return false;
  }
}

function isMissing(url: string, note: URL): boolean {
  if (url === '') return true;
  // Remote images are not checked.
  if (URL.canParse(url) || url.startsWith('//')) return false;
  const path = isDecodable(url) ? decodeURI(url) : url;
  const file = path.startsWith('/')
    ? join(publicDir, path.replace(/[?#].*$/, ''))
    : resolve(dirname(fileURLToPath(note)), path);
  return !statSync(file, { throwIfNoEntry: false })?.isFile();
}

/**
 * Astro fails the build when a note links to an image that does not exist.
 * Warn instead, and show a placeholder where the image should be.
 */
export function missingImages(): MdastPluginDefinition {
  const definitions = new Map<string, string>();

  function check(url: string, alt: string | null | undefined, note: URL | undefined) {
    if (!note) return;
    if (!isMissing(url, note)) {
      // Astro fails on a '%' that is not an escape, so escape it.
      return isDecodable(url)
        ? undefined
        : { type: 'image' as const, url: encodeURI(url), alt };
    }
    console.warn(`[missing image] ${relative(repoRoot, fileURLToPath(note))}: ${url || '(empty path)'}`);
    const value = `[Missing image: ${alt || url || 'no path given'}]`;
    return { type: 'emphasis' as const, children: [{ type: 'text' as const, value }] };
  }

  return {
    name: 'missing-images',
    // A definition can come after the image that uses it, so collect them first.
    before(root) {
      const visit = (node: Readonly<MdastNode>) => {
        if (node.type === 'definition' && !definitions.has(node.identifier)) {
          definitions.set(node.identifier, node.url);
        }
        if ('children' in node) node.children.forEach((child) => visit(child as MdastNode));
      };
      visit(root);
    },
    image: (node, ctx) => check(node.url, node.alt, ctx.fileURL),
    imageReference(node, ctx) {
      const url = definitions.get(node.identifier);
      return url === undefined ? undefined : check(url, node.alt, ctx.fileURL);
    },
  };
}

/** Put each table in its own scroll container, so a wide one does not widen the page. */
export const scrollableTables = defineHastPlugin({
  name: 'scrollable-tables',
  element: {
    filter: ['table'],
    visit(node, ctx) {
      ctx.wrapNode(node, {
        type: 'element',
        tagName: 'div',
        // Focusable, so it can also be scrolled with the keyboard.
        properties: { className: ['table-scroll'], tabIndex: 0 },
        children: [],
      });
    },
  },
});
