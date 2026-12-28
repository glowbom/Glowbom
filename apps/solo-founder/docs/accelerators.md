# Accelerators

Open **Investors → Accelerators**, the game menu or **G** at the desk. You can apply before you meet every target. The committee looks at your company on the morning of the decision. Your application shows how you measure up today.

![Four programs offered to a new founder](accelerators.jpg)

## Choose a built-in program

| Program | Investment | Stake | Review | Program length | How to qualify |
| --- | ---: | ---: | ---: | ---: | --- |
| The Academy | $10,000 | 7% | 3 nights | 6 days | Ship v2, reach 25 paying customers and earn a score of at least 80. |
| Gaming Accelerator | $6,000 | 6% | 2 nights | 5 days | Launch the game planner, highlights, fleet or fire watch app with at least two paying customers and a score of 65. |
| The Hacker Residency | $5,000 | 5% | 2 nights | 5 days | Score at least 75, bring on an engineer such as G, Glowbi or Mara, or have prior investor returns. |
| One Desk Fellowship | $2,500 | 4% | 1 night | 4 days | Assign an AI job or launch. Stay solo through acceptance. |

The figures are fictional. The same investment buys more time for a small software startup than a lab with high compute costs. There is one seat per venture. Apply before raising an angel round. Open applications, offers and active programs pause angel fundraising. If you pivot before signing, you withdraw the application. After signing, you can change your product or hire people and keep the agreement.

## Try a first run

