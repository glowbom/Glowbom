// Run against the exported Godot game in a fresh Chromium profile.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const path = require('node:path')
const url = process.env.BASE_URL || 'http://127.0.0.1:5187/'
const screenshots = process.env.SCREENSHOTS

async function run() {
  const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] })
  try {
    const page = await browser.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1 })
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
      await settle(2000, 5)
    }
    async function press(key) {
      await page.keyboard.press(key)
      await settle(180, 2)
    }
    async function read() {
      const slots = await page.evaluate(() => JSON.parse(localStorage.getItem('solo-founder.companies.v1') || '[]'))
      assert.equal(slots.length, 1, 'Expected exactly one company save')
      return slots[0]
    }

    // At 1440 × 900 the 320 × 480 drawing area starts at (456, 154).
    // Yield after each move so Godot receives every corner even on software GL.
    async function stroke(points) {
      const move = ([x, y]) => page.mouse.move(456 + 1.23 * x, 154 + 1.23 * y)
      await move(points[0])
      await page.mouse.down()
      await settle(0, 1)
      for (const point of points.slice(1)) {
        await move(point)
        await settle(0, 1)
      }
      await page.mouse.up()
      await settle(0, 2)
    }

    await page.goto(url)
    await ready()
    await shot('intro')
    await press('n')
    await press('Enter')
    const start = await read()
    assert.deepEqual([start.company.product, start.company.cash], [0, 2000])
    await shot('office')
    await press('1')
    await stroke([[32, 36], [289, 42], [286, 146], [28, 141], [32, 36]])
    await stroke([[158, 341], [198, 355], [212, 394], [196, 437], [160, 448],
      [123, 435], [108, 393], [122, 354], [158, 341]])
    const draft = await read()
    assert.equal(draft.company.drafts.length, 2, 'Both strokes should be saved')
    assert.equal(draft.company.week, 1, 'Sketching takes no time')
    await shot('sketch')

    await page.reload()
    await ready()
    await press('Enter') // Continue
    await press('Enter') // Most recent company
    await press('1')
    assert.deepEqual(await read(), draft, 'Resume the unshipped sketch')
    await shot('resumed')
    await press('Enter') // Test with customers
    assert.deepEqual(await read(), draft, 'Testing must not ship the app')
    await shot('test')
    await press('Enter') // Launch
    const app = (await read()).company
    assert.equal(app.product, 1)
    assert.equal(app.week, 2)
    assert.ok(app.rating >= 50 && app.customers >= 1 && app.customers <= 4)
    assert.deepEqual(app.published, draft.company.drafts)
    assert.deepEqual(app.drafts, [])
    await shot('release')
    await press('Enter')
    await shot('bakery')
    await press('1') // Label orders by hand
    const paid = (await read()).company
    assert.deepEqual([paid.week, paid.milestones, paid.cash], [2, 1, app.cash + 600])

    await press('a')
    await page.mouse.click(565, 829) // Contract on the first agent's desk
    await settle(180, 2)
    const assigned = await read()
    assert.equal(assigned.company.jobs[0], 'contract')
    await shot('agents')
    await press('Escape')
    await press('4')
    assert.deepEqual(await read(), assigned, 'Freelance preview is free')
    await press('Enter')
    const { id, company } = await read()
    const invoice = 750 + app.customers * 6
    const contract = 150 + app.customers * 2
    assert.equal(id, start.id)
    assert.equal(company.week, 3)
    assert.equal(company.cash, paid.cash + invoice + contract + app.customers * 10 - 250)
    await shot('settled')

    // Hire the last teammate, switch offices and verify the multi-digit seat survives reload.
    await press('a')
    await page.mouse.click(685, 43) // Remote OSS
    await settle(200, 3)
    await shot('remote')
    await press('e') // ChatGPT Dots
    await press('2') // Gilberto
    await page.mouse.click(1230, 829) // Hire
    await settle(200, 3)
    const hired = await read()
    assert.equal(hired.company.jobs.length, 12)
    assert.equal(hired.company.jobs[11], 'idle')
    assert.equal(hired.company.cash, company.cash - 1200)
    await page.mouse.click(810, 829) // Sales
    await settle(200, 3)
    const team = await read()
    assert.equal(team.company.jobs[11], 'sales')
    assert.equal(team.company.jobs[0], 'contract')
    assert.equal(team.company.week, 3)
    await shot('dots')
    await page.reload()
    await ready()
    await press('Enter')
    await press('Enter')
    await press('a')
    await press('q')
    await press('2')
    await page.mouse.click(565, 829) // Both Gilberto and Pulse now take contracts
    await settle(200, 3)
    const reloaded = await read()
    assert.equal(reloaded.company.jobs[11], 'contract')
    assert.equal(reloaded.company.jobs[0], 'contract')
    assert.equal(reloaded.company.cash, team.company.cash)
    assert.deepEqual(errors, [])
    console.log('Sketch, draft reload, customer test, release, bakery, agent income and three-office hiring passed.')
  } finally {
    await browser.close()
  }
}

run().catch(error => { console.error(error); process.exitCode = 1 })
