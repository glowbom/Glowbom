// Run against a local preview. PLAYWRIGHT_MODULE can point to an existing installation.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const url = process.env.BASE_URL || 'http://127.0.0.1:5173'
const screenshots = process.env.SCREENSHOTS

async function run() {
  const browser = await chromium.launch({args: ['--enable-unsafe-swiftshader']})
  try {
    const page = await browser.newPage({ viewport: {width: 1280, height: 800}, reducedMotion: 'reduce' })
    page.setDefaultTimeout(6000)
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text()) })
    const click = name => page.getByRole('button', {name, exact: true}).click()
    const shot = async name => {
      if (!screenshots) return
      await page.waitForTimeout(240)
      await page.screenshot({path: screenshots + '/' + name + '.png'})
    }
    const read = () => page.evaluate(() => JSON.parse(localStorage.getItem('solo-founder.companies.v1'))[0].company)
    const select = id => page.locator('.action.' + id).click()
    const create = async name => {
      await click('New Game')
      await page.getByLabel('Company name').fill(name)
      await shot('setup')
      await click('Create company')
      await page.locator('.actions').waitFor()
    }
    await page.goto(url, {waitUntil: 'networkidle'})
    await page.waitForFunction(() => document.fonts.status === 'loaded')
    assert.equal(await page.locator('.fallback').count(), 0)
    await shot('intro')
    await click('How to Play')
    await page.keyboard.press('Escape')
    await create('Corner Shop')
    await shot('office')
    // These points are on the four props in the 1280 x 800 office camera.
    for (const [x, y, action] of [[526, 242, 'build'], [742, 306, 'pitch'], [944, 350, 'scale'], [121, 459, 'work']]) {
      // The canvas picks against the camera from the latest rendered frame.
      await page.locator('.actions').waitFor()
      await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))))
      await page.mouse.click(x, y)
      await page.locator('.preview.' + action).waitFor()
      await page.keyboard.press('Escape')
    }
    for (const view of ['desk', 'side', 'room']) {
      await page.keyboard.press('c')
      await shot(view)
    }
    for (const task of ['scale', 'work', 'build', 'pitch']) {
      await select(task)
      await shot(task)
      await page.keyboard.press('Escape')
    }
    await page.setViewportSize({width: 375, height: 750})
    await shot('mobile')
    await page.keyboard.press('2')
    await shot('mobile-choice')
    await click('Spend week')
    await page.getByRole('dialog').waitFor()
    await shot('two-orders')
    assert.equal((await read()).customers, 1)
    await page.reload({waitUntil: 'networkidle'})
    await click('Continue')
    await page.locator('.entry').first().click()
    await page.getByText('Build pickup codes').click()
    await page.setViewportSize({width: 1280, height: 800})
    assert.equal((await read()).product, 2)
    for (let n = 0; n < 32; n++) {
      const c = await read()
      if (c.week === 2) await shot("after-pilot")
      if (c.status !== 'playing') break
      if (await page.locator('dialog').count()) {
        await shot("decision")
        await page.locator('.entry').nth([1, 0, 1, 0][c.milestones]).click()
        continue
      }
      if (c.week === 3) await shot('night')
      const action = c.customers === c.capacity ? 'scale' : c.product < 3 ? 'build' : 'pitch'
      await select(action)
      if (await page.locator('.preview .danger').count()) {
        await click('Back')
        await select('work')
      }
      await click('Spend week')
    }
    const winner = await read()
    assert.equal(winner.status, 'won')
    assert.equal(winner.customers, 200000)
    await shot('winner')
    await page.setViewportSize({width: 390, height: 844})
    await shot('winner-mobile')
    await page.setViewportSize({width: 1280, height: 800})
    await click('Main menu')
    await create('An Extremely Long Name')
    for (const [width, height] of [[320, 568], [390, 844], [844, 390], [1280, 800]]) {
      await page.setViewportSize({width, height})
      await shot('hud-' + width)
      const clipped = await page.evaluate(() => [...document.querySelectorAll('button')].some(button => {
        const rect = button.getBoundingClientRect()
        return rect.left < -1 || rect.right > innerWidth + 1 || rect.bottom > innerHeight + 1
      }))
      assert.equal(clipped, false, 'A button is clipped at width ' + width)
    }
    for (let i = 0; i < 4; i++) {
      await select('build')
      await click(i === 3 ? 'Close company' : 'Spend week')
    }
    assert.equal((await read()).status, 'lost')
    await shot("closed")
    await click('Main menu')
    await click('Continue')
    assert.equal(await page.locator('.entry').count(), 2)
    await shot('saves')
    assert.deepEqual(errors, [])
    console.log('Office, decisions, save and resume, victory, bankruptcy and multiple saves passed.')
  } finally {
    await browser.close()
  }
}

run().catch(error => { console.error(error); process.exitCode = 1 })
