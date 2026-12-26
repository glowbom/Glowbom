export type Action = 'build' | 'pitch' | 'scale' | 'work'

export interface Company {
  version: 1
  founder: string
  name: string
  week: number
  cash: number
  customers: number
  capacity: number
  product: number
  milestones: number
  status: 'playing' | 'won' | 'lost'
  history: string[]
}

export interface Offer {
  id: Action
  title: string
  detail: string
  effect: string
  /** Cash change after collecting subscriptions and paying the week's bills. */
  net: number
  disabled?: string
}

interface Plan extends Offer {
  changes: Partial<Pick<Company, 'product' | 'capacity' | 'customers'>>
  result: string
}

export const GOAL = 1_000_000_000
const SHOP_VALUE = 5_000
const SHOP_FEE = 10
const BILLS = 250
const MAX_SHOPS = GOAL / SHOP_VALUE
const HISTORY_LIMIT = 50
const count = (n: number) => n.toLocaleString('en-US')
const money = (n: number) => `$${count(n)}`

export function newCompany(founder: string, name: string): Company {
  return {
    version: 1,
    founder: founder.trim().slice(0, 64) || 'Alex',
    name: name.trim().slice(0, 64) || 'PickUp',
    week: 1,
    cash: 2_000,
    customers: 0,
    capacity: 4,
    product: 1,
    milestones: 0,
    status: 'playing',
    history: [],
  }
}

export function valuation(c: Company): number {
  return c.customers * SHOP_VALUE
}

export function weeklyNet(c: Company): number {
  return c.customers * SHOP_FEE - BILLS
}

function status(c: Company): Company['status'] {
  if (c.cash <= 0) return 'lost'
  return valuation(c) >= GOAL ? 'won' : 'playing'
}

function nextCapacity(c: Company): number {
  return Math.min(MAX_SHOPS, c.capacity * 5)
}

const features = [
  'Let customers pick a time slot.',
  'Send a text when an order is ready.',
  'Support multiple pickup counters.',
  'Add a map of nearby stores.',
  'Translate pickup instructions.',
  'Let regulars reorder in one tap.',
]

function pitchDetail(c: Company, demand: number): string {
  if (!c.customers) return 'A bakery needs a pickup app. Show the owner your prototype.'
  if (c.customers === c.capacity) return 'Your servers are full. Expand before signing more shops.'
  const event = c.week % 4 === 0 ? 'Market week! 50% more leads.' :
    c.customers < 25 ? 'The baker invites you to the farmers’ market.' :
    c.customers < 500 ? 'A café chain wants to speed up the morning rush.' :
    c.customers < 10_000 ? 'An airport operator wants a demo at every terminal.' :
    'An international retailer wants to try your app.'
  return demand > c.capacity - c.customers
    ? `${event} Only ${count(c.capacity - c.customers)} of ${count(demand)} leads will fit.`
    : event
}

// Keep the displayed offers and their consequences together so every preview is exact.
function plans(c: Company): Plan[] {
  const base = weeklyNet(c)
  const demand = c.customers === 0 ? 1 : Math.ceil(c.customers * c.product * (c.week % 4 === 0 ? 1.5 : 1))
  const added = Math.min(demand, c.capacity - c.customers)
  const slots = nextCapacity(c)
  const invoice = 750 + c.customers * 6
  const buildCost = c.product * 100 + c.customers * 3
  const hosting = 200 + c.capacity * 25
  const feature = features[c.product - 1] ?? 'Speed up checkout for large chains.'
  return [
    {
      id: 'build', title: 'Build product',
      detail: `${feature} Spend ${money(buildCost)} to attract more shops per pitch.`,
      effect: '+1 product level', net: base - buildCost,
      changes: { product: c.product + 1 },
      result: `Shipped version ${c.product + 1}. Each shop now brings ${c.product + 1} leads per pitch.`,
    },
    {
      id: 'pitch', title: 'Pitch shops',
      detail: pitchDetail(c, demand),
      effect: `+${count(added)} ${added === 1 ? 'shop' : 'shops'}`,
      net: added ? base + added * SHOP_FEE : 0,
      disabled: added ? undefined : 'Servers full. Add servers to sign more shops.',
      changes: { customers: c.customers + added },
      result: !c.customers ? 'The bakery signed up! Your first paying customer.' :
        `${count(added)} new ${added === 1 ? 'shop' : 'shops'} signed up for pickup.`,
    },
    {
      id: 'scale', title: 'Add servers',
      detail: slots > c.capacity ? `Spend ${money(hosting)} to host up to ${count(slots)} shops.` :
        'Your servers can handle every shop in the market.',
      effect: `+${count(slots - c.capacity)} slots`, net: slots > c.capacity ? base - hosting : 0,
      disabled: slots > c.capacity ? undefined : 'You have space for all 200,000 shops.',
      changes: { capacity: slots },
      result: `Servers online. You can now host ${count(slots)} shops.`,
    },
    {
      id: 'work', title: 'Freelance',
      detail: c.customers < 25 ? 'Build a menu site for a neighborhood restaurant.' :
        'Teach a paid workshop on building a pickup app.',
      effect: `+${money(invoice)} fee`, net: base + invoice,
      changes: {},
      result: `Freelance invoice paid. You earned ${money(invoice)} before bills.`,
    },
  ]
}

