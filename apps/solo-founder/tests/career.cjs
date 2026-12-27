// Play through the new desktop shortcuts in a disposable offline profile.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const { pathToFileURL } = require('node:url')
const path = require('node:path')

async function run() {
  const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] })
  try {
    const page = await browser.newPage({ viewport: { width: 840, height: 554 }, offline: true })
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text().slice(0, 300)) })
    const ready = async () => {
      await page.waitForFunction(() => !document.querySelector('#loader'), null, {timeout: 60000})
      await frames(6)
    }
    const frames = n => page.evaluate(async count => {
      while (count-- > 0) await new Promise(requestAnimationFrame)
    }, n)
    const key = async k => {
      await page.keyboard.press(k)
      await frames(3)
    }
    const read = () => page.evaluate(() => JSON.parse(localStorage.getItem('solo-founder.companies.v1'))[0].company)
    const shot = async name => {
      if (process.env.SCREENSHOTS) await page.screenshot({path: path.join(process.env.SCREENSHOTS, 'career-' + name + '.png')})
    }
    await page.goto(pathToFileURL(path.resolve(__dirname, '../dist/Solo Founder.html')).href)
    await ready()
    await key('n')
    await key('l')
    await key('3')
    await shot('city')
    await key('Enter')
    await key('Enter')
    await key('Escape')
    await key('v')
    const start = await read()
    assert.equal(start.location,'brazil')
    assert.equal(start.career.day,1)
    await shot('company')
    await key('Escape')
    for (let i=0; i<6; i++) await key('t')
    await shot('review')
    await key('s')
    const sleep = await read()
    assert.ok(sleep.clock.elapsed>900 && sleep.cash===2000)
    await key('t')
    const sunrise = await read()
    assert.deepEqual([sunrise.week,sunrise.career.day,sunrise.cash],[2,2,1750])
    await page.reload()
    await ready()
    await key('Enter')
    await key('Enter')
    await key('l')
    await shot('restored')
    const resumed = await read()
    assert.deepEqual([resumed.location,resumed.week,resumed.cash],['brazil',2,1750])
    assert.deepEqual(errors,[])
    console.log('Passed offline city picker, career, bedtime, day change and resume.')
  } finally {
    await browser.close()
  }
}
run().catch(error => { console.error(error); process.exitCode = 1 })
