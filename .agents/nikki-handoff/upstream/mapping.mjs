import { readFileSync } from 'node:fs';

export const brandAssets = JSON.parse(readFileSync(new URL('./brand-assets.json', import.meta.url)));

export function keepBrand(files, base, ours, theirs) {
  return files.filter(path => {
    if (!Object.hasOwn(brandAssets, path)) return false;
    const id = brandAssets[path];
    if (!/^[a-zA-Z0-9_/-]+\.(?:ico|png|webp)$/.test(path) || !/^[0-9a-f]{40}$/.test(id)) {
      throw Error('Invalid brand manifest entry: ' + path);
    }
    return base.has(path) && ours.get(path) === id && theirs.has(path) &&
      base.get(path) !== theirs.get(path) && base.get(path) !== id;
  });
}

export function mapAndroidSource(path, text, paths) {
  if (path.startsWith('plugins/system/android/')) {
    return {
      dest: path,
      mapped: text.replace(/^import com\.follow\.clash\.common\./gm, 'import com.sqlpxc.clash341.common.'),
    };
  }
  const dest = path.replace('/com/follow/clash/', '/com/sqlpxc/clash341/');
  if (dest !== path && paths.has(dest)) throw Error('Android mapping would overwrite ' + dest);
  const mapped = text
    .replace(/(?<![\w$])com\.follow\.clash(?!\.system\b)(?![\w$])/g, 'com.sqlpxc.clash341')
    .replace(/(?<![\w$])(L?)com\/follow\/clash(?!\/system\b)(?![\w$])/g, '$1com/sqlpxc/clash341');
  return { dest, mapped };
}
