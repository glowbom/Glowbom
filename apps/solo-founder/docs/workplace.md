# People, offices and the night shift

**P** opens work policy during startup selection and **People** at the desk. Inside People, use **1** for Team, **2** for Hire and **3** for Workspace. A custom keyboard layout can remap P at the desk. The toolbar still opens the same screen.

## Try a two-day company

This walkthrough and the tables below use the original roster, prices and working hours.

1. Choose **Hybrid** on the idea screen. Start your company, skip the introduction with **Esc** and press **T** to arrive at Coworking Space at 08:00.
2. Open **People → Hire**. Hire Mara for $320. With two shared desks at $18 each and her $45 salary, your new costs total $81 today. The founder takes a seat too.
3. Choose **In person** beside Mara. In an hour you earn five project points worth $50 toward a release. Press **T** to jump to the end of the meeting. The full hour still passes in the game.
4. At 22:00, open **Night shift**, assign Pulse to **Contract**, then press **Esc**. See the $150 job in the revised forecast. Go to sleep.
5. With no other work or purchases, you wake up with **$1,499**. Day two is remote and shared desks cost nothing. Choose a video call from 08:00, or spend the hour drawing your next release.

![A meeting with the sales lead in a private office](one-on-one.jpg)

## What a hire changes

Every company can run with the founder alone, agents, people or a mix. You draw the product. Agents can take recurring assignments without a salary. Employees charge a hiring fee plus daily pay. Each employee has a specialty and a preferred working arrangement.

![Candidate portraits and skill ratings in People](hiring.jpg)

Open **Hire** to compare engineering, design, growth and customer success scores out of 100. Green numbers show each person's contribution in percentage points before rate caps. The close rate applies only to activated trials. These skill bonuses combine with the daily duties below. Select **Metrics** to [follow the trial groups and their renewals](product-metrics.md).

| Role | Daily benefit | With preferred policy | One-hour meeting |
| --- | --- | --- | --- |
| Engineer | 4 project points | 6 when remote | 4 project points |
| Sales lead | 10% customer growth | 18% in person | 10% growth, at least two where space permits, or $160 before launch or at capacity |
| Designer | 4 percentage points of seven-day retention | 8 when hybrid | $125 and two project points |
| Consultant | $145 client fee | $220 when hybrid | $240 |

All growth stays within the active market and server capacity. Retention applies to the active product's new cohort and tops out at 80%. The project point cap is ten. Each point saves $10 on the next launch. Meeting in person adds a point if there is room. A video call is available under every policy. Meetings pay on completion. A founder can take one meeting each day, starting between 08:00 and 16:00.

![Two remote colleagues on the founder’s monitor](video-call.jpg)

## Office economics

| Workspace | Shared desk per person on office days | Private office every day | Private seats including you |
| --- | ---: | ---: | ---: |
| Coworking Space | $18 | $84 | 5 |
| Red Kite | $22 | $40 | 3 |
| Lantern Yard | $16 | $58 | 4 |

Remote ends the lease. In person requires the team to attend every day. Hybrid uses office days 1, 3 and 5 in a repeating five-day cycle. You start a new office policy at the first shared space if you have no lease. Selecting a venue while remote changes your company to in person.

For a team of three, Red Kite's shared desks cost $66 on an office day. Three hybrid days cost $198. The private room costs $200 over the same five days and $130 less than five full days of shared desks. Hiring a fourth person means finding more room.

Set policy and change staff before 17:00. The company owes the highest rent booked that day and a departing teammate's final salary. Rehiring opens the next day. Workspace shows the rented floor even on a hybrid home day so you can inspect it.

On office days you arrive at 08:00. At noon, your colleagues join you at the office table for the day's local meal. Choose **Walk → Go to → Team** to walk to the meeting space and open People. You can also visit the table, return to your desk or wander. The commute ends a walk at 08:00 or 17:00. You exercise and sleep at home. A remote day keeps your usual loft routine.

