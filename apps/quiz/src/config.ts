import { logo } from "./logo";
import { z } from 'zod'

const text = (max: number) => z.string().min(1).max(max).regex(/\S/, 'Enter visible text.')
const unique = (items: string[]) =>
  new Set(items.map(item => item.trim().toLowerCase())).size === items.length

const question = z.strictObject({
  prompt: text(320),
  choices: z.array(text(140)).min(2).max(6).refine(unique, 'Give each choice different text.'),
  answer: z.int().min(0).max(5),
  explanation: text(480),
}).refine(q => q.answer < q.choices.length, {
  path: ['answer'], message: 'Use the position of the correct choice, starting at 0.',
})

const topic = z.strictObject({
  name: text(60),
  note: text(100),
  art: z.enum(['world', 'ocean', 'planet', 'moon', 'stars']),
  questions: z.array(question).min(1).max(50),
})

export const schema = z.strictObject({
  logo,
  title: text(48),
  headline: text(80),
  description: text(160),
  theme: z.strictObject({
    palette: z.enum(['iris', 'lagoon', 'rose', 'amber']),
    font: z.enum(['rounded', 'classic', 'mono']),
    layout: z.enum(['cards', 'list']),
    shape: z.enum(['soft', 'square']),
    mark: z.enum(['spark', 'orbit', 'book', 'brain']),
  }),
  rules: z.strictObject({
    shuffleQuestions: z.boolean(),
    shuffleChoices: z.boolean(),
    feedback: z.enum(['instant', 'review']),
    goalPercent: z.int().min(1).max(100),
  }),
  topics: z.array(topic).min(1).max(12)
    .refine(items => unique(items.map(item => item.name)), 'Give each topic a different name.'),
})

export type Config = z.infer<typeof schema>
export type Topic = Config['topics'][number]

export const starter: Config = {
  title: 'Quiz',
  headline: 'Pick a topic',
  description: 'Play a quick round. Learn a little along the way.',
  theme: { palette: 'iris', font: 'rounded', layout: 'cards', shape: 'soft', mark: 'spark' },
  rules: { shuffleQuestions: false, shuffleChoices: false, feedback: 'instant', goalPercent: 80 },
  topics: [
    {
      name: 'Quick trivia',
      note: 'A mix of nature, music and more',
      art: 'world',
      questions: [
        {
          prompt: 'Which planet is known as the Red Planet?',
          choices: ['Venus', 'Mars', 'Jupiter', 'Mercury'],
          answer: 1,
          explanation: 'Iron in the dust on Mars turns rusty red. Winds spread that dust across the planet.',
        },
        {
          prompt: 'How many black keys sit between two neighboring Cs on a piano?',
          choices: ['Three', 'Four', 'Five', 'Seven'],
          answer: 2,
          explanation: 'Look for a pair of black keys followed by a group of three. That pattern repeats across the keyboard.',
        },
        {
          prompt: 'Which animal starts life as a tadpole?',
          choices: ['Frog', 'Dragonfly', 'Turtle', 'Salmon'],
          answer: 0,
          explanation: 'As a tadpole grows into a frog, it gains legs and gradually absorbs its tail.',
        },
        {
          prompt: 'Where would you go to see the Great Pyramid of Giza?',
          choices: ['Greece', 'Mexico', 'India', 'Egypt'],
          answer: 3,
          explanation: 'Giza sits near Cairo, on the west bank of the Nile.',
        },
        {
          prompt: 'How many sides does each regular cell in a honeycomb have?',
          choices: ['Four', 'Five', 'Six', 'Eight'],
          answer: 2,
          explanation: 'Bees build hexagons. These six-sided shapes fit together without gaps.',
        },
      ],
    },
    {
      name: 'Ocean life',
      note: 'Meet the animals beneath the waves',
      art: 'ocean',
      questions: [
        {
          prompt: 'Which of these animals must come to the surface to breathe air?',
          choices: ['Tuna', 'Dolphin', 'Seahorse', 'Clownfish'],
          answer: 1,
          explanation: 'Dolphins are mammals. They breathe through a blowhole on top of the head, so they can take a breath while most of the body stays underwater.',
        },
        {
          prompt: 'How many arms does an octopus have?',
          choices: ['Four', 'Six', 'Eight', 'Ten'],
          answer: 2,
          explanation: 'An octopus has eight arms lined with suckers. It can use them to grip rocks and catch prey.',
        },
        {
          prompt: 'Where does a clownfish usually hide from predators?',
          choices: ['In a sea anemone', 'In an empty shell', 'Under a seal', 'Inside a sponge'],
          answer: 0,
          explanation: 'A coating of mucus helps protect a clownfish from the stinging tentacles of its host anemone.',
        },
        {
          prompt: 'Which of these animals grows the largest?',
          choices: ['Whale shark', 'Blue whale', 'Giant squid', 'Orca'],
          answer: 1,
          explanation: 'A blue whale can grow longer than two school buses parked end to end. Even the whale shark, the largest fish, is smaller.',
        },
        {
          prompt: 'What do sharks use to take oxygen from the water?',
          choices: ['Fins', 'Scales', 'Gills', 'Teeth'],
          answer: 2,
          explanation: 'As water flows over the gills, oxygen moves from the water into the blood.',
        },
      ],
    },
  ],
}

export const example: Config = {
  title: 'Orbit Club',
  headline: 'Choose your mission',
  description: 'Explore the solar system. Check your answers after landing.',
  theme: { palette: 'lagoon', font: 'mono', layout: 'list', shape: 'square', mark: 'orbit' },
  rules: { shuffleQuestions: true, shuffleChoices: true, feedback: 'review', goalPercent: 100 },
  topics: [
    {
      name: 'Planet patrol',
      note: 'Visit the giants and their neighbors',
      art: 'planet',
      questions: [
        {
          prompt: 'Which planet is the largest in our solar system?',
          choices: ['Saturn', 'Jupiter', 'Uranus'],
          answer: 1,
          explanation: 'Jupiter takes first place for size. Its neighbor Saturn comes second.',
        },
        {
          prompt: 'Our probe is visiting the hottest planet. Where is it headed?',
          choices: ['Mercury', 'Mars', 'Venus'],
          answer: 2,
          explanation: 'The thick atmosphere of Venus traps heat. Even Mercury, closer to the Sun, is cooler.',
        },
        {
          prompt: 'Which planet completes a lap around the Sun in just 88 Earth days?',
          choices: ['Mercury', 'Earth', 'Mars'],
          answer: 0,
          explanation: 'Mercury has the shortest orbit and travels fastest around the Sun.',
        },
      ],
    },
    {
      name: 'Moon watch',
      note: 'Meet three natural satellites',
      art: 'moon',
      questions: [
        {
          prompt: 'Why does the same side of the Moon keep facing Earth?',
          choices: ['It never spins', 'It spins once per orbit', 'Earth blocks the sunlight'],
          answer: 1,
          explanation: 'The Moon spins once in the time it takes to travel around Earth. We call this tidal locking.',
        },
        {
          prompt: 'How many moons circle Mars?',
          choices: ['None', 'One', 'Two'],
          answer: 2,
          explanation: 'The moons of Mars are Phobos and Deimos. Both are small and shaped a bit like potatoes.',
        },
        {
          prompt: 'Which of these moons is the larger one?',
          choices: ['Phobos', 'Deimos'],
          answer: 0,
          explanation: 'Phobos is the larger of the pair. It also orbits closer to Mars.',
        },
      ],
    },
  ],
}