1. On day one, stay solo. Press **A** and give Pulse a **Contract** job. Press **Esc**, then **G**. Select **One Desk Fellowship → Send application**. Keep building until bedtime.
2. Sleep. If you made no other purchases or sales and worked from home, you wake with $1,900. An admission offer opens automatically. You can close it and press **G** to review the terms again. You have two days including today to answer. Signing adds $2,500 and leaves you with 96% of the company. Declining or waiting out the offer preserves your ownership.
3. Choose **Save PNG** to keep a 1440 × 900 print. You can also [announce the admission](career.md#practice-a-launch) to your followers from the photo. Close the photo, choose **Product critique → Call mentor** and spend one game hour learning about user testing. **T** advances to the end of the call. The five project points can save you $50 on a release.
4. Draw and launch a product. On another day, call the customer mentor or the finance mentor. Customer discovery can bring in users up to your current market and server limits. If there is no room you earn a $160 research fee. Runway planning earns a $400 vendor rebate.
5. Open **Choose task → Prepare for Demo Day** to check your progress. Once you have two sessions and at least one paying customer, the program opens automatically. Choose **Preview Demo Day**. Tap your app to rehearse with the current published design. Your own pitch and metrics appear beside it. Rehearsing is free. **Present · Angel** ends the program and starts an investor review. The button uses the name of your first funding round. Check **Investors** after sleeping. The result depends on your product and the funding environment. After presenting, you can share a Demo Day announcement independently of your release posts.

![A timed office hour with the product mentor](office-hours.jpg)

![Completed milestones and the Preview Demo Day button](demo-prep.jpg)

![Trying the app and reviewing customer numbers at Demo Day](demo-day.jpg)

The built-in programs offer one session per day. Each topic pays once. The acceptance day counts toward the program length. Watch for reminders about required lessons and the last day. If sleep would cost you your place or your chance to present, the game asks you to review the deadline or sleep anyway. If you miss Demo Day the investment and equity stay in place. A subsequent investment dilutes existing holders. The accelerator's check counts toward capital returned at exit.

## Photos and custom packs

Reopen **Acceptance photos** in the program or **Career → Company**. The album follows the founder through the last 12 admissions, including earlier companies. The game stores the sign, company, day and people present at acceptance. It renders each print with the currently installed character models and fonts. Save a PNG to preserve a particular look. A custom desk frame takes precedence over the default souvenir.

### Create a six-week program

Download the starter ZIP with **K**. A complete example called **Field Notes** is in [PROGRAMS.txt](../custom/PROGRAMS.txt). Copy its JSON into [programs.json](../custom/programs.json) to try it alone, or ask ChatGPT to add it to your current catalog.

> Add Field Notes as a fifth program. Offer $50,000 for 6% over six weeks. Give applicants two nights to qualify and five days to accept. Keep the original programs and mentors. Put the two new lessons inside Field Notes, and hold Demo Day on a rooftop in my city.

Import the reply. Choose **Preview interface → Programs** to check the directory. After applying the ZIP, press **G** before your first angel round. The Field Notes example accepts solo applicants with an assigned AI agent or a release scoring at least 65. It offers two sessions a day. Demo Day opens on the seventh program day and requires both lessons, a live release scoring at least 55 and four paying customers.

Presenting in this example earns $800 and up to two project points. A ten-point bonus helps the release clear the score threshold for the first investor review. Your published score stays the same. Investors still check the other criteria in [gameplay.json](../custom/gameplay.json).

### Customize admissions and the stage

| File | What you can change |
| --- | --- |
| [programs.json](../custom/programs.json) | Create 1–16 programs with a shared curriculum or their own 1–24 lessons. Set check size, stake, response window, duration, sessions per day, lesson length, mentors, rewards and graduation rules. |
| [office.json](../custom/office.json) | Change the four mentor appearances. A lesson’s `mentor.id` chooses a look, starting at zero. |
| [presentation.json](../custom/presentation.json) | Match a badge number to an included image, style the acceptance print, and stage the pitch with your own skyline, lectern, sign, lighting and camera. See [PRESENTATION.txt](../custom/PRESENTATION.txt). |

Use `tracks` and `solo` to restrict applications. The committee checks `requirements` on review morning. Each object describes one way in. Meet every condition in one object to qualify. Available conditions include usage, retention, revenue, score, releases, paid customers, staffing, assigned AI jobs, work policy and prior investor returns.

For a pitch before launch, set `demo.version`, `demo.customers` and `demo.score` to zero. Rehearsal then shows your pitch alone until you ship. Set `demo.introduction` to false and `demo.bonus` to zero for a program that graduates founders without investor outreach.

Applying locks the terms, lessons, mentor identities and deadlines for that application, even if a later ZIP removes the program. New visuals follow the active pack. The game stores company progress separately from ZIPs. All meetings and investments happen locally in the simulation.

## Design references

The individual mentoring sessions and presentation to investors draw on how [Y Combinator describes a batch](https://www.ycombinator.com/about.html). The sector program draws on [the history of Speedrun](https://a16z.com/meet-the-new-a16z-speedrun/). The game uses original settings, signs and deal terms. No real institution receives a pitch, makes an investment or endorses a player.

## Name review

Preliminary United States screen on December 27, 2026. The search covered these proposed in-game labels and selected variants. It did not cover every state, other territories, logos, phonetic equivalents or all unregistered uses. A name match alone does not establish infringement. Similarity and the relationship between goods and services both matter. See the [USPTO explanation of confusion](https://www.uspto.gov/trademarks/search/likelihood-confusion) and [clearance checklist](https://www.uspto.gov/trademarks/search/comprehensive-clearance-search-similar-trademarks).

| Label | Findings and recommendation |
| --- | --- |
| The Academy | Highest review priority. Five live exact registrations appeared, including [education, serial 99385638](https://tsdr.uspto.gov/#caseNumber=99385638&caseSearchType=US_APPLICATION&caseType=DEFAULT&searchType=statusSearch) and [recorded media, serial 90390045](https://tsdr.uspto.gov/#caseNumber=90390045&caseSearchType=US_APPLICATION&caseType=DEFAULT&searchType=statusSearch). The other serials were 86666947, 75267223 and 97166084. A game already uses the longer title [The Academy: The First Riddle](https://apps.apple.com/us/app/the-academy-the-first-riddle/id1470125745). A [San Francisco school](https://theacademysf.com/press) uses Academy in a startup education context. Keep the label inside the story and review it before public release. |
| The Startup Academy | The longer alternative also overlaps existing language. [Virtual Assistant Startup Academy, serial 97482638](https://tsdr.uspto.gov/#caseNumber=97482638&caseSearchType=US_APPLICATION&caseType=DEFAULT&searchType=statusSearch) appeared in training. The game uses the shorter approved option. |
| Gaming Accelerator | No matching live phrase returned in the search below. [Arsenalet](https://www.arsenalet.dk/gaming-accelerator) uses this description for a real program. Avoid its visual identity or any suggestion of affiliation. |
| The Hacker Residency | No matching live phrase returned. There is close real-world use in startup education, including [Hacker Residency Group](https://www.hackerresidencygroup.com/) and [Hacker Residency Da Nang](https://www.datahouse.com/hacker-residency-danang/). Review this name before release. |
| One Desk Fellowship | No matching full phrase surfaced in the live search or targeted web search. Shorter terms appeared in ONEDESK for cleaning and ONE DESK FITS ALL for office leasing. Keep the full name. |
| Coworking Space | Use descriptively for the venue. Three live composite names included the phrase, EVA BEAUTY COWORKING SPACE & EVENTS (98809528), BRONX COWORKING SPACE (87507225) and FLOURISH COWORKING SPACE (99709619). The game uses original typography and room design. |

These are the queries used in [USPTO Trademark Search](https://tmsearch.uspto.gov/search/search-information). Results can change. Repeat them and review individual records and common-law uses with trademark counsel before commercial branding.

```text
FM:"the academy" AND LD:true
CM:("one desk fellowship" OR "hacker residency" OR "gaming accelerator" OR "startup academy" OR "coworking space") AND LD:true
CM:("one desk" OR "onedesk" OR "hacker residence" OR "game accelerator" OR "start up academy" OR "co working space") AND LD:true
```
