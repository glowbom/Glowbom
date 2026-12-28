# Solo Founder

![Solo Founder overlooking San Francisco Bay at sunset](preview.jpg)

Pick a startup, sketch a working product and test it with simulated customers. Your first AI teammate, Pulse, can work while you sleep. Can you turn a $2,000 lab grant into a billion-dollar company, or send a storm crew the one satellite image that matters?

## At your desk

![Company cash, social followers, the clock and the task chooser at the desk](docs/focused-desk.jpg)

Open [**Choose task**](docs/choose-task.jpg) or press **D** to decide how to spend the day. Compare time, costs and rewards. You can sketch, freelance for cash, publish a post or plan an event before your first release. [After launch](docs/tasks-after-launch.jpg) you can announce the product, attract customers or expand capacity. Unavailable tasks show what unlocks them. Time pauses while you choose.

Press **1** to sketch, **2** to grow, **3** to expand or **4** to freelance. Sketching is free. Try a wide rectangle and a circle below it, then test your design and review the launch cost. Other paid work also shows a quote before you commit. The dock tracks the job until you finish.

- **Project** lets you review goals, draw, grow, expand, check product metrics, try the live product or pivot.
- **Team** opens your AI office, hiring, workspaces and events.
- **Followers** counts both accounts across five networks, including during work. Tap it or press **B** to compare your personal and company followers, recent posts and events.
- **Company** in the top left opens freelance work, funding, your audience, career and log. During a task you can also reach Project and Team here.
- Tap the clock to pause. Use **1×** to change speed and the adjacent button to skip ahead. The game menu has walking, camera controls, travel, help and settings.

The default [interface](custom/UI.txt) uses the focused layout. Choose `"hud": "expanded"` in a ZIP to keep all four task buttons onscreen.

### Pick a path

Tap **Goals** above the dock, press **Q**, or open **Project → Goals & stories**. Check your next target, see what it earns and tap the suggested action to get started. You can switch paths without spending money or undoing decisions.

