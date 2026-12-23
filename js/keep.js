// Keeping what you write: in this browser, and in a link you can give away.
const KEY = 'cobolverse:source:', LINK = '#cob=', LIMIT = 200000;

export const load = name => { try { return localStorage.getItem(KEY + name); } catch { return null; } };
// null forgets it. Says whether it worked: storage can be full, or switched off.
export function save(name, source) {
  try { if (source === null) localStorage.removeItem(KEY + name); else localStorage.setItem(KEY + name, source); return true; } catch { return false; }
}

// A program in an address: #cob=NAME.xxxx, where xxxx is the source, deflated,
// in base64url. It is after the # so it never leaves the browser, however long.
export const isLink = hash => hash.startsWith(LINK);
export async function toLink(name, source) {
  const bytes = new Uint8Array(await new Response(new Blob([source]).stream().pipeThrough(new CompressionStream('deflate-raw'))).arrayBuffer());
  const u = new URL(location);
  u.hash = LINK + name + '.' + btoa(Array.from(bytes, b => String.fromCharCode(b)).join('')).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  return u.href;
}
// Throws if the link is damaged, or unpacks to more than anyone would write.
export async function fromLink(hash) {
  const [name, data = ''] = hash.slice(LINK.length).split('.');
  const bytes = Uint8Array.from(atob(data.replace(/-/g, '+').replace(/_/g, '/')), c => c.charCodeAt(0));
  const reader = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate-raw')).pipeThrough(new TextDecoderStream()).getReader();
  let source = '';
  for (let r; !(r = await reader.read()).done;) if ((source += r.value).length > LIMIT) { reader.cancel(); throw new Error('too long'); }
  return { name, source };
}
