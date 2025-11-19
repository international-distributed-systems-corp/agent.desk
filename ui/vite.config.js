import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  build: {
    outDir: 'dist',
    rollupOptions: {
      output: {
        assetFileNames: 'assets/[name][extname]',
        chunkFileNames: 'assets/[name].js',
        entryFileNames: 'assets/[name].js'
      }
    }
  },
  server: {
    proxy: {
      '/~': {
        target: 'http://localhost:8080',
        changeOrigin: true
      },
      '/spider': {
        target: 'http://localhost:8080',
        changeOrigin: true
      }
    }
  }
})
