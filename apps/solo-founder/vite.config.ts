import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  base: './',
  plugins: [react()],
  build: {
    rollupOptions: {
      output: {
        manualChunks(id) {
          if (id.includes('three/build/three.core.js')) return 'three-core'
          if (id.includes('three/build/three.module.js')) return 'three-renderer'
        },
      },
    },
  },
})
