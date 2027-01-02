import { describe, expect, it } from 'vitest';
import { LANGS, wordsFor } from '../src/org/page-words.js';

describe('the words of the server’s own pages', () => {
  const en = wordsFor('en');
  const holes = (s: string) => (s.match(/\{\w+\}/g) ?? []).sort().join();
  for (const lang of LANGS.filter((l) => l !== 'en')) {
    it(`${lang} says everything, and keeps the names it is given`, () => {
      const w = wordsFor(lang);
      // A word left out falls back to English: only the ones that are the same word may match.
      const same = Object.keys(en).filter((k) => en[k as keyof typeof en] === w[k as keyof typeof en] && en[k as keyof typeof en].includes(' '));
      expect(same).toEqual([]);
      for (const k of Object.keys(en) as (keyof typeof en)[]) expect(`${k} ${holes(w[k])}`).toBe(`${k} ${holes(en[k])}`);
    });
  }
  it('Portuguese is Portuguese as in Brazil', () => {
    const all = Object.values(wordsFor('pt')).join('\n');
    expect(all).not.toMatch(/Volver|Púls|ficheiro|quipas? |\bpartilh|iniciar sessão|ligaç|registad|separador/);
  });
});
