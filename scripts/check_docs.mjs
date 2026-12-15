#!/usr/bin/env node
// serves the built documentation site and crawls it as a reader would, to catch what a successful build lets through:
// a dead link in the navigation, a lost sidebar, a missing asset, an empty page or an empty search index.
// External links are not followed, so that a site that is down never fails a commit.
// Usage: npm test, which builds the site first

import { readFileSync, readdirSync } from 'node:fs'
import { resolve } from 'node:path'
import { serve } from 'vitepress'

const root = resolve(import.meta.dirname, '..')
const outDir = resolve(root, 'public')
// leaves out the sample pages, which excludeByGlobPattern hides from the sidebar in config.mts
const unlinked = /^examples\//
const errors = []

const decode = (text) => text.replaceAll('&amp;', '&').replaceAll('&quot;', '"').replaceAll('&#39;', "'")
const attributes = (html, pattern) => [...html.matchAll(pattern)].map((match) => decode(match[1]))

// lets the system pick a free port, so that a preview already running does not fail the check
const app = await serve({ root: resolve(root, 'docs'), port: 0 })
if (!app.server.listening) {
  await new Promise((done, fail) => app.server.once('listening', done).once('error', fail))
}
const origin = `http://localhost:${app.server.address().port}`

const pages = new Map()
const assets = new Set()
const anchors = []
const queue = [{ path: '/', from: 'the home page' }]

const visit = async ({ path, from }) => {
  if (pages.has(path)) return
  const response = await fetch(origin + path)
  const html = await response.text()
  pages.set(path, html)
  if (response.status !== 200) {
    errors.push(`${path}: status ${response.status}, linked from ${from}`)
    return
  }
  if (!response.headers.get('content-type')?.includes('text/html')) return

  if (!/<title>[^<]+<\/title>/.test(html)) errors.push(`${path}: no title`)
  if (!/<h1[\s>]/.test(html)) errors.push(`${path}: no main heading`)
  if (path !== '/' && !html.includes('VPSidebarItem')) errors.push(`${path}: no sidebar`)

  for (const url of attributes(html, /<(?:script|link|img)\b[^>]*?\s(?:src|href)="([^"]+)"/g)) {
    const target = new URL(url, origin + path)
    if (target.origin === origin) assets.add(target.pathname)
  }
  for (const href of attributes(html, /<a\b[^>]*?\shref="([^"]+)"/g)) {
    const target = new URL(href, origin + path)
    if (target.origin !== origin) continue
    queue.push({ path: target.pathname, from: path })
    if (target.hash) anchors.push({ path: target.pathname, id: decodeURIComponent(target.hash.slice(1)), from: path })
  }
}

try {
  while (queue.length > 0) await visit(queue.shift())

  for (const { path, id, from } of anchors) {
    if (!attributes(pages.get(path), /\sid="([^"]+)"/g).includes(id)) errors.push(`${path}#${id}: no such anchor, linked from ${from}`)
  }

  for (const path of assets) {
    const response = await fetch(origin + path)
    const body = await response.arrayBuffer()
    if (response.status !== 200 || body.byteLength === 0) errors.push(`${path}: asset with status ${response.status} and ${body.byteLength} bytes`)
  }

  const missing = await fetch(`${origin}/no-such-page`)
  if (missing.status !== 404) errors.push(`/no-such-page: status ${missing.status} instead of 404`)

  // compares with the files built, because a page that no link reaches is lost for a reader
  const normalize = (path) => path.replace(/(index)?(\.html)?$/, '').replace(/\/$/, '')
  const reached = new Set([...pages.keys()].map(normalize))
  const built = readdirSync(outDir, { recursive: true }).filter((file) => file.endsWith('.html') && file !== '404.html' && !unlinked.test(file))
  for (const file of built) {
    if (!reached.has(normalize(`/${file}`))) errors.push(`/${file}: built, but no link leads to it`)
  }

  const chunks = resolve(outDir, 'assets/chunks')
  const index = readdirSync(chunks).find((file) => file.startsWith('@localSearchIndex'))
  const documents = index ? Number(readFileSync(resolve(chunks, index), 'utf8').match(/"documentCount":(\d+)/)?.[1] ?? 0) : 0
  if (documents === 0) errors.push('the search index is empty')

  console.log(`${pages.size} pages, ${assets.size} assets, ${anchors.length} anchors and ${documents} search entries checked`)
} finally {
  app.server.closeAllConnections()
  app.server.close()
}

if (errors.length > 0) {
  console.error(`${errors.length} problems found:`)
  for (const error of errors) console.error(`  ${error}`)
  process.exitCode = 1
}