export function offers(c: Company): Offer[] {
  if (c.status !== 'playing') return []
  return plans(c).map(({ changes, result, ...offer }) => offer)
}

function record(c: Company, message: string): Company {
  return { ...c, history: [message, ...c.history].slice(0, HISTORY_LIMIT) }
}

export function choose(c: Company, id: Action): Company {
  if (c.status !== 'playing' || story(c)) return c
  const plan = plans(c).find(p => p.id === id)
  if (!plan || plan.disabled) return c
  const next = { ...c, ...plan.changes, cash: Math.max(0, c.cash + plan.net), week: c.week + 1 }
  next.status = status(next)
  if (next.status === 'lost') return record(next, 'You ran out of cash and shut down the app.')
  if (next.status === 'won') return record(next, '200,000 shops. One founder. A billion-dollar company!')
  return record(next, plan.result)
}

const thresholds = [1, 25, 500, 10_000]

// Each story pauses the weekly clock. Save only the number of resolved stories.
function story(c: Company) {
  if (c.status !== 'playing' || c.milestones >= thresholds.length ||
    c.customers < thresholds[c.milestones]) return null

  const payment = (title: string, amount: number) => ({
    title, effect: `+${money(amount)} cash`, changes: { cash: c.cash + amount },
  })
  const upgrade = (title: string, levels: number) => ({
    title, effect: `+${levels} product ${levels === 1 ? 'level' : 'levels'}`,
    changes: { product: c.product + levels },
  })
  const servers = (title: string) => c.capacity === MAX_SHOPS
    ? upgrade('Get the engineering tools', 2)
    : { title, effect: `${count(nextCapacity(c))} total slots`, changes: { capacity: nextCapacity(c) } }

  switch (c.milestones) {
    case 0:
      return {
        title: 'Two orders for Sam',
        text: 'Two Sams walked out with each other’s cakes. The baker offers to pay for a day of hand labeling. Or you could put a unique code on every receipt.',
        options: [payment('Label orders by hand', 600), upgrade('Build pickup codes', 1)],
      }
    case 1:
      return {
        title: 'The first 25 shops',
        text: 'Subscriptions cover your bills. A hosting company wants to sponsor your story. Do you take their technology or a speaking fee?',
        options: [servers('Take the server credits'), payment('Give a paid talk', 4_500)],
      }
    case 2:
      return {
        title: 'The overnight shift',
        text: 'An airport chain needs pickup after midnight. They’ll pay for a private version or share their routing software if you make it work for everyone.',
        options: [payment('Build the private version', 20_000), upgrade('Share the software', 2)],
      }
    default:
      return {
        title: 'A rival shuts down',
        text: 'A competitor is closing its doors. The owner offers you a choice of their infrastructure or a contract to move their data.',
        options: [servers('Take over the servers'), payment('Move the data', 550_000)],
      }
  }
}

export function dilemma(c: Company) {
  const event = story(c)
  if (!event) return null
  const { title, text, options } = event
  return { title, text, options: options.map(({ title, effect }) => ({ title, effect })) }
}

export function decide(c: Company, index: number): Company {
  const choice = story(c)?.options[index]
  if (!choice) return c
  return record({ ...c, ...choice.changes, milestones: c.milestones + 1 },
    `${choice.title} · ${choice.effect}`)
}

function integer(n: unknown, min: number, max = Number.MAX_SAFE_INTEGER): n is number {
  return typeof n === 'number' && Number.isSafeInteger(n) && n >= min && n <= max
}

function validName(value: unknown) {
  return typeof value === 'string' && value.trim().length > 0 && value.length <= 64
}

export function isCompany(data: unknown): data is Company {
  if (!data || typeof data !== 'object') return false
  const c = data as Company
  return c.version === 1 && validName(c.name) && validName(c.founder) &&
    integer(c.week, 1) && integer(c.cash, 0) && integer(c.product, 1, c.week + 3) &&
    integer(c.capacity, 4, MAX_SHOPS) && integer(c.customers, 0, c.capacity) &&
    integer(c.milestones, 0, thresholds.length) &&
    (c.milestones === 0 || c.customers >= thresholds[c.milestones - 1]) &&
    c.status === status(c) &&
    Array.isArray(c.history) && c.history.length <= HISTORY_LIMIT &&
    c.history.every(line => typeof line === 'string' && line.length <= 160)
}
