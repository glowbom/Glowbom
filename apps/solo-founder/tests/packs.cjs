// Run after python3 build.py --portable. All browser state is temporary.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright')
const assert = require('node:assert/strict')
const fs = require('node:fs/promises')
const path = require('node:path')
const { pathToFileURL } = require('node:url')
const dist = path.resolve(__dirname, '../dist')
const url = process.env.BASE_URL || pathToFileURL(path.join(dist, 'Solo Founder.html')).href
const sample = path.join(dist, 'Tokyo After Hours.zip')
async function run() {
  const browser = await chromium.launch({args:['--enable-unsafe-swiftshader']})
  try {
    const local = url.startsWith('file:')
    const page = await browser.newPage({viewport:{width:920,height:640},offline:local})
    const errors = []
    let opened = 0
    page.on('filechooser',()=>{ opened++ })
    page.on('pageerror',error => errors.push(error.message))
    page.on('console',m => {
      if (m.type()==='error') {
        console.log(m.text().slice(0,200))
        errors.push(m.text().slice(0,200))
      }
    })
    if (local) page.on('request',r => {
      if (r.url().startsWith('http')) errors.push('Remote request')
    })
    const frames = (count=3) => page.evaluate(async n=>{
      while (n-->0) await new Promise(requestAnimationFrame)
    },count)
    const shot = async name => {
      if (process.env.SCREENSHOTS) await page.screenshot({path:path.join(process.env.SCREENSHOTS,'packs-'+name+'.png')})
    }
    const key = async k => {await page.keyboard.press(k); await frames()}
    // Godot scales the same logical controls to 83% at this viewport.
    const click = async y => {await page.mouse.click(237,320+(y-450)*.83); await frames()}
    const ready = async () => {
      await page.waitForFunction(()=>!document.querySelector('#loader'),null,{timeout:60000})
      await frames(6)
    }
    const pack = () => page.evaluate(()=>localStorage.getItem('solo-founder.pack.v1'))
    const importPack = async (file,y=527)=>{
      const before = opened
      await click(y)
      assert.equal(opened,before+1,'Import opens a file picker')
      await page.locator('input[type="file"]').setInputFiles(file)
      await frames(8)
    }
    await page.goto(url)
    await ready()
    await page.mouse.click(685,46)
    await frames()
    await shot('customize')
    const [download] = await Promise.all([page.waitForEvent('download',{timeout:30000}),click(465)])
    assert.equal(download.suggestedFilename(),'Solo Founder Starter.zip')
    const starter = await fs.readFile(await download.path())
    assert.ok(starter.includes('START_HERE.md') && starter.includes('team.json') && !starter.includes('images/'))
    for (const name of [
      'ANIMATIONS.txt','animations.json','models/pullup_bar.json','MODELS.txt','FURNITURE.txt','CHARACTERS.txt',
      'models/cat.json','models/woman_bob.json','models/velvet_chair.json','career.json','CAREER.txt',
      'gameplay.json','GAMEPLAY.txt','workplace.json','WORKPLACE.txt','office.json','OFFICE.txt',
      'programs.json','PROGRAMS.txt','presentation.json','PRESENTATION.txt',
      'locations.json','LOCATIONS.txt','models/food_churrasco.json','models/drink_freddo_espresso.json','ui.json','UI.txt'
    ]) {
      assert.ok(starter.includes(name),name)
    }
    console.log('Downloaded starter')
    await importPack({name:'starter.zip',mimeType:'application/zip',buffer:starter})
    await shot('starter')
    await key('Escape')
    assert.equal(await pack(),null)
    await importPack(path.join(dist,'Motion Studio.zip'))
    await click(470)
    await key('Space')
    await shot('pull-ups')
    await key('n')
    await key('ArrowRight')
    await shot('dance')
    await key('Escape')
    await key('Escape')
    assert.equal(await pack(),null,'Motion preview does not apply a ZIP')
    await importPack(sample)
    await shot('preview')
    assert.equal(await pack(),null,'The preview should be temporary')
    await click(501)
    for (let i=0;i<3;i++) await key('c')
    await shot('office')
    await key('Escape')
    await click(563)
    await shot('applied')
    assert.equal(await pack()===(await fs.readFile(sample)).toString('base64'),true,'Apply stores the sample locally')
    console.log('Applied Tokyo')
    await page.reload()
    await ready()
    await key('n')
    await shot('interview')
    for (const k of ['2','2','Enter','Escape']) await key(k)
    const saved = () => page.evaluate(()=>localStorage.getItem('solo-founder.companies.v1'))
    const company = JSON.parse(await saved())[0].company
    assert.equal(company.track,'clips')
    assert.equal(company.name,'Neon Frame')
    assert.equal(company.founder,'Nao Kurose')
    assert.equal(company.funding.repeat_founder,true)
    await key('Escape')
    const original = await saved()
    await key('k')
    await shot('reset')
    await click(597)
    await shot('reset-preview')
    await click(562)
    assert.equal(await pack()===null,true,'Reset removes the stored ZIP')
    assert.equal(await saved(),original)
    // Close Customize to clear the reset message before uploading the next ZIP.
    await key('Escape')
    await key('k')
    const makeover = path.join(dist,'Studio Makeover.zip')
    await importPack(makeover)
    await shot('makeover')
    assert.equal(await pack(),null)
    await click(563)
    await shot('makeover-applied')
    assert.equal(await pack()===(await fs.readFile(makeover)).toString('base64'),true,'Apply a physical 3D makeover')
    assert.equal(await saved(),original,'The workday stays unchanged')
    const [next] = await Promise.all([page.waitForEvent('download',{timeout:30000}),click(520)])
    assert.equal(next.suggestedFilename(),'Solo Founder Custom.zip')
    const followup = await fs.readFile(await next.path())
    for (const name of ['START_HERE.md','CHARACTERS.txt','models/woman_bob.json','models/velvet_chair.json']) {
      assert.ok(followup.includes(name),name)
    }
    assert.deepEqual(errors,[])
    console.log('Passed starter, preview, office, apply, reload, interview, reset and 3D makeover in Chromium.')
  } finally {
    await browser.close()
  }
}
run().catch(e=>{console.error(e); process.exitCode=1})
