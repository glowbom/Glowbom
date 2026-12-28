// Exercise the export in a disposable profile. BASE_URL selects a local web build.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const { pathToFileURL } = require('node:url')
const path = require('node:path')
const assert = require('node:assert/strict')

async function run() {
  const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] })
  try {
    const url = process.env.BASE_URL || pathToFileURL(path.resolve(__dirname, '../dist/Solo Founder.html')).href
    const page = await browser.newPage({ viewport: { width: 1120, height: 720 }, offline: url.startsWith('file:') })
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text().slice(0,300)) })
    const render = count => page.evaluate(async n => {
      while (n-- > 0) await new Promise(requestAnimationFrame)
    }, count)
    const ready = async () => {
      await page.waitForFunction(() => !document.querySelector('#loader'), null, { timeout: 60000 })
      await render(6)
    }
    const keys = async (...list) => {
      for (const key of list) {
        await page.keyboard.press(key)
        await render(3)
      }
    }
    const tap = async (x, y) => {
      await page.mouse.click(x, y)
      await render(5)
    }
    const read = () => page.evaluate(() => JSON.parse(localStorage.getItem('solo-founder.companies.v1'))[0].company)
    const shot = async name => {
      if (process.env.SCREENSHOTS) await page.screenshot({path: path.join(process.env.SCREENSHOTS, 'program-' + name + '.png')})
    }
    await page.goto(url)
    await ready()
    await keys('n','Enter','Escape','a')
    await tap(456,653) // Pulse takes a contract
    await keys('Escape','g')
    await shot('directory')
    assert.equal((await read()).jobs[0], 'contract')
    await tap(295,456) // One Desk Fellowship
    await shot('application')
    await tap(295,490)
    assert.equal((await read()).accelerator.state, 'pending')
    await keys('Escape','t','t','t','t','t','t','s','t')
    await shot('offer')
    assert.equal((await read()).accelerator.state, 'offer')
    await tap(366,620)
    await shot('accepted')
    const signed = await read()
    assert.deepEqual([signed.cash,signed.accelerator.state,signed.accelerator.album.length],[4400,'active',1])
    const [download] = await Promise.all([page.waitForEvent('download'), tap(455,647)])
    const png = require('node:fs').readFileSync(await download.path())
    assert.match(download.suggestedFilename(), /Venture 01 Day 02\.png$/)
    assert.deepEqual([png.toString('ascii',1,4),png.readUInt32BE(16),png.readUInt32BE(20)],['PNG',1440,900])
    assert.ok(png.length > 40000)
    await tap(660,647) // Announce from the photo
    await shot('announcement')
    await keys('Enter')
    const announcement = (await read()).publicity.recent[0]
    assert.deepEqual([announcement.kind, announcement.account], ['acceptance', 'founder'])
    assert.ok(announcement.gained > 0)
    await keys('Enter', 'Escape')
    await shot('progress')
    await tap(295,386) // Product critique, after announcing
    await shot('lesson')
    await tap(295,428)
    await shot('call')
    assert.equal((await read()).task.id,'mentor')
    await page.reload()
    await ready()
    await keys('Enter','Enter','t','g')
    const after = await read()
    assert.deepEqual([after.points, after.cash, after.accelerator.attended[0]], [5,4400,2])
    await tap(295,576) // Reopen the saved admission
    await shot('album')
    assert.deepEqual(errors, [])
    console.log('Passed admission, signed stake, photo download, founder announcement, mentor call, reload and album.')
  } finally {
    await browser.close()
  }
}
run().catch(e => { console.error(e); process.exitCode = 1 })
