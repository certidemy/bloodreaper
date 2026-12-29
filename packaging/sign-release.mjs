// Make a signed SHA256SUMS for a BloodReaper release.
//
// The in-browser updater (newer.blood) only installs a release whose SHA256SUMS
//   - begins with a "# version X.Y.Z" line matching the release tag, and
//   - is accompanied by SHA256SUMS.sig: a raw 64-byte ed25519 signature of the
//     SHA256SUMS bytes, valid under one of the public keys in RELEASE_KEYS.
//
// Usage:
//   node packaging/sign-release.mjs <version> <keyfile> <outdir> <file1> [file2 ...]
// e.g.
//   node packaging/sign-release.mjs 0.1.2 ~/.cr/.bloodreaper-signing/release-primary.key \
//        ./out bloodreaper-windows-x86_64.zip
//
// The private key never lives in this repo. Writes <outdir>/SHA256SUMS and
// <outdir>/SHA256SUMS.sig, and verifies the signature before exiting.
import fs from 'fs';
import path from 'path';
import { createHash, createPrivateKey, createPublicKey, sign, verify } from 'crypto';

const [version, keyfile, outdir, ...files] = process.argv.slice(2);
if (!version || !keyfile || !outdir || files.length === 0) {
  console.error('usage: node sign-release.mjs <version> <keyfile> <outdir> <file...>');
  process.exit(2);
}

let body = `# version ${version}\n`;
for (const f of files) {
  const hash = createHash('sha256').update(fs.readFileSync(f)).digest('hex');
  body += `${hash}  ${path.basename(f)}\n`;
}
const sums = Buffer.from(body, 'utf8');

const priv = createPrivateKey(fs.readFileSync(keyfile));
const sig = sign(null, sums, priv);               // raw 64-byte ed25519 signature
const pub = createPublicKey(priv);
if (!verify(null, sums, pub, sig)) { console.error('self-verify failed'); process.exit(1); }

fs.mkdirSync(outdir, { recursive: true });
fs.writeFileSync(path.join(outdir, 'SHA256SUMS'), sums);
fs.writeFileSync(path.join(outdir, 'SHA256SUMS.sig'), sig);

const rawPub = (k => { const d = k.export({ type: 'spki', format: 'der' }); return d.subarray(d.length - 32).toString('hex'); })(pub);
console.log('wrote SHA256SUMS (' + sums.length + ' bytes) and SHA256SUMS.sig (' + sig.length + ' bytes)');
console.log('signed by public key ' + rawPub);
process.stdout.write(body);