![Lunch at the San Francisco office with two colleagues](office-lunch.png)

At closing the game totals employee contributions against the active project and then allocates remaining customer slots to overnight work. Wages, rent, bills, subscriptions and job results settle once at dawn. An unfinished meeting and its start time survive a reload. A pivot keeps the team. After a sale, the next venture receives a fresh roster, a new choice of policy and no old lease.

## Design sources

These prices, working hours, capacity limits and bonuses are game rules. The design draws on three real practices.

- Individual preferences matter. In a randomized trial at one technology company, hybrid work improved retention without a measurable performance penalty. The game gives different teammates different preferred arrangements. The numerical bonuses are fictional. [Bloom, Han and Liang, Nature (2024)](https://pubmed.ncbi.nlm.nih.gov/38867040/)
- Shared access and enclosed team offices serve different commitments. The game compresses those options into a per-person rate and a room rate. [WeWork's guide to office types](https://www.wework.com/ideas/workspace-solutions/a-complete-guide-to-wework-private-offices)
- A meeting needs a purpose. The game shows the agenda, duration and likely result before the founder commits an hour. [GitLab's remote meeting handbook](https://handbook.gitlab.com/handbook/company/culture/all-remote/meetings/)

## Names and customization

The workplace signs use ordinary game typography. The first venue uses the descriptive label **Coworking Space**. See the [preliminary name review](accelerators.md#name-review). The team view uses original game geometry and simulates video calls locally.

### Customize a company in the starter ZIP

- In [workplace.json](../custom/workplace.json), create up to 12 venues and 16 candidates. Set a hiring limit of one to four employees. Give each candidate a title, a duty, output under two working arrangements, pay, a meeting agenda and a reward. Pick the days your hybrid team comes in, the number of meetings per day and the bonus for meeting in person. [WORKPLACE.txt](../custom/WORKPLACE.txt) describes the limits. Existing salaries, agreed lease rates and capacity survive a pack change.
- In [gameplay.json](../custom/gameplay.json), set work and lunch hours, break lengths and meeting durations. Office arrivals, the trip home, the cafeteria and meeting availability follow the new schedule.
- In [office.json](../custom/office.json), design the shared floor and private suite separately. Choose a layout for each team size. Move desks, the meeting point, the lunch table and the walking stops. Change the sign, lights and cameras. Add a model to one venue or replace furniture there without redecorating the AI office.
- Assign each candidate a `look` from 0 to 3. Each entry in `office.staff` controls a body style, five colors, a video background and an optional custom character model. The mentor ID for a topic in [programs.json](../custom/programs.json) selects a separate look from `office.mentors`.

For example, try moving the private office's lunch table to `[0.25, 4.8]`. The seating, plates, lunch camera and walking exit move together. [OFFICE.txt](../custom/OFFICE.txt) has a furniture and lighting example. Preview the pack, inspect both floors and walk to the new table. The importer checks edited layouts for blocked routes, but thin objects and overlapping surfaces still need a visual check.

### Name review

The U.S. naming review was preliminary. A spelling change alone cannot establish clearance. Similarity of sound, appearance, meaning and related goods or services matter. [USPTO guidance](https://www.uspto.gov/trademarks/search/likelihood-confusion)

The Ninth Circuit addressed an artistically relevant fictional venue in a video game in a case with its own facts. Using a name to identify the source of a product raises a separate issue. Keep these names inside the world and review proposed branding before release. [E.S.S. v. Rock Star](https://cdn.ca9.uscourts.gov/datastore/opinions/2008/11/05/0656237.pdf) and [Jack Daniel’s v. VIP Products](https://www.supremecourt.gov/opinions/22pdf/22-148_3e04.pdf)

A web search for a name cannot substitute for checking registered, pending and unregistered marks in the markets where the game will be distributed. [USPTO clearance checklist](https://www.uspto.gov/trademarks/search/comprehensive-clearance-search-similar-trademarks)
