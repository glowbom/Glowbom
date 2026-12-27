// Run after python3 build.py --portable. The offline browser profile is temporary.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const fs = require('node:fs/promises')
const path = require('node:path')
const { pathToFileURL } = require('node:url')

async function run() {
  const dist = path.resolve(__dirname, '../dist')
  const sample = path.join(dist, 'Midnight Studio.zip')
  const bytes = await fs.readFile(sample)
  const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] })
  try {
    const page = await browser.newPage({ viewport: { width: 920, height: 640 }, offline: true })
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => {
      if (m.type() === 'error') {
        errors.push(m.text().slice(0, 300))
        console.error(errors.at(-1))
      }
    })
    page.on('request', r => { if (r.url().startsWith('http')) errors.push('Remote request') })
    let opened = false
    page.on('filechooser', () => { opened = true })
    const frames = (n = 3) => page.evaluate(async count => {
      while (count-- > 0) await new Promise(requestAnimationFrame)
    }, n)
    const ready = async () => {
      await page.waitForFunction(() => !document.querySelector('#loader'), null, { timeout: 60000 })
      await frames(6)
    }
    const key = async k => { await page.keyboard.press(k); await frames() }
    const clickRow = async y => { await page.mouse.click(237, y); await frames() }
    const shot = async name => {
      if (process.env.SCREENSHOTS) {
        await page.screenshot({ path: path.join(process.env.SCREENSHOTS, 'interface-' + name + '.png') })
      }
    }
    const saved = () => page.evaluate(() => localStorage.getItem('solo-founder.companies.v1'))
    const pack = () => page.evaluate(() => localStorage.getItem('solo-founder.pack.v1'))
    const drafts = async () => JSON.parse(await saved())[0].company.drafts
    // A stroke actually reaching the sketchbook proves the ZIP's B binding worked.
    const draw = async y => {
      await page.mouse.move(360, y)
      await page.mouse.down()
      await page.mouse.move(495, y + 1, { steps: 4 })
      await page.mouse.up()
      await frames()
    }

    await page.goto(pathToFileURL(path.join(dist, 'Solo Founder.html')).href)
    await ready()
    await page.mouse.click(685, 46) // Customize on the original title screen
    await frames()
    await shot('customize')
    await clickRow(384)
    assert.ok(opened, 'Import opens the ZIP file chooser')
    await page.locator('input[type="file"]').setInputFiles(sample)
    await frames(8)
    await shot('import')
    await clickRow(337) // Preview interface
    await shot('preview')
    await page.mouse.click(811, 615) // Phone layout inside the preview
    await frames()
    await shot('phone')
    await key('ArrowRight')
    await shot('phone-title')
    await key('Escape')
    assert.equal(await pack(), null, 'Preview leaves the installed pack alone')
    assert.equal(await saved(), null, 'Preview cannot create a company')
    await clickRow(439) // Apply pack
    assert.ok(await pack() === bytes.toString('base64'), 'Apply stores this exact ZIP')
    await key('Escape')
    await shot('title')
    for (const k of ['n', 'Enter', 'Escape', 'Space']) await key(k)
    await shot('studio')
    await key('b')
    await draw(190)
    assert.equal((await drafts()).length, 1, 'B opens the sketchbook')
    await shot('sketchbook')

    await page.reload()
    await ready()
    assert.ok(await pack() === bytes.toString('base64'), 'The interface survives reload')
    for (const k of ['Enter', 'Enter', 'b']) await key(k)
    await draw(265)
    assert.equal((await drafts()).length, 2, 'The restored shortcut opens the saved draft')
    await key('Escape')
    await key('k')
    const before = await saved()
    await clickRow(442) // Restore original game
    await clickRow(413) // Restore original
    assert.equal(await pack(), null)
    assert.equal(await saved(), before, 'Restoring the interface preserves the entire save')
    await key('Escape')
    await key('b')
    await draw(310)
    assert.equal((await drafts()).length, 2, 'The pack shortcut is gone')
    await shot('restored')
    assert.deepEqual(errors, [])
    console.log('Passed offline interface preview, apply, shortcut, saved drawing, reload and reset.')
  } finally {
    await browser.close()
  }
}

run().catch(error => { console.error(error); process.exitCode = 1 })
