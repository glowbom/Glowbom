// Run against the exported Godot game in a fresh Chromium profile.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const path = require('node:path')
const url = process.env.BASE_URL || 'http://127.0.0.1:5187/'
const venture = process.argv.includes('--venture')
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
    async function finishTask(started, id, minutes) {
      assert.equal(started.version, 8)
      assert.equal(started.task.id, id)
      assert.equal(started.clock.paused, false, 'Starting a task resumes the clock')
      await press('t')
      const { company } = await read()
      assert.deepEqual(company.task, {}, 'Only one T is needed to finish ' + id)
      assert.equal(company.week, started.week, 'A task must not end the day')
      assert.ok(Math.abs(company.clock.elapsed - started.task.start - minutes) < 0.01,
        id + ' should take exactly ' + minutes + ' game minutes')
      return company
    }
    async function sleepUntilMorning(before) {
      // Skip the remaining routine. T stops advancing once the bedtime panel opens.
      let previous = before.clock.elapsed
      for (let i = 0; i < 8; i++) {
        await press('t')
        const { company } = await read()
        assert.equal(company.week, before.week)
        assert.equal(company.cash, before.cash)
        if (company.clock.elapsed === previous) break
        previous = company.clock.elapsed
      }
      await shot('bedtime')
      await press('s')
      const night = (await read()).company
      assert.ok(night.clock.elapsed > 900, 'S confirms sleep after 22:00')
      assert.equal(night.week, before.week, 'Sleep starts before the day settles')
      assert.equal(night.cash, before.cash)
      assert.equal(night.points, before.points)
      await press('t')
      const morning = (await read()).company
      assert.equal(morning.week, before.week + 1)
      assert.equal(morning.clock.elapsed, 0, 'Wake up at 07:00')
      assert.deepEqual(morning.task, {})
      return morning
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
    await shot('ideas')
    if (process.argv.includes('--desk')) {
      await press('Enter')
      await press('Escape')
      await press('t')
      await press('Space')
      const before = (await read()).company
      await click(720, 844) // Choose task
      await shot('choose-task')
      await click(720, 448) // Post on social
      await press('4') // Include the professional network
      await press('Enter')
      const posted = (await read()).company
      assert.equal(posted.publicity.recent[0].rows.length, 2)
      assert.ok(posted.publicity.recent[0].gained > 0)
      await press('Enter')
      await press('Escape')
      await shot('follower-total')
      await click(391, 50) // Followers
      await shot('accounts')
      await press('Escape')
      await click(720, 844)
      await click(720, 378) // Compare freelance income before committing
      const quote = (await read()).company
      assert.deepEqual(quote.task, {})
      assert.equal(quote.cash, before.cash)
      await press('Enter')
      const working = (await read()).company
      assert.equal(working.task.id, 'work')
      assert.deepEqual(working.publicity, posted.publicity)
      await shot('followers-while-working')
      const paid = await finishTask(working, 'work', 180)
      assert.equal(paid.cash, before.cash + 750)
      assert.deepEqual(errors, [])
      console.log('Desk chooser, two-channel post, follower header, freelance confirmation and payout passed.')
      return
    }
    if (process.argv.includes('--stories')) {
      await press('8') // Orbital compute
      await press('Enter')
      await settle(600, 3)
      await shot('orbital')
      assert.equal((await read()).company.track, 'earth')
      await press('Enter')
      await press('Enter')
      await settle(600, 3)
      await shot('target')
      await press('Escape')
      await press('t') // Reach the desk
      await press('q')
      await shot('goals')
      await page.mouse.click(824, 528) // Stay solo
      await settle(200, 3)
      await shot('fellowship')
      const selected = (await read()).company
      assert.equal(selected.journal.path, 'solo')
      assert.equal(selected.cash, 7600)
      await press('Escape')
      await page.reload()
      await ready()
      await press('Enter')
      await press('Enter')
      await press('q')
      assert.equal((await read()).company.journal.path, 'solo')
      assert.deepEqual(errors, [])
      console.log('Orbital startup, voiced prologue screens, founder path and save reload passed.')
      return
    }
    await press('u')
    await shot('requests')
    if (venture) {
      await click(391, 579) // Sketch-to-app request
      await shot('brief')
    } else {
      await press('Escape')
      await press('i')
      await click(923, 194) // Classic collection
    }
    await click(717, 695) // Confirm the selected pitch
    await press('Enter')
    await shot('prologue')
    await press('Escape')
    await press('Space') // Freeze the clock for free preview comparisons
    const start = await read()
    assert.equal(start.company.version, 8)
    assert.deepEqual(start.company.task, {})
    assert.equal(start.company.clock.paused, true)
    assert.deepEqual([start.company.product, start.company.cash, start.company.track], [0, venture ? 1500 : 2000, venture ? 'sketch' : 'ping'])
    assert.equal(Object.keys(start.company.ideas).length, 16)
    if (venture) assert.match(start.company.ideas.sketch, /RSVP/)
    else assert.match(start.company.ideas.ping, /one tap/)
    await shot('office')
    await press('1')
    await stroke([[32, 36], [289, 42], [286, 146], [28, 141], [32, 36]])
    await stroke([[158, 341], [198, 355], [212, 394], [196, 437], [160, 448],
      [123, 435], [108, 393], [122, 354], [158, 341]])
    const draft = await read()
    assert.equal(draft.company.drafts.length, 2, 'Both strokes should be saved')
    assert.equal(draft.company.week, 1, 'Sketching takes no time')
    assert.deepEqual(draft.company.clock, start.company.clock)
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
    await click(463, 646) // Tap the primary button in the playable preview
    await settle(900, 3)
    await shot('test')
    await press('Enter') // Start building
    const building = (await read()).company
    assert.equal(building.task.id, 'build')
    assert.equal(building.week, 1)
    assert.equal(building.product, 0, 'A pending build has not shipped')
    assert.equal(building.cash, start.company.cash)
    assert.deepEqual(building.published, [])
    await shot('building')
    await page.reload()
    await ready()
    await press('Enter')
    await press('Enter')
    const resumed = (await read()).company
    assert.deepEqual(resumed.task, building.task, 'Resume the in-progress build')
    const app = await finishTask(resumed, 'build', 180)
    assert.equal(app.product, 1)
    assert.equal(app.week, 1)
    assert.equal(app.cash, start.company.cash + 150 - 100 + (venture ? 300 : 0), 'Pilot, build cost and qualifying grant settle at launch')
    assert.ok(app.rating >= 50 && app.customers >= 1 && app.customers <= 4)
    assert.deepEqual(app.published, draft.company.drafts)
    assert.deepEqual(app.drafts, [])
    await shot('release')
    await press('Enter')
    if (venture) {
      await shot('first-deal')
      assert.deepEqual(app.requests, { sketch: 1 })
      await press('2') // Launch a template
      const deal = (await read()).company
      assert.deepEqual([deal.cash, deal.points, deal.referrals], [app.cash - 90, 1, 16])
      await page.reload()
      await ready()
      await press('Enter')
      await press('Enter')
      const restored = (await read()).company
      assert.equal(restored.referrals, 16)
      assert.deepEqual(restored.requests, app.requests)
      await press('u')
      await shot('claimed')
      await press('Escape')
      assert.deepEqual(errors, [])
      console.log('Investor request, prototype, reload, grant, first deal and saved referrals passed.')
      return
    }
    await shot('pickup-game')
    await press('1') // Host the game
    const paid = (await read()).company
    assert.deepEqual([paid.week, paid.milestones, paid.cash], [1, 1, app.cash + 600])

    if (!paid.clock.paused) await press('Space')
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
    const { id, company: working } = await read()
    const invoice = 750 + app.customers * 6
    const contract = 150 + app.customers * 2
    assert.equal(id, start.id)
    assert.equal(working.cash, paid.cash, 'The invoice is pending during work')
    const worked = await finishTask(working, 'work', 180)
    assert.equal(worked.week, 1)
    assert.equal(worked.cash, paid.cash + invoice, 'Only the freelance invoice settles immediately')
    const company = await sleepUntilMorning(worked)
    assert.equal(company.week, 2)
    assert.equal(company.cash, paid.cash + invoice + contract + app.customers * 10 - 250)
    if (!company.clock.paused) await press('Space')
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
    assert.equal(hired.company.track, 'ping')
    assert.deepEqual(hired.company.meeting.pair, [0, 11])
    assert.equal(hired.company.points, 2)
    assert.equal(hired.company.jobs.length, 12)
    assert.equal(hired.company.jobs[11], 'idle')
    assert.equal(hired.company.cash, company.cash - 1200)
    await page.mouse.click(810, 829) // Sales
    await settle(200, 3)
    const team = await read()
    assert.equal(team.company.jobs[11], 'sales')
    assert.equal(team.company.jobs[0], 'contract')
    assert.equal(team.company.week, 2)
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
    assert.equal(reloaded.company.points, 2)
    await press('m')
    await settle(5300, 6)
    await shot('meeting')
    await press('Escape')
    await press('i')
    async function click(x, y) {
      await page.mouse.click(x, y)
      await settle(200, 3)
    }
    await click(642, 251) // Shared rides
    await click(525, 458) // Suggest an idea
    await shot('pivot')
    await click(717, 695) // Pivot
    const pivot = (await read()).company
    assert.equal(pivot.track, 'rides')
    assert.equal(pivot.product, 0)
    assert.ok(pivot.ideas.rides.length)
    assert.notEqual(pivot.ideas.rides, start.company.ideas.rides)
    assert.equal(pivot.parked.ping.customers, app.customers)
    assert.equal(pivot.cash, team.company.cash)
    await press('i')
    await click(480, 251)
    await click(717, 695) // Resume the pickup game project
    const returned = (await read()).company
    assert.equal(returned.track, 'ping')
    assert.deepEqual(returned.published, app.published)
    assert.deepEqual(returned.jobs, reloaded.company.jobs)
    assert.equal(returned.week, pivot.week)
    // While walking, A steers left instead of opening the agent office.
    // Escape returns to the desk and the normal shortcuts become available.
    await press('-')
    await press('-')
    await press('r')
    if (returned.clock.paused) await press('Space')
    await settle(500, 10)
    await page.keyboard.down('a')
    await settle(300, 4)
    await page.keyboard.up('a')
    await press('g')
    await shot('walking')
    await press('Escape')
    await press('Space')
    const back = (await read()).company
    assert.equal(back.clock.paused, true)
    assert.ok(back.clock.elapsed > returned.clock.elapsed)
    assert.deepEqual(back.jobs, returned.jobs)
    assert.equal(back.cash, returned.cash)
    assert.deepEqual(errors, [])
    console.log('Sketch, draft and task reload, timed release, freelance work, sleep, agent income, hiring, meetings, ride pivot and walking passed.')
  } finally {
    await browser.close()
  }
}

run().catch(error => { console.error(error); process.exitCode = 1 })
