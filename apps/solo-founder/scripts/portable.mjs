import { mkdir, readFile, writeFile } from 'node:fs/promises'
import { build } from 'vite'
import react from '@vitejs/plugin-react'

// Vite library mode embeds referenced font files. Write one local document
// alongside the regular web build so the game also runs from a file URL.
const result = await build({
  configFile: false,
  plugins: [react()],
  define: { 'process.env.NODE_ENV': '"production"' },
  build: {
    write: false,
    lib: { entry: 'src/main.tsx', formats: ['iife'], name: 'SoloFounder' },
  },
})
const files = [result].flat().flatMap(bundle => bundle.output)
const script = files.find(file => file.type === 'chunk').code
const styles = files.find(file => file.fileName.endsWith('.css')).source
const template = await readFile('index.html', 'utf8')
const html = template
  .replace('</head>', () => '<style>' + styles + '</style></head>')
  .replace('<script type="module" src="/src/main.tsx"></script>',
    () => '<script>' + script.replaceAll('</script', '<\\/script') + '</script>')
await mkdir('dist', { recursive: true })
await writeFile('dist/Solo Founder.html', html)
console.log('Created dist/Solo Founder.html')
