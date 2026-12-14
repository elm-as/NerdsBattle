// Vérifie que toutes les formules des cours passent dans KaTeX. Lancer : npx tsx scripts/scan-katex.mts
import { readFileSync } from 'node:fs';
import { createClient } from '@supabase/supabase-js';
import katex from 'katex';
import { prepareMarkdownDocument, cleanTeX } from '../src/logic/mathMarkdown.ts';
import 'katex/contrib/mhchem';
const env = Object.fromEntries(readFileSync('.env','utf8').split(/\r?\n/).filter(l=>l.includes('=')).map(l=>[l.slice(0,l.indexOf('=')).trim(), l.slice(l.indexOf('=')+1).trim()]));
const sb = createClient(env.VITE_SUPABASE_URL, env.VITE_SUPABASE_ANON_KEY);
let all: any[] = [];
for (let f=0;;f+=200){ const {data,error}=await sb.from('courses').select('id,lesson').range(f,f+199); if(error) throw error; all.push(...data!); if(data!.length<200) break; }
const bad: any[] = [];
for (const c of all) {
  const txt: string = prepareMarkdownDocument(c.lesson ?? '');
  const re = /\$\$([\s\S]+?)\$\$|\$([^$\n]+?)\$/g; let m;
  while ((m = re.exec(txt))) {
    const src = (m[1] ?? m[2]).trim();
    try { katex.renderToString(cleanTeX(src), { throwOnError: true, strict: 'ignore' }); }
    catch (e: any) { bad.push({ id: c.id, src, err: String(e.message).slice(0,90) }); }
  }
}
console.log(all.length, 'cours,', bad.length, 'erreurs');
console.log(JSON.stringify(bad, null, 1));
