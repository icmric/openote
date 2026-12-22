// Locking backups (docs/server/05 §5, board B8). The folder holds only what a thief cannot open:
//
//   backup key (24 characters, shown once)  ->  an X25519 key pair (the key itself is never stored)
//   data key (random, kept in /data/backup-key.json, not in the backups folder)
//   each backup folder has key.json: the data key wrapped to the key pair's public half
//   each file: its own sub-key from the data key and a random salt, encrypted in 64 KiB chunks
//
// So the server locks backups every night without the key, and restoring anywhere, from the backup
// folder and the key alone, opens key.json and then the files. A chunk carries its place and whether
// it is the last, so a file cannot be cut short or reordered without the tag failing.
import crypto from 'node:crypto';
import fs from 'node:fs';
import { newRecoveryCode, normaliseRecoveryCode, showRecoveryCode } from '@openote/core';

const MAGIC = Buffer.from('OBK1');
const CHUNK = 64 * 1024;
const TAG = 16;
const PKCS8_X25519 = Buffer.from('302e020100300506032b656e04220420', 'hex');

export interface Wrapped {
  eph: string;
  iv: string;
  ct: string;
  tag: string;
}

export interface KeyFile {
  format: 1;
  /** The data key, base64. Only on the server's own disk, never in a backup folder. */
  dk: string;
  /** The public half of the backup key, base64 (raw 32 bytes). */
  pub: string;
  wrapped: Wrapped;
  createdAt: number;
}

/** What a backup folder says about its lock (`key.json`). */
export interface BackupKeyFile {
  format: 1;
  pub: string;
  wrapped: Wrapped;
}

export class WrongKey extends Error {}

/** A new backup key, as shown: `K7QM-2XHP-RT9D-WNB4-C6VY-3JFA`. */
export const newBackupKey = (): string => showRecoveryCode(newRecoveryCode());

function pairFrom(code: string): { priv: crypto.KeyObject; pub: Buffer } {
  const c = normaliseRecoveryCode(code);
  if (!c) throw new WrongKey('That is not a backup key. It has 24 letters and numbers, in groups of four.');
  const raw = Buffer.from(crypto.hkdfSync('sha256', c, 'openote-backup-key-v1', 'x25519', 32));
  const priv = crypto.createPrivateKey({ key: Buffer.concat([PKCS8_X25519, raw]), format: 'der', type: 'pkcs8' });
  const spki = crypto.createPublicKey(priv).export({ format: 'der', type: 'spki' });
  return { priv, pub: spki.subarray(spki.length - 32) };
}

const SPKI_X25519 = Buffer.from('302a300506032b656e032100', 'hex');
const publicOf = (raw: Buffer) => crypto.createPublicKey({ key: Buffer.concat([SPKI_X25519, raw]), format: 'der', type: 'spki' });

function kekFor(shared: Buffer, eph: Buffer, pub: Buffer): Buffer {
  return Buffer.from(crypto.hkdfSync('sha256', shared, Buffer.concat([eph, pub]), 'openote-backup-wrap-v1', 32));
}

function wrap(pub: Buffer, dk: Buffer): Wrapped {
  const e = crypto.generateKeyPairSync('x25519');
  const ephRaw = e.publicKey.export({ format: 'der', type: 'spki' }).subarray(-32);
  const shared = crypto.diffieHellman({ privateKey: e.privateKey, publicKey: publicOf(pub) });
  const iv = crypto.randomBytes(12);
  const c = crypto.createCipheriv('aes-256-gcm', kekFor(shared, ephRaw, pub), iv);
  const ct = Buffer.concat([c.update(dk), c.final()]);
  return { eph: ephRaw.toString('base64'), iv: iv.toString('base64'), ct: ct.toString('base64'), tag: c.getAuthTag().toString('base64') };
}

function unwrap(code: string, w: Wrapped): Buffer {
  const { priv, pub } = pairFrom(code);
  try {
    const eph = Buffer.from(w.eph, 'base64');
    const shared = crypto.diffieHellman({ privateKey: priv, publicKey: publicOf(eph) });
    const d = crypto.createDecipheriv('aes-256-gcm', kekFor(shared, eph, pub), Buffer.from(w.iv, 'base64'));
    d.setAuthTag(Buffer.from(w.tag, 'base64'));
    return Buffer.concat([d.update(Buffer.from(w.ct, 'base64')), d.final()]);
  } catch {
    throw new WrongKey('That backup key does not open this backup.');
  }
}

/** Makes (or replaces) the backup key. Keeps the data key when there is one, so older backups stay as they are. */
export function makeKeyFile(code: string, previous: KeyFile | null, now: number): KeyFile {
  const dk = previous ? Buffer.from(previous.dk, 'base64') : crypto.randomBytes(32);
  const { pub } = pairFrom(code);
  return { format: 1, dk: dk.toString('base64'), pub: pub.toString('base64'), wrapped: wrap(pub, dk), createdAt: now };
}