- **Free play** follows the product from your first sketch to your next release.
- **Stay solo** guides you toward [One Desk Fellowship](#join-an-accelerator). You can use AI agents. Hiring a person in any office makes this path unavailable.
- **Scale with AI** helps you assign Pulse, hire a second agent and split their overnight jobs for more meeting points.
- **Hire people** helps you budget for a salary and book your first teammate meeting.

## Choose a city

Click the location on the title screen or **Setup** and the current city beside the startup choices. Press **L** at your desk to move later. Press **1–9** to preview a city. Check today's lunch and desk rate, then choose **Use this location**. Travel is free. A short flight shows your route while the game clock pauses. Use **Skip flight**, **Space** or **Esc** to arrive immediately. Other teams stay in their own cities and keep working. Finish a meeting or event before traveling. Each save remembers your choice. Choose **Pack setting** to use an imported skyline again.

| Studio | View | Lunch rotation |
| --- | --- | --- |
| San Francisco | Bay skyline and bridge | Bay burger, Mission burrito, avocado toast |
| Drama, Greece | Mountain town | Horiatiki, souvlaki, soutzoukakia, bougatsa and drinks including freddo espresso |
| Balneário Camboriú, Brazil | Praia Central and the FG Big Wheel | Churrasco with guaraná, feijoada with passion fruit juice, pão de queijo with coconut water |
| New York | Manhattan and the Empire State Building | Smoked salmon bagel, pastrami sandwich |
| London | Tower Bridge and the Thames | Fish and chips, cucumber sandwich |
| Stockholm | Gamla Stan waterfront | Swedish meatballs, cinnamon bun |
| Tokyo | Tokyo Tower and Mount Fuji | Katsu sando, onigiri |
| Singapore | Marina Bay | Chicken rice, kaya toast |
| Sydney | Sydney Harbour | Meat pie, lamington |

[Preview New York](docs/new-york.jpg)

The [city views](ART.md#regional-panoramas) are panoramas with changing light. The loft and people are 3D. Use [locations.json](custom/locations.json) to replace a view, adjust framing or plan a menu. Edit `models/food_<dish>.json` and `models/drink_<drink>.json` in the starter ZIP to reshape individual meals. A fixed meal supplied by a pack takes precedence until you clear `scene.models.meal`.

## Make it yours

### Change the game rules with ChatGPT

Press **K** and choose **Download starter ZIP**. For a follow-up edit,
choose **Save current ZIP with assets**. Attach the file to ChatGPT or
another coding agent and try this request.

> Read START_HERE.md. Change my workday to 09:00–18:00, add a two-hour
> mentoring session and create a weekly demo booth I can run after my
> first launch. Keep my office, team and other activities. Return a ZIP.

Choose **Import ZIP to preview → Preview gameplay**. Check your starting
budget, tasks and program terms before applying. A rules-only ZIP can
also be combined with a saved world. See the [pack guide](docs/packs.md)
and [gameplay settings](custom/GAMEPLAY.txt) for examples and limits.

The starter ZIP includes [CAMPAIGNS.txt](custom/CAMPAIGNS.txt). Edit [campaigns.json](custom/campaigns.json) to change each startup’s capital, opening and optional cases. Set `narration` or `events` to `false` for text-only openings or to stop new cases. A nondefault `economy.starting_cash` in `gameplay.json` sets one balance for all new companies.

To turn **Orbital compute** into your own mission, keep its `earth` ID. Edit the customer, sketch briefs and demo buttons in [ventures.json](custom/ventures.json), the sample surveys in [scenarios.json](custom/scenarios.json) and the expansion costs and limits in [business.json](custom/business.json). The [venture guide](custom/VENTURES.txt) covers the rules. Use [career.json](custom/career.json) → `lp` for fund managers and invitation terms.

To try an existing example, import `dist/Athens Founders.zip`. Start a new
company. Press **J** for custom activities, **P** for five candidates and
**G** for a 42-day accelerator that offers $50,000 for 5% once you reach
100 paying customers. The following play instructions describe the
built-in rules. A custom pack can change the numbers and schedules.

### Try a different interface

Press **K** and choose **Import ZIP to preview**. Try `dist/Midnight Studio.zip`. It gives the title a new look, moves camera controls to the left on desktop and adds a city button and a compact five-button task bar. Press **B** for Sketch, **P** for growth or **J** for Career in the studio.

Choose **Preview interface**. Use **←** and **→** to explore sample screens, including work policy and workspace choices. Click a button to see its action without triggering a task. On desktop, choose **Phone** to check the narrow layout. Choose **Done** to return. If you already have a custom loft, select **Preview with my world** before **Apply both**. **Apply pack** on its own replaces the active pack.

The [interface guide](custom/UI.txt) covers fonts, colors, labels, icons, control positions, tap actions, pause menu order, shortcuts and the first morning. The [example](examples/interface/ui.json) works as a starting point for ChatGPT. **K** at the desk or title always opens the original customization controls.

### Change a character or room

![Studio Makeover preview with the founder’s auburn bob and gold barrettes](docs/makeover.jpg)

Press **K** in the studio or open **Customize** from the title screen or pause menu. Download the **starter ZIP** and attach it in ChatGPT. Ask for changes in your own words.

> Read START_HERE.md. Make my main character a woman with a short bob and replace her chair with a teal velvet swivel chair. Keep the rest of the game the same. Give me the finished ZIP.

Choose **Import ZIP to preview** and select the reply. Try the example in `dist/Studio Makeover.zip` to see the result. **Look around** lets you check the physical models. Press **C** to switch cameras and drag to rotate. Return to **Preview** to apply or discard. You can change models in a running company, including during a job. The clock pauses while you preview the ZIP.

For a follow-up like “cut her hair shorter,” choose **Save current ZIP with assets** and attach that ZIP to your next chat. The model files and instructions let ChatGPT find the hair, edit its shape and return a complete replacement ZIP. Your company saves stay on this device.

The [pack guide](docs/packs.md) explains how the founder, all 12 teammates and 36 furniture and room slots work. A pack can add new 3D shapes and triangle meshes. The animated cat and dragon founders use the human skeleton and stand upright.

### Animate the studio

![Workout preview in Motion Studio](docs/motion.jpg)

Import `dist/Motion Studio.zip` and choose **Preview animations**. Watch the founder do pull-ups, pause with **Space** and drag the timeline to check the grip on the bar. Press **N** for the next routine. Choose **Done** to return to the pack preview. Your company clock stays paused.

Apply the pack to rotate through six workouts at 17:00, one per game day. The founder takes a brisk stride, teammates nod in meetings and a lantern sways over the desk. For your own [animation pack](docs/packs.md#animate-characters-and-objects), try asking ChatGPT to alternate a dance and push-ups. Animations keep the existing schedule, character skeleton and game rewards.

### Recreate a place

![Aegean Studio with an olive tree, a model sailboat and a view of Syros](docs/aegean.jpg)

**Import ZIP to preview** opens a complete setting. Try `dist/Aegean Studio.zip` to build a startup on Syros. Eleni’s studio has a harbor view, potted olive trees, a model sailboat and a fresh pita for lunch. Customers need help on ferry days. In [Tokyo After Hours](docs/tokyo.jpg), the last train just left. Will you get fans home or turn their footage into a short film?

1. Choose **Download starter ZIP** to get the original templates and instructions. It leaves out your saves, drawings and photos.
2. Attach the ZIP in ChatGPT. Try “Read START_HERE.md, interview me about my city, team and startup, then return a playable Solo Founder ZIP.” For an office based on a video or photos, attach the references in chat and ask for 3D furniture. The result approximates the room within the game’s fixed workstations and walking paths. Share only media you want the chat to see. You can also [edit the files yourself](docs/packs.md).
3. Import the returned ZIP. Choose **Look around** to explore the studio and three offices. Drag to orbit, scroll to zoom and press **C** or click the camera to switch views. **Esc** goes back to the preview.
4. **Apply pack** changes the world, teammates and dialogue across companies. **New Game** uses the new founder defaults and optional questions. Answers suggest a startup, founder history, market or work policy. You can change them before starting.
5. **Restore original game** previews the built-in world. Confirm the reset or discard it. Keep the ZIP if you want to switch back later.

The game works locally. You transfer instructions and changes yourself. **Save current ZIP with assets** exports your active pack with its models, instructions and any included personal photos. Review the contents before sharing it.

### Customize from Glowbom Apps

On the Solo Founder player page, choose **Copy instructions** under the game. Paste them into a coding agent with your request. Attach **Download starter ZIP** if the agent can’t access your local files. For an MCP client, the optional [Glowbom Remix helper](tools/remix_mcp/README.md) serves the same guides and templates and builds a ZIP from JSON changes. Run `go -C tools/remix_mcp run . -http` from this folder and connect the client to `http://127.0.0.1:8462/mcp`.

Choose **Import ZIP** or drop the returned ZIP below the game. The portal sends the file to the game in your browser for review. **Apply pack** saves it for this site. Cancel to keep the current game unchanged. The portable HTML file has separate browser storage.

## Choose a startup

![Eight startup ideas and one selected drawing brief](docs/focused-ideas.jpg)

Choose **New Game**. Click an idea or use the number keys **1–8** or arrows. Each startup has its own opening story and [starting cash](#grow-the-company). Name your founder and company. Open **Setup → Brainstorm with Pulse** (**I**) or go straight to **Start company**.

The first screen shows your balance and who funded it. Tap the speaker in the top right to mute or replay the opening narration. **Next** or **Enter** advances the story. **Skip intro** or **Esc** jumps to your desk. Custom opening lines appear as text.

**Try a first contract.** Open **Setup → Investor requests** (**U**) and pick **How many chairs?**. Choose **Brainstorm**, keep the idea and start your company. Draw an event card and a check-in button. Ship by the end of career day seven with a score of at least 65 to earn $300 without selling shares. After launch, Sam offers you a choice between a private workspace and a shareable template. Compare the cash, project points and trial users before you decide.

![Investor requests and their deadlines](docs/requests.jpg)

Three fictional requests rotate every seven career days by default. Any new release for that product can earn the grant once per round. **U** reopens the board from the studio. Choosing a request opens a draft. Confirm to pivot or cancel to keep your current project. The deadline and payment history stay with the founder after a sale.

Each company has a first customer, six sketch briefs, a playable prototype and four business decisions. **Brainstorm → Classic ideas** switches to the original eight projects. Use **AI ideas** to come back. Old saves keep their products. [See the research and design notes](docs/ideas.md) or [customize the catalog and economics](custom/VENTURES.txt). Everything runs offline.

### Take a surprise case

**Day 1 challenge.** Check **Project** for your opening target. Beat the rival lab with a live score of 80+ before your first sleep, for example, and an offer arrives the next morning with half the normal stake. Your score at bedtime counts. Starting another company after an exit gives you a new challenge. Pivoting keeps the current company day.

After one or two nights with a live product, tap **New offer** or look in **Goals → Story**. You have two days to accept or pass. You might need to ship a better design, gain paying customers, expand capacity or assign an Operations agent. Pivoting pauses that product’s deadline. Each case appears once, and another can arrive two to four active nights after you close it.

For example, **The benchmark leaked** normally costs the model lab $280 up front, or $140 with the day-one discount. Ship a new version scoring at least 82 within two nights. Make sure the overnight forecast leaves you enough cash to reach morning. If you win, reopen the story after sleep and collect $1,250 once, a $970 gain at full price before ordinary costs. Miss the deadline and you lose the amount you put up. Passing costs nothing.

Here’s one run of Orbital compute. The day-one target cut the stake for the Sunlight auction from $1,250 to $625. Leasing more GPUs cost another $390. The deal panel shows the prize less the stake. The lease appears separately in the company ledger.

| Choose a path | Weigh the risk | Collect the prize |
| --- | --- | --- |
| ![Founder goals](docs/founder-goals.jpg) | ![Discounted offer](docs/orbital-offer.jpg) | ![Winning the auction](docs/orbital-win.jpg) |

## A day in the studio

![The founder taking an exercise break as the sun sets](docs/workout.jpg)

At 07:00 you get out of bed and walk to the desk. **Space** pauses the clock. Choose **1×** to run at **4×** speed. Menus, investor conversations and the sketchbook pause time.

| Task | Game time | On completion |
| --- | --- | --- |
| Freelance | 3 hours | Collect the client fee |
| Grow | 2 hours | Win customers up to this release’s limit and available capacity |
| Expand | 2 hours | Pay for the next batch of capacity |
| Launch | 3 hours | Publish the sketch, pay the release cost and collect any pilot fee and qualifying grant |
| Meet a human teammate | 1 hour | Earn the listed outcome, plus up to one project point for meeting in person |

Start one task at a time. Starting work resumes the clock. The progress bar shows the time left and when the task will finish. For example, start a freelance job at 10:30 and get paid at 13:30. **T** or **Finish task** jumps to the end of the current task. When you’re free, **T** jumps to the next part of the day. On commutes and coffee outings, it moves one stop at a time.

- Take lunch at noon. At 17:00, exercise at home on remote days or leave the office for the gym. Tasks keep progressing through both breaks. Completing each break adds five percentage points to the share of today's new users who return seven days later. Your active app keeps attracting users during breaks.
- A task must fit before 22:00. You can still sketch or review an offer when there isn’t enough time to start another job.
- At 22:00 **End the day** opens automatically after any pending customer choice or release. Review the forecast, check an expiring buyout or go back to the studio. Nothing settles until you choose **Go to sleep**. Press **S** to confirm a night with a positive projected balance. The camera follows you to bed, then the next day and city appear on black. **T** skips the night. Agent jobs, meetings, subscriptions, bills, usage, investment results and investor decisions settle once at dawn.

## Walk around the loft

![Walking in the studio with the destinations menu open](docs/explore.jpg)

Select **Game menu → Walk around** or press **R** during the day. The founder gets up and the camera follows. Use **WASD** or the arrow keys to move relative to the camera, tap a clear patch of floor, or choose **Go to** on a phone. Drag to orbit. The **+** and **−** buttons, keyboard keys and scroll wheel adjust the zoom. The circular arrow resets the view.

- **E** or the highlighted action uses the nearest station. You can also tap the object itself. Sit at the desk for the normal work controls, or tap the laptop, phone, monitor or notebook to return to the desk and open that activity.
- **Go to → Gym** uses the current day's workout, including any animation and bar placement from an imported ZIP. The table serves lunch. At the restroom, the occupied sign lights up during a brief offscreen break. The bed gives you a short rest. At 22:00 going to bed opens the usual end-of-day review.
- **Go to → Wander** or **G** lets the founder visit the stations independently. Steer or choose another destination to take over. **Back to desk** walks back after the current activity. **Esc** or **R** returns immediately.
- Time and paid tasks keep moving. **Space** pauses both the clock and walking. Extra visits leave the scheduled focus bonuses and expenses unchanged. Work and the clock are saved as usual. A reload resumes the scheduled routine.

The founder routes around obstacles, including the chair and the resting shapes of custom furniture. Leave clear space by the desk and stations. A moving prop keeps its original footprint for navigation.

## Learn what converts and what lasts

Open **Project → Product metrics** or press **Y** at your desk. Use **1–4** to inspect activation, trial conversion, day-seven user retention and net revenue retention. Open **Details & history** for a table of trial users grouped by signup day. Choose **Onboarding**, **Early paywall**, **Customer care** or **Balanced** and watch the forecast change. Sleep to record results. [Try a two-group experiment](docs/product-metrics.md).

![Four product results and a decision about the next release](docs/focused-metrics.jpg)

## Raise money or keep your equity

During setup press **F** to set your fundraising market and founder history. The default is a first-time founder in a selective market. In the studio open **Company → Funding & accelerators → Investors** with **F**. Pitch for an angel check, a seed round or a Series A. You can also keep building until investors contact you. See the [fundraising model and research](docs/fundraising.md) for how they decide.

The investor panel shows paid accounts, subscription revenue, daily and weekly users, seven-day retention and daily users as a share of weekly users. It also shows how much you would own after a deal. Every offer has a deadline. A pivot cancels live talks and preserves cash and ownership from closed rounds.

## Join an accelerator

Open **Company → Funding & accelerators → Accelerators** or press **G** at the desk. **One Desk Fellowship** requires either one AI agent with a job or a live product by the next morning’s review. Keep the company free of human employees through acceptance. To try it before launch, assign Pulse to **Contract**, apply and sleep. The offer opens automatically at dawn. Time pauses while you decide. Joining adds $2,500 to company cash and gives the fellowship 4% ownership. You can also decline.

![An accepted team at The Hacker Residency](docs/acceptance.jpg)

Once you sign, you can [announce your admission](docs/admission-post.jpg) right from the team photo. Reopen it in **Career → Company** and choose **Save PNG**. Use **Choose task → Prepare for Demo Day** or **G** to check what’s left. In the built-in programs, meet a mentor on two separate days, launch and sign a paying customer.

When you qualify, the [Demo Day checklist](docs/demo-prep.jpg) opens automatically. Try your live app, review the pitch and decide whether to present. You can share the result as a separate post. The game warns you before sleeping through a deadline. See [the four built-in programs, lessons, deadlines and name review](docs/accelerators.md).

You can [create a six-week accelerator](docs/accelerators.md#create-a-six-week-program) that invests $50,000 for 6%. The starter ZIP includes a working example in [PROGRAMS.txt](custom/PROGRAMS.txt). Add up to 16 programs, write your own admission criteria and mentor lessons, and set the rewards for Demo Day. Use [PRESENTATION.txt](custom/PRESENTATION.txt) to change the badge, team photo and rooftop stage.

## Draw your first release

1. Open **Choose task → Sketch v1** or press **1**. Draw a wide rectangle near the top and a large circle lower down. Use one stroke per shape. **G** toggles a tracing guide. **Z** undoes a stroke and **Shift+Z** redoes it.
2. Choose **Test with 100 users**. Try a patch, compare two takes, or check guests in on the phone. Use **Tap map** to see where simulated users hit or missed. Drawing and testing are free.
3. Once at least 50 people can finish the task, check the projected cash balance and choose **Launch v1**. Your release goes live three game hours later.

![A shoe ad made with the hand-drawn film studio controls](docs/film-prototype.jpg)

**You draw every release.** Use **Copy live layout** to revise your last sketch. The next customer request tells you what to add.

| Key | Startup | Wide box | Circle | Horizontal line | Check mark |
| --- | --- | --- | --- | --- | --- |
| 1 | Foundation model lab | Build card | Run then Ship | Budget | Flag |
| 2 | Voice AI | Line card | Compare then Approve | Pace | Flag |
| 3 | AI film studio | Shot frame | Preview then Export | Duration | Lock shoe |
| 4 | Sketch to app | Event card | Publish then Check in | Seats | Waitlist |
| 5 | AI workforce | Refund card | Review then Resolve | Limit | Escalate |
| 6 | Agent testing | Order card | Replay then Guard | Delay | Save test |
| 7 | Robot skills | Parcel card | Grip then Pack | Grip strength | Hand off |
| 8 | Orbital compute | Map tile | Compare then Send frame | Survey date | Flag |

Try **Orbital compute** with a map tile and one button. Tap **Compare** to check Pine Pass for storm damage in orbit, then **Send frame** to get the image to Eli’s crew. Later releases let you change the survey date and flag cloudy images for review.

<details>
<summary>Classic collection controls</summary>

| Key | Startup | Wide box | Circle | Horizontal line | Check mark |
| --- | --- | --- | --- | --- | --- |
| 1 | AI game planner | Friend group | Ping or undo | Time available | Pin group |
| 2 | AI ride pooling | Route | Request or cancel | Seat count | Favorite route |
| 3 | AI reply desk | Support ticket | Draft and send | Tone | Pin ticket |
| 4 | AI fire watch | Satellite image | Scan and alert | Image date | Watch area |
| 5 | AI fleet routing | Route | Dispatch or recall | Speed | Priority |
| 6 | AI highlight cuts | Clip frame | Cut and export | Duration | Star clip |
| 7 | AI bake planner | Pastry | Order | Pickup time | Favorite |
| 8 | AI Spanish tutor | Word | Reveal and advance | Lesson | Got it |

</details>

**Project → Try live product** opens the published design. The products use local rules and sample data. You can question or override their recommendations. Tap the suggested ride to see seat and detour details, accept the quietest bakery pickup slot or drag to another time, or flip a revealed flashcard back to practice the word sooner. Phone actions stay inside the simulation. [See a shared ride match](docs/rides.jpg) or [reveal the translation on a flashcard](docs/lesson.jpg).

## Brainstorm and pivot

![Brainstorming a startup pitch with Pulse](docs/brainstorm.jpg)

Choose **Project → Ideas & pivot** (**I**) in the studio. Edit any pitch in up to 120 characters. **Suggest an idea** cycles through four audiences per product. **Use preset** restores the opening pitch. Choose **Copy to…** and select a tab to replace its text. Editing a pitch changes the audience for the chosen product. Each of the 16 product IDs has its own phone behavior. Use the button at the bottom to confirm your choice. **Esc** discards your edits.

Pulse uses keywords in your pitch to choose a group of 25 testers and suggest a design change. For example, mention “one hand” and Pulse will ask you to put the button within thumb reach. This runs locally. With a pitch saved, earn **$150 at launch** if at least 20 of those 25 testers and 50 of all 100 testers finish the task.

To switch projects, finish any current task, choose another tab and confirm **Pivot** or **Resume**. Switching costs no cash or time. Only the active project's customers pay subscriptions and count toward valuation. Switch back to recover the paused project's customers, decisions, draft and live app. All 16 projects share the company name, cash, day, capacity, team, project points and history.

## Grow the company

The first three releases unlock markets of 20, 500 and 200,000 customers. After launching, open **Project** to see your growth (**2**) and expansion (**3**) choices. Choose **Company → Freelance** (**4**) when cash runs low. Review the finish time and cash balance before starting a task.

![Project with four measured results and a suggestion to sketch version two](docs/focused-project.jpg)

| Company | Starting cash | Grow | Expand | Expand at | Demand bonus |
| --- | ---: | --- | --- | ---: | --- |
| Foundation model lab | $2,000 | Run benchmark | Reserve GPUs | 80% full | +50% at a live design score of 80 or higher |
| Voice AI | $2,850 | Cast a demo | License voices | 65% full | +50% before noon |
| AI film studio | $3,300 | Screen a reel | Book render time | 75% full | +100% with social trials waiting |
| Sketch to app | $1,500 | Share a template | Train organizers | 55% full | +60% on the first share each day |
| AI workforce | $1,750 | Clear a backlog | Staff night shift | 70% full | +100% from 17:00 |
| Agent testing | $2,400 | Audit a checkout | Add test rigs | 60% full | +30% from v2 |
| Robot skills | $5,200 | Demo a robot | Equip a line | 80% full | +75% with an AI agent on Operations |
| Orbital compute | $7,600 | Scan new sites | Lease orbital GPUs | 75% full | +100% on even days |

**Book early.** The expansion button shows how many customers you need. While the demand bonus in the table is active, you need half as many, rounded up. With four slots, Voice AI can license more voices at two customers before noon or three later. Start before noon and you keep the booking even if the task finishes afterward.

**Pay as you grow.** Once all four starting slots fill, Sketch to app can pay $14 per extra club up to nine clubs total. Agent testing can pay $17 per extra team up to eight teams. After that you need a batch. A new market gives you another allowance once you’ve built enough capacity to serve the previous market. Extra releases in the same market keep the same limit.

Operating costs vary by product. First Proof starts at $24 a day for a developer, of which $15 goes to compute. At $9 left per account, it needs 28 developers to cover the $250 daily bills before payroll and rent. Pocket Draft charges $11 with $1 of hosting and breaks even at 25 clubs. Classic plans start at $10 with no additional per-account expense. Check the company log for terms and **End day** for the actual cost after renewals. Weekly renewals include plan changes and cancellations. Each current customer adds $5,000 to private valuation. Reach 200,000 customers on one project to become a unicorn. Run out of cash and the company closes.

## Grow your audience

Tap **Followers**, press **B** at the desk or open **Company → Audience & events**. Try **Record a guest episode** on day one. Choose a story, demo or evidence, then decide who should hear it. The five fictional channels have distinct audiences. After shipping, select **Choose launch channels** or **Announce update**. The latest unannounced release is also available in Audience.

Publish a [company launch](docs/company-post.jpg) that tells customers what they can do, then repost it as the founder with your own perspective. Each account gets its own followers and one regular post per day. A release, admission or Demo Day gets one original announcement across both accounts. [Try a launch sequence](docs/career.md#practice-a-launch).

![Founder guest episode in the podcast studio](docs/podcast.jpg)

- Use **Enter** in Audience for a regular post, **1** for a podcast, **2** for dinner and **3** for a hackathon. In the composer, **F** selects the founder and **C** selects the company when available. **1–5** toggle channels, **Enter** confirms and **Esc** cancels. Press **R** on a company post’s results to preview a personal repost. **Space** skips a scene after confirmation.
- Try a demo on Launch List, then a technical result on Builder Forum. Sharing on several channels splits your effort. Posting consistently builds skill and can earn a creator repost. Repeating one format tires readers.
- Views can become trials for a live product. Sleep, then check **Metrics** for activation and retention. Events bring guests and introductions to other founders. Your personal following and introductions carry over to your next venture. Each new company starts with its own audience.
- All accounts and posts are simulated locally. Change [platforms and reposts](custom/PUBLICITY.txt), [post templates, guests, event terms and stage objects](custom/APPEARANCES.txt) in the ZIP.

For a two-day challenge, import **Launch Week.zip** with **K**. On a fresh save, press **B → Host a demo dinner**, pick **Demo Room** alone and choose **Story**. Sleep. On day two, sponsor **Second Day Sprint** in **Demo Room** with **Proof** before posting anything else. A creator will share it. This pack also offers a $50,000 self-funded investment pool after an exit.

## Build a career

Press **V** at the desk or open **Investors → Career & exits**. The [career guide](docs/career.md) covers the research, formulas and game rules behind each decision.

- **Company** shows time-limited offers once you ship v2 and reach 25 paying customers. If work is in progress, **Finish task & review** advances to its scheduled end. Resolve any launch or customer choice and the offer reopens. Compare the payouts, then select **Review sale → Sign and exit** or **Decline offer → Confirm decline**. On the final day, respond before going to sleep.
- At $1B, choose **Keep growing**. Ship v4 to reach up to a million customers, sell privately or take the company public once seven-day retention reaches 30%. The IPO funds the business. After a three-day lockup you can sell the original shareholders’ stake.
- After an exit, open **Founders** to meet over coffee, lunch, a video call or at your investment office. Ask about the pitch, invest personally, write a fund check or pass.
- **Portfolio → Review invitation** lets you [join another manager’s fund](docs/career.md#join-someone-elses-fund) as a limited partner (LP). After your first exit, Marina offers a $15,000 commitment from personal cash. Decide within three days. Results arrive after three and six days. The manager shares in profits, and you can lose money.
- You can also **manage your own fund** in **Portfolio**. Start a $100,000 independent fund after an exit or raise a $1 million fund after a qualifying exit or profitable angel deal. Choose one to manage per career. Rent an office, hire an analyst, scout or operator and track payments to you and your partners. [Customize investing](custom/CAREER.txt) in the ZIP.

![A founder pitching at the investment office](docs/fund-office.jpg)
- Choose **Next day** to keep investing between companies. **Start company** keeps your identity, city, track record, fund and investments in this save. Returning capital can make the next raise easier.

The [ZIP guide](docs/packs.md) explains how to tailor buyers, IPO terms, fund economics, founder conversations and the overnight screen.

## Choose a growth strategy

In the AI collection, your first customer can bring cash, project points or trial users. Trial users arrive the next time that product is active overnight. You need capacity for them to become paying customers. At 25 customers, choose a fee or a partnership for extra demand. At 500 and 10,000, weigh cash against additional capacity.

At 25 customers on the first two classic paths, choose how to grow. A campus challenge or concert ticket promotion increases demand by 50%. Each app also has a second option.

- **AI game planner** can host recurring meetups. These bring in 20% more groups, rounded up, on days when you skip starting a game. Market and court limits apply.
- **AI ride pooling** can partner with drivers to save 20% of the base price on recruiting drivers. This combines with Operations discounts for up to 50% off.

## Hire people and choose a workplace

![Three people working at a private office in Solo Founder](docs/workplace.jpg)

On the startup screen, press **P** and pick **Take the tram** or **Drive a car** before choosing **Hybrid** or **In person**. Choose **Remote** to work from home. The first office day includes a desk at Coworking Space. At your desk, open **Team → People & hiring** or press **P** for **Team**, **Hire**, **Workspace** and **World**. An interface pack can reassign the key.

- Hire up to four humans per city. Compare [candidate portraits and skills](docs/hiring.jpg). Engineering, design, growth and customer success influence product results in addition to each hire’s daily job. Pay a hiring fee now and a salary each day. Check the total including rent before hiring.
- Book an hour with one person each day. Start from 08:00 through 16:00. Video works anywhere. Meet face to face on office days for an extra project point up to the cap.
- Switch policy, rent shared desks or move to a private office before 17:00. Hybrid teams meet on days 1, 3 and 5 of a five-day cycle. Change transport in **People → Workspace**. Pick before leaving home to change today’s trip. Later changes apply on your next office day.
- At 07:00 the founder wakes, says it’s time for work and walks to the front door. Watch the 07:30 trip to work, leave for the gym at 17:00 and return through the same door after your workout. Travel is automatic. Press **C** while traveling to switch between third person and first person. The save remembers that choice.
- Before noon, open **Team → People & hiring** and choose **Team table** or **Eat outside**. The choice carries over to future office days. Select **Coffee at The Terrace** under a teammate to take your in-person meeting outside. The hour includes the walk both ways. See [the full route and times](docs/workplace.md#an-office-day).
- On the evening report, choose **Night shift** or press **A** to change agent assignments. Return with **Esc** to see tomorrow's projected cash. Human work and expenses settle alongside overnight jobs once at dawn.

![Coffee with Mara on the terrace](docs/coffee.jpg)

Pivots keep your staff. A new venture starts with a fresh team and a new choice of policy. See the [workplace guide](docs/workplace.md) for the economics, research and ZIP settings.

### Open your headquarters

Launch a product and hire two people in the same city. In that city, go to **Team → Workspace → Open HQ**. The five-seat floor costs $600 to set up. Rent starts at a base of $65 per day and varies by city. It gives you one extra project point per staffed office day. [Compare leases and learn how to relocate](docs/workplace.md#your-own-headquarters).

![A custom logo on the headquarters wall](docs/headquarters.jpg)

You can use **Draw logo** in Workspace from day one. Draw a mark and choose **Use logo** to put it on the office wall and on your jet. You can also [include your own artwork in a ZIP](docs/packs.md#brand-your-headquarters-and-flights).

### Choose three offices from nine cities

Open **Team → Offices & events** or press **P**, then **4** for **World**. Select a pin and choose **Open office**. Your founder stays put until you choose **Visit** or **Visit & hire**. Local teams have their own candidates, policies and rent. Everyone works on the same product.

Each company has **three office slots**. Shared desks, private rooms and HQ each occupy one slot per city, including hybrid offices. You can visit and hire remotely in all nine cities. Upgrading a lease in place keeps its slot. To free one, visit a branch and choose **Team → Workspace → Remote**. The team stays on payroll and today's committed rent still applies. Pivots keep leases. A new venture gets a fresh choice.

![Comparing Tokyo with San Francisco and London already open](docs/global-offices.jpg)

Once you launch, a staffed office gets a local benefit on days its employees work on site. For example, Tokyo adds three project points, London brings in $88 of client fees and Stockholm adds seven percentage points to seven-day retention. [Compare all nine cities](docs/workplace.md#build-a-network). To change the limit, rates or bonuses, edit [workplace.json](custom/WORKPLACE.txt) or try [the two-office example](docs/packs.md#set-the-office-limit).

**World → Events** lets you host a global video call, toast a launch on the rooftop or take the team to Hawaii. Pick a goal for the event. Release planning saves money on the next launch. Customer care improves retention for new users. See [costs, unlocks and a walkthrough](docs/workplace.md#build-a-network).

The plane flies between cities and both ways on a Hawaii retreat. **Settings → Camera motion → Off** skips the flights.

![The same company logo on a jet flying to the retreat](docs/flight.jpg)

## Meet your AI agents

Choose **Team → AI agents** or press **A** to visit the offices. Switch offices with the tabs or **Q** and **E**. Select a portrait or desk, or press **1–6** for a teammate in the current office.

| Office | Teammates |
| --- | --- |
| Local AI | Pulse, Bruna, Athina, G, Glowbi, Luiza |
| [Remote OSS · Grok Bot](docs/remote.jpg) | Herakles, Calliope, Aristotle, Fernanda |
| [ChatGPT Dots](docs/dots.jpg) | Jessica, Gilberto |

A green dot marks a hired teammate. Select a portrait to see the tool and, for local teammates, the computer or operating system. Glowbi and Luiza use [Grok Build](https://grok.com/news/cursor-is-now-grok-build). These details identify the simulated characters. The game has no connection to your machines.

Pulse starts idle. You can hire anyone next. The one-time fee depends on team size. Your first hire costs $1,200, your second costs $12,000 and each subsequent hire costs $12,000 more, up to $120,000. Keep a positive cash balance after hiring.

Drag to orbit and scroll to zoom. **C** resets the office view and **Esc** returns to the studio. In the studio, **C** switches cameras. Choose **Game menu → Hide controls** or press **H** to hide the controls and watch the day unfold. Drag to orbit, then tap anywhere or press **H** to restore the controls.

![Assigning a daily job in a 3D office](docs/agents.jpg)

## Delegate daily jobs

Select a teammate and choose a job. You can change jobs for free or choose **Idle** to pause someone's work. Up to four teammates can share each active job. The game simulates all jobs locally. It uses no AI accounts or credits.

| Teammates on the job | Contract income | Growth | Operations discount |
| --- | --- | --- | --- |
| 1 | 1× | 25% | 0% |
| 2 | 1.75× | 40% | 10% |
| 3 | 2.25× | 50% | 20% |
| 4 | 2.5× | 60% | 30% |

- **Contract** earns $150 plus $2 per active customer each day, multiplied by the rate above and rounded to the nearest dollar. Assign Pulse here while you work on the first release.
- **Growth** brings in a percentage of your active customer count each day, rounded up. New customers must fit within the current market and available capacity.
- **Operations** buys the next batch of capacity when at least 80% of slots are full, provided the market allows expansion and you have at least $250 left after the purchase. Discounts also apply when you expand yourself.

## Watch team meetings

![Pulse and Bruna meeting in the office](docs/meeting.jpg)

Pulse welcomes each hire in the office and earns **2 project points**. If at least two teammates have jobs, a pair meets each day on the studio monitor. The pair rotates across offices and earns **2 points** for matching jobs or **3** for different jobs.

Each point saves **$10** on your next launch, up to 10 points or $100. A launch uses the points you had when it started. You keep any new points earned while the release was in progress. Press **M** in the studio or office to replay the latest meeting with its day number. Press **M** again to skip it. Replays never award extra points.

## Run and build

Open [project.godot](project.godot) in Godot 4.7.2 and press **F5**, or run these commands from this folder.

```sh
godot --headless --path . --import
godot --path .
```

For exports, install Python 3 and the matching Godot export templates. Set `GODOT` to the editor executable if it is outside your path and the standard macOS location.

```sh
python3 build.py
python3 -m http.server 5187 --bind 127.0.0.1 --directory dist
```

Open [the local game](http://127.0.0.1:5187/) in a WebGL 2 browser. For offline play, run `python3 build.py --portable` and open `dist/Solo Founder.html` directly. On macOS, `python3 build.py --macos` creates `build/Solo Founder.app` with an ad hoc signature for local play.

Each build writes eleven ZIPs to `dist/`. **Solo Founder Starter** contains templates and guides. **First Light**, **Tokyo After Hours** and **Aegean Studio** show alternate settings. **Cat Founder**, **Dragon Founder** and **Studio Makeover** show physical character changes. **Motion Studio** adds workouts, gestures and moving objects. **Midnight Studio** changes the interface. **Athens Founders** changes gameplay and accelerator terms. **Launch Week** changes channel and fund rules, events and guests. To create just the packs with Python 3, run `python3 build.py --packs-only`.

## Saves

**Continue** lists your companies. Version 8 saves keep the clock, any task in progress and its start time, investor conversations, signed rounds, product usage history, all 16 pitches, the active project and up to 15 paused projects, pending referrals and grant receipts, each project's draft and live drawing, all 12 teammates' assignments, project points and the latest meeting. Older saves upgrade automatically on the next save.

- Version 1 keeps your company progress and starts with empty sketches and Pulse idle.
- Version 2 keeps both sketches and transfers the three original job slots to Pulse, Bruna and Athina in order. The other nine teammates are available to hire.
- Version 3 keeps all 12 job slots. Versions 1–3 resume as bakery companies with no project points or meeting history.
- Version 4 keeps the chosen startup, points and meeting. The meeting belongs to that startup. Versions 1–4 start with empty pitches and no paused project.
- Version 5 keeps the original pitches, active project, any paused project and meetings. In an older save, choose **Use preset** to fill an empty pitch.
- Version 6 retains all eight projects. For versions 1–6, each completed week becomes one game day. Your first morning starts at 07:00 with 100% ownership and a fresh usage history.
- Version 7 retains the time of day and funding history. You resume with no task in progress.
- Version 8 also stores the city, acquisition talks, IPO, completed exits, personal cash, investments and fund in the same slot. Older saves that lack these fields use the active pack's default city and start with no past exits. The workplace and network records keep local contracts, policies, leases and meeting counts. The gatherings record keeps cooldowns, celebrated milestones and temporary retention benefits. Companies without one continue at home with no new expenses.

Version 8 also keeps product priorities, trial outcomes, seven-day billing periods and earlier customer peaks for each venture. Older saves retain usage history. New metrics begin when the first eligible group closes.

Saves remember your chosen path, each product’s open case and its deadline. A fresh venture gets its own starting cash and cases. Personal investments, LP invitations and pending payouts follow the founder across ventures.

If you load an older save with one social profile, your existing followers stay with the founder. The company starts with zero followers.

The optional accelerator record in version 8 keeps the application, agreed terms, reminders, mentoring progress and up to 12 acceptance photos across ventures. Old companies start with no accelerator investment.

Saves stay on your device.

- Desktop saves use `user://companies.json` in Godot's user data folder.
- Browsers use `localStorage` under `solo-founder.companies.v1`. Reuse the same browser, address and port. Clearing site data removes saves. Offline file storage depends on the browser and file location.

The active ZIP stays separate from company progress in `user://custom-pack.zip` on desktop or `solo-founder.pack.v1` in browser storage. A change is temporary if storage is full or blocked. Only one pack is active. Saved names, pitches, drawings, finances, assignments, task times and historical logs remain in each company. A restored company can still contain text from when it was created.

## Tests

```sh
godot --headless --path . --script res://tests/test_startup.gd
godot --headless --path . --script res://tests/test_ventures.gd
godot --headless --path . --script res://tests/test_frontier_phone.gd
godot --headless --path . --script res://tests/test_requests.gd
godot --headless --path . --script res://tests/test_design.gd
godot --headless --path . --script res://tests/test_venture_phone.gd
godot --headless --path . --script res://tests/test_company.gd
godot --headless --path . --script res://tests/test_founder_goals.gd
godot --headless --path . --script res://tests/test_goals_view.gd
godot --headless --path . --script res://tests/test_founder_journal.gd
godot --headless --path . --script res://tests/test_campaign_ui.gd
godot --headless --path . --script res://tests/test_office.gd
godot --headless --path . --script res://tests/test_day.gd
godot --headless --path . --script res://tests/test_day_scene.gd
godot --headless --path . --script res://tests/test_funding.gd
godot --headless --path . --script res://tests/test_accelerator.gd
godot --headless --path . --script res://tests/test_batch_launch.gd
godot --headless --path . --script res://tests/test_program_catalog.gd
godot --headless --path . --script res://tests/test_acceptance_photo.gd
godot --headless --path . --script res://tests/test_programs.gd
godot --headless --path . --script res://tests/test_office_break.gd
godot --headless --path . --script res://tests/test_office_day.gd
godot --headless --path . --script res://tests/test_front_door.gd
godot --headless --path . --script res://tests/test_commute.gd
godot --headless --path . --script res://tests/test_car_space.gd
godot --headless --path . --script res://tests/test_transit_space.gd
godot --headless --path . --script res://tests/test_cafe_space.gd
godot --headless --path . --script res://tests/test_gym_space.gd
godot --headless --path . --script res://tests/test_career.gd
godot --headless --path . --script res://tests/test_career_ui.gd
godot --headless --path . --script res://tests/test_fund_operations.gd
godot --headless --path . --script res://tests/test_fund_view.gd
godot --headless --path . --script res://tests/test_lp_invitations.gd
godot --headless --path . --script res://tests/test_publicity.gd
godot --headless --path . --script res://tests/test_appearances.gd
godot --headless --path . --script res://tests/test_campaign_view.gd
godot --headless --path . --script res://tests/test_encounter_space.gd
godot --headless --path . --script res://tests/test_workforce.gd
godot --headless --path . --script res://tests/test_workplace_view.gd
godot --headless --path . --script res://tests/test_office_network.gd
godot --headless --path . --script res://tests/test_regional_hiring.gd
godot --headless --path . --script res://tests/test_headquarters.gd
godot --headless --path . --script res://tests/test_hq_floor.gd
godot --headless --path . --script res://tests/test_hq_logo.gd
godot --headless --path . --script res://tests/test_flight_space.gd
godot --headless --path . --script res://tests/test_flights.gd
godot --headless --path . --script res://tests/test_office_map.gd
godot --headless --path . --script res://tests/test_gatherings.gd
godot --headless --path . --script res://tests/test_gathering_space.gd
godot --headless --path . --script res://tests/test_all_hands.gd
godot --headless --path . --script res://tests/test_world_view.gd
godot --headless --path . --script res://tests/test_product_metrics.gd
godot --headless --path . --script res://tests/test_product_view.gd
godot --headless --path . --script res://tests/test_work_space.gd
godot --headless --path . --script res://tests/test_people.gd
godot --headless --path . --script res://tests/test_locations.gd
python3 build.py --packs-only
godot --headless --path . --script res://tools/check_pack.gd -- "dist/Athens Founders.zip"
godot --headless --path . --script res://tests/test_gameplay_pack.gd
godot --headless --path . --script res://tests/test_office_pack.gd
godot --headless --path . --script res://tests/test_presentation.gd
godot --headless --path . --script res://tests/test_pack_archive.gd
godot --headless --path . --script res://tests/test_custom_scene.gd
godot --headless --path . --script res://tests/test_custom_story.gd
godot --headless --path . --script res://tests/test_packs.gd
godot --headless --path . --script res://tests/test_pack_fonts.gd
godot --headless --path . --script res://tests/test_opening.gd
godot --headless --path . --script res://tests/test_studio_dock.gd
godot --headless --path . --script res://tests/test_action_bar.gd
godot --headless --path . --script res://tests/test_interface.gd
godot --headless --path . --script res://tests/test_makeover.gd
godot --headless --path . --script res://tests/test_model_packs.gd
godot --headless --path . --script res://tests/test_avatars.gd
godot --headless --path . --script res://tests/test_furniture.gd
godot --headless --path . --script res://tests/test_meal.gd
godot --headless --path . --script res://tests/test_atelier.gd
godot --headless --path . --script res://tests/test_motion.gd
godot --headless --path . --script res://tests/test_object_motion.gd
godot --headless --path . --script res://tests/test_team_motion.gd
godot --headless --path . --script res://tests/test_loft_map.gd
godot --headless --path . --script res://tests/test_walk.gd
```

For the browser test, leave the server running and use another terminal with Node.js, Playwright and Chromium installed. Set `PLAYWRIGHT_MODULE` to an existing installation if needed and `SCREENSHOTS` to a directory to capture images.

```sh
BASE_URL=http://127.0.0.1:5187 node tests/game.cjs --desk
BASE_URL=http://127.0.0.1:5187 node tests/game.cjs --stories
BASE_URL=http://127.0.0.1:5187 node tests/game.cjs --venture
BASE_URL=http://127.0.0.1:5187 node tests/game.cjs
python3 build.py --portable
node tests/packs.cjs
node tests/career.cjs
node tests/interface.cjs
node tests/workplace.cjs
node tests/workplace.cjs --world
node tests/workplace.cjs --cities
node tests/programs.cjs
```

## Source guide

- [Starter templates](custom/) and [examples](examples/) define game content. [ZIP reader](pack_archive.gd), [validation](custom_pack.gd), [storage](pack_io.gd) and [preview](custom_view.gd) handle imported packs.
- [Gameplay rules](gameplay_rules.gd) validate schedules, pricing, challenges and user-defined [activities](activities.gd). The [command-line validator](tools/check_pack.gd) checks packs without installing them.
- [UI rules](ui_rules.gd) validate [interface settings](custom/ui.json). [Fonts](pack_fonts.gd) and [colors](ui_skin.gd) feed [shared controls](controls.gd). [Layout](ui_layout.gd) styles and places buttons, the [action bar](action_bar.gd) arranges tasks and the [preview](ui_preview.gd) uses a temporary company.
- [Model rules](model_rules.gd) check parts and placements, [model assembly](model_kit.gd) builds the geometry and the [character rig](avatar_rig.gd) animates the [models](custom/models/).
- [Animation rules](motion_rules.gd) validate [clips and events](custom/animations.json). [Motion](motion.gd) samples poses, [moving parts](moving_parts.gd) animate objects and [the preview player](motion_preview.gd) controls playback.
- [main.gd](main.gd) connects [menus](ui.gd), [company rules](company.gd) and [saves](saves.gd).
- [Founder goals](founder_goals.gd) suggest next steps in the [goals panel](goals_view.gd). The [founder journal](founder_journal.gd) tracks opening cash, offers, deadlines and case rewards.
- [Career rules](career.gd) and [outside funds](lp_invitations.gd) calculate offers, payouts and investment returns. The [career screen](career_view.gd) presents terms, conversations and confirmations.
- [Program validation](program_rules.gd), the [accelerator simulation](accelerator.gd) and [program screen](program_view.gd) handle admissions, office hours and [Demo Day](demo_stage.gd). The [album](acceptance_photo.gd) renders the [sign and team](acceptance_shot.gd) from saved details.
- The [studio dock](studio_dock.gd) opens the [task list](task_picker.gd) with the same quotes used in the task preview. [Business rules](business.gd) validate each venture’s [actions](custom/business.json).
- [Product metrics](product_metrics.gd) computes skill bonuses, trial forecasts and renewals. The [metrics panel](product_view.gd) reads these results and the signup groups in [audience.gd](audience.gd).
- [Office day](office_day.gd) uses the saved company clock to schedule each leg. [Transit](transit_space.gd), [outdoor tables](cafe_space.gd) and [the gym](gym_space.gd) share the workplace viewport. [Office settings](custom/OFFICE.txt) describe route customization.
- [Headquarters](hq_floor.gd) and the [aircraft](flight_space.gd) share the [company logo](hq_logo.gd). [Flight view](flight_view.gd) animates the [route](flight_map.gd) independently of the simulation clock.
- [Office network](office_network.gd) combines local ledgers. [World](world_view.gd) hosts the [map](office_map.gd) and [event choices](gatherings.gd). The game presents [video meetings](all_hands.gd) and [physical celebrations](gathering_space.gd) on the game clock.
- [Workforce](workforce.gd) calculates employment, workspace and meeting outcomes. The [People menu](workplace_view.gd) quotes decisions and the [stage](workplace_stage.gd) shows the [3D team](work_space.gd) on a [coworking floor](work_floor.gd) or a video call.
- [Locations](locations.gd) choose the window view and [lunch](lunch.gd). The [night screen](night_view.gd) follows the saved clock through the transition to morning.
- [day_clock.gd](day_clock.gd) drives the [studio controls](day_hud.gd), [founder routine](routine.gd) and lighting. [audience.gd](audience.gd) models user cohorts and [funding.gd](funding.gd) evaluates pitches and records signed rounds.
- [opening.gd](opening.gd) uses the [startup catalog](startups.gd) for selection and the prologue. [brainstorm.gd](brainstorm.gd) uses [hypothesis.gd](hypothesis.gd) for suggestions, audience selection and feedback. [Investor requests](requests.gd) track grant eligibility and receipts. [Business rules](business.gd) set daily prices and operating expenses.
- [sketchbook.gd](sketchbook.gd) connects [drawing](sketch_pad.gd) to [recognition and customer tests](design.gd). [sketch_phone.gd](sketch_phone.gd) handles shared phone controls for [eight AI prototypes](frontier_phone.gd), [six classic startup demos](venture_phone.gd), [bakery pickup](prototype.gd) and [AI Spanish tutor](flashcards.gd).
- [Loft map](loft_map.gd) finds routes and tests collisions. [Walking](loft_walk.gd) runs movement and interactions. [Walking controls](walk_view.gd) show destinations and nearby actions.
- [The office day](office_day.gd) schedules each trip. [Front entry](front_entry.gd) connects the bed and [door](front_door.gd). [The workplace stage](workplace_stage.gd) switches between the [car](car_space.gd), [tram and walks](transit_space.gd), [café](cafe_space.gd), office and [gym](gym_space.gd).
- [studio.gd](studio.gd) manages the studio cameras. [agent_office.gd](agent_office.gd) builds the offices using [teammate.gd](teammate.gd) and [team_desk.gd](team_desk.gd).
- [team.gd](team.gd) lists the teammates, portraits and offices. [team_view.gd](team_view.gd) handles the team interface and [meeting_view.gd](meeting_view.gd) presents the latest conversation. [Art notes](ART.md) cover the assets.
