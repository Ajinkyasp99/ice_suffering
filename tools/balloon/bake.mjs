// Writes the shapes of the hot air balloon. Usage: node tools/balloon/bake.mjs <output folder>
// Called by tools/bake_balloon.sh.
import fs from 'node:fs';
import path from 'node:path';
import { models } from './shapes.mjs';

for (const [name, shape] of Object.entries(models())) fs.writeFileSync(path.join(process.argv[2], name + '.json'), JSON.stringify(shape));
