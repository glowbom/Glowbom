// Exercise the exported game in an offline, disposable browser profile.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const { pathToFileURL } = require('node:url')
const path = require('node:path')

async function run() {
  const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] })
  try {
    const page = await browser.newPage({ viewport: { width: 1120, height: 720 }, offline: true })
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text().slice(0,300)) })
    const frames = n => page.evaluate(async count => {
      while (count-- > 0) await new Promise(requestAnimationFrame)
    }, n)
    const ready = async () => {
      await page.waitForFunction(() => !document.querySelector('#loader'), null, {timeout: 60000})
      await frames(6)
    }
    const keys = async (...list) => {
      for (const k of list) {
        await page.keyboard.press(k)
        await frames(3)
      }
    }
    const tap = async (x, y) => {
      await page.mouse.click(x, y)
      await frames(5)
    }
    const read = () => page.evaluate(() => JSON.parse(localStorage.getItem('solo-founder.companies.v1'))[0].company)
    const shot = async name => {
      if (process.env.SCREENSHOTS) await page.screenshot({path: path.join(process.env.SCREENSHOTS, 'people-' + name + '.png')})
    }
    const advanceTo = async minute => {
      for (let i = 0; i < 12 && (await read()).clock.elapsed < minute; i++) await keys('t')
      assert.ok((await read()).clock.elapsed >= minute)
    }
    await page.goto(pathToFileURL(path.resolve(__dirname,'../dist/Solo Founder.html')).href)
    await ready()
    if (process.argv.includes('--cities')) {
      await keys('n','l','9')
      await shot('sydney')
      await keys('Enter','p','3','Enter','Escape')
      await advanceTo(60)
      const start = await read()
      assert.equal(start.network.city,'sydney')
      assert.equal(start.workplace.rate,14)
      await keys('p','4')
      for (const [x, city, rate] of [[170,'nyc',26],[370,'stockholm',21]]) {
        await tap(x,495)
        await tap(849,278)
        assert.equal((await read()).network.away[city].rate,rate)
      }
      await tap(575,495) // Tokyo
      await shot('at-limit')
      const full = await read()
      assert.equal(full.network.city,'sydney')
      assert.equal(full.network.away.tokyo,undefined)
      await page.reload()
      await ready()
      await keys('Enter','Enter','p','4')
      const saved = await read()
      assert.deepEqual(saved.network,full.network)
      assert.deepEqual(errors,[])
      console.log('Passed offline Sydney start, New York and Stockholm leases, full network and reload.')
      return
    }
    if (process.argv.includes('--world')) {
      await keys('n','p','3','Enter','Escape')
      await advanceTo(60)
      await keys('p','2')
      await tap(202,401) // Hire in San Francisco
      await keys('4')
      await tap(368,606) // Drama
      await tap(849,278) // Open desks, stay in San Francisco
      const expansion = await read()
      assert.equal(expansion.network.city,'sf')
      assert.equal(expansion.network.away.drama.venue,'shared')
      await tap(939,300) // Visit and hire
      await shot('flight')
      await keys('Space') // Skip the flight, keep Hire open
      await tap(202,401)
      const hired = await read()
      assert.equal(hired.network.city,'drama')
      assert.equal(hired.workplace.roster['0'].name,'Eleni Markou')
      assert.equal(hired.network.away.sf.roster['0'].name,'Mara Chen')
      await tap(334,160)
      await shot('world')
      await tap(935,100) // Events
      await tap(849,216) // All-hands
      await tap(849,310) // Release planning
      assert.equal((await read()).task.event.kind,'allhands')
      await shot('global-call')
      await keys('t')
      assert.equal((await read()).points,2)
      await page.reload()
      await ready()
      await keys('Enter','Enter','p','4')
      const saved = await read()
      assert.equal(saved.network.away.sf.contracts[0],45)
      assert.equal(saved.gatherings.last.allhands,1)
      assert.deepEqual(errors,[])
      console.log('Passed offline regional hires, lease, founder visit, global video, reward and reload.')
      return
    }
    await keys('n','p')
    await tap(645,209) // Drive a car
    await keys('2','Enter','Escape')
    await shot('departure')
    assert.equal((await read()).workplace.transport,'car')
    assert.equal((await read()).workplace.travel_pov,false)
    await advanceTo(30)
    await shot('commute')
    await keys('c')
    assert.equal((await read()).workplace.travel_pov,true)
    await keys('c')
    assert.equal((await read()).workplace.travel_pov,false)
    await advanceTo(60)
    await keys('p','2')
    await shot('hire')
    assert.equal((await read()).workplace.policy,'hybrid')
    await keys('y','4')
    await tap(464,312) // Onboarding
    const planned = await read()
    assert.equal(planned.product_metrics[planned.track].priority,1)
    await shot('metrics')
    await keys('Escape')
    await tap(202,401) // Hire engineer
    const start = await read()
    assert.equal(start.cash,1680)
    await keys('3')
    await shot('space')
    await tap(114,292) // Take the tram on future office days
    assert.equal((await read()).workplace.next_transport,'tram')
    await tap(155,372) // Draw the company's logo before opening HQ
    await page.mouse.move(280,292)
    await page.mouse.down()
    await page.mouse.move(401,514,{steps: 5})
    await page.mouse.move(515,292,{steps: 5})
    await page.mouse.up()
    await frames(3)
    await shot('logo')
    await tap(857,491)
    assert.equal((await read()).logo.length,1)
    await tap(288,623) // Coworking Space private office
    assert.equal((await read()).workplace.venue,'private')
    await keys('1')
    await shot('team')
    await tap(288,250) // Outdoor lunch
    assert.equal((await read()).workplace.lunch,'terrace')
    await tap(288,525) // In person
    const meeting = await read()
    assert.equal(meeting.task.id,'meet')
    await shot('meeting')
    await keys('t','p')
    assert.equal((await read()).points,5)
    await keys('Escape')
    await advanceTo(308)
    await shot('lunch')
    await advanceTo(610)
    await shot('gym')
    await advanceTo(660)
    await shot('homebound')
    await advanceTo(680)
    await keys('t','a')
    await shot('agents')
    await tap(456,653) // Pulse takes a contract
    assert.equal((await read()).jobs[0],'contract')
    await keys('Escape')
    await shot('review')
    await keys('s','t')
    const dawn = await read()
    assert.equal(dawn.workplace.transport,'tram')
    assert.deepEqual([dawn.week,dawn.cash],[2,1680-250-45-84+150])
    await page.reload()
    await ready()
    await keys('Enter','Enter','t','p')
    await shot('remote')
    const saved = await read()
    assert.equal(saved.workplace.venue,'private')
    assert.equal(saved.logo.length,1)
    assert.equal(saved.workplace.contracts[0],45)
    assert.equal(saved.product_metrics[saved.track].priority,1)
    await tap(116,441) // Video call
    await shot('call')
    assert.equal((await read()).task.id,'call')
    assert.deepEqual(errors,[])
    console.log('Passed offline office commute, hiring, priorities, workspace, meeting, terrace, gym, homecoming, agents, payroll, reload and video call.')
  } finally {
    await browser.close()
  }
}
run().catch(error => { console.error(error); process.exitCode = 1 })