export const backupKeyFile = (k: KeyFile): BackupKeyFile => ({ format: 1, pub: k.pub, wrapped: k.wrapped });

/** The data key a backup folder's `key.json` hides, for whoever holds the backup key. */
export const openDataKey = (code: string, f: BackupKeyFile): Buffer => unwrap(code, f.wrapped);

const subKey = (dk: Buffer, salt: Buffer) => Buffer.from(crypto.hkdfSync('sha256', dk, salt, 'openote-backup-file-v1', 32));
const ivFor = (index: number, last: boolean) => {
  const iv = Buffer.alloc(12);
  iv.writeBigUInt64BE(BigInt(index), 0);
  iv.writeUInt32BE(last ? 1 : 0, 8);
  return iv;
};

/** Writes `src` to `dst`, locked. */
export function encryptFile(src: string, dst: string, dk: Buffer): void {
  const salt = crypto.randomBytes(16);
  const key = subKey(dk, salt);
  const inFd = fs.openSync(src, 'r');
  const outFd = fs.openSync(dst, 'w', 0o600);
  try {
    const size = fs.fstatSync(inFd).size;
    fs.writeSync(outFd, Buffer.concat([MAGIC, salt]));
    const buf = Buffer.alloc(CHUNK);
    let done = 0;
    let index = 0;
    do {
      const n = fs.readSync(inFd, buf, 0, Math.min(CHUNK, size - done), done);
      done += n;
      const last = done >= size;
      const c = crypto.createCipheriv('aes-256-gcm', key, ivFor(index++, last));
      fs.writeSync(outFd, Buffer.concat([c.update(buf.subarray(0, n)), c.final(), c.getAuthTag()]));
    } while (done < size);
  } finally {
    fs.closeSync(inFd);
    fs.closeSync(outFd);
  }
}

/** Writes the opened `src` to `dst`. Throws {@link WrongKey} for a file that was changed or cut short. */
export function decryptFile(src: string, dst: string, dk: Buffer): void {
  const inFd = fs.openSync(src, 'r');
  const outFd = fs.openSync(dst, 'w', 0o600);
  try {
    const size = fs.fstatSync(inFd).size;
    const head = Buffer.alloc(MAGIC.length + 16);
    if (size < head.length + TAG || fs.readSync(inFd, head, 0, head.length, 0) !== head.length || !head.subarray(0, 4).equals(MAGIC)) throw new WrongKey('A backup file is not one of ours, or was cut short.');
    const key = subKey(dk, head.subarray(4));
    const buf = Buffer.alloc(CHUNK + TAG);
    let at = head.length;
    let index = 0;
    while (at < size) {
      const n = fs.readSync(inFd, buf, 0, Math.min(buf.length, size - at), at);
      at += n;
      const d = crypto.createDecipheriv('aes-256-gcm', key, ivFor(index++, at >= size));
      d.setAuthTag(buf.subarray(n - TAG, n));
      try {
        fs.writeSync(outFd, Buffer.concat([d.update(buf.subarray(0, n - TAG)), d.final()]));
      } catch {
        throw new WrongKey('A backup file was changed or cut short.');
      }
    }
  } finally {
    fs.closeSync(inFd);
    fs.closeSync(outFd);
  }
}

/** Reads a locked file through, checking every chunk, without writing it anywhere. Throws {@link WrongKey} when it does not open. */
export function verifyFile(src: string, dk: Buffer): void {
  const inFd = fs.openSync(src, 'r');
  try {
    const size = fs.fstatSync(inFd).size;
    const head = Buffer.alloc(MAGIC.length + 16);
    if (size < head.length + TAG || fs.readSync(inFd, head, 0, head.length, 0) !== head.length || !head.subarray(0, 4).equals(MAGIC)) throw new WrongKey('A backup file is not one of ours, or was cut short.');
    const key = subKey(dk, head.subarray(4));
    const buf = Buffer.alloc(CHUNK + TAG);
    let at = head.length;
    let index = 0;
    while (at < size) {
      const n = fs.readSync(inFd, buf, 0, Math.min(buf.length, size - at), at);
      at += n;
      const d = crypto.createDecipheriv('aes-256-gcm', key, ivFor(index++, at >= size));
      d.setAuthTag(buf.subarray(n - TAG, n));
      try {
        d.update(buf.subarray(0, n - TAG));
        d.final();
      } catch {
        throw new WrongKey('A backup file was changed or cut short.');
      }
    }
  } finally {
    fs.closeSync(inFd);
  }
}
