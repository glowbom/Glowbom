// Run against the exported Godot game in a fresh Chromium profile.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const path = require('node:path')
const url = process.env.BASE_URL || 'http://127.0.0.1:5187/'
const screenshots = process.env.SCREENSHOTS

async function run() {
  const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] })
  try {
    const page = await browser.newPage({ viewport: { width: 1280, height: 800 } })
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text()) })
    const shot = async name => {
      if (screenshots) await page.screenshot({ path: path.join(screenshots, name + '.png') })
    }

    // The game draws its own controls. Allow both time and rendered frames for transitions.
    const settle = (ms, frames) => page.evaluate(async ([ms, frames]) => {
      const until = performance.now() + ms
      do {
        await new Promise(requestAnimationFrame)
        frames--
      } while (frames > 0 || performance.now() < until)
    }, [ms, frames])
    async function ready() {
      await page.waitForFunction(() => !document.querySelector('#loader') || document.querySelector('#error')?.textContent)
      assert.equal(await page.locator('#error').count(), 0, await page.locator('body').innerText())
      await page.locator('#canvas').waitFor()
      await settle(2000, 10)
    }
    async function press(key, commit = false) {
      await page.keyboard.press(key)
      if (commit) await settle(1300, 12)
      else await settle(250, 3)
    }
    async function read() {
      const slots = await page.evaluate(() => JSON.parse(localStorage.getItem('solo-founder.companies.v1') || '[]'))
      assert.equal(slots.length, 1, 'Expected exactly one company save')
      return slots[0]
    }

    await page.goto(url)
    await ready()
    await shot('intro')
    await press('n')
    await shot('setup')
    await press('Enter')
    const start = await read()
    assert.equal(start.company.cash, 2000)
    await shot('office')
    await press('2')
    assert.deepEqual(await read(), start, 'Pitch preview must be free')
    await shot('pitch')
    await press('Enter', true)
    const pilot = (await read()).company
    assert.deepEqual([pilot.week, pilot.customers, pilot.cash], [2, 1, 1760])
    await shot('two-orders')
    await press('2')
    const codes = (await read()).company
    assert.deepEqual([codes.week, codes.milestones, codes.product], [2, 1, 2])
    await press('4')
    await press('Enter', true)
    const beforeReload = await read()
    assert.deepEqual([beforeReload.company.week, beforeReload.company.cash], [3, 2276])

    await page.reload()
    await ready()
    await press('Enter')
    await shot('saves')
    await press('Enter')
    assert.deepEqual(await read(), beforeReload, 'Loading must preserve the complete run')
    await shot('resumed')
    await press('1')
    await press('Enter', true)
    const { id, company } = await read()
    assert.equal(id, start.id)
    assert.deepEqual([company.week, company.product, company.cash], [4, 3, 1833])
    await press('Escape')
    await shot('menu')
    assert.deepEqual(errors, [])
    console.log('Godot startup, weekly actions, bakery decision and save reload passed.')
  } finally {
    await browser.close()
  }
}

run().catch(error => { console.error(error); process.exitCode = 1 })
