# Investors in Solo Founder

Financing is optional. You can finish the whole game on sales and contract work. Selling shares gives you money for a larger team or room for more customers. Your share of a $1 billion company depends on how much equity you sold.

## Try the same pitch twice

Choose **New Game**, then choose **Setup → Founder & funding** or press **F**. Start as a first-time founder in a selective market. Open **Company → Funding & accelerators → Investors** in the studio, send your pitch before shipping and spend three days freelancing. You will get a pass and a reason. Try the same idea as a founder who returned capital in a 2021-style boom. An angel can now make an offer after one day even if you have no product.

In either run, you can launch during review. Investors look at the latest numbers on decision day. If they say no, read their feedback and try again after two days. Each offer stays open for three days. You can decline without selling anything. Switching to a different project cancels an open conversation. Signed deals stay with your company.

## What drives the simulation

- **Reputation.** YC describes why most founders need customer adoption while a few can raise on reputation. [YC’s seed fundraising guide](https://www.ycombinator.com/blog/how-to-raise-a-seed-round/) The EBRD found an advantage for founders who had raised money successfully before. Its measure was previous fundraising success. The game uses a prior exit that paid investors back as a fictional starting advantage. [EBRD report, chapter 4, pages 11–12](https://www.ebrd.com/content/dam/ebrd_dxp/assets/pdfs/office-of-the-chief-economist/transition-report-archive/Transition%20Report%202026-27/chapters/transition-report-2026-27-ch4.pdf#page=11)
- **Market conditions.** The boom scenario draws on the low interest rates and active venture market of 2021. [Federal Reserve, March 2021](https://www.federalreserve.gov/monetarypolicy/files/monetary20210317a1.pdf#page=3) [Carta’s private market history](https://carta.com/data/state-of-private-markets-q4-2023/) Concentration of funding inspired the selective scenario. Investors can still compete for an unusually strong company. [Carta’s Q3 2026 pre-seed report](https://carta.com/uk/en/data/state-of-pre-seed-q3-2026/)
- **Repeat use.** Track the people who first used the app on the same day. See how many of those people come back seven active product days later. Dividing daily active users by weekly active users measures frequency separately. [Sequoia on measuring product health](https://articles.sequoiacap.com/measuring-product-health) [Amplitude’s product metrics guide](https://info.amplitude.com/rs/138-CDN-550/images/The%20Amplitude%20Guide%20to%20Product%20Metrics.pdf#page=13)
- **Ownership.** The game models a simple priced round. Post-money value is pre-money value plus new cash. Investors buy the fraction of post-money value represented by their check. Existing holders share the remaining equity proportionally. [Carta’s dilution examples](https://carta.com/learn/startups/equity-management/share-dilution/)

## Game balance

All dollar amounts, cutoffs, timings and bonuses below are invented for a short campaign. The simulation omits SAFEs and option pools. For acquisitions, it groups private investors into one class with a [1× non-participating preference](career.md).

| Round | Minimum check | Version | Daily recurring revenue or active users | Tester score | Day 7 return | Daily / weekly users |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Angel | $3,000 | 1 | $40 or 80 | 65 | 25% | 20% |
| Seed | $30,000 | 2 | $250 or 400 | 70 | 30% | 25% |
| Series A | $300,000 | 3 | $5,000 or 4,000 | 75 | 35% | 30% |

These are the default selective-market targets. The revenue target uses the configured number of subscriptions times the starting price. [Upgrades, downgrades and cancellations](product-metrics.md) can change how many paying customers you need. A paying pilot can qualify for the angel check before retention data exists. The other two rounds always require repeat usage. In a boom, the paying target halves, the tester and return targets drop by 10 points and the frequency target drops by five points. A prior exit reduces the angel paying target to one. Both advantages shorten review by a day.

Investors may reach out first once the product meets the version and active-user targets with a score of 75, a 40% return rate and 30% daily use. They run a one-day review. There is one unsolicited approach per stage.

The dashboard shows completed days. Open **Project → Product metrics** to see how new signups progress through your product. Each paying account contributes one daily user. Free users arrive through organic discovery and agents working on Growth. The game estimates the size of each daily group still active from its tester score and completed breaks. Paid slots and free users are tracked separately. A parked project keeps its last fourteen active days of cohorts.

For example, a $3,000 check at $21,000 pre-money makes the company worth $24,000 in that round. The investor gets 12.5% and a sole owner keeps 87.5%. Selling another 20% later leaves the founder with 70%. The studio’s $1B goal always uses paying customers, so raising a round alone cannot win.
