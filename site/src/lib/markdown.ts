import { statSync } from 'node:fs';
import { relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineHastPlugin, type MdastNode, type MdastPluginDefinition } from 'satteri';

const repoRoot = fileURLToPath(new URL('../../../', import.meta.url));

function isMissing(url: string, note: URL): boolean {
  // Remote images and files served from site/public are not resolved by the build.
  if (URL.canParse(url) || url.startsWith('/')) return false;
  const file = new URL(url, note);
  return !statSync(file, { throwIfNoEntry: false })?.isFile();
}

/**
 * Astro fails the build when a note links to an image that does not exist.
 * Warn instead, and show a placeholder where the image should be.
 */
export function missingImages(): MdastPluginDefinition {
  const definitions = new Map<string, string>();

  function placeholder(url: string, alt: string | null | undefined, note: URL | undefined) {
    if (!note || !isMissing(url, note)) return;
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
    image: (node, ctx) => placeholder(node.url, node.alt, ctx.fileURL),
    imageReference(node, ctx) {
      const url = definitions.get(node.identifier);
      return url === undefined ? undefined : placeholder(url, node.alt, ctx.fileURL);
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
