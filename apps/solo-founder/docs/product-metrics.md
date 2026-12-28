# Find the bottleneck in your startup

Open **People → Hire** with **P**, then **2**. Say you have 100 trials. Only 20 people finish the setup, and half of those pay. You can ask for money sooner, hire someone who improves the first experience or leave the team alone and keep the cash. Decide what you expect to change before you spend.

![Hiring screen with portraits, costs, four skill ratings and expected effects](hiring.jpg)

A candidate's skill ratings run from 0 to 100. The green numbers estimate the change to the team's rates **in percentage points** before rounding users and applying limits. Adding 7 percentage points to a 50% rate makes it 57%. Everyone also has a [day job and salary](workplace.md). Check whether the extra subscriptions can cover the payroll.

## Read the four results

Open **Project → Product metrics** or press **Y** at the desk. Select a result or press **1–4** to see what to do next. Open **Details & history** for the forecast and trial groups. The game uses short, simulated trial and billing periods. The skill weights and percentages are game balance choices. They aren't industry benchmarks.

| Measure | Who counts | What to try |
| --- | --- | --- |
| Activation | New trials completing the product's first useful action divided by all new trials in that group. [Amplitude on activation](https://amplitude.com/glossary/terms/activation-rate) | Make the next sketch clearer, choose **Onboarding** or hire for engineering and design. |
| Trial to paid | Trial users who become paying customers three active days later divided by everyone who started that trial. [ChartMogul on trial conversion](https://help.chartmogul.com/article/219-chart-trial-to-paid-conversion-rate) | Check available capacity and market size before hiring for growth. Direct sales are separate. |
| Day 7 return | People from a signup group who return exactly seven active days later divided by the size of that group. [Amplitude on day-specific retention](https://amplitude.com/docs/analytics/charts/retention-analysis/retention-analysis-calculation) | Compare your early paywall with a day of onboarding. Engineering and customer success also influence repeat use. |
| Revenue kept | Net revenue retention (NRR) divides recurring revenue from the original paying accounts at renewal by what those same accounts paid at the start. [Stripe on net dollar retention](https://stripe.com/resources/more/net-dollar-retention-explained) | Choose **Customer care** or hire for customer success. Watch upgrades, downgrades and cancellations. |

Each trial group is a **cohort**. Follow one row across the trial table. The top tiles show the latest available result for each measure, so they can refer to different signup days. A dash means you're still waiting for data. Paused products keep their own clocks, priority and history.

## Try one change at a time

1. Launch and leave **Balanced** selected for a day. Check the forecast, sleep and record the first group's signup day.
2. Choose **Early paywall** for the next group. Keep the same team and product version. Ensure you have capacity. Compare both rows once they have completed seven active days.
3. Look at the denominators. If 20 of 100 trials activate and 10 pay, the close rate is 50% among activated users. Trial conversion is 10%. If asking earlier increases close rate but fewer people activate, total sales can fall.
4. Try **Customer care** for a renewal period. Compare what existing customers spend with the salary of the person you hired. A change in sales volume, capacity, focus or the product can also affect results. This is practice interpreting groups, not a randomized experiment.

![Four product results and a suggestion to make room for new accounts](focused-metrics.jpg)

The screenshot shows $100 a day at the start. Upgrades added $13 and downgrades cost $5. No one cancelled. Those accounts now pay $108 a day, giving **108% NRR**. Another $220 came from new business. It brings daily revenue to $328, but including it in this week's NRR would hide how existing customers behaved.

## How the game settles the numbers

- Sleep records the day once. The preview never charges you. Trial intent and expected returns are set at signup using product quality, focus, team and priority. Depending on capacity, some trials with purchase intent can be lost at close. Paying users leave the free pool so usage counts them once.
- The first close with paying customers opens a billing period. The next seven active days contribute equally to the renewal rates. Every renewal removes whole cancelled accounts, applies upgrades and downgrades to the survivors, and starts a new period including intervening sales. Cancellations free space for the next day. Small groups may have no cancellations after rounding.
- Subscription changes affect cash and investor revenue targets. A product keeps its completed milestones if customers leave. The IPO still checks current D7 retention.
- Edit a candidate's photo and skills in [workplace.json](../custom/WORKPLACE.txt), the activation description in [startups.json](../custom/STORY.txt) and the rate weights in [gameplay.json](../custom/GAMEPLAY.txt). [The ZIP guide](packs.md) includes a sample request.
